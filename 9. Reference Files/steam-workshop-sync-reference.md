# Steam Workshop Sync Reference

Script: `CMO-DEV\Steam Workshop Scenarios\sync-workshop.ps1` (v2) (pull-only; never writes to Steam).

## Official API used
`GET https://api.steampowered.com/IPublishedFileService/GetUserFiles/v1/`
| Param | Value / Note |
|---|---|
| `key` | Steam Web API key (stored in `CMO-DEV\Steam Workshop Scenarios\steam-api-key.txt`) |
| `steamid` | `76561198004266496` |
| `appid` | `1076160` (CMO) |
| `numperpage` | **Max 50** - `100` returns an empty/invalid response |
| `page` | 1-based paging; loop until collected >= `response.total` |
| `return_short_description=false` | **Required** - default returns only `short_description` (truncated 256 chars); with this flag the field becomes `file_description` (full BBCode) |

- `return_details` / `return_metadata` do NOT give the full description.
- Keyless alternative: `POST ISteamRemoteStorage/GetPublishedFileDetails/v1/` (`itemcount`, `publishedfileids[0..n]`) returns full `description`, but cannot list items by user (IDs must come from scraping `myworkshopfiles`).
- PS 5.1: decode `RawContentStream` bytes as UTF-8 explicitly to keep characters like `´` intact.
- Folder names: `:` replaced by ` -`; other Windows-illegal chars -> `_`. Hidden root index `.workshop-ids.json` (id -> folder name) tracks title renames; each item folder contains only `description.txt`.
- .NET `File.WriteAllText` throws UnauthorizedAccess on Hidden files: clear the Hidden attribute before overwriting.

## Auto-run on workspace open
`.vscode\tasks.json` task 'Sync Steam Workshop descriptions' (`type: process`, `runOptions.runOn: folderOpen`). VS Code/Antigravity requires a one-time 'Allow automatic tasks' approval (Command Palette -> 'Tasks: Manage Automatic Tasks' -> Allow). Manual run: 'Tasks: Run Task'.

