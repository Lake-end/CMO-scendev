# ==============================================================================
# STEAM WORKSHOP SYNC (PULL-ONLY)
# sync-workshop.ps1 v2
# ------------------------------------------------------------------------------
# Pulls all Workshop items published by a Steam account for CMO (appid 1076160)
# via the official Steam Web API (IPublishedFileService/GetUserFiles) and mirrors
# them locally as:
#     <OutputDir>\<Item Title>\description.txt   (full description, raw Steam BBCode)
# A single index file <OutputDir>\.workshop-ids.json maps publishedfileid -> folder
# name so that items renamed on Steam get their local folder renamed (not duplicated).
# READ-ONLY: nothing is ever sent to / modified on Steam.
#
# API key: put it in steam-api-key.txt next to this script, or pass -ApiKey,
#          or set env var STEAM_API_KEY.
# Usage:   powershell -ExecutionPolicy Bypass -File ".\sync-workshop.ps1"
#
# v2: default output = script folder (CMO-DEV\Steam Workshop Scenarios);
#     per-folder workshop-id.txt replaced by root .workshop-ids.json index.
# ==============================================================================

param(
    [string]$SteamId   = '76561198004266496',
    [int]   $AppId     = 1076160,
    [string]$OutputDir = $PSScriptRoot,
    [string]$ApiKey    = ''
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# --- Resolve API key -----------------------------------------------------------
if (-not $ApiKey) { $ApiKey = $env:STEAM_API_KEY }
$keyFile = Join-Path $PSScriptRoot 'steam-api-key.txt'
if (-not $ApiKey -and (Test-Path $keyFile)) { $ApiKey = (Get-Content $keyFile -Raw).Trim() }
if (-not $ApiKey) { throw "No Steam Web API key. Create '$keyFile' or pass -ApiKey." }

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Get-Json([string]$url) {
    # Decode bytes as UTF-8 explicitly (PS 5.1 may otherwise mis-decode accents)
    $resp  = Invoke-WebRequest -Uri $url -UseBasicParsing
    $bytes = $resp.RawContentStream.ToArray()
    return ([Text.Encoding]::UTF8.GetString($bytes) | ConvertFrom-Json)
}

function ConvertTo-SafeFolderName([string]$name) {
    $n = $name -replace ':', ' -'                       # "2028 The Grey War: X" -> "2028 The Grey War - X"
    $n = $n -replace '[<>"/\\|?*\x00-\x1F]', '_'
    $n = ($n -replace '\s+', ' ').Trim().TrimEnd('.')
    if (-not $n) { $n = 'Untitled' }
    return $n
}

# --- Fetch all items (paged; API rejects numperpage > 50) ----------------------
$items   = @()
$page    = 1
$perPage = 50
do {
    $url = "https://api.steampowered.com/IPublishedFileService/GetUserFiles/v1/" +
           "?key=$ApiKey&steamid=$SteamId&appid=$AppId&numperpage=$perPage&page=$page" +
           "&return_short_description=false"
    $r     = (Get-Json $url).response
    $batch = @($r.publishedfiledetails)
    $items += $batch
    $total = [int]$r.total
    $page++
} while ($batch.Count -gt 0 -and $items.Count -lt $total)

Write-Host "Found $($items.Count) Workshop item(s) for $SteamId (appid $AppId)." -ForegroundColor Cyan

# --- Load id -> folder index (to handle title renames) -------------------------
if (-not (Test-Path $OutputDir)) { New-Item -ItemType Directory -Path $OutputDir | Out-Null }
$indexPath = Join-Path $OutputDir '.workshop-ids.json'
$index = @{}
if (Test-Path $indexPath) {
    $j = [IO.File]::ReadAllText($indexPath, [Text.Encoding]::UTF8) | ConvertFrom-Json
    $j.psobject.Properties | ForEach-Object { $index[$_.Name] = [string]$_.Value }
}

# --- Sync ----------------------------------------------------------------------
foreach ($it in $items) {
    $id     = [string]$it.publishedfileid
    $name   = ConvertTo-SafeFolderName $it.title
    $folder = Join-Path $OutputDir $name

    # Renamed on Steam? Rename the local folder instead of creating a duplicate.
    if ($index.ContainsKey($id) -and $index[$id] -ne $name) {
        $oldFolder = Join-Path $OutputDir $index[$id]
        if ((Test-Path $oldFolder) -and -not (Test-Path $folder)) {
            Rename-Item -Path $oldFolder -NewName $name
            Write-Host "[$id] Renamed folder: '$($index[$id])' -> '$name'" -ForegroundColor Yellow
        } elseif ((Test-Path $oldFolder) -and (Test-Path $folder)) {
            Write-Warning "[$id] Title changed but '$name' already exists; leaving old folder '$($index[$id])' untouched."
        }
    }
    if (-not (Test-Path $folder)) {
        New-Item -ItemType Directory -Path $folder | Out-Null
        Write-Host "[$id] New folder: $name" -ForegroundColor Green
    }
    $index[$id] = $name

    $descPath = Join-Path $folder 'description.txt'
    $newDesc  = [string]$it.file_description -replace "`r?`n", "`r`n"
    $oldDesc  = if (Test-Path $descPath) { [IO.File]::ReadAllText($descPath, [Text.Encoding]::UTF8) } else { $null }
    if ($oldDesc -ne $newDesc) {
        [IO.File]::WriteAllText($descPath, $newDesc, $utf8NoBom)
        Write-Host "[$id] description.txt updated ($($newDesc.Length) chars)" -ForegroundColor Green
    } else {
        Write-Host "[$id] Up to date: $name"
    }
}

# --- Save index ----------------------------------------------------------------
$ordered = [ordered]@{}
$index.Keys | Sort-Object | ForEach-Object { $ordered[$_] = $index[$_] }
if (Test-Path $indexPath) { (Get-Item $indexPath -Force).Attributes = 'Normal' }  # .NET can't overwrite hidden files
[IO.File]::WriteAllText($indexPath, ($ordered | ConvertTo-Json), $utf8NoBom)
(Get-Item $indexPath -Force).Attributes = 'Hidden'

Write-Host "Sync complete -> $OutputDir" -ForegroundColor Cyan
