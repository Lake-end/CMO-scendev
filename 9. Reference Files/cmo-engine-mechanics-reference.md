# Command: Modern Operations (CMO) Engine & Lua Scripting Reference Manual
**Authoritative Internal Mechanics, Database Structures, Mount/VLS Architecture, and Reverse-Engineered Findings**

---

## 1. Executive Overview & System Architecture

This reference document compiles the reverse-engineered architectural mechanics, database relationships, and runtime execution behaviors of **Command: Modern Operations (CMO)** (Build v1.06+ / DB3000 v519+).

### Core Components & Tech Stack
- **Executable**: 64-bit .NET Windows application (`Command.exe`, `CommandHost.exe`).
- **Lua Engine**: Lua 5.4 embedded via **NLua** and **KeraLua** interfacing through native C runtime `lua54.dll`.
- **Database**: SQLite 3 relational database located at `DB\DB3K_519.db3` (and `DB\CWDB_*.db3`).
- **Obfuscation / JIT Mechanics**: Binary utilizes runtime method encryption (.NET Reactor). Methods in static reflection display empty IL stubs (`00 00 16 2A`: `nop, nop, ldc.i4.0, ret`) which are dynamically decrypted and JIT-compiled in memory by native bootstrap loaders at runtime.
- **Primary Core Namespaces**:
  - `Command_Core`: Primary simulation kernel (`ActiveUnit`, `Mount`, `WeaponRec`, `Scenario`, `Weapon`, `Damage`, `Magazine`).
  - `Command_Core.Lua`: Lua sandboxing, dispatchers, and wrappers (`LuaSandBox`, `PrivateMethods`, `LuaWrapper_ActiveUnit`, `LuaWrapper_Device_Mount`, `LuaWrapper_Device_Weapon`, `LuaWrapper_Device_Magazine`).
  - `Command`: WinForms/WPF UI and ViewModel presenters.

---

## 2. DB3000 Database Architecture & Relational Schema

The CMO weapon/mount/ship data model is defined in `DB3K_519.db3`. The relationship between ships, mounts, weapon records, and weapons follows a strict 5-tier relational model:

```
[ DataShip ] 
     │
     ▼ (via DataShipMounts: ID=ShipID, ComponentID=MountID)
[ DataMount ] (Name, Capacity, MagazineCapacity)
     │
     ▼ (via DataMountWeapons: ID=MountID, ComponentID=WeaponRecordID)
[ DataWeaponRecord ] (DefaultLoad, MaxLoad, Multiple, ROF)
     │
     ▼ (via ComponentID=WeaponID)
[ DataWeapon ] (Name, Type, Guidance, Range, Warhead)
```

### Table Definitions & Primary Columns

#### 1. `DataShipMounts`
Maps a ship hull to its installed physical mounts:
- `ID`: Target ship DBID (`DataShip.ID`).
- `ComponentID`: Installed mount DBID (`DataMount.ID`).

#### 2. `DataMount`
Defines the physical launcher hardware on the vessel:
- `ID`: Mount DBID.
- `Name`: Full mount descriptor string (e.g., `"GWS.35 Sea Ceptor VLS [6 Cells]"`, `"GWS.45 Sea Viper VLS [48 Cells]"`).
- `Capacity`: **Physical cell/silo count** (e.g., 6, 8, 12, 24, 48).
- `MagazineCapacity`: Internal storage capacity (0 for standard deck VLS).

#### 3. `DataMountWeapons`
Maps a mount to its allowable weapon records:
- `ID`: Mount DBID (`DataMount.ID`).
- `ComponentID`: Weapon record ID (`DataWeaponRecord.ID`).

#### 4. `DataWeaponRecord`
**The most critical table for munitions capacity and packing**:
- `ID`: Weapon record ID.
- `ComponentID`: Weapon DBID (`DataWeapon.ID`).
- `DefaultLoad`: Default number of missiles spawned into the mount.
- `MaxLoad`: Maximum number of missiles the mount can hold for this weapon record.
- `Multiple`: **The packing factor per cell** (e.g., 1 for single-pack, 4 for quadpack).
- `ROF`: Rate of fire (burst cycle / cooldown).

---

## 3. The "Multiple" Packing Factor & VLS Silo Mechanics

### The Golden Formula of CMO Mounts
$$\text{MaxLoad} = \text{DataMount.Capacity (Cells)} \times \text{DataWeaponRecord.Multiple}$$

| Ship Class | Mount Name | Mount ID | Cells (`Capacity`) | Weapon | Weapon DBID | `Multiple` | Max Missiles (`MaxLoad`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Type 45 Batch 2** | `GWS.45 Sea Viper VLS [48 Cells]` | 3461 | **48** | Aster 30 PAAMS | 133 | **1** | **48** |
| **Type 45 Batch 2** | `GWS.35 Sea Ceptor VLS [6 Cells]` | 3462 | **6** | CAMM | 2783 | **4** | **24** |
| **Type 23 Duke** | `GWS.35 Sea Ceptor VLS [8 Cells]` | 2360 | **8** | CAMM | 2783 | **4** | **32** |
| **Type 26 City** | `GWS.35 Sea Ceptor VLS [12 Cells]` | 2480 | **12** | CAMM | 2783 | **4** | **48** |
| **Type 26 City** | `Mk41 VLS [24 Cells]` | 2717 | **24** | Tomahawk Blk IV | 586 | **1** | **24** |
| **Type 31 Inspiration** | `GWS.35 Sea Ceptor VLS [12 Cells]` | 2480 (x2) | **12 (ea)** | CAMM | 2783 | **4** | **48 (ea)** |
| **Arleigh Burke IIA** | `Mk41 VLS [32 Cells]` | 71 | **32** | RIM-162A ESSM | 15 | **4** | **128** (or 32/32 SM-2) |

### In-Memory .NET Representation (`Command_Core`)
- **`Command_Core.Mount`**:
  - `ObservableList<WeaponRec> MountWeapons`: Collection of active weapon records.
  - `Int32 CurrentCapacity`: Total current load across mounts.
- **`Command_Core.WeaponRec`**:
  - `Int32 DefaultLoad`: Default capacity.
  - `Int32 MaxLoad`: Maximum missile load.
  - `Int32 Multiple`: Silo pack multiplier (1 = single, 4 = quadpack).
  - `Int32 CurrentLoad`: **Actual missile count** currently loaded in the silo. While in-game firing decrements `CurrentLoad` by 1 missile per launch, scenario editing reload functions operate strictly on **cells**!

---

## 4. CMO Lua Runtime Architecture & Mount Descriptors

When querying a unit via `unit = ScenEdit_GetUnit({ guid = unitGuid })`, CMO constructs a table hierarchy backed by `LuaWrapper_ActiveUnit`:

```lua
unit = {
    guid = "...",
    name = "HMS Dragon",
    side = "UK",
    mounts = {
        [1] = {
            mount_guid = "GNRIJH-0HM7B6IC7IPUR",
            mount_name = "GWS.35 Sea Ceptor VLS [6 Cells]",
            mount_dbid = 3462,
            mount_capacity = 6,     -- Physical cell count (or mount.capacity)
            mount_weapons = {
                [1] = {
                    wpn_guid = "...",
                    wpn_dbid = 2783,
                    wpn_name = "CAMM",
                    wpn_current = 24, -- Current loaded missiles
                    wpn_maxcap = 24,  -- Max missile capacity
                    wpn_default = 24, -- Default spawn load
                    wpn_type = 2001
                }
            }
        }
    }
}
```

> [!NOTE]
> In some versions of CMO, `mount.mount_capacity` may be omitted from the Lua table representation. However, **every VLS mount in DB3000 contains `[X Cells]` or `[X-Cell]` in its name**, making regex extraction `mName:match("(%d+)%s*cells?")` 100% reliable.

---

## 5. The "0/24 Quadpack Trap" in `ScenEdit_AddReloadsToUnit`

### The Bug Mechanism
`ScenEdit_AddReloadsToUnit` is the official Lua function used to modify weapons loaded into mounts:
```lua
ScenEdit_AddReloadsToUnit({
    side = unit.side,
    guid = unit.guid,
    unitname = unit.name,
    mount_guid = mount.mount_guid,
    wpn_dbid = weaponDbid,
    number = N,
    remove = true  -- If true, deducts weapons; if false, adds weapons
})
```

### The Engine Trap
On a VLS mount, **the `number` parameter represents the NUMBER OF CELLS / SILOS, NOT the raw count of individual missiles!**

1. **Why Sea Viper (Sylver A50) Worked**:
   - `Multiple = 1` (1 Aster missile per cell).
   - Capacity = 48 cells, 48 missiles.
   - Reducing to 25% called `number = 36, remove = true`.
   - CMO deducted 36 cells. $48 - 36 = 12$ cells remained ($12/48$ missiles). **Success**.

2. **Why Sea Ceptor (GWS.35) Emptied to 0/24**:
   - `Multiple = 4` (4 CAMM missiles per cell).
   - Capacity = 6 cells, 24 missiles.
   - Intended reduction to 25% computed: $24 \times 0.25 = 6$ missiles target $\rightarrow$ remove 18 missiles.
   - The script passed `number = 18, remove = true`.
   - **CMO interpreted `number = 18` as "remove 18 cells"**.
   - Because the launcher only has 6 physical cells, $18 \ge 6$. CMO removed all 6 cells, completely zeroing out the mount to **0/24**!
   - On Type 23 ($8 \text{ cells} \times 4 = 32 \text{ CAMMs}$), passing `number = 24` removed 24 cells, wiping the launcher to **0/32**!

---

## 6. The Standardized Cell-Aware VLS Reduction Algorithm

To safely reduce any VLS mount to a target fraction (e.g., 25% peacetime readiness) without zeroing quadpacked canisters:

```lua
function ConfigureShipVLS(unit, hasVlsUpgrade)
    if not unit or hasVlsUpgrade then return end
    if unit.guid then
        local refreshed = ScenEdit_GetUnit({ guid = unit.guid })
        if refreshed then unit = refreshed end
    end
    if not unit.mounts then return end

    local vlsKeywords = { "vls", "sylver", "cell", "silo", "gws", "ceptor", "vertical", "mk 41", "mk41", "aster", "camm" }

    for _, mount in pairs(unit.mounts) do
        local mName = (mount.mount_name or mount.name or ""):lower()
        local isVls = false
        for _, kw in ipairs(vlsKeywords) do
            if string.find(mName, kw, 1, true) then
                isVls = true
                break
            end
        end

        local weapons = mount.mount_weapons or mount.weapons
        if isVls and weapons then
            -- 1. Determine physical cell count of the launcher
            local cellCount = tonumber(mount.mount_capacity) or tonumber(mount.capacity)
            if not cellCount or cellCount <= 0 then
                local numStr = mName:match("(%d+)%s*cells?") or mName:match("%[(%d+)%s*cells?%]")
                if numStr then cellCount = tonumber(numStr) end
            end

            for _, w in pairs(weapons) do
                local wpnDbid = tonumber(w.wpn_dbid)
                local maxCap = tonumber(w.wpn_maxcap) or tonumber(w.wpn_capacity) or tonumber(w.wpn_current) or 0
                local current = tonumber(w.wpn_current) or maxCap

                if wpnDbid and maxCap > 0 then
                    -- 2. Determine packing ratio (e.g. 4 for quadpack, 1 for single-pack)
                    local multiple = 1
                    if cellCount and cellCount > 0 and maxCap >= cellCount then
                        multiple = math.floor(maxCap / cellCount)
                        if multiple < 1 then multiple = 1 end
                    else
                        multiple = 1
                        if not cellCount or cellCount <= 0 then cellCount = maxCap end
                    end

                    -- 3. Calculate current cells and target cells
                    local currentCells = math.ceil(current / multiple)
                    local targetCells = math.max(1, math.floor(cellCount * 0.25 + 0.5))
                    local cellsToRemove = currentCells - targetCells

                    -- 4. Clamp to prevent over-removal
                    if cellsToRemove > currentCells then cellsToRemove = currentCells end

                    -- 5. Execute removal in physical cell units
                    if cellsToRemove > 0 then
                        local mountGuid = mount.mount_guid or mount.guid
                        pcall(function()
                            ScenEdit_AddReloadsToUnit({
                                side = unit.side,
                                guid = unit.guid,
                                unitname = unit.name,
                                mount_guid = mountGuid,
                                wpn_dbid = wpnDbid,
                                number = cellsToRemove,
                                remove = true
                            })
                        end)
                    end
                end
            end
        end
    end
end
```

### Mathematical Results for British Warships
- **Type 45 Sea Viper (48 cells)**: $48 \times 0.25 = 12$ cells retained ($12/48$ Asters) $\rightarrow$ remove 36 cells.
- **Type 45 Sea Ceptor (6 cells)**: $\lfloor 6 \times 0.25 + 0.5 \rfloor = 2$ cells retained ($8/24$ CAMMs, 33%) $\rightarrow$ remove 4 cells.
- **Type 23 Sea Ceptor (8 cells)**: $8 \times 0.25 = 2$ cells retained ($8/32$ CAMMs, exactly 25%) $\rightarrow$ remove 6 cells.
- **Type 26 Sea Ceptor (12 cells)**: $12 \times 0.25 = 3$ cells retained ($12/48$ CAMMs, exactly 25%) $\rightarrow$ remove 9 cells.
- **Type 26 Mk41 (24 cells)**: $24 \times 0.25 = 6$ cells retained ($6/24$ Tomahawks, exactly 25%) $\rightarrow$ remove 18 cells.
- **Type 31 Sea Ceptor (2x 12-cell mounts)**: 3 cells retained per mount ($12/48$ CAMMs each, $24/96$ total, exactly 25%) $\rightarrow$ remove 9 cells per mount.

---

## 7. The Two Recognized VLS Management Paradigms

### Paradigm A: Direct Cell Deduction (Used in CTFS)
Compute the delta in cells: `cellsToRemove = currentCells - targetCells`. Call `ScenEdit_AddReloadsToUnit({ ..., number = cellsToRemove, remove = true })`.
- **Pros**: Preserves partial loads without completely flushing the mount. Fast and atomic.
- **Cons**: Requires accurate calculation of cell counts and multiples.

### Paradigm B: Flush and Re-Add (Luzon Pattern)
Used extensively in official community campaigns such as *Defend Luzon*:
```lua
-- Step 1: Flush all existing missiles from the mount
for _, w in ipairs(mount.mount_weapons) do
    ScenEdit_AddReloadsToUnit({
        side = unit.side,
        guid = unit.guid,
        mount_guid = mount.mount_guid,
        wpn_dbid = w.wpn_dbid,
        number = w.wpn_current, -- Passing missile count >= cell count guarantees flush to 0
        remove = true
    })
end

-- Step 2: Add exact target number of cells
ScenEdit_AddReloadsToUnit({
    side = unit.side,
    guid = unit.guid,
    mount_guid = mount.mount_guid,
    wpn_dbid = 15, -- ESSM (Multiple = 4)
    number = 8     -- Adds 8 cells = 32 missiles
})
ScenEdit_AddReloadsToUnit({
    side = unit.side,
    guid = unit.guid,
    mount_guid = mount.mount_guid,
    wpn_dbid = 1194, -- SM-2MR (Multiple = 1)
    number = 24      -- Adds 24 cells = 24 missiles
})
```
- **Pros**: Completely eliminates residual state or partial canister issues.
- **Cons**: Requires explicit knowledge of every desired weapon DBID and cell allocation for mixed mounts.

---

## 8. Carrier Magazines vs Ship Mounts

CMO treats ship mounts and ship magazines as completely separate subsystems:

| Feature | Ship Mounts (`unit.mounts`) | Ship Magazines (`unit.magazines`) |
| :--- | :--- | :--- |
| **Physical Role** | Ready-to-fire launchers (VLS, turrets, CIWS) | Internal deep storage / ammo lockers / flight deck armories |
| **Access Property** | `unit.mounts[i].mount_weapons` | `unit.magazines[i].mag_weapons` |
| **Add Function** | `ScenEdit_AddReloadsToUnit` | `ScenEdit_AddWeaponToUnitMagazine` |
| **Deduct Function** | `ScenEdit_AddReloadsToUnit` (`remove = true`) | `ScenEdit_AddWeaponToUnitMagazine` (`remove = true`) |
| **Flush All** | Iterate mounts with `remove = true` | `ScenEdit_ClearAllMagazines({ guid = unit.guid })` |
| **Unit of Measure** | **Cells/Silos** (for VLS) or bursts/rounds | **Individual weapon count** |

### Carrier Magazine Manipulation Example
```lua
-- Flushing carrier magazine completely
ScenEdit_ClearAllMagazines({ guid = carrier.guid })

-- Adding specific quantities of air munitions to carrier
ScenEdit_AddWeaponToUnitMagazine({
    side = carrier.side,
    guid = carrier.guid,
    mag_guid = carrier.magazines[1].mag_guid,
    wpn_dbid = 3144, -- Meteor BVRAAM
    number = 48,     -- Exactly 48 missiles added
    max_cap = 100
})
```

---

## 9. Embarked Aviation Hosting & Group Pre-Numbering

### Host Naming Precedence
When adding aircraft to carrier or ship decks via `ScenEdit_AddUnit`:
- If `base = "HMS Queen Elizabeth"` or `base = unitGuid`, aircraft are placed directly into the ship's hangar / flight deck.
- If `base` is an airfield (e.g. `"RAF Brize Norton"`), aircraft spawn in that base's hangars.

### Uniform Aviation Naming Rule
To prevent naming collisions (such as `#1` repeating when additional units are purchased):
```lua
-- Calculate total count per aircraft type across both baseline and purchased assets
local groupTotals = {}
for _, entry in ipairs(allAirToSpawn) do
    local key = entry.hostName .. "::" .. entry.shortName .. "::" .. (entry.squadron or "")
    groupTotals[key] = (groupTotals[key] or 0) + entry.qty
end

-- Generate uniform names:
-- Single instance: "RFA Lyme Bay Chinook H-47"
-- Multiple instances: "617 Sqn F-35B Lightning II #1", "617 Sqn F-35B Lightning II #2", etc.
```

---


---

## 11. In-Game Communications, Special Messages & UI Mechanics

CMO provides two distinct mechanisms for delivering messages to players during scenario execution, with substantially different rendering capabilities and execution behaviors:

### 11.1 `ScenEdit_SpecialMessage(side, textOrHtml)`
- **Window Title**: Automatically titled **`"Incoming message"`** by the CMO engine.
- **Visual Presentation**: Native non-blocking message teletype / log entry.
- **Audio Cue**: Plays the scenario incoming transmission alert tone.
- **Message Log Routing vs Pop-Up Window**: `ScenEdit_SpecialMessage` sends messages to the side's message stream. In CMO, whether a `SpecialMessage` pops up into a floating window or is merely written to the scrolling **Message Log** panel depends on the player's in-game settings (`Game Options -> Message Log -> Special Messages -> [Raw / In Window / None]`). If not configured to pop up, it **only prints to the message log**.
- **HTML Doctype Requirement**: CMO's internal string inspector (`CheckForExternalHTML`) requires a complete, well-formed HTML5 document:
  ```html
  <!DOCTYPE html>
  <html lang="en">
  <head><meta charset="UTF-8"><title>Incoming message</title></head>
  <body>...</body>
  </html>
  ```
  Passing a raw `<div>` fragment without `<!DOCTYPE html>` or `<html>` causes CMO to treat the content as unformatted text, printing raw HTML tags into the message log.
- **The `[LOADDOC]` Tag Pattern**: CMO natively supports referencing HTML attachment documents packed in the scenario attachment folder via `[LOADDOC]` tags:
  ```lua
  ScenEdit_SpecialMessage(PlayerSide, '[LOADDOC]Briefing_Notes.html[/LOADDOC]')
  ```
  (See `iran strike 2030.lua` line 14141).
- **Return Value & Type Signature**: CMO's Lua interface declares `ScenEdit_SpecialMessage(side, message, locationPoint)` with return type `number` (`1` on success, or raises a runtime error if unsuccessful).
- **LuaLS Typing Gotcha (`cast-local-type`)**: If an upvalue is initialized as a boolean (`local sent = false`), assigning `sent = ScenEdit_SpecialMessage(...)` triggers a Lua Language Server warning (`cast-local-type: This variable is defined as type boolean. Cannot convert its type to number`).
- **Side Targeting & Fallbacks**: The `side` parameter must match the exact side name configured in the scenario (e.g., `"UK"`, `"NATO"`, or `"playerside"`). If targeted to a non-existent side, it raises a runtime Lua error. Always detect via `ScenEdit_PlayerSide()` with idiomatic `pcall` argument passing:
```lua
local playerSide = ScenEdit_PlayerSide()
if not playerSide or playerSide == "" then playerSide = "UK" end

-- Direct pcall passes arguments without allocating closures and returns boolean status directly:
local ok = pcall(ScenEdit_SpecialMessage, playerSide, htmlContent)
if not ok then
    pcall(ScenEdit_SpecialMessage, "playerside", htmlContent)
end
```


### 11.2 `UI_CallAdvancedHTMLDialog(title, html, button_array)` (Guaranteed Modal Popup)
- **Visual Presentation**: **Guaranteed modal popup window** rendered via Microsoft Edge WebView2 control in the center of the screen.
- **Scenario Impact**: Fully pauses the scenario simulation clock while open.
- **Window Sizing & Geometry Mechanics**:
  - **Form Implementation**: Implemented by `Command.AdvancedDialog` (a standard Windows Forms dialog).
  - **Resizable (`FormBorderStyle: Sizable`)**: The window is fully resizable by the player. The player can click-and-drag any border or corner to resize the dialog, or click the native Windows Maximize button on the title bar.
  - **Default Size**: Initial default client geometry is `569 x 405` pixels.
  - **Lua API Parameters**: Accepts only 3 parameters: `Title` (string), `Html` (string), and `Interactions` (Lua table of button strings). There are **no width or height parameters** in the Lua API signature.
  - **HTML/CSS Responsive Layout**: Because the window is resizable, the HTML container should use fluid, responsive CSS (e.g., `width: 100%; max-width: 960px; box-sizing: border-box;`). This allows the content to fit cleanly into the default ~550px viewport while seamlessly stretching across wide screens when the player enlarges or maximizes the window.
- **Button Array**: Expects a Lua table of string button labels, e.g. `{ "Acknowledge Orders" }` or `{ "Done" }` or `{ "Launch", "Cancel" }`.
- **Return Value**: Returns a Lua table containing `return_table["pressed"]` (the button clicked) and keys for any input fields.
- **Best Use Case**: Briefings, operational orders (OPORDs), setup dialogs, and critical decision events where a dialog **must unconditionally rise into view** regardless of the user's Message Log display options (see `iran strike 2030.lua` lines 13663 and 15956, and `AI-html-lua-reference.txt` lines 11-38).


### 11.3 `ScenEdit_MsgBox(text, style)`
- **Visual Presentation**: Standard Win32/WPF modal alert dialog box with an `OK` button.
- **Scenario Impact**: Blocks scenario progression until clicked.
- **HTML Support**: **None**. Renders plain unformatted text only. Passing HTML tags displays raw strings (`<div>...</div>`).
- **Best Use Case**: Safe emergency fallback for error messages or when both WebView2 engines fail.

### 11.4 Dialog Spawning & Geometry (`UI_CallAdvancedHTMLDialog` vs `ScenEdit_SpecialMessage`)
- **Guaranteed Modal Spawning Requirement**:
  - `UI_CallAdvancedHTMLDialog` is the **only** Lua function that unconditionally forces a dialog window to spawn into the player's view regardless of their CMO game options.
  - `ScenEdit_SpecialMessage` sends a message to the player side, but CMO defaults to writing it directly to the scrolling **Message Log panel** on the main map. It only opens a pop-up window if the player has manually enabled pop-ups under `Game Options -> Message Log`. Therefore, dispatches and orders requiring guaranteed visual presentation must call `UI_CallAdvancedHTMLDialog`.
- **Window Geometry & Sizing**:
  - `Command.AdvancedDialog` has a hardcoded default initial client size of **`569 x 405` pixels** in `Command.exe`. The Lua API `UI_CallAdvancedHTMLDialog(Title, Html, Interactions)` accepts no width or height arguments.
  - The dialog has `FormBorderStyle: Sizable` and includes a native Windows **Maximize button `[ ]`** on the title bar. Players can click `[ ]` to immediately expand the dialog to full screen, or drag any border to enlarge it.
  - HTML documents passed to `UI_CallAdvancedHTMLDialog` should use responsive CSS (`width: 100%; max-width: 960px; margin: 0 auto; box-sizing: border-box;`) so the content is cleanly structured in the default viewport and expands across the full display when maximized.
- **Dual-Delivery Best Practice**:
  - Call `UI_CallAdvancedHTMLDialog` to guarantee the modal dialog pops up on screen for the player.
  - Concurrently call `ScenEdit_SpecialMessage` to permanently archive the operational order in the in-game Message Log with the radio alert sound.

### 11.5 Embedded WebView2 UI State Management & IPC
When building rich custom HTML/JS dialogs embedded into CMO (via WebView2 or browser controls):
1. **Button State Transitions & View Replacement**: Any execution button (such as a launch button) should immediately disable itself and either transition visually (e.g., red to green, updated action text) or transition the entire DOM into the post-action operational report.
2. **Modal Dialog Titlebar `[X]` Closure Gotcha (`UI_CallAdvancedHTMLDialog`)**:
   - In `UI_CallAdvancedHTMLDialog(title, html, buttonArray)`, the third parameter creates native buttons at the bottom of the dialog window.
   - If the HTML document contains its own in-page action button (`<button onclick="...">`) that transitions the UI and instructs the player to "close this window", players will instinctively close the dialog using the native Windows titlebar close button `[X]`.
   - When closed via `[X]`, CMO sets `return_table['pressed'] = ""` (or `nil`), NOT the string from `buttonArray`.
   - **Crucial Rule**: The in-HTML action handler MUST write a completion flag into an `<input type="hidden" name="action_completed" value="true">`. The Lua host script must inspect `return_table['action_completed'] == "true"` in addition to `return_table['pressed']` so that the action executes reliably even if the dialog was closed via `[X]`.
3. **IPC Messaging (`DIALOG_OK`)**: Post the bridge message (`window.chrome.webview.postMessage("DIALOG_OK" + ...)`) concurrently or immediately after DOM mutations for non-modal views (`ScenEdit_SpecialMessage`). Note that modal `UI_CallAdvancedHTMLDialog` does not process `postMessage` asynchronously during `ShowDialog()`.

### 11.6 Headless Testing & NLua Engine in PowerShell
When running automated unit tests for CMO Lua scripts on Windows outside the game client:
- **Assembly Loading Order**: Always load `KeraLua.dll` before `NLua.dll` into the AppDomain:
  ```powershell
  [System.Reflection.Assembly]::LoadFrom("$cmoPath\KeraLua.dll") | Out-Null
  [System.Reflection.Assembly]::LoadFrom("$cmoPath\NLua.dll") | Out-Null
  ```
- **Instantiation**: Instantiate NLua via reflection to avoid parameter resolution mismatches:
  ```powershell
  $lua = [Activator]::CreateInstance([NLua.Lua], @($true))
  ```

### 11.7 WebView2 Media Integration: Images, Video, and Chromium Sandbox Limitations

When rendering custom HTML interfaces with images or videos via `UI_CallAdvancedHTMLDialog`:

1. **`NavigateToString` Security Boundary (`file:///` Sandboxing)**:
   - `Command.AdvancedDialog` renders HTML by passing raw strings to WebView2 via `CoreWebView2.NavigateToString(html)`.
   - Chromium assigns an opaque / `data:` origin to `NavigateToString`.
   - **Chromium strictly prohibits loading local file subresources (`file:///...`) from opaque/data origins** (`Not allowed to load local resource`).
   - Consequently, referencing `<img src="file:///...">` or `<video src="file:///...">` will silently fail or show broken media icons.

2. **The 2 MB Maximum String Limit on `NavigateToString`**:
   - WebView2's COM/WinRT interface enforces a strict hard ceiling of **2 MB (2,097,152 characters)** on the string argument passed to `NavigateToString`.
   - Passing an HTML payload larger than 2 MB throws:
     `System.ArgumentException: Value does not fall within the expected range`
     and causes the dialog window to crash or fail to open.

3. **Image Inlining Best Practice (Web-Optimization & Base64 Data URIs)**:
   - Full-resolution raw images (e.g., 2800x1500 camera frames at 2.5MB - 5MB) cannot be inlined as Base64 because they exceed the 2MB `NavigateToString` limit.
   - **Solution**: Downscale images to max 720px width with 80% JPEG quality (~60 KB - 80 KB).
   - Inlined as Base64 (`data:image/jpeg;base64,...`), the payload is ~80 KB - 110 KB. This is:
     - 100% offline (no internet connection required).
     - Immune to Chromium `file:///` sandbox restrictions.
     - Well below the 2MB WebView2 payload ceiling.
     - Fast and responsive inside the modal dialog.

4. **Video Handling: HTML Modal vs CMO Native Player**:
   - **Local Video in HTML Modal**: **Impossible**. Local MP4 files (typically 5MB - 50MB+) cannot be inlined via Base64 (violates 2MB limit) and cannot be loaded via `file:///` (blocked by Chromium sandbox).
   - **Online Video in HTML Modal (Recommended)**: Edge WebView2 supports HTTPS embeds.
     - **YouTube**: Use `<iframe src="https://www.youtube.com/embed/{VIDEO_ID}" allowfullscreen></iframe>`. Provides adaptive bitrates, responsive scaling, and zero Google Drive quota lockouts.
     - **Google Drive**: Use `<iframe src="https://drive.google.com/file/d/{FILE_ID}/preview" allow="autoplay"></iframe>`.
   - **Offline Local Video (CMO Native Engine)**: CMO has a dedicated native video overlay player:
     ```lua
     ScenEdit_PlayVideo("Attachments/EVT12.mp4", false, 0)
     -- or via Scenario Attachments:
     ScenEdit_UseAttachment("EVT12.mp4")
     ```
     This launches CMO's DirectShow/Windows Media Player overlay directly in-game, functioning 100% offline with local `.mp4` files.


### 11.8 Scenario & Side Briefing HTML Editor (`Edit Html`) Limits & Image Hosting
Unlike runtime `UI_CallAdvancedHTMLDialog` (Edge WebView2, 2 MB limit), CMO's pre-game **Scenario Briefing / Side Briefing** `Edit Html` dialog has much stricter WinForms and legacy browser limits:

1. **Hard `32,767`-Character Limit (`Int16.MaxValue`)**:
   - The raw HTML editor inside `Edit Briefing for side -> Edit Html` uses a standard Windows Forms `TextBox` whose default `MaxLength` is **`32,767` characters**.
   - Pasting an HTML document longer than `32,767` characters silently truncates the string mid-tag (for example, chopping inside `<IMG src="data:image/jpeg;base64,...`), causing CMO's HTML renderer to drop the broken tag and everything after it.

2. **Base64 & Inline `<SVG>` Failure Modes in Side Briefings**:
   - **Base64 images fail the length limit:** Even a single compressed `640x360` JPEG (~45 KB binary = `~60,800` base64 characters) exceeds the `32,767`-character cap on its own.
   - **Legacy MSHTML (`WebBrowser`) rendering:** CMO's Side Briefing editor preview and pre-game viewer use the older Windows Forms `WebBrowser` control (MSHTML / IE compatibility mode) rather than WebView2. Inline `<SVG>` blocks are bulky (`~8–15 KB` per map, pushing the document over `32,767` chars) and frequently fail to render or clip in legacy MSHTML.

3. **No Lua Setter for Pre-Game Side Briefing**:
   - Verified in `CMO_FuncAndClasses.lua`: CMO exposes no Lua function to write or overwrite a side's pre-game Briefing HTML (`ScenEdit_SetSideOptions` has no briefing field). Runtime Lua dialogs (`UI_CallAdvancedHTMLDialog` or `ScenEdit_SpecialMessage`) only trigger **after** scenario start.

4. **Recommended Workaround & Best Practice**:
   - Keep Side/Scenario Briefing HTML strictly **under `32,767` characters** (target `< 25 KB`).
   - Export SVG maps/diagrams to crisp **PNG** or **JPEG** raster files (e.g., via headless Chrome `--headless=new --force-device-scale-factor=2 --window-size=760,480 --screenshot=...`) and host them externally over HTTPS using standard `<IMG src="https://...">` tags (for Google Drive, direct image URLs follow `https://lh3.googleusercontent.com/d/<FILE_ID>=w1000`).
   - Use pure HTML/CSS `<TABLE>` and `<DIV>` elements for force comparison tables and org charts instead of inline `<SVG>`.


## 13. Random Event Engine (REE) Mechanics & Long-Scenario Dynamic Event Architecture

Managing dynamic random events across long scenarios (e.g., 30 days / 720 hours) in CMO requires careful state isolation, time tracking, and event gating.

### 13.1 Non-Repeating State Management in CMO KVS
CMO does not provide persistent custom globals across engine restarts or save/load boundaries outside of the Key-Value Store (KVS).
To ensure an event never fires more than once:
1. Assign every event a unique immutable string ID (e.g. `EVT_01`, `EVT_02`).
2. Upon execution, record both an individual flag and an audit string:
   ```lua
   ScenEdit_SetKeyValue("REE_EVENT_USED_" .. selected.id, "true")
   local usedList = ScenEdit_GetKeyValue("REE_EXECUTED_EVENTS") or ""
   ScenEdit_SetKeyValue("REE_EXECUTED_EVENTS", usedList == "" and selected.id or (usedList .. "," .. selected.id))
   ```
3. Candidate queries must check `ScenEdit_GetKeyValue("REE_EVENT_USED_" .. evt.id) == "true"` before qualifying any event.

### 13.2 Progressive Milestone Tier Unlocking
Rather than static time-based event schedules, expeditionary campaigns require gating event pools behind operational milestones:
```lua
local function IsMilestoneActive(keyName)
    local val = ScenEdit_GetKeyValue(keyName)
    if val == "true" or val == "True" or val == "1" then return true end
    return false
end
```
When key milestone triggers occur (e.g., fleet arriving at Ascension Island or entering the Falkland Approaches), scenario events set their corresponding KVS flag to `"true"`. The REE master ticker automatically evaluates active tiers on every tick and expands the candidate pool dynamically.

### 13.3 Communications Manipulation (`outofcomms`)
CMO provides an `outofcomms` property to simulate units losing connection with side tactical networks:
- **Set out of comms**: `ScenEdit_SetUnit({ guid = unitGuid, outofcomms = true })`
- **Restore comms**: `ScenEdit_SetUnit({ guid = unitGuid, outofcomms = false })`
- **Visual & Tactical Impact**: The unit remains physically in the world, but drops off the player's networked tactical picture. Friendly sensors aboard the unit stop sharing contacts with the side until comms are restored.
- **Rendezvous Detection**: Ongoing tickers can check proximity via `Tool_Range(unitGuid, escortGuid) <= 0.25` NM to automatically restore comms when visual or UHF contact is established.

### 13.4 Timed Mechanical Failures & Repair Handlers
Component casualties and speed restrictions can be scheduled with future completion hours stored in KVS:
```lua
-- Apply component damage and schedule repair completion
ScenEdit_SetUnitDamage({ guid = shipGuid, components = { {'rudder', 'Medium'} } })
ScenEdit_SetKeyValue("REE_Timer_EngineFixHour", tostring(currentHour + 4))

-- Ticker checks each hour:
local fixHour = tonumber(ScenEdit_GetKeyValue("REE_Timer_EngineFixHour")) or -1
if fixHour > 0 and currentHour >= fixHour then
    ScenEdit_SetUnitDamage({ guid = shipGuid, components = { {'rudder', 'none'} } })
    ScenEdit_SetKeyValue("REE_Timer_EngineFixHour", "-1")
end
```

### 13.5 Organic Daily Two-Slot Scheduling
To distribute 0–2 events per day without predictable trigger intervals:
1. Divide each 24-hour day into two 12-hour slots (00:00–12:00 and 12:00–24:00).
2. At the beginning of each day, roll an independent 50% probability for each slot.
3. If a slot triggers, select a randomized hour offset within that slot's range:
   - Slot 1: `baseHour + math.random(1, 12)`
   - Slot 2: `baseHour + math.random(13, 24)`
4. This yields an average of 1.0 event/day (25% chance of 0, 50% chance of 1, 25% chance of 2) while keeping the exact trigger hour organic and unpredictable.

---

## 14. Reference Points API & Retrieval Mechanics

### Failure Mode: `ScenEdit_GetReferencePoints({ side = "..." })`
Calling `ScenEdit_GetReferencePoints({ side = "SideName" })` without specifying `area`, `name`, or `guid` triggers a fatal Lua engine error:
```text
Function:ScenEdit_GetReferencePoints (0) Error:Need to define a Side and Name to modify an RP. Or a Side and Guid. Or a set of RPs
```
**Cause:** In the CMO core C# engine, `ScenEdit_GetReferencePoints` shares parameter validation with RP modification logic. The engine strictly requires at least one selector beyond side:
1. `name` (string)
2. `guid` (string)
3. `area` (array of RP names or GUIDs, e.g. `area = { "RP-1", "RP-2" }`)

It **cannot** be used to retrieve all reference points for a side.

### The Correct Method: `VP_GetSide({ side = "..." }).rps`
To retrieve all reference points belonging to a side, use the `rps` property on the `CMO__Side` wrapper returned by `VP_GetSide()`:
```lua
local sideObj = VP_GetSide({ side = "UK" })
if sideObj and sideObj.rps then
    for _, rp in ipairs(sideObj.rps) do
        -- rp is a CMO__ReferencePoint wrapper:
        -- rp.name, rp.guid, rp.latitude, rp.longitude, rp.highlighted
        print(string.format("RP: %s (GUID: %s) at Lat: %f, Lon: %f", rp.name, rp.guid, rp.latitude, rp.longitude))
    end
end
```

### Reference Point Modification & Area Queries
- **Get Single RP:** `ScenEdit_GetReferencePoint({ side = "UK", name = "RP_NAME" })` or `{ guid = "..." }`
- **Set/Update RP:** `ScenEdit_SetReferencePoint({ side = "UK", guid = rp.guid, newname = "NEW_NAME", highlighted = true })`
- **Units in Polygon Area:** `sideObj:unitsInArea({ Area = { "RP_1", "RP_2", "RP_3" } })`

### Zone Polygon Extraction: `sideObj.standardzones` Stubs vs. `sideObj:getstandardzone(guid)`
- **The Pitfall:** Reading `sideObj.standardzones` (as well as `nonavzones`, `exclusionzones`, and `customenvironmentzones`) returns lightweight stub descriptor tables (`{ description = "...", guid = "..." }`) where **`z.area` is `nil`**. Checking `#z.area` directly on list elements always fails.
- **NLua CLR Method Type Trap (`type(obj.method) == "userdata"`):** Bound C# methods on CMO wrapper objects (such as `sideObj.getstandardzone`, `sideObj.getnonavzone`, `sideObj.unitsBy`) report **`type(...) == "userdata"`**, NOT `"function"`. Never gate calls behind `if type(fn) == "function"`; check `if sideObj[getter] ~= nil` and call `pcall(function() return sideObj[getter](sideObj, arg) end)`.
- **The Fix:** Match `z.description` or `z.name` from the list to obtain `z.guid`, then hydrate the full `CMO__Zone` wrapper (returned as `userdata`) using `sideObj:getstandardzone(z.guid)` (or `getnonavzone(z.guid)` / `getexclusionzone(z.guid)` / `getcustomenvironmentzone(z.guid)`), where `.area` is a populated table of reference points. Note also that `getstandardzone` only documents GUID lookup, whereas `getnonavzone` / `getexclusionzone` accept GUID, name, or description.

### CMO Console `print()` Single-Argument Limit
- CMO's Lua `print()` binding only accepts **one string argument**. Passing multiple comma-separated arguments (e.g. `print("a=", x, "b=", y)`) throws `ERROR: Invalid arguments to method call`. Always concatenate strings (`..`) or use `string.format(...)` inside `print(...)`.

---

## 15. Dynamic Relative Task Events & Avoiding Duplicate Popups

### 15.1 Relative Reference Points Around Moving Vessels
To create a task zone (e.g., for comms restoration, boarding, or SAR) that moves synchronously with a vessel across the ocean:
```lua
local rpNames = { "RP_1", "RP_2", "RP_3", "RP_4" }
local bearings = { 45, 135, 225, 315 }
for i = 1, 4 do
    ScenEdit_AddReferencePoint({
        side = "UK",
        name = rpNames[i],
        relativeTo = targetUnitGuid,
        bearing = bearings[i],
        distance = 0.5, -- NM
        bearingType = 0, -- 0 = Fixed to true North, 1 = Rotating with heading
        highlighted = false
    })
end
```
*Setting `bearingType = 0` locks the relative coordinates to true North, creating a stable square bounding box around the moving ship.*

### 15.2 On-the-Fly Event Creation (`UnitEntersArea`)
When an objective expects player intervention, generating a dynamic CMO Event provides instant, real-time resolution the second a player's asset enters the zone:
```lua
ScenEdit_SetTrigger({
    mode = "add",
    name = trigName,
    description = trigName,
    type = "UnitEntersArea",
    TargetFilter = { TargetSide = "UK" },
    Area = rpNames,
    ExitArea = false
})

ScenEdit_SetAction({
    mode = "add",
    name = actName,
    description = actName,
    type = "LuaScript",
    ScriptText = actionLuaCode
})

ScenEdit_SetEvent(evtName, {
    mode = "add",
    description = evtName,
    isRepeatable = false,
    isActive = true,
    isShown = false
})
ScenEdit_SetEventTrigger(evtName, { mode = "add", name = trigName, description = trigName })
ScenEdit_SetEventAction(evtName, { mode = "add", name = actName, description = actName })
```

### 15.3 Dynamic Cleanup Inside the Triggered Action
The action script must clean up the reference points and deregister the temporary event/trigger/action:
```lua
for _, rpName in ipairs(rpList) do
    pcall(function() ScenEdit_DeleteReferencePoint({ side = "UK", name = rpName }) end)
end
pcall(function() ScenEdit_SetEvent(evtName, { mode = "remove" }) end)
pcall(function() ScenEdit_SetTrigger({ mode = "remove", name = trigName, description = trigName }) end)
pcall(function() ScenEdit_SetAction({ mode = "remove", name = actName, description = actName }) end)
```

### 15.4 Avoiding Duplicate Popup Windows
If a script calls both `UI_CallAdvancedHTMLDialog` and `ScenEdit_SpecialMessage`, CMO displays **two** windows: the rich HTML dialog and an unformatted raw message box. Dropping `ScenEdit_SpecialMessage` when using `UI_CallAdvancedHTMLDialog` leaves only the single styled HTML modal.

---

## 16. Summary Cheat Sheet for CMO Scenario Developers

1. **Always check `Multiple` on VLS weapons**: Quadpack weapons (CAMM, ESSM) have `Multiple = 4`. `MaxLoad = Cells * Multiple`.
2. **`ScenEdit_AddReloadsToUnit` removes/adds CELLS, not missiles**: Always divide desired missile count by `Multiple` before specifying `number`.
3. **Never pass raw missile counts to `remove = true` on a quadpack mount**: You will empty the entire launcher to `0/N`.
4. **Mount names are authoritative**: In DB3000, cell count is always in the mount name (e.g., `[6 Cells]`, `[48 Cells]`).
5. **Always provide both `guid` and `unitname`**: Maximizes compatibility across different CMO version patches.
6. **Magazines use individual weapon units**: `ScenEdit_AddWeaponToUnitMagazine` operates on raw weapon quantities, unlike VLS mounts.
7. **For guaranteed popup dialogs, use `UI_CallAdvancedHTMLDialog`**: `ScenEdit_SpecialMessage` defaults to the message log stream unless user options force popups.
8. **Always include full `<!DOCTYPE html><html lang="en">` wrappers**: CMO will not parse raw `<div>` snippets as HTML.
9. **Use `outofcomms = true/false` for communication outages**: Safely drops units from tactical network without deleting or corrupting unit records.
10. **Store non-repeating event IDs in KVS**: Zero-reoccurrence logic across multi-day campaigns should be tracked through `REE_EVENT_USED_<id>`.
11. **Always version script headers**: Every scenario script created or modified must include a version tag in its header comment (`-- SCRIPT <N>: <NAME> v1 --`), incrementing (`v1 -> v2 -> v3`) on every edit.
12. **Retrieve all side RPs via `VP_GetSide({side="Side"}).rps`**: Never call `ScenEdit_GetReferencePoints({ side = "..." })` without an `area` table; access `sideObj.rps` instead.
14. **Bind relative task zones with `bearingType = 0`**: Dynamic task boxes created relative to moving ships should use `bearingType = 0` to maintain true-North box alignment as the unit changes heading.
15. **Never use `rawget`, `rawset`, `rawequal`, `load`, `loadstring`, `loadfile`, or `dofile`**: CMO's NLua sandbox strips these from `_G`. Use `_G["VAR"]` or `pcall` for dynamic field/global access, and delimiter parsing (`string.gmatch`) or a pure-Lua parser for KVS deserialization.
16. **Scenario files (`.scen`) embed script code inline**: CMO scenario events execute `<ScriptText>` stored inside the scenario file. Updating files on disk does not update active scenario events until re-imported or repasted into CMO's Event Action editor.

---

## 17. CMO Lua Sandbox Quirks & Runtime Constraints

### 17.1 Stripped Sandbox Functions (`rawget`, `load`, `loadstring`, `dofile`, `io`)
In the CMO sandboxed runtime (`Command_Core.Lua.LuaSandBox`), metatable bypasses and dynamic code/file loaders are removed for security and isolation:
- `rawget`, `rawset`, `rawequal` are **`nil`**
- `load`, `loadstring`, `loadfile`, `dofile` are **`nil`**
- `io` is **`nil`** (outside Pro/local helpers where restricted)

Attempting to invoke `rawget(_G, "FOO")` or `load("return " .. str)` throws a runtime exception:
```
Exception: [string "CachedChunk"]:41: attempt to call a nil value (global 'rawget')
Exception: [string "CachedChunk"]:411: attempt to call a nil value (global 'load')
Stack Trace:    at NLua.Lua.ThrowExceptionFromError(Int32 oldTop)
   at Command_Core.LuaUtility.DoString_Optimized(Lua lua, String chunk, String chunkName)
   at Command_Core.Lua.LuaSandBox.RunScript(String str, Boolean RunInteractively, String script, String fullPath)
```

**Safe Patterns (No `rawget` / No `load`):**
```lua
-- WRONG (Crashes engine with nil value error):
if not rawget(_G, "MY_GLOBAL") then ... end
local fn = load("return " .. raw)

-- CORRECT (Safe across all CMO builds):
if _G["MY_GLOBAL"] == nil then ... end
-- For KVS table persistence: use delimiter serialization (string.gmatch) or a pure-Lua parser.
```

### 17.2 Scenario Architecture: Inline `<ScriptText>` Execution
CMO scenarios (`.scen`) store all event actions inline inside their compressed XML structure:
```xml
<EventAction_LuaScript>
    <ID>W8V2DT-0HNOOC3A0PKDB</ID>
    <Description>REE master-ticker.lua</Description>
    <ScriptText>-- Entire script content is embedded here --</ScriptText>
</EventAction_LuaScript>
```
**Key Implication for Development**:
Editing a file under `Development\Global\Falklands Systems\` updates the source code on disk, but does **not** automatically update a scenario currently loaded or saved in CMO unless:
1. The script is repasted into **Editor -> Event Manager -> Actions -> Edit Script**, OR
2. The scenario event action is designed as a small runner calling `ScenEdit_RunScript("Development\\...\\script.lua")`.
If old event actions remain in the scenario, errors like `ScenEdit_GetReferencePoints({ side = "..." })` will continue to trigger even after being resolved in repository files.

### 17.3 Non-Existent API: `ScenEdit_Print`
In CMO's Lua environment, there is no function named `ScenEdit_Print`. Calling `ScenEdit_Print(...)` throws:
```
Lua script execution error: [string "CachedChunk"]: attempt to call a nil value (global 'ScenEdit_Print')
```
Always use standard Lua `print(...)` to log text to the scenario log and Lua console.

### 17.4 Math Library Quirk: `math.atan2` Deprecation in Modern Lua (CMO Lua 5.3+)
In Lua 5.3 and 5.4, `math.atan2(y, x)` was deprecated and removed from the global `math` table in favor of `math.atan(y, x)` (which accepts two arguments to compute the arc-tangent of $y/x$). Calling `math.atan2(...)` throws:
```
attempt to call a nil value (field 'atan2')
```
**Cross-Version Safe Pattern:**
Always declare a fallback accessor at the head of navigation, geometry, or trigonometric utility modules, prepending the LuaLS diagnostic suppression comment so modern linters don't warn about the deprecated 5.1 symbol:
```lua
---@diagnostic disable-next-line: deprecated
local atan2 = math.atan2 or math.atan
-- Now use atan2(y, x) safely across both Lua 5.1/LuaJIT and Lua 5.3/5.4
local bearing = (math.deg(atan2(y, x)) + 360) % 360
```

### 17.5 Aircraft RTB AI & Dynamic Traffic: Assigning Destination `base` After Airborne Spawn
In CMO, all spawned aircraft units evaluate fuel and RTB routing against their assigned `u.base` facility.
- **The Origin Assignment Pitfall:** If a transit or civilian aircraft's `base` is set to its departure airport (hundreds of miles behind its flight path), the moment the aircraft triggers RTB (or hits bingo fuel), CMO's native RTB AI turns around and flies back toward its departure point.
- **The `homebase` Parameter Pitfall:** **`homebase` does NOT exist** as a parameter on `ScenEdit_AddUnit` or `ScenEdit_SetUnit` (verified against `CMO_FuncAndClasses.lua`). CMO silently ignores `homebase`, leaving the airborne aircraft with `u.base == nil`; calling `rtb = true` then causes CMO to pick an arbitrary fallback airfield (e.g., always routing to the same runway).
- **The Verified Pattern (`AddUnit` without `base` -> `SetUnit` with `base` + `rtb`):**
  1. On **`ScenEdit_AddUnit`**: **omit `base`** so the unit spawns airborne at `altitude` (note: numeric `altitude` on `AddUnit` is meters!). Passing `base` on `ScenEdit_AddUnit` hosts the aircraft physically on the ground inside the facility at altitude 0.
  2. On **`ScenEdit_SetUnit`** (once the unit already exists airborne): pass **`base = destinationAirfieldGuid`** to set its recovery airfield without grounding it, then pass **`rtb = true`** to route it there:
  ```lua
  local u = ScenEdit_AddUnit({
      side = "Neutral",
      type = "Aircraft",
      dbid = 2548,
      loadoutid = 9954,
      name = "CIV-4120",
      latitude = lat,
      longitude = lon,
      altitude = math.floor(36000 * 0.3048), -- meters!
      heading = destBrg,
      speed = 450,
      -- DO NOT pass 'base' on AddUnit for airborne aircraft, and NEVER use non-existent 'homebase'
  })
  if u then
      ScenEdit_SetUnit({ guid = u.guid, base = destinationAirfieldGuid })
      ScenEdit_SetUnit({ guid = u.guid, rtb = true })
  end
  ```
- **Dynamic Fallback Lookup:** If the destination facility GUID is not pre-cached in the scenario Key-Value store, always perform a fallback lookup by name before spawning:
  ```lua
  local destGuid = ScenEdit_GetKeyValue("NSAP_HUB_" .. icao)
  if not destGuid or destGuid == "" then
      local facility = ScenEdit_GetUnit({ side = "Neutral", name = airportName })
      if facility then
          destGuid = facility.guid
          ScenEdit_SetKeyValue("NSAP_HUB_" .. icao, destGuid)
      end
  end
  ```
- **Operational Result:** While most civilian flights and ferry tracks are safely despawned or culled by the garbage collector long before reaching their destination runway, any unit that hits bingo fuel will execute an RTB profile directly *forward* along its intended flight route toward its destination, completely eliminating jarring mid-flight 180° turnarounds.

### 17.6 Aircraft Airborne State Detection: `CMO__Unit.condition` vs. `airborne`
In the CMO C# engine and Lua wrapper, aircraft status is tracked through several specific properties:
* `u.condition`: String descriptor of air operations state (`"Airborne"`, `"Parked"`, `"Taxiing"`, `"Landing_Runway"`, etc.).
* `u.altitude`: Unit altitude (meters or feet, strictly $> 0$ when aloft).
* `u.airbornetime_v`: Number of seconds the unit has been aloft.
- **The Pitfall:** In community intellisense stubs (`CMO_FuncAndClasses.lua`), `CMO__Unit` does **not** declare a boolean `.airborne` property. Referencing `u.airborne` triggers LuaLS `undefined-field` diagnostic:
  ```text
  Undefined field `airborne`. Lua Diagnostics.(undefined-field)
  ```
- **The Correct Pattern:** Check `u.condition == "Airborne"` and/or `(u.altitude and u.altitude > 50)`. To retain compatibility with test harnesses that use table mocks with `airborne = true`, dynamic bracket access `u["airborne"]` avoids triggering static field warnings:
  ```lua
  local isAirborne = (u.condition == "Airborne") or (u.altitude and u.altitude > 50) or u["airborne"]
  ```
- **Landed Detection Pitfall (`u.base` vs. `u.hostFacility` / `u.isOperating`):**
  - For airborne aircraft assigned `homebase = destGuid` / `rtb = true`, `u.base` is **ALWAYS non-nil in flight** because it returns the assigned homebase unit wrapper, NOT physical containment inside a hangar/runway.
  - Furthermore, an airborne RTB/descending/approaching aircraft can report `u.condition` values other than literal `"Airborne"`, so checking `if cond ~= "Airborne" and (u.base or u.hostFacility) ~= nil` falsely treats flying RTB aircraft as landed and despawns them mid-air.
  - **MSL Altitude Pitfall:** `u.altitude` is MSL (not AGL), so an altitude threshold like `<= 30 m` will fail at high-elevation airfields (e.g., Madrid-Barajas at ~610 m MSL).
  - **Safe Landed Check Pattern:** Never use `u.base` to test whether an aircraft has landed. Check `(u.hostFacility ~= nil) or (u.isOperating == false) or (speed <= 30 and groundCondition)` where `groundCondition` matches lowercase `"parked"`, `"ready"`, `"readying"`, `"refuelling"`, `"maintenance"`, or substrings `"taxi"` / `"elevator"`.

### 17.7 LuaLS Type Matching on `ScenEdit_SetUnitSide`: `newside` String Constraint
In `ScenEdit_SetUnitSide({ guid = "...", side = "...", newside = "..." })`, the `newside` parameter is strictly typed as `@param newside string`.
- **The Pitfall:** When side names are retrieved dynamically through generic configuration helpers (e.g. `GetCfg(key, defaultVal)`) that can return numbers, booleans, or strings, LuaLS infers the return type as `boolean|string|number`. Passing this to `newside` flags:
  ```text
  Cannot assign `boolean|string|number` to `string`. Lua Diagnostics.(assign-type-mismatch)
  ```
- **The Solution:** Use EmmyLua `---@generic T` on the helper function and wrap the value in `tostring(...)` with an explicit `---@type string` annotation:
  ```lua
  ---@generic T
  ---@param key string
  ---@param defaultVal T
  ---@return T
  local function GetCfg(key, defaultVal) ... end

  ---@type string
  local targetSide = tostring(GetCfg("NSAP_CONFIG_TROJAN_TARGET_SIDE", "Suspect"))
  ScenEdit_SetUnitSide({ guid = ship.guid, side = "Neutral", newside = targetSide })
  ```

### 17.8 LuaLS Type Mutation Diagnostic: Cannot Convert 'string' to 'nil' (`cast-local-type`)
In Lua Language Server (LuaLS), variables initialized from API functions annotated with return types (such as `ScenEdit_GetKeyValue(key)` which returns `string`) are strictly inferred as that non-nullable type for the remainder of their local scope.
- **The Pitfall:** If code subsequently attempts to clear or reset the variable to `nil` (for example, when a sentinel value like `"NONE"` or an empty string is detected):
  ```lua
  local destGuid = ScenEdit_GetKeyValue("NSAP_HUB_" .. hub2.icao)
  if destGuid == "NONE" then
      destGuid = nil  -- Triggers cast-local-type!
  ...
  ```
  LuaLS raises:
  ```text
  destGuid = nil
  This variable is defined as type `string`. Cannot convert its type to `nil`.
  - `nil` cannot match `string`
  - Type `nil` cannot match `string` Lua Diagnostics.(cast-local-type)
  ```
- **The Solution:** 
  1. Explicitly type the destination variable as a nullable string (`---@type string?`) initialized to `nil`.
  2. Read the Key-Value store into an intermediate temporary variable (e.g. `cachedHub`).
  3. Only assign to `destGuid` when valid data is retrieved, or fallback to dynamic lookup if missing:
  ```lua
  ---@type string?
  local destGuid = nil
  local cachedHub = ScenEdit_GetKeyValue("NSAP_HUB_" .. hub2.icao)
  if cachedHub and cachedHub ~= "" and cachedHub ~= "NONE" then
      destGuid = cachedHub
  elseif not cachedHub or cachedHub == "" then
      -- Fallback: attempt lookup by airfield facility name if KVS key was unseeded
      local f = ScenEdit_GetUnit({ side = "Neutral", name = hub2.name })
      if f then
          destGuid = f.guid
          ScenEdit_SetKeyValue("NSAP_HUB_" .. hub2.icao, destGuid)
      else
          ScenEdit_SetKeyValue("NSAP_HUB_" .. hub2.icao, "NONE")
      end
  end
  ```
  This pattern maintains static type purity (`string?` accepts either `string` or `nil`), eliminates language server warnings without brute-force comment suppresses (`---@diagnostic disable`), and preserves sentinel caching (`"NONE"`) against expensive linear searches.

### 17.9 Clearing Scenario Key-Values: Empty String `""` vs. `nil` (`param-type-mismatch`)
In the CMO EmmyLua definitions, the API function `ScenEdit_SetKeyValue(key, value)` is annotated as:
```lua
---@param key string
---@param value string|number
function ScenEdit_SetKeyValue(key, value) end
```
- **The Pitfall:** Passing `nil` to delete or clear a key:
  ```lua
  ScenEdit_SetKeyValue("MY_KEY", nil)
  ```
  Triggers a LuaLS diagnostic:
  ```text
  Cannot assign `nil` to parameter `string|number`.
  - `nil` cannot match `string|number` Lua Diagnostics.(param-type-mismatch)
  ```
- **The Native Engine Standard:** In CMO, the Key-Value Store stores values internally as string representations. Setting a key to an empty string (`""`) unsets the key and causes subsequent `ScenEdit_GetKeyValue(key)` calls to return `""`:
  ```lua
  ScenEdit_SetKeyValue("MY_KEY", "")
  ```
- **Numeric Fallback Compatibility:** When reading numeric keys via `tonumber(ScenEdit_GetKeyValue("MY_KEY")) or 0`, `tonumber("")` evaluates cleanly to `nil`, allowing the fallback default (e.g. `0`) to take effect identically. Setting `""` satisfies static typing without error suppresses while cleanly resetting engine state.

---

## 18. Global Developer Mode Architecture (`FALKL_DEV_MODE`)

### 18.1 Master Architecture & KVS Specification
To facilitate rapid scenario balance testing without impacting player immersion on release, all scenario subsystems are bound to a unified Key-Value flag:
* **Key:** `FALKL_DEV_MODE`
* **Default During Development:** `"true"`
* **Release Setting:** `"false"`

**Standard Detection Pattern**:
```lua
local function IsDevMode()
    local val = ScenEdit_GetKeyValue("FALKL_DEV_MODE")
    if val == "false" or val == "0" or val == "FALSE" then
        return false
    end
    return true -- Defaults to active if uninitialized
end
```

### 18.2 Subsystem Behaviors in Developer Mode

| Subsystem | Dev Mode Behavior (`FALKL_DEV_MODE = true`) | Production Release Behavior (`FALKL_DEV_MODE = false`) |
|---|---|---|
| **CTFS (Carrier Task Force Selector)** | Un-redacts points budget, displays exact hour delays, shows full threat matrix. Emits `[CTFS DEBUG]` initialization logs. | Redacts points budget and threat details; maintains classified immersion. |
| **GCE (Ground Control Engine)** | Dumps full tactical telemetry table every hour tick: all 11 zones with base power, modifiers (ISR, CAS, NGFS, Morale, Tether), effective power deltas, shift %, and victory thresholds. | Silent background loop. Only triggers game popups on strategic victory or base flips. |
| **GCE Consumption** | Prints unit-by-unit infiltration log (`[+] INFILTRATED: <Unit> -> +<N> PWR`) and map deletions. | Silent background processing. |
| **GCE AI Director** | Logs mainland reinforcement air-bridge drops to Western zones and defensive power diversions from Stanley. | Silent background processing. |
| **UK Loss Tracker** | Logs unit destruction category, penalty points assessed, and percentage toward withdrawal threshold. | Silent unless political casualty threshold is breached. |
| **REE (Random Event Engine)** | Exposes detailed candidate pool analysis, unlocks hourly testing modes (`REE_DEV_FORCE_EVENT_HOURLY`), and provides sequential event verification. | Two-slot randomized scheduling with zero debug log clutter. |

### 18.3 REE Developer Testing Flags & Test Suite
Scenario designers can manipulate REE behavior directly in the CMO Lua Console:
* **Force Event Every Hour:** `ScenEdit_SetKeyValue("REE_DEV_FORCE_EVENT_HOURLY", "true")`
* **Disable Hourly Forcing (Restore 0-2 events/day):** `ScenEdit_SetKeyValue("REE_DEV_FORCE_EVENT_HOURLY", "false")` (takes effect even if `FALKL_DEV_MODE` remains `"true"`)
* **Cycle All Events Sequentially (EVT_01 -> EVT_29):** `ScenEdit_SetKeyValue("REE_DEV_FORCE_SEQUENTIAL", "true")`
* **Clear Event Lockout History:** `ScenEdit_SetKeyValue("REE_EXECUTED_EVENTS", "")`
* **Interactive Test Runner:** Run `ree-test-runner.lua` to dump telemetry and trigger specific events on demand.

### 18.4 How to Toggle for Release
Prior to publishing or distributing the scenario:
```lua
ScenEdit_SetKeyValue("FALKL_DEV_MODE", "false")
ScenEdit_SetKeyValue("REE_DEV_FORCE_EVENT_HOURLY", "false")
ScenEdit_SetKeyValue("REE_DEV_FORCE_SEQUENTIAL", "false")
```
All debug console prints and un-redacted developer UI panels instantly deactivate.

---

## 19. Advanced Dynamic Event & Unit Mechanics

### 19.1 Relative Reference Points (`relativeTo`) for Moving Zones
- **Moving Objective Zones:** When a task requires the player to intercept, inspect, or rendezvous with a moving vessel (e.g. an unidentified merchant, adversary trawler, or distressed ship), pass `relativeTo = targetGuid` and `bearingType = 0` (fixed True North orientation) instead of static geographic coordinates (`centerLat`, `centerLon`):
  ```lua
  ScenEdit_AddReferencePoint({
      side = "UK",
      name = rpName,
      relativeTo = targetGuid,
      bearing = bearingDeg,
      distance = distNM,
      bearingType = 0,
      bearingtype = 0,
      highlighted = true
  })
  ```
- The CMO engine dynamically computes the reference point's latitude and longitude from the target unit's live position on every simulation tick, moving the 4-point bounding box smoothly across the map with the ship.

### 19.2 Formation Self-Triggering Prevention on Dynamic Relative Tasks
When creating an area trigger (`UnitEntersArea`, `TargetSide = "UK"`) around a friendly ship (e.g. a STUFT vessel whose comms have failed) that was sailing in a convoy formation:
- **The Failure Modes:**
  1. The distressed unit itself belongs to side `UK` and is inside the bounding box.
  2. Sister convoy ships and escorts sailing in the same group or formation are already physically within 0.5–1.0 NM of the ship at the exact second the event is created.
  3. `ScenEdit_UnitX()` could evaluate to `nil` or the group descriptor, bypassing simple equality checks if not strictly guarded.
- **The Comprehensive Engine Solution:**
  1. **Detach and Slow Down:** In the event execution script, detach the distressed ship from its group and reduce speed so the rest of the fleet naturally pulls ahead:
     ```lua
     ScenEdit_SetUnit({ guid = stuft.guid, outofcomms = true, group = "none", manualSpeed = "8" })
     ```
  2. **Multi-Layer Action Script Guard:**
     ```lua
     local uX = ScenEdit_UnitX()
     if not uX then return end -- Never complete if unit descriptor is missing

     local targetGuid = "TARGET-GUID"
     local uGuid = tostring(uX.guid or ""):lower()
     local tGuid = tostring(targetGuid or ""):lower()

     -- Ignore distressed ship itself or its group
     if tGuid ~= "" and (uGuid == tGuid or (uX.group and tostring(uX.group.guid or ""):lower() == tGuid)) then
         return
     end

     -- Ship Cooldown Guard: Ignore adjacent convoy ships during the initial 10 minutes (600s).
     -- Dispatched helicopters/aircraft can resolve at any time.
     local createdTime = 1234567890
     local now = tonumber(ScenEdit_CurrentTime()) or 0
     if uX.type == "Ship" and createdTime > 0 and (now - createdTime) < 600 then
         return
     end
     ```

### 19.3 `ScenEdit_SetUnitDamage` Damage Points (`dp`) Semantic
In CMO, the `dp` argument in `ScenEdit_SetUnitDamage` represents **accumulated damage points**, NOT remaining structural integrity:
- `dp = 0`: Unit is completely pristine (0 damage taken).
- `dp = unit.damage.startdp * 0.05`: Unit has suffered **5% damage** (95% structural integrity remaining).
- `dp = unit.damage.startdp * 0.95`: Unit has suffered **95% catastrophic damage** (only 5% health remaining, on the verge of sinking).
- When simulating minor collisions or superficial damage, always set `dp = startdp * fraction_of_damage` (e.g. `0.05` for 5% damage).
- **Split Hull (`dp`/`fires`) from `components` (Observed on Bv1.10 / Build 1900.27):** Bundling `components` inside the same `ScenEdit_SetUnitDamage` call as `dp` can apply the component damage while leaving overall hull damage at `0.0%`. Issue hull/fire damage in a first call (`{ guid = ..., dp = ..., fires = ... }`) and `components` in a second call (`{ guid = ..., components = { ... } }`).
- **Same-Second Extinguishment of `fires = 1` (`Minor`):** On warships with intact damage control and no flooding, `fires = 1` (`Minor`) can trigger `has a minor fire` and `has extinguished all fires` in the same simulation second. Use `fires = 2` (`Major`) for a persistent fire.

### 19.4 Embarked Aircraft String Name Collisions
In CMO scenarios, embarked aircraft automatically inherit their host vessel's name in their unit name:
- Example: Embarked RQ-20 Puma UAVs on *RFA Lyme Bay* are named `RFA Lyme Bay Puma UAV (700X NAS) #4`.
- **The Pitfall:** Searching for a ship with `u.name:find("Bay")` or `u.name:find("Lyme")` without verifying `u.type` will often match an embarked aircraft instead of the ship itself.
- **The Engine Solution:** Always filter by `u.type == "Ship"` when targeting surface vessels:
  ```lua
  local ship = FindUKUnitMatching(function(u)
      return u.type == "Ship" and (u.name:find("Lyme") or u.name:find("Bay"))
  end)
  ```

### 19.5 Pairwise Proximity Filtering for Inter-Unit Events
When selecting two units for an interactive event (such as an anchorage collision, replenishment mishap, or escort handover):
- Never simply select `units[1]` and `units[2]` from the global side roster. They may belong to separate task groups hundreds of nautical miles apart.
- Test pairwise distances using `Tool_Range(u1.guid, u2.guid) <= MAX_RANGE_NM` in both `canTrigger` and `execute` before assigning the event:
  ```lua
  local pairs = {}
  for i = 1, #ships - 1 do
      for j = i + 1, #ships do
          local dist = Tool_Range(ships[i].guid, ships[j].guid)
          if dist and dist <= 10 then
              table.insert(pairs, { s1 = ships[i], s2 = ships[j], dist = dist })
          end
      end
  end
  ```

---

## 20. Development Workflow vs. Production Scenario Packaging

### 20.1 Active Development Iteration (`ScenEdit_RunScript`)
During active scenario construction, testing, and balance tuning:
- **Keep Event Actions as External File Loaders:**
  Instead of pasting thousands of lines of Lua into CMO's Event Action dialog, use lightweight wrapper actions:
  ```lua
  -- Event Action (A_Open_CTFS_Dialog)
  if ScenEdit_RunScript("Development\\Global\\Falklands Systems\\CTFS\\core.lua") then
      CTFS.OpenDialog()
  end
  ```
- **Clock Pausing: `CTFS.OpenDialog()` vs `CTFS.OpenUI()`:**
  - `CTFS.OpenDialog()` invokes `UI_CallAdvancedHTMLDialog()`, which is **modal**; the CMO game engine pauses the simulation clock and blocks input until the player accepts or closes the dialog.
  - `CTFS.OpenUI()` creates a modeless dialog where the scenario clock continues to tick in the background. For task force selection at scenario start, **always invoke `CTFS.OpenDialog()`**.
- **Instant Code Updates:**
  Edits saved in the IDE/codebase take effect immediately when the trigger fires or when the scenario is reloaded, completely avoiding the need to manually update CMO Event Actions during development.

### 20.2 Release Scenario Packaging Sweep (Inline Embedding)
CMO scenarios (`.scen`) are XML documents that store Lua event actions as embedded `<ScriptText>` properties. If a scenario is distributed while still referencing `ScenEdit_RunScript("Development\\...")`, it will fail for end-users who do not have the development folder on disk.

**Pre-Release Deployment Procedure:**
1. **One-Time Paste Sweep:** Copy the full text of each finished `.lua` file and paste it directly into its corresponding Lua Script Action in the CMO Event Manager.
2. **Deactivate Developer Mode:**
   In the CMO Lua console, set:
   ```lua
   ScenEdit_SetKeyValue("FALKL_DEV_MODE", "false")
   ScenEdit_SetKeyValue("REE_DEV_FORCE_EVENT_HOURLY", "false")
   ScenEdit_SetKeyValue("REE_DEV_FORCE_SEQUENTIAL", "false")
   ```
3. **Save Scenario:** Save `Falklands 27.scen`. The scenario is now 100% self-contained, zero-dependency, and ready for public distribution.

---

## 21. CMO Weather Engine Architecture & Multi-Zone Simulation

### 21.1 Core Engine Weather Modeling
Internal inspection of `Command.exe` (.NET assembly `Command_Core`) reveals how weather physics operate inside the simulation kernel:
- **`Command_Core.Weather+WeatherProfile`**: Internal data structure holding meteorological state:
  - `AverageTemp` (Double), `DayNightTempModifier` (Int32), `Pressure` (Double), `RelativeHumidity` (Double)
  - `SeaState` (Int32), `RainfallRate` (Single), `FractionUnderRain` (Single)
  - `CloudInfo` (`TCloudInfo`), `ContrailAltitude` (Int32)
  - `SurfaceVisibilityKM` (Single), `RunwayVisualRangeNM` (Double)
  - `DELTA_N` (Double), `SurfaceRefractivity` (Double), `SurfaceDuctHeight` (Double), `EvaporationDuctHeight` (Double)
- **`Command_Core.Scenario.GlobalWeather`**: The active simulation scenario maintains a **single global weather profile** across the entire map.
- **`ScenEdit_SetWeather(temp, rainfall, undercloud, seastate)`**: Updates `Scenario.GlobalWeather`, which immediately affects sensor physics globally (infrared / FLIR atmospheric attenuation, radar rain scatter, sonar ambient wave noise, and surface visibility).

### 21.2 Overcoming Global Weather Limitations: The Hybrid Multi-Zone Architecture
Because the native simulation engine only supports one global `WeatherProfile`, attempting to model multi-theater operations (e.g. European winter, Atlantic transit, and Sub-Antarctic gales) natively across the map causes sensor physics conflicts.

The **Dynamic Weather Engine (DWE)** resolves this through an asynchronous hybrid design:
1. **Physical Engine Synchronization:** The global `ScenEdit_SetWeather()` is dynamically synchronized to whichever operational zone contains the player's primary combat focus (e.g. the Falklands AO or the current flagship location), ensuring all high-stakes tactical engagements experience authentic sensor attenuation and sea states.
2. **Local Zone Evaluation via Lua:** Units located in other worldwide zones are evaluated against their local zone's climate parameters. Flight operations, deck pitching limits, and sea-keeping speed caps are enforced directly on units located within those specific zones.

### 21.3 State-Preserving Aircraft Grounding vs. Naive Re-Arm Delay
In legacy CMO scripts, scenario authors grounded aircraft during storms by calling `ScenEdit_SetUnit({ guid = ac.guid, timetoready_minutes = 1440 })`. 
This creates severe gameplay defects:
- It overwrites active re-arming countdowns (e.g. an aircraft 15 minutes away from finishing a 4-hour turnaround is reset to 24 hours).
- When a storm ends prematurely, aircraft remain locked down for the remainder of the 1440 minutes.

**The State-Preserving Solution:**
1. When local Sea State &ge; 6 (manned) or &ge; 8 (UAV):
   - Set `timetoready_minutes = tickIntervalHours * 60` (e.g., 360 min).
   - Set persistent flag: `ScenEdit_SetKeyValue("DWE_HELD_AC_" .. ac.guid, "true")`.
2. When local Sea State drops back below the operational limit:
   - Check if `ScenEdit_GetKeyValue("DWE_HELD_AC_" .. ac.guid) == "true"`.
   - If true, call `ScenEdit_SetUnit({ guid = ac.guid, timetoready_minutes = 0 })` and clear the key. Ready aircraft become immediately available for launch the moment the storm abates.

### 21.4 Aircraft Turnaround & Readiness: Setter vs. Getter Asymmetry
A common Lua API trap in CMO is the asymmetry between *setting* and *reading* aircraft turnaround times:
- **Setting Ready Time:** Pass parameter `timetoready_minutes = <int>` to `ScenEdit_SetUnit({ guid = ac.guid, timetoready_minutes = 60 })`.
- **Reading Ready Time:** **`ac.timetoready` does NOT exist!** The actual property on `LuaWrapper_ActiveUnit` is **`ac.readytime`** (and companion status properties `ac.condition`, `ac.condition_v`, and `ac.unitstate`).
- Querying `ac.timetoready` always yields `nil`, causing code like `if ac.timetoready == 0` to fail silently or crash.

**Canonical Lua Pattern for Checking Aircraft Readiness:**
```lua
-- An aircraft is on deck and ready to launch if readytime is 0 or condition is "Ready"
local isReady = (ac.readytime == 0 or ac.readytime == "0" or ac.readytime == "00:00:00" or ac.readytime == nil or ac.condition == "Ready")
```

---

## 22. Zone & Polygon Membership Testing: `ScenEdit_IsUnitInZone` vs. `Side:unitsInArea`

### 22.1 The `ScenEdit_IsUnitInZone` API Trap
In the engine internal assembly (`Command_Core.Lua.PrivateMethods`), the method signature is:
```csharp
public static bool ScenEdit_IsUnitInZone(string TheUnit_NameOrID, string TheZone_NameOrID, string Side_NameOrID, Scenario ScenarioContext)
```
- **Constraint:** `TheZone_NameOrID` requires the name or GUID of a pre-existing Named Scenario Zone (created via `ScenEdit_AddZone`), **NOT a Lua table array of Reference Point names**.
- Passing `{ guid = unit.guid, zone = rpList }` fails or throws `undefined global` errors depending on sandbox wrapper bindings.

### 22.2 The Two Reliable Methods for Regional Testing
1. **Latitude/Longitude Bounding Box (Fastest & Zero-Dependency):**
   ```lua
   if lat >= zone.latMin and lat <= zone.latMax and lon >= zone.lonMin and lon <= zone.lonMax then
       return zone
   end
   ```
   Requires no scenario reference points, executes in nanoseconds, and is 100% immune to missing RP errors.
2. **Canonical Reference Point Polygon (`Side:unitsInArea`):**
   ```lua
   local side = VP_GetSide({ side = sideName })
   if side and side.unitsInArea then
       local unitsInArea = side:unitsInArea({ Area = { "RP_1", "RP_2", "RP_3", "RP_4" } })
       for _, u in ipairs(unitsInArea) do
           if u.guid == unit.guid then return true end
       end
   end
   ```

---

## 23. Complete Reverse-Engineered Property Schema: `LuaWrapper_ActiveUnit`

Extracted via runtime reflection from `Command_Core.Lua.LuaWrapper_ActiveUnit` in `Command.exe`:

| Property Name | Return Type | Category | Description / Notes |
| :--- | :--- | :--- | :--- |
| `name` | `String` | Identity | Unit display name |
| `guid` | `String` | Identity | Unique identifier string |
| `side` | `String` | Identity | Owning side name |
| `type` | `String` | Classification | Unit category (`"Ship"`, `"Aircraft"`, `"Submarine"`, `"Facility"`) |
| `subtype` / `category` | `String` | Classification | Specific sub-role (e.g. `"Guided Missile Destroyer"`) |
| `classname` | `String` | Classification | Full database class name (e.g. `"Type 45 Daring [Batch 2]"`) |
| `dbid` | `Int32` | Database | Database entity ID |
| `latitude` / `longitude` | `Double` | Position | Current world coordinates |
| `altitude` / `manualAltitude`| `Object` | Position | Current altitude/depth (meters) |
| `heading` / `desiredHeading` | `Object` | Kinematics | Current and commanded compass heading (degrees) |
| `speed` / `manualSpeed` | `Object` | Kinematics | Current and commanded speed (knots) |
| `throttle` | `Object` | Kinematics | Engine throttle state (`"Cruise"`, `"Full"`, `"Flank"`, etc.) |
| `readytime` | `Object` | Aviation | **Readiness turnaround clock.** (Do NOT use `timetoready`!) |
| `condition` / `condition_v` | `String` | Status | Operational condition (`"Ready"`, `"Readying"`, `"Maintenance"`) |
| `unitstate` | `String` | Status | Simulation state (`"Unassigned"`, `"InFlight"`, `"Disembarking"`) |
| `airbornetime` / `_v` | `Object` | Aviation | Time unit has spent in the air |
| `timeunderway` / `_v` | `Object` | Maritime | Time vessel has spent under way |
| `loadoutdbid` / `loadout` | `Object` | Munitions | Active loadout database ID and loadout object |
| `damage` | `LuaTable` | Vitality | Current DP and component damage structure |
| `outOfComms` | `Boolean` | C4I | True if unit is cut off from side communications |
| `jammed` / `jammer` | `Boolean` | EW | Electronic warfare active jamming flags |
| `currentExhaustion` | `Single` | Crew | Current crew fatigue level (0.0 to 1.0) |
| `maxExhaustion` | `Single` | Crew | Maximum exhaustion threshold |
| `assignedUnits` | `LuaTable` | Hierarchy | Subordinate units (e.g. `assignedUnits.Aircraft`, `assignedUnits.Boats`) |
| `group` | `Object` | Hierarchy | Parent formation/task group wrapper |
| `base` / `hostFacility` | `Wrapper` | Basing | Home airfield or hosting mothership facility |
| `dockFacilities` / `airFacilities` | `LuaTable` | Facilities | Internal flight deck / landing pad / dock components |
| `TF` / `TFType` | `Boolean` / `Int32` | Formation | Task Force flags |
| `noiseLevel` / `signature` | `LuaTable` | Signatures | Radar cross-section and acoustic sonar signatures |

---

## 24. Scenario Zones & Custom Environment Zones: `ScenEdit_GetZone` vs `LuaWrapper_Side`

### 24.1 The `ScenEdit_GetZone` Diagnostic & Runtime Trap
In VS Code, typing `ScenEdit_GetZone` triggers:
```
Undefined global `ScenEdit_GetZone`.Lua Diagnostics.(undefined-global)
```
- **Why LuaLS Warns:** `ScenEdit_GetZone` was omitted from community intellisense stubs (`CMO_Intellisense-master/library/CMO_FuncAndClasses.lua`) and is not recognized as a global symbol by default.
- **Engine Sandbox Reality:** In `Command_Core.Lua.LuaSandBox`, methods like `LUA_ScenEdit_GetZone`, `LUA_ScenEdit_AddZone`, `LUA_ScenEdit_SetZone`, and `LUA_ScenEdit_IsUnitInZone` exist in the reflection metadata, but direct global invocation in Lua can be erratic or return `nil`.

### 24.2 The Canonical CMO Lua Zone Architecture: `LuaWrapper_Side`
The native, officially supported mechanism to query scenario zones is through the `Side` wrapper object:
```lua
local side = VP_GetSide({ side = "NATO" })
```
`LuaWrapper_Side` exposes four dedicated zone collections (returning `LuaTable` arrays):
1. **`side.customenvironmentzones`** &mdash; Custom Environment Zones (CEZs) containing thermal layers, landcover, and **`weatherprofile`**.
2. **`side.standardzones`** &mdash; General scenario zones.
3. **`side.exclusionzones`** &mdash; Exclusion zones triggering automatic stance escalations.
4. **`side.nonavzones`** &mdash; Navigation-restricted hazard zones.

### 24.3 Complete Schema of `LuaWrapper_Zone`
Extracted via runtime reflection from `Command_Core.Lua.LuaWrapper_Zone`:

| Property | Type | Access | Description |
| :--- | :--- | :--- | :--- |
| `name` | `String` | Read/Write | Display name of the zone (e.g. `"Falklands TEZ"`) |
| `description` | `String` | Read/Write | Longer textual description |
| `guid` / `objectid` | `String` | Read-only | Unique zone GUID |
| `type` | `String` | Read-only | Zone type string (`"ExclusionZone"`, `"CustomEnvironmentZone"`, etc.) |
| `area` | `LuaTable` | Read/Write | Array of reference point names or GUIDs defining the polygon boundary |
| `isactive` | `Boolean` | Read/Write | Whether the zone is actively enforced |
| `islocked` | `Boolean` | Read/Write | Whether the reference points are locked from editing |
| `markas` | `Object` | Read/Write | Posture marker (`"Unfriendly"`, `"Hostile"`) for exclusion zones |
| `affects` | `LuaTable` | Read/Write | Unit domains affected (e.g. `{"Aircraft", "Ship", "Submarine"}`) |
| `weatherprofile` | `LuaTable` | Read/Write | **Local weather settings: `{ temp, rainfall, undercloud, seastate }`** |
| `thermallayerceiling` / `floor` / `strength` | `Int32` / `Single` | Read/Write | Subsurface acoustic oceanography |
| `convergencezoneinterval` | `Single` | Read/Write | Acoustic convergence zone intervals (NM) |
| `landcovertype` / `landcoverheight` | `Int32` | Read/Write | Ground clutter & tree-canopy properties |

### 24.4 Canonical Safe Zone Lookup Pattern
In CMO's Lua API, the primary field specifying a zone's title is **`description`** (e.g. `ScenEdit_AddZone("blue", 0, { description = "myZone" })`). While the engine runtime exposes both `.description` and `.name` aliases, community intellisense stubs (`CMO_FuncAndClasses.lua`) historically only typed `@field description string` and `@field guid string`, causing LuaLS to flag `z.name` with `undefined-field`.

Using `z.description`, `z.guid`, and a `pcall`-wrapped `z["name"]` lookup guarantees complete compatibility across both runtime engine variants and VS Code static analysis without calling stripped `rawget`:
```lua
function GetCMOZone(sideName, zoneIdentifier)
    if not sideName or not zoneIdentifier or zoneIdentifier == "" then return nil end
    local side = VP_GetSide({ side = sideName })
    if not side then return nil end

    local zoneLists = {
        side.customenvironmentzones,
        side.standardzones,
        side.exclusionzones,
        side.nonavzones
    }
    for _, zList in ipairs(zoneLists) do
        if zList then
            for _, z in ipairs(zList) do
                if z then
                    local okN, zName = pcall(function() return z["name"] end)
                    if z.description == zoneIdentifier or z.guid == zoneIdentifier or (okN and zName == zoneIdentifier) then
                        return z
                    end
                end
            end
        end
    end

    -- Fallback via _G[...] to suppress static undefined-global diagnostics without rawget
    local getZoneFn = _G["ScenEdit_GetZone"]
    if type(getZoneFn) == "function" then
        local ok, z = pcall(getZoneFn, sideName, zoneIdentifier)
        if ok and z then return z end
    end

    return nil
end
```

### 24.5 Suppressing LuaLS Diagnostic in `.vscode/settings.json`
To allow scenario scripts to reference `ScenEdit_GetZone`, `ScenEdit_IsUnitInZone`, or `ScenEdit_TransformZone` without VS Code diagnostics:
```json
"Lua.diagnostics.globals": [
    "CMO__Constants",
    "_scenariofolder_",
    "_scriptfolder_",
    "ScenEdit_GetZone",
    "ScenEdit_IsUnitInZone",
    "ScenEdit_TransformZone"
]
```

### 24.6 Logic Sides for Hidden Zones vs. Player Sides (`ZoneSide` vs `PlayerSide`)
When building complex scenario systems (such as DWE or GCE), reference points and zone polygons defined on the player's side (`UK`) clutter the tactical map and reveal boundaries to the player.
- **The Hidden Logic Side Pattern:** Defining zones on a non-player dummy side (e.g. `GCE_logic` or `Nature`) completely hides the reference points and zone shading from the human player.
- **Cross-Side Zone Synchronization:** In Lua, `VP_GetSide({ side = "GCE_logic" }).customenvironmentzones` can be read and modified by scripts regardless of which side the player is commanding.
- **Separation of Responsibilities:**
  - **`ZoneSide` (`"GCE_logic"`):** Contains scenario zones, custom environment profiles, and boundary polygons.
  - **`PlayerSide` (`"UK"` / `ScenEdit_PlayerSide()` / `"playerside"`):** Receives `ScenEdit_SpecialMessage` HTML bulletins and is evaluated for player unit readiness / flight deck constraints.
  - **Zone Lookup Across Sides:** A robust zone search should always scan `ZoneSide`, `PlayerSide`, and fall back to `VP_GetSides()` so designers can place zones on whichever side suits their scenario architecture without runtime errors.

---

## 25. High-Performance Event Architecture: Self-Chaining Native Time Triggers

### 25.1 The Performance Problem with Sub-Hour Polling Tickers
Running Lua regular-time triggers every 5, 10, or 15 minutes forces the CMO simulation loop to wake up the Lua interpreter continuously throughout a 30-day campaign. At high time acceleration (1800x, 5x flame), frequent polling introduces micro-stutters and wastes CPU cycles evaluating empty conditions.

### 25.2 The Self-Chaining Time Trigger Pattern
Instead of a periodic polling loop, an event can update its own native `Time` trigger to schedule its next invocation:
1. In the CMO Event Manager, create a single Event (e.g., `A_REE_Master_Ticker`) set to **`IsRepeatable = true`**.
2. Assign it a single **`Time` trigger** (e.g., `T_REE_Master_Ticker`) set to the first desired run time (e.g., `2027-12-26 17:54:00`).
3. During execution, the Lua script computes the next random execution time (down to the exact second) and updates its own trigger:
   ```lua
   local nextEpoch = ScenEdit_CurrentTime() + math.random(10, 22) * 3600 + math.random(0, 3599)
   local nextTimeStr = os.date("!%Y-%m-%d %H:%M:%S", nextEpoch)

   -- Update the native Time trigger to the next target timestamp
   ScenEdit_SetTrigger({
       mode = "update",
       type = "Time",
       name = "T_REE_Master_Ticker",
       time = nextTimeStr
   })

   -- Re-arm the event to ensure CMO registers the updated trigger time
   ScenEdit_SetEvent("A_REE_Master_Ticker", {
       mode = "update",
       isActive = true,
       isRepeatable = true
   })
   ```
4. **Zero Overhead:** Between events, the engine's internal C# scheduler handles the countdown natively with zero Lua invocations.
5. **Organic Immersion:** Events trigger at completely random, natural times (e.g. `17:54:12Z`, `08:31:47Z`, `21:14:03Z`), eliminating artificial "on-the-hour" predictability.

### 25.3 Dynamic Re-Arming Across Scenario Time Jumps (CTFS / Mobilization Delays)
When scenarios feature interactive setup phases that advance the scenario clock (e.g., CTFS mobilization delays where the clock jumps forward days or weeks via `ScenEdit_SetTime`), static pre-configured trigger timestamps will be obsolete:
* **The Pitfall:** A trigger pre-set in the editor for `Dec 26` will already be in the past if the player incurs a 6-day departure delay jumping the clock to `Jan 01`.
* **The Solution:** Whenever the scenario clock jumps or fleet staging completes, re-arm the trigger dynamically relative to the new `ScenEdit_CurrentTime()`:
  ```lua
  local departureEpoch = ScenEdit_CurrentTime()
  local delaySeconds = math.random(10, 18) * 3600 + math.random(0, 59) * 60 + math.random(0, 59)
  local firstEventTimeStr = os.date("!%Y-%m-%d %H:%M:%S", departureEpoch + delaySeconds)
  ScenEdit_SetTrigger({ mode = "update", type = "Time", name = "REE-trigger", time = firstEventTimeStr })
  ScenEdit_SetEvent("REE master ticker", { mode = "update", isActive = true, isRepeatable = true })
  ```
This guarantees that regardless of player preparation choices, events begin naturally after the fleet departs.

### 25.4 LuaLS Type Diagnostic Trap: `os.date` returning `string|osdate` into `ScenEdit_SetKeyValue`
When storing timestamps generated by `os.date(...)` into the CMO Key-Value Store via `ScenEdit_SetKeyValue`, the Lua Language Server (`sumneko.lua`) flags a warning:
```
Cannot assign `string|osdate` to parameter `string|number`.
- `osdate` cannot match `string|number`
- Type `osdate` cannot match `string`
Lua Diagnostics.(param-type-mismatch)
```
* **Root Cause:** In standard Lua type definitions, `os.date` has an overloaded return type: when called with format `"*t"` it returns an `osdate` table; when called with a date format string like `"!%Y-%m-%d %H:%M:%S"` it returns a formatted `string`. The static analyzer evaluates the union `string|osdate`. Because `ScenEdit_SetKeyValue(key, value)` is annotated in `CMO_FuncAndClasses.lua` as accepting `@param value string|number`, the presence of `osdate` in the union violates the signature.
* **Resolution:** Annotate the local assignment with EmmyLua `---@type string` and wrap in `tostring(...)`:
  ```lua
  ---@type string
  local timeStr = tostring(os.date("!%Y-%m-%d %H:%M:%S", nextEpoch))
  ScenEdit_SetKeyValue("REE_NEXT_EVENT_TIME", timeStr)
  ```
  This immediately clears the diagnostic in VS Code while preserving runtime execution in CMO's Lua 5.1/5.2 engine.

### 25.5 Decoupling Ongoing Casualty/Repair Resolutions from Event Chains
When implementing multi-stage events with timed resolutions (e.g., a propulsion casualty taking 4 hours to repair, or heavy-seas cargo shift taking 8 hours to re-stow):
* **The Collision Trap:** In a Self-Chaining native `Time` trigger architecture, the master script only wakes up when the *next* random event is scheduled to fire (e.g. 10 to 20 hours later). If ongoing repairs are evaluated inside the same script without decoupling:
  1. The 4-hour repair does not resolve until the 14-hour random event tick arrives.
  2. When the ticker executes at hour 14, it resolves the repair (showing "Repairs Complete") and *in the exact same second* picks a new event from the catalog and executes it (showing a second popup immediately).
* **The Architectural Solution:**
  1. Store exact resolution timestamps as epoch seconds (`REE_Timer_EngineFixEpoch = curEpoch + 4 * 3600`).
  2. Dynamically set the native `Time` trigger to the *earliest pending milestone*:
     $$\text{TriggerEpoch} = \min(\text{NextEventEpoch}, \text{EarliestRepairEpoch})$$
  3. When the script fires:
     - Check deferred repair timers first. If any repair matured, restore the component, display the "Repairs Complete" notification, clear the timer keys, and flag `resolvedOngoing = true`.
     - If `resolvedOngoing` is `true`:
       - If `curEpoch < nextEventEpoch`: re-arm the trigger for `nextEventEpoch` and **exit immediately** without selecting or executing a candidate event!
       - If `curEpoch >= nextEventEpoch` (coincidence or time-jump): postpone the next random event by 2–4 hours to provide breathing room and prevent message stacking, re-arm the trigger, and exit!
     - If no repair resolved: this is a legitimate random event tick. Roll and execute the event as normal, and if that event creates a new repair timer that matures before `nextEventEpoch`, advance the trigger early.

---

## 26. Scenario Event Trigger Architecture & Periodic Cadence Constraints

### 26.1 Native GUI Dropdown Presets vs. Arbitrary Intervals
In the CMO Scenario Event Manager, the **Regular Time** trigger does not provide an arbitrary text entry field for minutes or seconds. Instead, the UI provides a fixed dropdown selector with predetermined intervals:

| Unit Category | Available Native Dropdown Presets |
| :--- | :--- |
| **Seconds** | `1 Second`, `5 Seconds`, `15 Seconds`, `30 Seconds` |
| **Minutes** | `1 Minute`, `5 Minutes`, `15 Minutes`, `30 Minutes` |
| **Hours** | `1 Hour`, `2 Hours`, `6 Hours`, `12 Hours`, `24 Hours` |

#### The Missing 10-Minute Preset & Design Implications
- **Editor GUI Limitation:** There is **no 10-minute** preset in the native CMO Event Editor dropdown.
- **The Standard 15-Minute Cadence:** For medium-cadence background systems (such as NSAP traffic provisioners, civilian shipping recyclers, and maritime biologics loops), **15 Minutes (900 seconds)** is the recommended standard. It directly aligns with the native dropdown preset (`15 Minutes`), runs seamlessly without requiring manual XML scenario file hacking or custom dynamic triggers, and reduces Lua engine wake-ups by 33% compared to a 10-minute loop.

### 26.2 Periodic Ticker Calibration & Inspection Dwell Dynamics
When migrating an engine loop from high-frequency or theoretical intervals (e.g. 10m or sub-minute polling) to a 15-minute cadence:
1. **Dwell Tick Counter Scaling:**
   - If an asymmetric warfare or boarding mechanic requires multi-tick proximity (e.g., `InspectRequiredTicks = 6`), under a 15-minute ticker this would demand a **90-minute sustained dwell** (6 * 15 min = 90 min).
   - For airborne platforms (maritime patrol aircraft, helicopters) cruising at 150-350 knots, remaining within 2.0 NM of a moving suspect vessel for 90 minutes is operationally impossible without explicit manual loiter orders.
   - **Resolution:** Calibrate `InspectRequiredTicks = 1`. When the 15-minute ticker evaluates proximity, any friendly unit (aircraft or surface combatant) closing within the inspection perimeter (e.g. 2.0 NM) successfully resolves visual identification or boarding on that tick.
2. **Dual-Domain Proximity Scans (Air & Sea):**
   - Inspection logic must not be limited strictly to airborne aircraft (`fleetState.air`). Surface warships (e.g. River-class OPV *HMS Medway*, frigates, RHIB boarding teams) frequently intercept and board suspicious merchant vessels. Proximity sweeps should test both airborne assets and surface vessels (`fleetState.ships`).

---

## 27. High-Performance Side Scanning: Eliminating Periodic Simulation Freezes

### 27.1 The Mechanism Behind Periodic "Tick Stutters"
When running periodic background simulation loops (such as ambient traffic provisioners, dynamic civilian shipping, or surveillance checks every 10-15 minutes), scenarios often experience noticeable multi-second freezes or framerate drops.
The root cause is almost always **full-side unit iteration paired with CLR wrapper creation**:
1. **The Trap:** Calling `VP_GetSide({ side = playerSide }).units` returns a table containing every single unit on that side. On large scenarios or player factions (e.g. `UK`), this array contains not just ships and aircraft, but **hundreds to thousands of static facility components**â€”runways, taxiways, revetments, hangars, fuel bunkers, ammo storage points, radar heads, comms links, and SAM battery elements across all mainland bases and forward islands.
2. **CLR Interop Penalty:** When a script loops through `side.units` and calls `ScenEdit_GetUnit({ guid = desc.guid })` on every descriptor, CMO's C# engine must allocate and instantiate a full `LuaWrapper_ActiveUnit_SE` instance for each entity (including all components, damage tables, mount records, and sensors). Doing this across 1,000+ units in a single simulation frame creates a massive GC spike and a 1-to-3 second freeze.

### 27.2 The Native Engine Solution: `side:unitsBy(domain)`
Instead of fetching all side units into Lua and manually filtering on `u.type`:
```lua
-- SLOW (Scans 1,500+ facilities, creates 1,500+ CLR wrappers, freezes game):
local sideObj = VP_GetSide({ side = "UK" })
for _, desc in ipairs(sideObj.units) do
    local u = ScenEdit_GetUnit({ guid = desc.guid })
    if u.type == "Ship" then ... end
end

-- ULTRA-FAST (Native C# pre-filtering, touches only ~15-20 units):
local ships = sideObj:unitsBy("Ship")        -- Only surface vessels
local subs  = sideObj:unitsBy("Submarine")   -- Only submarines
local air   = sideObj:unitsBy("Aircraft")    -- Only aircraft
```
`side:unitsBy(domain)` is a native method on `Command_Core.Lua.LuaWrapper_Side` that filters units in engine memory before returning a lightweight table `{ { name = "...", guid = "..." }, ... }` to Lua.

### 27.3 Fast Bounding-Box Pre-Filtering Before Spherical Trigonometry
When evaluating proximity between units (such as visual inspection sweeps, boarding ranges, or collision checks):
- Calculating full spherical haversine distance (`math.sin`, `math.cos`, `math.atan2`) across all pairwise combinations of friendly aircraft and neutral ships creates an O(N * M) trigonometric CPU bottleneck.
- **The Bounding-Box Filter:** In latitude/longitude space, 1 nautical mile of latitude is approx 0.0167 deg. A 2.0 NM inspection radius is approx 0.033 deg latitude and <= 0.06 deg longitude.
```lua
-- Eliminate 99.9% of distant units without trigonometry
if math.abs(ac.latitude - ship.latitude) <= 0.04 and math.abs(ac.longitude - ship.longitude) <= 0.06 then
    local d = DistNM(ac.latitude, ac.longitude, ship.latitude, ship.longitude)
    if d <= maxDistNM then
        -- In inspection range
    end
end
```

### 27.4 Inter-Stage Unit Reference Caching (`loadedUnitsMap`)
In multi-phase engines (e.g. Garbage Collection / Culling followed immediately by Inspection Sweep):
- If Phase 1 (`CullStaleUnits`) already called `ScenEdit_GetUnit` for each tracked entity to test despawn boundaries, caching those references in a temporary Lua map `loadedUnitsMap[guid] = u` allows Phase 2 (`RunVisualInspectionSweep`) to reuse them directly.
- This eliminates 100% of duplicate `ScenEdit_GetUnit` calls for ambient units during that cycle.

### 27.5 Preventing Whole-Database Scans on Missing Facility Lookups
When searching for static hubs or airbases by name (`ScenEdit_GetUnit({ side = "Neutral", name = hubName })`):
- If the facility does not exist, CMO executes a linear search across the entire scenario database.
- If repeated every ticker execution, this generates ongoing CPU lag.
- **Sentinel Caching:** When a lookup fails, store `"NONE"` in the Key-Value Store (`ScenEdit_SetKeyValue("HUB_" .. icao, "NONE")`) so future cycles skip the database scan immediately.

### 27.6 The Empty-Collection `#list > 0` Fallthrough Pitfall in `unitsBy`
When wrapping native `sideObj:unitsBy(domain)` in Lua helper functions:
```lua
-- BUGGY IMPLEMENTATION:
local function GetSideUnitsBy(sideObj, unitType)
    if sideObj and sideObj.unitsBy then
        local ok, list = pcall(function() return sideObj:unitsBy(unitType) end)
        if ok and list and type(list) == "table" and #list > 0 then return list end
    end
    -- Fallback: filter sideObj.units
    local res = {}
    if sideObj and sideObj.units then
        for _, desc in ipairs(sideObj.units) do
            if desc.type == unitType or not desc.type then table.insert(res, desc) end
        end
    end
    return res
end
```
- **The Failure Mode:** If a side currently has **0 units** of that domain (e.g. 0 submarines deployed, or 0 aircraft aloft), `sideObj:unitsBy(...)` legitimately returns an empty table `{}`. Because `#list > 0` is false, the helper erroneously discards the valid empty list and falls through to `sideObj.units`.
- **The Catastrophe:** In CMO, `sideObj.units` descriptors do NOT possess a `.type` property (it is `nil`). Thus, `not desc.type` evaluates to `true` for **every single unit in the side's inventory** (over 1,000+ facilities, airbases, SAM batteries, and buildings).
- **The Consequence:** The calling code then loops over 1,000+ descriptors executing `ScenEdit_GetUnit({ guid = desc.guid })`, causing 1,000+ heavy C# wrapper allocations and freezing the simulation for 1.5 to 3.0 seconds every tick.
- **The Fix:** Treat an empty table from `unitsBy` as a valid return:
```lua
if ok and list and type(list) == "table" then return list end
```
And in fallback filtering, strictly match `desc.type == unitType` (never `not desc.type`).

### 27.7 Marine Biologics: Anti-Clumping, Spatial Density & Sounding TTL
In naval warfare simulation, marine biologics (whales, dolphin schools, false biological transients) represent acoustic clutter for ASW sonars.
- **The Stationary Ship Ring Pitfall:** If biologics are spawned at a radius $R_\text{spawn}$ (25–35 NM) with random bearing $0–359^\circ$ around a stationary fleet, and culled only by distance ($R_\text{cull} = 45$ NM):
  1. Marine biologics travel at only 2 to 5 knots.
  2. To travel 20 NM outward to reach $R_\text{cull}$, a 3-knot whale requires over **6.7 hours** of simulation time.
  3. If heading inward or tangentially, it may remain inside the detection circle indefinitely.
  4. Every 15 minutes, a new biologic is spawned on another radial vector. Within 2–3 hours, the stationary ship becomes surrounded by a static "aquarium ring" of 10–25 permanent underwater contacts, choking player immersion and heavily taxing CMO's acoustic ray-tracing.
- **The Comprehensive Three-Part Solution:**
  1. **Tight Realistic Population Cap:** Clamp maximum biologics to **3–4 units** across the theater (rather than 25+).
  2. **Spatial Anti-Clumping Pre-Check:** Before spawning a biologic, check if any active biologic is already within 35 NM of the fleet centroid. If so, skip spawning. A stationary ship will never accumulate more than a single ambient biologic at a time.
  3. **Sounding / Time-To-Live (TTL) Age-Out:** Track biologic age in scenario KVS (`NSAP_BIO_AGE_<guid>`). After 3 ticks (45 minutes) or if the biologic wanders within 12 NM of the fleet, delete the unit. This accurately models marine biology (whales "sounding" into the deep bathypelagic layers below sonar convergence zones).
  4. **Side Nature Auto-Cull:** On garbage collection sweeps, query `VP_GetSide({ side = "Nature" }):unitsBy("Submarine")` and automatically cull any excess units exceeding `maxBio`, immediately clearing legacy contact clutter.

### 27.8 In-Memory Event Ticker Execution (`if MODULE and MODULE.Run`)
In CMO, periodic background engines (e.g. ambient traffic provisioners, dynamic weather engines, turn managers) are scheduled via regular time triggers.
- **The File I/O & Re-compilation Pitfall:** A common practice is setting the Event Action Lua script to:
  ```lua
  ScenEdit_RunScript("Global\\Falklands Systems\\NSAP\\nsap-engine.lua")
  ```
  While functional, executing this every 15 minutes forces the CMO core engine thread to:
  1. Halt simulation time advancement.
  2. Perform Windows filesystem I/O to open, seek, and read a 40+ KB text file.
  3. Re-tokenize, re-parse, and re-compile 900+ lines of Lua script into bytecode from scratch.
  4. Re-instantiate all static lookup tables and function closures in memory.
  Depending on disk speed and system load, this causes a 50–150ms periodic hitch in the game engine.
- **The In-Memory Execution Solution:**
  Because CMO's Lua runtime persists global variables in memory across Event trigger firings:
  ```lua
  -- HIGH-PERFORMANCE EVENT ACTION PATTERN
  if NSAP and NSAP.Run then
      NSAP.Run()
  else
      -- Fallback on tick 1 to bootstrap script into memory
      local paths = {
          "Development\\Global\\Falklands Systems\\NSAP\\nsap-engine.lua",
          "Global\\Falklands Systems\\NSAP\\nsap-engine.lua",
          "NSAP\\nsap-engine.lua"
      }
      for _, p in ipairs(paths) do
          if ScenEdit_RunScript(p) then break end
      end
  end
  ```
  On tick 1, `ScenEdit_RunScript` compiles the engine and registers `NSAP.Run` in global scope.
  On ticks 2 through 1,000+, `NSAP and NSAP.Run` evaluates to `true` instantly. The engine directly invokes the pre-compiled bytecode in RAM in **0.07 milliseconds**, bypassing 100% of disk I/O and Lua compiler overhead.

### 27.9 Fast Flagship Centroid Acquisition & Interleaved Culling
1. **Fast Flagship Centroid Tracking:**
   - **The Problem:** A player side may have 40–50 naval units across the globe, but 30+ are berthed in home ports (e.g. Portsmouth, Plymouth, Faslane) while the expeditionary fleet is in the South Atlantic. Fetching all 40+ ships via `ScenEdit_GetUnit` every tick just to filter out units with `latitude >= 45.0` wastes 40 heavy C# object instantiations.
   - **The Optimization:** A carrier strike group or amphibious task group operates tightly formed around its capital ship flagship (`HMS Queen Elizabeth`, `HMS Prince of Wales`, `HMS Albion`). Looking up the flagship directly or caching `NSAP_FLEET_LEAD_GUID` in scenario KVS drops ship centroid queries from 41 down to **1 single query**, tracking the fleet centroid within 2–5 NM accuracy.
2. **Interleaved Ship Culling:**
   - **The Problem:** Merchant ships steam at 12–16 knots. Traveling across the spawn/cull buffer (from 75 NM to 140 NM) takes **4.6 hours** (~18 15-minute simulation ticks). Testing every single merchant vessel against despawn boundaries every 15 minutes is computationally redundant.
   - **The Optimization:** Modulo-interleaving ship culling (testing half the active ships on even ticks, and half on odd ticks: `(shipIndex % 2 == 0) == (tickCount % 2 == 0)`) cuts surface ship `ScenEdit_GetUnit` queries by **50%** while maintaining instant culling for fast aircraft (450 kts) on every single tick.

### 27.10 Radar Horizons, Earth Curvature & Naval Pathfinding Latency
1. **Radar Horizon & Curvature of the Earth:**
   - Ground-based coastal radars and warship surface search radars cannot detect surface vessels beyond the physical radar horizon:
     $$d_\text{radar} \approx 1.23 \times (\sqrt{h_\text{sensor}} + \sqrt{h_\text{target}})$$
   - Even a coastal cliff radar mounted at an elevation of 820 ft detecting a large cargo ship (50 ft mast) has a horizon limit of $\approx 1.23 \times (28.6 + 7.1) \approx 44$ NM.
   - Surface ships (mast height $\sim$65 ft) have a mutual radar horizon of only $\approx 20$ NM.
   - Setting ambient surface ship cull distances to 340 NM or spawn ranges to 280 NM was keeping units alive across hundreds of miles of unobservable ocean.
   - **Realistic Buffer Limits:**
     - Standard surface combatants: Detect horizon = 40 NM, Spawn = 60–85 NM, Cull = 100 NM.
     - Airborne MPA (Poseidon / Wedgetail at 30,000 ft): Detect horizon = 140 NM, Spawn = 160–190 NM, Cull = 210 NM (down from 340 NM).
2. **Naval Pathfinding Latency on Waypoint Routes:**
   - Calling `ScenEdit_SetUnit({ guid = ..., course = { { lat=..., lon=... } } })` on newly spawned ships forces CMO to invoke its internal naval navigation mesh pathfinder.
   - In open ocean, pathfinding is rapid; however, in coastal waters (e.g. British Isles, Scottish Hebrides, Irish Sea), calculating avoidance paths around islands, shallows, and peninsulas freezes CMO's simulation thread for 200–300 ms.
   - **The Fix:** Ambient traffic does not require complex waypoint routes. Assigning `newheading` and `newspeed` directly allows vessels to steam on straight-line oceanic vectors without triggering the pathfinding solver.
3. **Theater Boundary & Home-Waters Exclusion:**
   - In expeditionary campaign scenarios (e.g. UK to Falklands), home waters contain numerous domestic installations, berthed ships, and shallow channels.
   - Generating ambient merchant traffic around home ports (e.g. above 45°N) causes ships to spawn near coasts, run aground, and create visual contact clutter.
   - Restricting surface ship generation to the open ocean (`latitude <= 45.0` N) ensures traffic only appears once the task force enters its oceanic transit corridor.

### 27.11 Side `unitsInArea` Ray-Casting & Static Facility Inundation in Periodic Triggers
1. **The 15-Minute Event Action Collision:**
   - When diagnosing periodic stutter (e.g. every 15 minutes), do not assume only one script is running. In CMO scenarios, multiple distinct Event Actions frequently share the same standard `*/15mins` or `Regular Time` triggers.
   - For example, an Abstracted Ground Control Engine (`consumption.lua`) running on `*/15mins` executes simultaneously with NSAP on the exact same simulation second.
2. **`unitsInArea` Point-in-Polygon Ray-Casting Overhead:**
   - The CMO Lua API method `Side:unitsInArea({ Area = zonePolygon })` tests **every single unit and facility on that side** against the boundary polygon using a 2D ray-casting algorithm.
   - If a side possesses 1,000 units (e.g. domestic bases, radars, hangars across the UK and Atlantic) and the script evaluates 11 tactical zones:
     $$1{,}000 \text{ units} \times 11 \text{ zones} = 11{,}000 \text{ polygon raycasts per tick}$$
3. **Static Facility Inundation & Redundant `ScenEdit_GetUnit` Queries:**
   - When boundary zones encompass permanent airbases or coastal cities (e.g. `ZONE_PLEASANT` at Mount Pleasant Airport and `ZONE_STANLEY` at Port Stanley), `unitsInArea` returns all static buildings, hangars, control towers, and runways in that zone (typically 20–40 facilities per base).
   - If a consumption script blindly iterates over all returned descriptors and executes `ScenEdit_GetUnit({ guid = desc.guid })` to check whether the unit is an infantry company:
     $$30 \text{ static facilities} \times 11 \text{ zones} = 330 \text{ heavy interop calls per tick}$$
   - Across CMO's C# to Lua interop boundary, 330 `ScenEdit_GetUnit` queries consume **300–350 ms**, producing a perceptible hitch in the simulation even when **zero ground combat troops have landed**.
4. **The Fast In-Memory Descriptor Pre-Filter Pattern:**
   - Units destined for ground consumption follow distinct naming conventions (e.g. `"SAS Troop"`, `"Royal Marine Commando Coy"`). Permanent base infrastructure is named `"Hangar"`, `"Runway"`, `"Control Tower"`, `"Fuel Tank"`.
   - By querying lightweight descriptors via `sideObj:unitsBy("Facility")` (which returns only `{ guid = ..., name = ... }` in memory without instantiating C# unit wrappers) and filtering against combat troop keywords, the script detects if any consumable units are on the map in **0.05 ms**:
     ```lua
     -- FAST DESCRIPTOR PRE-FILTER (0.05 ms exit when no troops deployed)
     local facDescs = ukSide.unitsBy and ukSide:unitsBy("Facility") or ukSide.units or {}
     local candidateUnits = {}
     for _, desc in ipairs(facDescs) do
         local dName = desc.name or ""
         for mapName, pointValue in pairs(GCE_UnitPowerMapping) do
             if string.find(dName, mapName, 1, true) then
                 table.insert(candidateUnits, { guid = desc.guid, name = dName, power = pointValue })
                 break
             end
         end
     end

     -- If no consumable ground troops exist anywhere on the map, EXIT IMMEDIATELY:
     if #candidateUnits == 0 then return end
     ```
   - When troops DO land, `ScenEdit_GetUnit` is invoked ONLY for the 1–3 candidate troops, completely shielding the 30+ static airport buildings from query overhead.
5. **Whole-Database Scan Penalty of `ScenEdit_GetUnit({ name = ... })`:**
   - Calling `ScenEdit_GetUnit` with `{ guid = ... }` performs an $O(1)$ dictionary lookup in CMO's internal entity registry.
   - Calling `ScenEdit_GetUnit` with `{ name = ... }` forces the CMO engine to execute a linear search across **every active unit, submarine, aircraft, facility, weapon, and contact across ALL sides in the scenario**.
   - If searching for capital ships or airfield hubs by name when the entity does not exist on that side, CMO scans thousands of scenario objects sequentially.
   - **Fix:** Always inspect lightweight descriptors (`shipDescs = sideObj:unitsBy("Ship", nil, nil)`) in memory using standard Lua string matching, and pass `{ guid = targetGuid }` to `ScenEdit_GetUnit`.

### 27.12 NLua Optional Parameters & the `side:unitsBy(type, nil, nil)` Method Signature Trap
1. **The Reverse-Engineered C# Method Signature:**
   - In `Command_Core.Lua.LuaWrapper_Side`, the native `unitsBy` method signature is:
     ```csharp
     public LuaTable unitsBy(string theUnitType, int? theCategory = 0, int? theSubType = 0)
     ```
   - In C#, `theCategory` and `theSubType` are `Nullable<int>` with default values.
2. **The NLua Reflection Resolution Trap:**
   - NLua bridges Lua calls to .NET reflection. When Lua calls `sideObj:unitsBy("Aircraft")` with only **1 argument**, NLua fails to match the 3-parameter overload and throws an internal exception:
     ```text
     Invalid arguments to method: Command_Core.Lua.LuaWrapper_Side.unitsBy
     ```
   - If wrapped in `pcall(function() return sideObj:unitsBy(unitType) end)`, `pcall` catches the exception and returns `ok = false`.
3. **The Catastrophic Global Fallback:**
   - Scripts that attempt graceful degradation (e.g. `if not ok then fallback to sideObj.units`) inadvertently trigger the worst possible performance cliff in CMO.
   - Accessing `sideObj.units` invokes `LuaWrapper_Side.get_units()`, serializing all 1,000+ units on the side into Lua tables.
   - Because `unitsBy` failed every time, every periodic cycle was executing two full side-wide unit scans (`"Ship"` and `"Aircraft"`), generating 2,000+ table allocations and creating a 200–300 ms freeze.
4. **The Authoritative Fix:**
   - Always supply all 3 parameters explicitly from Lua using `nil`:
     ```lua
     local ok, list = pcall(function() return sideObj:unitsBy(unitType, nil, nil) end)
     ```
   - Passing `nil, nil` allows NLua to match the 3-argument signature and pass `null` for the optional integers, executing CMO's native C# in-memory filtering in **0.05 milliseconds**.
   - **Never fall back to `sideObj.units` if `sideObj.unitsBy` exists!** If `unitsBy` returns an empty list, it means there are legitimately 0 units of that type. Falling back to `sideObj.units` serializes the whole side again.

### 27.13 Spawning Deficit Surges & `ScenEdit_AddUnit` Database Overhead
1. **The Paradox of 0 Spawned Ambient Units:**
   - When a player observes zero ambient or civilian units on the map, intuition suggests the background engine should have zero workload.
   - In dynamic provisioning systems, the inverse is true: **having zero units creates the maximum possible quota deficit** (`curAir = 0 < 30`, `curShips = 0 < 30`, `curBio = 0 < 3`).
   - If the engine attempts to fill all deficits in a single tick by spawning an airliner, a cargo ship, and a biologic submarine simultaneously, it executes multiple `ScenEdit_AddUnit` calls back-to-back.
2. **The Synchronous SQLite & Component Instantiation Cost:**
   - In CMO, `ScenEdit_AddUnit` is not a simple coordinate stamp. It synchronously executes:
     - SQLite database queries against `DB3000.db3` to load hulls, airframes, sensors, mounts, magazines, engines, and loadout definitions.
     - Construction of the full C# unit object graph with physics models, flight corridors, and radar cross-section profiles.
     - Integration into the spatial quadtree and sensor horizon tables.
   - Each `ScenEdit_AddUnit` requires **50 to 80 ms** of synchronous main-thread execution.
   - Calling `ScenEdit_AddUnit` 3 times in a single frame induces a **150–240 ms simulation freeze**.
3. **The Solution: Single-Unit Deficit Smoothing:**
   - Throttle dynamic spawning to **at most 1 unit per periodic tick** (evaluating proportional deficits across categories).
   - In a multi-day scenario with 96 ticks per day, spawning 1 unit every 15 minutes populates 30 ships and 30 airliners in under 15 hours of simulated time with zero frame hitches (<40 ms).

### 27.14 In-Memory Runner vs 42 KB Event Action Re-compilation
1. **Event Action ScriptText Re-compilation Cliff:**
   - CMO stores Lua actions as raw string properties (`EventAction.ScriptText`).
   - Every time a timed event triggers, CMO calls `lua.DoString(action.ScriptText)`:
     - The NLua lexer and parser must tokenize, parse, and compile the entire text string into Lua bytecode.
     - For a 42 KB monolithic script (950 lines), this generates ~15–30 ms of syntax parsing, table instantiation (`NSAP_CONFIG`, `NSAP_AIRPORTS`, `NSAP_SHIPPING_MODELS`), and garbage collection allocations on every trigger.
2. **The 3-Line In-Memory Runner Pattern:**
   - Load the heavy monolithic script once at scenario initialization (or via `ScenEdit_RunScript`).
   - In the periodic Event Action text box, paste only the lightweight runner:
     ```lua
     if NSAP and NSAP.Run then
         NSAP.Run()
     else
         ScenEdit_RunScript("Development\\Global\\Falklands Systems\\NSAP\\nsap-engine.lua")
     end
     ```
   - Because the bytecode, functions, and configuration tables remain resident in Lua's global state, triggering the event simply invokes the pre-compiled function pointer, reducing event invocation overhead from 25 ms down to **0.02 ms**.

### 27.15 The `base = airbaseGuid` Spawning Container Trap & Outbound Cull Churn Loop
1. **The 500ms Freeze with 0/0/0 Units Symptom:**
   - Telemetry reports: `[NSAP Perf] Cycle #4 executed in 497.00 ms | Air: 0/50, Ships: 0/50, Bio: 0/4`.
   - The user observes zero active ambient units on the map, yet every 15-minute tick incurs ~500 ms of CPU stall.
2. **Root Cause 1: The Airbase Container Trap (`base` vs `homebase`):**
   - Passing `spawnParams.base = destGuid` (where `destGuid` is an airbase facility) instructs CMO that the unit is physically *hosted* inside that airbase facility.
   - CMO stages the unit inside the airport at ground altitude (0 ft), overriding coordinates and triggering ~200 ms of C# hangar slot allocation, runway validation, and magazine checks.
   - On the very next tick, `CullStaleUnits` inspects the unit:
     - Distance `d` to fleet centroid (e.g. from Scotland to Buenos Aires) is >6,000 NM.
     - `u.altitude` is 0 ft (< 1,000 ft ground threshold).
     - Both cull conditions are met: `ScenEdit_DeleteUnit` runs immediately, incurring another ~180 ms to un-index the facility.
3. **Root Cause 2: Outbound Air Speed vs Cull Range Math Trap:**
   - Commercial airliners cruise at 450–485 knots (~120 NM every 15 minutes).
   - If an airliner spawns at 260–350 NM on an outbound heading with `AirCullRange = 420 NM`:
     - After 15 minutes (1 tick), its distance reaches $300 + 120 = \mathbf{420\text{--}470\text{ NM}} > 420\text{ NM}$.
     - It is instantly culled on the very next tick.
   - Result: 100% churn loop where 1 airliner is spawned, culled 15 minutes later, population never exceeds 0, and the engine executes heavy database Add + Delete every tick.
4. **The Complete Engine Architecture Fix:**
   - **Never pass `base = facilityGuid` for airborne flights:** Airborne flights must spawn as clean, free-flying contacts. Only set `homebase = facilityGuid` if RTB routing is required.
   - **Expand `AirCullRange` to 800 NM:** Airliners spawned at 240–320 NM require 1.0–3.0 hours (4–12 ticks) to traverse the area, allowing the air population to accumulate naturally to quota without premature culling.
   - **Direct Parameter Passing:** Include `heading = destBrg, speed = model.speed` directly in `ScenEdit_AddUnit`, eliminating separate `ScenEdit_SetUnit` calls and expensive `course` waypoint recalculations.
   - **Result:** Cycle execution time drops from **497 ms down to <15 ms**, and ambient air traffic populates smoothly across the sky.

### 27.16 Quota-Triggered (Lazy) Culling & Complete Hosted Aircraft Bypass
1. **The Fallacy of Eager Culling Below Quota Caps:**
   - Standard simulation designs often evaluate distance culling unconditionally every tick.
   - If quota is 50 airliners and current population is 2, there is zero memory, CPU, or gameplay penalty to having units fly at 500–800 NM. Deleting them when the theater is virtually empty is completely wasteful and triggers continuous `ScenEdit_DeleteUnit` API overhead.
   - **The Lazy Culling Solution:**
     - While `curCategory < maxCategory`, **do not cull units just because they crossed the standard buffer ring**. Let them continue flying/sailing across the theater.
     - Only cull when `curCategory >= maxCategory` (to recycle a slot for a new inbound spawn), or if a unit crashed/landed (`u.altitude < 1000 ft`), or drifted beyond extreme theater limits (>1,200 NM).
     - **Performance Gain:** Reduces culling checks and unit deletions to **0.0 ms** during the population growth phase.
2. **Complete Bypass of Hosted/Parked Aircraft in Sensor Scans:**
   - In naval scenarios with carrier air wings, 80+ aircraft are typically staged onto ships and land bases.
   - Querying these aircraft to check if long-range maritime radars or ASW dipping sonars are aloft wastes CPU if none have launched.
   - **The Bypass Rules:**
     - While the fleet is in home waters (`lat > 45N`), skip querying aircraft entirely: no ambient shipping or ASW contacts spawn in coastal home waters.
     - Strictly ignore any aircraft where `u.condition ~= "Airborne"` or `u.altitude <= 50` or `u.hostFacility ~= nil`.

### 27.17 Waypoint Plotted Course vs Circling Behavior, Ocean Retention & Deficit Starvation

1. **CMO Waypoint Navigation vs Unit Circling Behavior:**
   - In Command: Modern Operations, spawned airborne aircraft, surface vessels, and subsurface submarines that are assigned only an initial heading/speed (`heading = ...`, `newheading = ...`, `speed = ...`) without an assigned `course` waypoint table frequently enter a default loiter/holding pattern or tight circular orbit in place.
   - Without an active waypoint or mission plan, CMO's internal navigation AI assumes the unit has no programmed flight plan and circles its current coordinates.
   - **The Waypoint Table Solution:**
     - In CMO Lua, assigning a waypoint table:
       ```lua
       ScenEdit_SetUnit({
           guid = u.guid,
           course = { { latitude = wLat, longitude = wLon, lat = wLat, lon = wLon } }
       })
       ```
     - For aircraft: Projecting a course point **1,000–1,500 NM** along `destBrg` towards the destination gateway ensures clean, high-altitude straight-line transit without circling. At 450 kts, it takes >2.5 hours before reaching the point, well beyond sensor horizons.
     - For surface vessels: Projecting a course point **250–350 NM** along the shipping corridor vector keeps ships sailing on realistic oceanic transit tracks.
     - For biologics (whales/pods): Projecting a course point **25–35 NM** ahead in deep water keeps the pod cruising at 3–5 kts, creating a realistic drifting subsurface contact for passive sonobuoys and dipping sonars.

2. **The "Same Ocean" Principle & Naval Pathfinding Mesh Avoidance:**
   - If a ship's course waypoint is projected across a continent (e.g. from the South Atlantic into the Pacific across Patagonia/Chile, or from Biscay into continental Europe), CMO's navmesh pathfinder triggers a massive pathing search attempting to navigate around Cape Horn or through the Panama Canal. This freezes the simulation thread for 200–400 ms and confuses ship AI.
   - **Open Ocean Waypoint Verification Pattern:**
     - Test the target coordinate `(wLat, wLon)`, midpoint, and quarter point with `World_GetElevation` (`IsWaterLocation(..., -25)`).
     - Verify geographic boundaries (e.g. longitude `wLon >= -65.0` in the South Atlantic to prevent encroaching into Chilean fjords/Pacific).
     - If the initial heading points towards land, test reciprocal headings (`(hdg + 180) % 360`) or oceanward angles until an unobstructed open-water track in the same ocean is found.
     - Because all intermediate points are verified deep water with zero obstacles, CMO's pathfinding solver executes in **<0.1 ms** with zero stutter.

3. **Greedy Deficit Ladder Starvation vs Interleaved Round-Robin Dispatching:**
   - When a periodic event spawns at most 1 unit per tick to eliminate simulation hitches, using a rigid greedy priority ladder:
     ```lua
     if airDeficit >= bioDeficit and airDeficit > 0 then
         SpawnCommercialAirliner(...)
     elseif bioDeficit > 0 then
         SpawnBiologicsPod(...)
     end
     ```
     creates complete starvation for lower-capacity domains.
   - If `MaxAir = 30` and `MaxBio = 15`, `airDeficit >= bioDeficit` remains permanently true for 30 consecutive ticks (7.5 hours of scenario time), during which **zero biologics or ships can spawn**.
   - **The Interleaved Round-Robin Deficit Pool:**
     - Build a dynamic candidate pool of domains with non-zero deficits:
       ```lua
       local candidates = {}
       if airDeficit > 0 then table.insert(candidates, "Air") end
       if shipDeficit > 0 and canShip then table.insert(candidates, "Ship") end
       if bioDeficit > 0 then table.insert(candidates, "Bio") end
       ```
     - Cycle through candidates using tick modulo: `pickIndex = ((tickCount - 1) % #candidates) + 1`.
     - **Result:** Ticks rotate smoothly: `Air -> Ship -> Bio -> Air -> Ship -> Bio`. All three domains populate concurrently from scenario minute 0!

4. **Biologics Spatial Clumping vs Population Capping:**
   - Restricting biologic spawning with a fleet-wide proximity gate (`if DistNM(existing, fleetCentroid) <= 35 then return false`) artificially limits total biologics to 1–2 units across the entire theater because all biologics live within the 45–70 NM cull ring.
   - **Inter-Pod Proximity Solution:** Check proximity only between the candidate biologic and existing biologic pods (`DistNM(existing, candidate) < 8 NM`). This prevents pods from spawning on top of each other while allowing up to 15 pods to be distributed across the Task Force's operational sector.
   - Increase biologic lifespan from 3 ticks (45 min) to 12 ticks (3 hours) to match realistic cetacean dive and migration cycles.

5. **Home Waters vs North Atlantic Transit Shipping:**
   - A blanket latitude gate (`if fleetState.centroid.lat > 45.0 then return false end`) blocks all surface shipping when scenarios start in Scotland (~55°N).
   - The North Atlantic is a heavily trafficked commercial sea route. Shipping should only be suppressed when the fleet is physically inside shallow, enclosed Scottish inner lochs (`lat > 54.0 and lon > -5.0`). Once the fleet sorties into the open Atlantic west of the Hebrides (`lon <= -5.0`), ambient shipping and fishing traffic can safely spawn in deep water (`depth <= -25m`).

### 27.18 Multi-Cluster Task Group Architecture, Forward MPA Reconnaissance & Radar-Agnostic Horizons

1. **The Single-Flagship Centroid Trap:**
   - In complex expeditionary naval campaigns (e.g. Falklands 2027), the player rarely sails as a monolithic formation. Forces typically divide into:
     - **Carrier Strike Group (CSG):** High-speed carrier screen conducting air superiority and strike operations.
     - **Amphibious Task Group (ATG):** Slower assault ships (LPD/LSD) and auxiliaries with dedicated frigate escorts.
     - **Detached Offshore Units:** Forward picket or offshore patrol vessels (e.g. `HMS Medway` off Falkland Sound).
   - If an ambient simulation engine anchors all spawning and culling to a single cached flagship GUID (`HMS Queen Elizabeth`), detached task groups operating 100–300 NM away receive zero traffic, zero false alarms, and zero biologics.
   - Even worse: any units spawned near detached groups are immediately culled on the next tick because their distance `d` to the carrier exceeds the cull threshold.
   - **The Multi-Cluster Solution:**
     - Scan in-memory descriptors to register distinct capital flagships (CSG and ATG) and any detached combatants separated by >40 NM.
     - Spawning engines randomly alternate between surface clusters, provisioning traffic and biologics around both CSG and ATG.
     - The culler evaluates distance via `MinDistToClusters(uLat, uLon, clusters)`: an ambient contact is preserved as long as it is near *any* player surface group or patrol aircraft.

2. **Forward Maritime Patrol Aircraft (MPA) Reconnaissance Spawning:**
   - When long-range maritime patrol aircraft (P-8A Poseidon, Protector UAV, Wedgetail) fly reconnaissance missions across the Atlantic, they operate hundreds of miles ahead of surface fleets.
   - If surface traffic is only spawned in a ring around surface ships, patrol aircraft fly over completely empty, artificial ocean.
   - **The Forward Cone Projection Pattern:**
     - Airborne MPAs (`condition == "Airborne"` and `altitude > 200 ft`) are registered as active operational focal points in `state.clusters`.
     - When an MPA is selected as the focal point, surface ships are spawned **45–70 NM ahead along its heading cone** ($\pm 60^\circ$).
     - As the aircraft flies forward at 350–450 kts, its maritime search radar sweeps naturally encounter merchant vessels and fishing trawlers along the ocean corridor.

3. **Radar-Agnostic vs Sensor-Adaptive Spawn Horizons:**
   - Attempting to widen surface ship spawn buffers from 60–85 NM out to 160–190 NM when long-range airborne radars are aloft creates unintended gameplay stalls:
     - At a standard cruising speed of 14 knots, a merchant ship spawned 180 NM away requires **~13 hours** to enter visual or shipboard radar horizons.
     - Ships spawned so far away are virtually never encountered by surface combatants (radar horizon 20–35 NM).
   - Ambient civilian maritime traffic exists on international shipping lanes independent of whether naval warships or aircraft are radiating or operating in EMCON (radar silent).
   - Standardizing spawn buffers to a fixed, radar-agnostic **45–75 NM** ensures consistent contact generation across both radar-active and radar-silent operational phases.

4. **Biologics Spatial Clumping (Inter-Pod Separation):**
   - Setting the anti-clumping exclusion radius between biologics pods to **16 NM** prevents false contacts from bunching up while allowing up to 15 pods to disperse naturally across active ASW screening sectors.

### 27.19 Native RTB Autopilot vs Waypoint Circling, Concurrent Domain Quota Spawning & Archipelagic Bathymetry

1. **The Aircraft Holding Pattern / Circling Failure Mode:**
   - In CMO, unassigned aircraft given manual plotted course waypoints (`course = { ... }`) enter holding patterns (circling in place at cruising altitude) once they reach the terminus of the plotted vector or if course recalculation stalls.
   - Assigning manual course waypoints conflicts with CMO's native recovery autopilot.
   - **The Native RTB Autopilot Solution:** Designate a physical recovery airfield as `homebase` (via `spawnParams.homebase = destGuid` and `ScenEdit_SetUnit({ guid = u.guid, homebase = destGuid, rtb = true })`, followed by `u:RTB(true)`), and do NOT pass any `course` waypoints table. CMO's native RTB autopilot takes complete command of the flight profile, establishing a direct great-circle transit to the recovery runway at cruise speed without loitering or circling.
   - **Gateway Airfield Non-Destructive Discovery:** Rather than creating new units, the engine performs non-destructive discovery across scenario sides (`Neutral`, `Civilian`, etc.) using exact names, ICAOs, and keywords, caching their GUIDs in memory and KVS (`NSAP_HUB_<icao>`). Airliners dynamically select only from confirmed existing scenario airfields.

2. **The 1-Unit-Per-Tick Cap Starvation Bottleneck:**
   - Throttling ambient spawners to 1 unit per 15-minute tick rotated across 3 categories (Air, Ship, Bio) yields only 1.33 units/hour per domain (32 units/day).
   - Because high-speed airliners travel 450 kts (reaching cull boundaries in 2–2.5 hours) and biologics have a finite dive lifespan (3 hours), despawns quickly equal spawns at ~3 Air, ~6 Ships, and ~4 Biologics (total ~13 units out of 75).
   - **Concurrent Domain Deficit Spawning:** Evaluating each domain independently each tick (`if airDeficit > 0 then SpawnAir() end`, `if shipDeficit > 0 then SpawnShip() end`, `if bioDeficit > 0 then SpawnBio() end`) up to `TotalLimit` allows up to 3 units per tick (~3.0 ms total execution). Populations reach full capacity (30 Air, 30 Ships, 15 Bio) within ~7.5 hours and automatically sustain their caps.
   - Increase biologic lifespan from 12 ticks (3 hours) to 24 ticks (6 hours) to prevent artificial population suppression before the 15-pod cap is achieved.

3. **Archipelagic Bathymetry & Regional Multi-Theater Anchoring (Falklands / HMS Medway):**
   - **The Depth Threshold Trap:** Testing candidate surface coordinates with `IsWaterLocation(lat, lon, -25)` rejects large swaths of navigable continental shelf waters (e.g., Falkland Sound, Berkeley Sound, Burdwood Bank) where water depth is -10m to -24m. Commercial trawlers and cargo ships have drafts of only 4–8m; checking `-10m` depth avoids false positive land rejections.
   - **Regional Cluster Detection:** Instead of relying strictly on case-sensitive name matches (e.g. `n:find("Medway", 1, true)`), scan for any player vessel with `u.latitude <= -40.0` or `n:lower():find("medway")`, registering it as a dedicated operational cluster (`group = "Falklands"`).
   - **Round-Robin Cluster Dispatch:** Rotating surface spawns round-robin across `fleetState.surfaceClusters` ensures that forward-deployed pickets (HMS Medway in the Falklands) and main strike groups (CSG in the North Atlantic) receive balanced, guaranteed traffic independent of fleet size or MPA patrols.

### 27.20 Name-Agnostic Geographic Distance-Based Fleet Clustering

1. **The Fragility of Name-Pattern Matching for Player Formations:**
   - In dynamic scenarios, relying on hardcoded name matches (e.g., looking for `"Queen Elizabeth"`, `"Lyme Bay"`, or `"Albion"`) to discover fleet formations fails under common player actions:
     - Players frequently rename ships or task groups (e.g., `"Amphibious Assault Group"`, `"Task Group 317.1"`, `"40 Commando Group"`).
     - When units are grouped in CMO, unit descriptors returned by `unitsBy("Ship")` or parent wrappers may return group titles rather than individual ship hull names.
     - Players can disband groups into individual unassigned hulls or merge multiple task forces.
     - Hardcoded name lists fail to detect custom task group configurations, causing entire fleets (such as the Amphibious Assault Group) to be completely ignored by ambient simulation engines.

2. **The Pure Distance-Partitioning Solution:**
   - Instead of checking names, cluster player ships purely by physical geographic proximity:
     - Establish a tactical formation radius (e.g., $D_\text{cluster} = 35\text{ NM}$).
     - Iterate through active player surface ships. If a ship is within $35\text{ NM}$ of an existing cluster, it is part of that same screen/formation.
     - If a ship is $> 35\text{ NM}$ away from all existing clusters, it dynamically instantiates a new operational cluster (up to a ceiling of $N=4$ clusters).
   - **Performance & Robustness:** In a scenario with 10–20 player ships, this requires fewer than 40 spherical distance calculations ($<0.05\text{ ms}$). It is 100% immune to ship renaming, fleet renaming, grouping, and disbanding.

### 27.21 DB3000 Database ID (DBID) Schema: Military vs. Civilian Ship Hulls

1. **The Sequential Low-ID Trap in DB3000 Ship Database:**
   - In CMO's DB3000 database (DB3K v519), low database IDs ($< 500$) in the `Ship` table do **not** represent generic civilian or merchant vessels.
   - Low IDs correspond to legacy military warships, combatants, and naval auxiliaries:
     - `Ship #488`: `M 340 Oksøy` (Norwegian Minehunter / MCMV)
     - `Ship #490`: `AOE 6 Supply` (US Navy Fast Combat Support Ship)
     - `Ship #491`: `M 350 Alta` (Norwegian Minesweeper)
     - `Ship #492`: `P 986 Hauk` (Missile Fast Attack Craft)
     - `Ship #493`: `DDG 168 Tachikaze` (Japanese Guided Missile Destroyer)
     - `Ship #496`: `RKR Admiral Nakhimov [Pr.1144.2 Orlan]` (Russian Nuclear-Powered Guided Missile Heavy Battlecruiser)
   - **The Failure Mode:** If scenario or script authors invent sequential placeholder IDs (e.g. `488..496`) expecting generic cargo/tanker ships, `ScenEdit_AddUnit` will spawn heavily armed naval combatants, missile destroyers, replenishment oilers, and nuclear battlecruisers under side `Neutral`. While the Lua script might assign them friendly display names (e.g., `"Ro-Ro Vehicle Carrier 423"`), CMO's tactical engine mounts their full military radar arrays, sonar suites, SAM launchers, and heavy cruise missiles.

2. **Authentic DB3000 Civilian & Merchant Ship DBIDs:**
   - Authentic civilian merchant hulls are distributed across higher DBID ranges:
     - **Container Carriers:** `#774` (Small Feeder 100 TEU), `#775` (Feeder 1,600 TEU), `#2027` (Feedermax 3,000 TEU), `#2028` (Panamax 4,500 TEU), `#2029` (New Panamax 13,500 TEU), `#2030` (Post Panamax 9,500 TEU).
     - **Dry Bulk Carriers:** `#773` (Handysize 35kt), `#1374` (Small Handysize 25kt), `#2023` (Handymax 45kt), `#2773` (Supramax 55kt), `#2774` (Panamax 75kt), `#2775` (Capesize 150kt).
     - **Tankers:** `#144` (General Purpose 20kt), `#145` (Medium Range 40kt), `#222` (LNG/LPG 18kt), `#339` (Large Range 1 75kt), `#275` (Large Range 2 150kt), `#259` (VLCC Crude 300kt), `#2022` (ULCC Crude 420kt).
     - **Ro-Ro & Ferries:** `#1599` (RO/RO 11.5kt), `#2034` (RO/RO 18kt), `#1055` (Atlantic Conveyor RO/RO), `#2025` (Ferry 1,900t).
     - **Fishing & Trawlers:** `#16` (Fishing Boat 23m), `#328` (Fishing Boat 35m), `#2357` (Trawler 800t), `#2358` (Factory Trawler 2,500t), `#2359` (Large Trawler 1,250t).
     - **Research & Offshore Supply:** `#3736` (`RRS Sir David Attenborough` Polar Research Vessel), `#1002` (Supply Vessel 2,900t), `#1317` (Supply Vessel 6,000t), `#2033` (Commercial Tugboat), `#4994` (`Saildrone Surveyor USV`).

3. **Subsurface Biologics & False Contacts:**
   - Marine biologics and false acoustic contacts reside in the `Submarine` database table:
     - Biologics: `#92` (`Biologic Baleen Whale`), `#355` (`Biologic Carnivorous Whale`), `#354` (`Biologic Fish School`), `#687` (`Biologic Shrimp Swarm - Med`), `#688` (`Biologic Shrimp Swarm - Lrg`).
     - False Contacts: `#93` (`False Contact - Small`), `#94` (`False Contact - Medium`), `#95` (`False Contact - Large`), `#653` (`False Contact - Magnetic`), `#654` (`False Contact - Wreck`).

4. **Commercial Airliners & Loadout Pairings:**
   - Civilian airliners in DB3K v519 must be paired with valid passenger transport loadouts to prevent weapons/sensors from being mounted:
     - `Airbus A.320-200`: Aircraft `#2548`, Loadout `#9954` (Passengers, 164x)
     - `Boeing 737-800`: Aircraft `#3970`, Loadout `#19902` (Passengers, 162x)
     - `Airbus A.330-200`: Aircraft `#2428`, Loadout `#9926` (Passengers, 293x)
     - `Boeing 777-300ER`: Aircraft `#3981`, Loadout `#19933` (Passenger, 386x)
     - `ATR-72-600`: Aircraft `#5499`, Loadout `#30083` (Passengers, 78x)

### 27.22 UI Presentation & Dual-Dialog Mitigation (WebView2 In-Page vs. Modal Popups)

1. **The Dual-Dialog Symptom:**
   - In rich interactive HTML interfaces (e.g., Carrier Task Force Selector, custom dynamic procurement menus), the client-side JavaScript (`executeLaunch()`) can immediately hide the configuration HUD/catalog and render the operational briefing/orders directly into a dedicated `<div id="orders-display">` inside the active WebView window.
   - If the Lua backend callback (`CTFS.ProcessOrder` or IPC handler) also calls:
     ```lua
     UI_CallAdvancedHTMLDialog("ROYAL NAVY FLEET OPERATIONAL ORDER", dispatchHTML, { "Acknowledge Orders" })
     ```
     CMO instantiates an independent second window titled `"Advanced Dialog"`, containing an identical replica of the briefing.
   - The user is faced with two simultaneous windows presenting identical text (the primary UI window that transformed into the orders, plus an overlay modal requiring dismissal).

2. **Resolution & Design Standard:**
   - **Single Unified Flow:** Rely on the in-page DOM update for immediate presentation, paired with `ScenEdit_SpecialMessage(playerSide, dispatchHTML)` to archive the briefing in the player's Message Log and play the standard radio chime.
   - **Omit Redundant Modals:** Do not invoke `UI_CallAdvancedHTMLDialog` on post-action callbacks if the triggering UI window already transitions into the post-action state.

### 27.23 Dynamic Mission Assignment Patterns & Opposing Force (OPFOR) Architecture Division

1. **Mission Assignment API & Idempotency:**
   - In CMO Lua, assigning a newly spawned unit to an existing mission is performed via `ScenEdit_AssignUnitToMission(unitGuidOrName, missionName)`.
   - **Best Practice Wrapper:** Always wrap `ScenEdit_AssignUnitToMission` in a `pcall()` block and verify unit existence via `ScenEdit_GetUnit` prior to spawning:
     ```lua
     local sub = ScenEdit_GetUnit({ side = "Argentina", name = "ARA Salta (Type 209)" })
     if not sub then
         sub = ScenEdit_AddUnit({
             type = "Submarine",
             side = "Argentina",
             dbid = 671,
             name = "ARA Salta (Type 209)",
             latitude = lat,
             longitude = lon
         })
     end
     if sub then
         pcall(function()
             ScenEdit_AssignUnitToMission(sub.guid or sub.name, "SUB PATROL 2")
         end)
     end
     ```
   - Wrapping in `pcall` ensures that if a mission has not yet been defined in the Scenario Editor during iterative testing, script execution does not abort.

2. **OPFOR Force Generation Architecture Division:**
   - **Category 1: Baseline Defenses (Day-0 Pre-Placed State):** Fixed airbase infrastructure, cratered runways, surface radar sites, and occupying garrison facilities should reside directly in the physical `.scen` scenario file. Pre-placing static entities eliminates Lua startup bloat, guarantees instant scenario loading, and preserves damage/magazine states.
   - **Category 2: Strategic Escalation Matrix (Mobilization Boons):** Belongs exclusively to **CTFS** (`ApplyArgentineBoons`). Governed by player delay points spent prior to sailing. Spawns strategic reinforcements (standing/escalation submarine patrols, high-readiness F-16 CAPs, minefield belts, SPYDER SAM batteries).
   - **Category 3: Tactical Landing & Combat Reactions (Ground War):** Belongs exclusively to **GCE** (`counter-offensive.lua`). Monitors player landings and zone control thresholds. Spawns tactical pop-up threats (RBS 70 NG MANPADS, camouflaged Exocet coastal SSMs, artillery/mortar emplacements, QRA strike flights) directly in contested sectors.
   - **Category 4: Mainland Strike Packages (Theater ASuW/Air Ops):** Staged from mainland airbases (Rio Grande, Rio Gallegos) via event-driven strike triggers or future FAA/ARA coordinators when UK naval units are detected.

### 27.24 Zero-Dependency Release Architecture: Developer Paths vs. Steam Workshop Distribution

1. **The Core Dilemma: Developer Filesystem vs. End-User Sandbox:**
   - During active development in external IDEs, scenario designers use `ScenEdit_RunScript("Development\\Global\\Falklands Systems\\...")` in CMO Event Actions. This provides instantaneous hot-reloading without copy-pasting scripts into the Scenario Editor after every code change.
   - However, **end-users downloading the scenario from Steam Workshop or community forums do NOT possess the author's local directory structure**. Any event or Special Action executing `ScenEdit_RunScript("Development\\...")` on a subscriber's PC returns `false` or fails silently, rendering custom engines, briefings, and UI dialogs entirely inoperative.

2. **The Three Pillars of Zero-Dependency Release Packaging:**
   - **Pillar 1: One-Time Inline Event Action Packaging:**
     - CMO `.scen` files are XML packages containing `<ScriptText>` tags within `<ScenarioEventAction>`.
     - Prior to releasing the `.scen` file, authors conduct a single inline packaging sweep: copy the entire contents of the `.lua` file and paste it directly into the Event Action / Special Action script editor.
     - Single-script subsystems (`OT/ot-tracker.lua`, `EGS/egs-report.lua`) execute only when triggered, eliminating external file I/O and background polling.
   - **Pillar 2: Embedded Fallback HTML Templates:**
     - Rich UI dialogs (`UI_CallAdvancedHTMLDialog` or modeless `ScenEdit_SpecialMessage`) may load external `.html` files (e.g., `ot_ui.html`, `egs_ui.html`) during development for fast CSS/JS iteration.
     - For release, the Lua script defines the complete HTML string inline (`OT.HTML_TEMPLATE = [==[ <!DOCTYPE html> ... ]==]`).
     - In standard CMO player mode, `io` is `nil` inside the Lua sandbox, so the script seamlessly falls back to the embedded template and renders from memory with zero external assets.
   - **Pillar 3: Self-Healing Special Action Scripts:**
     - Special Actions serialized into `.scen` files fail for subscribers if their `ScriptText` hardcodes a single local developer path.
     - In development, gate `Development\...` loader paths behind `FALKL_DEV_MODE`; for release, paste the complete standalone script inline into the Special Action:
       ```lua
       OT_NO_AUTORUN = true
       if ScenEdit_GetKeyValue("FALKL_DEV_MODE") ~= "false" then
           local candidates = {
               "Development\\Global\\Falklands Systems\\OT\\ot-tracker.lua",
               "Global\\Falklands Systems\\OT\\ot-tracker.lua",
               "Falklands Systems\\OT\\ot-tracker.lua"
           }
           for _, path in ipairs(candidates) do
               if ScenEdit_RunScript(path) then break end
           end
       end
       OT_NO_AUTORUN = false
       if OT and OT.Open then OT.Open() end
       ```

3. **Sandbox Lesson — External Companion Disk Export (`io == nil`):**
   - Standard CMO player installations run Lua inside a restricted sandbox where `io` is `nil`. Therefore, disk-writing companion architectures (e.g., polling an exported `.js` file from an external browser) **do not work for Steam Workshop end-users**.
   - Instead of external companion disk writes, use CMO's native modeless `ScenEdit_SpecialMessage(playerSide, htmlPayload)` window (which runs without pausing the clock and can be dragged to a second monitor when floating Special Messages are enabled) backed by an embedded `HTML_TEMPLATE`.

4. **The `FALKL_DEV_MODE = 'false'` Workshop Simulation Firewall:**
   - Setting `ScenEdit_SetKeyValue("FALKL_DEV_MODE", "false")` in the CMO console acts as a master simulation gate that completely cuts off all disk access to `Development\...` directories.
   - When active (`FALKL_DEV_MODE = "false"`):
     - `CTFS` (`ReadLocalFile`) and `OT` (`ReadLocalFile`) strictly omit all local `Development\` and absolute paths from their candidate file searches, forcing immediate fallback to their internal embedded HTML templates (`CTFS.HTML_TEMPLATE`, `OT.HTML_TEMPLATE`).
     - `OT` conceals `hidden` objectives and omits `[DEV]` KVS key tags so the UI reflects the true player view.
     - `REE` (`master-ticker.lua`) suppresses loading external media files (`ree-media-data.lua`) from disk.
   - **Operational Benefit:** The scenario designer can verify with 100% fidelity how a Steam Workshop subscriber will experience the scenario (testing zero-dependency UI rendering, Special Actions, and inline logic) while keeping all development files intact on their system.











---

## 28. `sideObj:unitsBy("Aircraft", nil, nil)` Callsign Trap & Per-GUID Role Cache

### 28.1 Callsign vs `classname` in `unitsBy("Aircraft", nil, nil)` Descriptors
- `sideObj:unitsBy("Aircraft", nil, nil)` returns lightweight descriptors `{ name = "...", guid = "..." }` where `desc.name` is the **unit callsign** (e.g., `"MASTADON #1"`, `"MANATEE 1"`, `"AJAX #1"`, `"ROOSTER #1"`), **NOT** `u.classname` (`"CH-148 Cyclone [H-92]"`, `"Merlin HM.2"`, `"Camcopter S-100 UAV"`, `"European MALE RPAS"`).
- Filtering solely on `desc.name` keywords silently misses 100% of shipboard ASW helicopters and UAVs whose callsigns do not contain their platform name.
- Conversely, calling `ScenEdit_GetUnit({ guid = desc.guid })` on 100+ parked land/carrier tactical fighters, tankers, and transports every tick wastes C# interop overhead.

### 28.2 Per-GUID DBID/Classname Role Cache Pattern
1. Maintain a module-level `aircraftRoleCache[guid] = role` table (`"MPA_ASW"`, `"MPA"`, `"ASW"`, `"RECON"`, or `"IGNORE"`).
2. On first sight of an aircraft GUID (or after scenario reload), call `ScenEdit_GetUnit({ guid = desc.guid })` **once**, classify by exact `u.dbid` table lookup first (with `(u.classname .. " " .. u.name):lower()` keyword fallback), and store the role in `aircraftRoleCache[guid]`.
3. On every subsequent tick, any GUID cached as `"IGNORE"` (e.g., parked fighters, tankers, transports) is skipped immediately with **zero** `ScenEdit_GetUnit` calls (`0.00 ms`).
4. Prune dead/removed GUIDs from `aircraftRoleCache` at the end of the scan loop using a `seenAirGuids` set.

---

## 29. Additional CMO Lua API Schema Notes (`CMO__Unit` & `ScenEdit_AddSpecialAction`)

1. **`CMO__Unit` has no `.isDestroyed` property:**
   - Accessing `unit.isDestroyed` evaluates to `nil` (falsy) and triggers Lua Diagnostics `undefined-field`.
   - When a unit is destroyed in CMO, `ScenEdit_GetUnit({ guid = ... })` (or `{ side = ..., name = ... }`) returns `nil`. For partial/catastrophic hull damage checks on still-existing units, inspect `unit.damage.dp` against `unit.damage.startDp` (note lowercase `startdp` vs `startDp` depending on build; guard both).
2. **`ScenEdit_AddSpecialAction` field naming:**
   - Per `CMO_Intellisense` (`CMO__SpecialActionUpdate`), the action name/selector field is **`ActionNameOrID`** (not `ActionName`), alongside `side`, `description`, `isActive`, `isRepeatable`, and `ScriptText`.
3. **Campaign Key-Value Store (`forCampaign`) & `print()` 1-Argument Root Cause (Corrected):**
   - **Verified via `Command.exe` (`Bv1.10 - Build 1900.24`) .NET reflection and `Logs\LuaHistory_2026-12-01.txt` (lines 2502–2509):**
     - All four KeyStore methods on `Command_Core.Lua.LuaSandBox` genuinely expose and accept the optional `Boolean forCampaign = False` parameter:
       - `String LUA_ScenEdit_SetKeyValue(String key, Object value, Boolean forCampaign = False)`
       - `String LUA_ScenEdit_GetKeyValue(String key, Boolean forCampaign = False)`
       - `Boolean LUA_ScenEdit_ClearKeyValue(String key, Boolean forCampaign = False)`
       - `LuaTable LUA_ScenEdit_GetKeyStore(Boolean forCampaign = False)`
     - **Why `Invalid arguments to method call` occurred on line 2 of the console test:** CMO binds Lua `print` directly to `Command_Core.Lua.LuaSandBox.LUA_ScenEdit_Print(Object obj)` — a **single-argument** method (NOT varargs). Calling `print("Campaign store:", ScenEdit_GetKeyValue("TEST_CAMP_KEY", true))` passes **2 arguments to `print`**, which causes NLua to throw `ERROR: [string "Console"]:2:  Invalid arguments to method call` on `print`, **not** on `ScenEdit_GetKeyValue`.
     - **Rule:** Always concatenate into a single argument when calling `print(...)` in CMO (e.g., `print("Campaign store: " .. tostring(ScenEdit_GetKeyValue("TEST_CAMP_KEY", true)))`).
   - Outside an active `.campaign`, `ScenEdit_SetKeyValue(key, value, true)` returns `"Not in campaign mode"`.

---

## 30. CMO Campaign Engine, Steam Workshop Distribution Constraints & Campaign Key-Value Store (`forCampaign = true`)

### 30.1 Steam Workshop Compatibility & Packaging Architecture
Verified via .NET reflection of `Command.exe` (`Bv1.10 - Build 1900.24`) and comparison against live subscribed Workshop items in `steamapps\workshop\content\1076160\`:

1. **No Native `.campaign` Upload Support in CMO Editor:**
   - `Command.MainForm` exposes only `TSMI_PublishToSteam` $\rightarrow$ `Command.SteamPublishScenarioForm` (**"Publish Scenario to Steam Workshop"**).
   - `Command.CampaignEditorWindow` has **no** Steam Workshop publish button or integration.
   - `Command.SteamWorkshop+SteamWorkshopScenario` (`Name`, `Description`, `PreviewFilePath`, `ScenFileName`, `Tags`, `WorkingDirectory`) stages and uploads **only the single active `.scen` file plus its `attachments/<GUID>/` folders** (confirmed by comparing local `Scenarios\OmaKamppis\` release folders against downloaded Steam Workshop items `3690301374` and `3797374945`).
2. **No Steam Workshop Integration in the Campaigns Menu:**
   - `Command.CampaignPlayWindow` (launched from `StartGame.Button_Campaign`) has only 2 tabs (`TabPage1` / `TabPage2`: Start New Campaign / Resume Campaign Save) and scans `<CMO>\Scenarios\` via `Command_Core.Campaign.GetCampaignsInFolder(String theFolder, List<Campaign> theList)`. It has **no** Steam Workshop tab.
   - `Command.LoadScenario` ("Start New Scenario") has 3 tabs (`TabPage1`, `TabPage2`, `TabPage3`), where `TabPage3` surfaces Workshop items directly from `...\steamapps\workshop\content\1076160\<id>\`. CMO does **not** copy subscribed `.scen` files into `<CMO>\Scenarios\Steam Workshop\` (that folder only contains `attachments\PlaceHolder`).
3. **Distribution Reality for Campaigns:**
   - **True `.campaign` with automatic `forCampaign = true` persistence:** Must be distributed as a `.zip`/archive (e.g., Matrix Games Forums *Mods and Scenarios* or external download) extracted into `<CMO>\Scenarios\<CampaignFolder>\`. Even if multi-file folders were uploaded via SteamCMD, CMO's Campaigns browser will not discover `.campaign` files inside `steamapps\workshop\content\1076160\`; players would have to copy them manually into `<CMO>\Scenarios\`.
   - **100% Steam Workshop Native Distribution:** Individual `.scen` files can be published to Steam Workshop and grouped into a **Steam Workshop Collection**, but because players launch them individually via `LoadScenario` (`InCampaignMode == false`), `ScenEdit_SetKeyValue(..., true)` returns `"Not in campaign mode"`. Cross-mission persistence in a pure Workshop release requires an explicit player-transfer mechanism (e.g., an encrypted/compact copy-paste state code via `ScenEdit_InputBox` / HTML dialog) rather than `forCampaign = true` or fragile `io.open` disk files.

---

### 30.2 Campaign Editor, `.campaign` XML Schema & Runtime Lifecycle

#### 1. `Command.CampaignEditorWindow` Controls & Workflow
Opened via `MainForm.TSMI_Campaign` (*Create New* or *Load From File*):
- `TSB_AddScenario` / `TSB_AddAttachment`: Add `.scen` missions or ordered campaign attachments (`CampaignItemType.ScenarioRecord = 0`, `CampaignItemType.AttachmentRecord = 1`).
- `TSB_MoveUp` / `TSB_MoveDown` / `TSB_RemoveSelected`: Reorder or delete items in `DGV_CampaignItems`.
- `TSTB_PassScore` + `TSL_SetScore`: Set the integer `PassScore` required to unlock the next scenario when the current scenario ends. Zero and **negative** `PassScore` values are valid and used in official campaigns (e.g., *Kashmir Fire* `-20`, *The Silent Service* `-50`, *Tides of War* `0`/`1`).
- `TSB_Description` / `TSB_CampaignEnding`: Set intro and victory ending text. Both support inline HTML (including `<link rel="stylesheet" href="...css" />`) or `[LOADDOC]relative_path.html[/LOADDOC]` (stored in the campaign folder).
- `ChangeScenID`: Regenerates/updates the `<ID>` GUID for a scenario entry.
- `TSB_Save`: Saves `<CampaignName>.campaign` in the campaign directory. A matching `<CampaignName>.png` (**`280 × 135 px` PNG**, verified across all official campaigns) in the same folder acts as the campaign banner.

#### 2. `.campaign` XML Schema
Verified across stock campaigns (`Chains Of War.campaign`, `Northern Inferno.campaign`, `Tides of War.campaign`, `kamppis.campaign`):
```xml
<?xml version="1.0" encoding="utf-8"?>
<Campaign>
    <ID>guid-for-campaign</ID>
    <Name>Campaign Title</Name>
    <Description>[LOADDOC]Intro.html[/LOADDOC]</Description>
    <EndingText>[LOADDOC]CampaignEnd.html[/LOADDOC]</EndingText>
    <Items>
        <Attachment>
            <Name>Local Video: Intro.wmv</Name>
            <ID>attachment-guid</ID>
        </Attachment>
        <Scenario>
            <Name>Scenario 1 Display Name</Name>
            <ID>scenario-1-guid</ID>
            <File>1. Scenario One.scen</File>
            <PassScore>500</PassScore>
        </Scenario>
        <Scenario>
            <Name>Scenario 2 Display Name</Name>
            <ID>scenario-2-guid</ID>
            <File>2. Scenario Two.scen</File>
            <PassScore>750</PassScore>
        </Scenario>
    </Items>
</Campaign>
```

#### 3. Supported `ScenAttachmentObject+AttachmentObjectType` Enum Values
| Enum Member | Value | Notes |
| :--- | :---: | :--- |
| `MapOverlay_SingleImage` | `0` | Single-image map overlay |
| `MapOverlay_Tiles` | `1` | Tiled map overlay |
| `Audio` | `2` | Audio asset |
| `LocalVideo` | `3` | Inter-mission `.wmv` / `.mp4` cutscene (used in *Northern Inferno*) |
| `LuaScript` | `4` | Bundled Lua script (`ScenEdit_UseAttachment`) |
| `Inst` | `5` | Facility/unit import template |
| `localSound` | `6` | Local sound effect |
| `localHTML` | `7` | Local HTML asset / briefing image |

- **Attachment Packaging (`AttachmentRepoManager` & `desc.xml`):** `AttachmentRepoManager.MoveAttachmentsToLocalRepo` and `PackageScenarioForDistribution` bundle attachments into `<scenFolder>\attachments\<GUID>\` (or `AttachmentRepo\<GUID>\`) alongside a `desc.xml` manifest:
  ```xml
  <?xml version="1.0" encoding="utf-8"?>
  <Attachment>
      <Type>7</Type>
      <Desc>Local HTML: samranges2.png</Desc>
      <HFN>samranges2.png</HFN>
  </Attachment>
  ```

#### 4. Duplicate Scenario GUID Trap (Critical Editor Pitfall)
- When creating Scenario 2 by opening Scenario 1 and choosing **Save As**, CMO preserves the original scenario's internal `<ID>` GUID.
- `Command_Core.Campaign.GetScenarioRecord(String ScenarioGUID)` and `Campaign.UpdateHistory(...)` match scenarios in `<Items>` by `<ID>` GUID. If two `.scen` entries share the same `<ID>` (observed in `Scenarios\OmaKamppis\kamppis.campaign`), progression, `PassScore` lookup (`GetCampaignScenarioPassScore`), and history tracking collide.
- **Fix:** Always click **`ChangeScenID`** in `CampaignEditorWindow` (or assign a fresh GUID) after cloning a `.scen` via *Save As*.

#### 5. Runtime Campaign Saves & History Files
When playing a campaign (`Command.CampaignPlayWindow` $\rightarrow$ `Command.CampaignScenarioWindow`):
- CMO assigns a unique `CampaignSessionID` GUID for that playthrough.
- Intermediate checkpoints and end-of-mission saves are written in the campaign folder as `<CampaignSessionID>.save` (or `<CampaignSessionID>_YYYYMMDD_HHMMSS.save`).
- `Campaign.UpdateHistory(theFileName, theCampaign, CurrentScenario)` writes `<CampaignSessionID>.xml` tracking completed missions:
  ```xml
  <Campaign>
    <ID>...</ID>
    <Name>...</Name>
    <Scenarios>
      <Scenario>
        <Name>...</Name>
        <FileName>...</FileName>
        <ID>...</ID>
        <Score>600</Score>
        <PassScore>500</PassScore>
        <CompletedOn>01/04/2026 0.00.00</CompletedOn>
      </Scenario>
    </Scenarios>
  </Campaign>
  ```
- **Linear Progression Model:** `.campaign` progression is strictly linear from item to item gated by `Score >= PassScore` (`CampaignEnd` displays `EndingText` after the final scenario). Dynamic campaign "branching" or force carry-over is implemented inside Scenario 2+ startup Lua by reading `forCampaign = true` state written during Scenario 1+.

---

### 30.3 Campaign Key-Value Store (`forCampaign = true`) Internals & Best Practices

#### 1. Engine Storage Architecture (`Command_Core.Scenario` & `Command_Core.Campaign`)
CMO maintains **two separate XML-serialized KeyStores** on `Command_Core.Scenario`:
- **`Scenario.LuaXml`** (`forCampaign = false`, default): Scenario-local store. Saved inside the `.scen` / `.save` file and wiped when advancing to the next scenario in a campaign.
- **`Scenario.LuaXmlPassed`** (`forCampaign = true`): Campaign-wide store. Handed off across scenarios via `Command_Core.Campaign.LuaXml` and `Command.CampaignScenarioWindow.LuaXml` when transitioning between missions in an active campaign.

#### 2. Complete Lua API (`Command_Core.Lua.LuaSandBox` & `VP_GetScenario()`)
```lua
-- Write / update (values are stored as strings; numbers convert via tostring)
local status = ScenEdit_SetKeyValue(key, value, forCampaign) -- returns "saved", nil, or "Not in campaign mode"

-- Read (returns string value, or "" empty string if missing)
local val = ScenEdit_GetKeyValue(key, forCampaign)

-- Clear single key (or pass "" to wipe ALL keys in that store!)
local ok = ScenEdit_ClearKeyValue(key, forCampaign)

-- Dump entire store as a Lua table { [key] = valueString }
local tbl = ScenEdit_GetKeyStore(forCampaign)
```
Scenario campaign context properties via `local scen = VP_GetScenario()`:
- `scen.InCampaignMode` (`Boolean`): `true` when loaded through a `.campaign` session (or a `.save` originating from one); `false` in standalone mode.
- `scen.CampaignID` (`String`): Campaign GUID.
- `scen.CampaignSessionID` (`String`): Current playthrough session GUID.
- `scen.CampaignScore` (`Int32`): Cumulative campaign score.
- `scen.GameMode` (`Byte`): `0 = SinglePlayer`, `1 = MultiPlayer`, `2 = ScenEdit`, `3 = MultiplayerScenEdit`, `4 = MonteCarlo`.

#### 3. Key Naming, Value Types & Pitfalls
- **XML Element Rules:** Keys are serialized as XML element tags. Use alphanumeric characters plus `_`, `-`, `.`; must start with a letter; **no spaces**; **never start with `xml` or `XML`**; case-sensitive.
- **String Coercion & Empty-String Trap:** Missing keys return `""` (empty string), which is **truthy in Lua** (`if ScenEdit_GetKeyValue("X", true) then` is always true!). Always compare explicitly (`val ~= ""`) or wrap with `tonumber(val)`.
- **Clear-All Hazard:** Calling `ScenEdit_ClearKeyValue("", true)` or `ScenEdit_ClearKeyValue("", false)` clears **every** key in that store.
- **Single-Arg `print()` Trap:** Always format/concatenate into 1 string before calling `print(...)`.

#### 4. Defensive Multi-Mission Patterns
1. **Standalone vs. Campaign Guard:** Always check `VP_GetScenario().InCampaignMode` before writing/reading campaign keys so the `.scen` can be tested standalone without `"Not in campaign mode"` issues:
   ```lua
   local function SetCampKey(k, v)
       local s = VP_GetScenario()
       if s and s.InCampaignMode then
           return ScenEdit_SetKeyValue(k, tostring(v), true)
       end
       return ScenEdit_SetKeyValue(k, tostring(v), false)
   end
   ```
2. **One-Shot Import Guard in Scenario 2+:** Never rely solely on `Scenario is Loaded` (`IsRepeatable = true`) without a **scenario-local** (`forCampaign = false`) import guard, or reloading a mid-scenario save will re-delete sunk ships or re-apply battle damage:
   ```lua
   if ScenEdit_GetKeyValue("C28_SCEN2_IMPORTED", false) ~= "true" then
       -- Read forCampaign = true state and delete/damage/restock units once
       ApplyCampaignCarryOver()
       ScenEdit_SetKeyValue("C28_SCEN2_IMPORTED", "true", false)
   end
   ```
3. **Continuous Snapshotting (Not Just End-of-Scenario):** Write losses, hull damage %, and magazine/VLS expenditures to `forCampaign = true` keys on `Unit Destroyed` events, a periodic ticker, **and** scenario completion so a premature end or `ScenEdit_EndScenario()` never loses state.
4. **Re-Forwarding Across 3+ Missions:** On Scenario 2 startup, after reading `forCampaign = true` keys from Scenario 1, explicitly re-write cumulative state back via `ScenEdit_SetKeyValue(k, v, true)` so Scenario 3+ is guaranteed to inherit cumulative history even if a scenario only modifies a subset of keys.
5. **Testing `forCampaign = true` in the Scenario Editor:** Create a minimal `.campaign` file, launch it from the **Campaigns** menu, save the game (`.save`), and open that `.save` in **Scenario Editor** mode — the loaded session retains `InCampaignMode = true`, `CampaignID`, and `CampaignSessionID`, allowing interactive Lua Console testing of `forCampaign = true` calls.

---

### 30.4 Live-Verified WebView2 Outbound HTTPS $\rightarrow$ Lua Cloud Persistence Pattern
Verified on live Commercial CMO (`Bv1.10 - Build 1900.24`) via `UI_CallAdvancedHTMLDialog`:
1. **Outbound HTTPS `fetch()` Allowed from `NavigateToString` (`Origin: null`):**
   - Embedded WebView2 inside `Command.AdvancedDialog` permits live `fetch("https://...")` requests to CORS-enabled HTTPS APIs (`Access-Control-Allow-Origin: *`).
   - Note: `NavigateToString` runs under an opaque origin (`Origin: null`), so `localStorage`/`IndexedDB` throw `SecurityError` and `OPTIONS` preflight/CORS headers (`Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods`, `Access-Control-Allow-Headers: Content-Type`) are mandatory on the server.
2. **Literal Single-Quote Wrapping in `return_table`:**
   - When JS writes URI-encoded JSON to `<input type="hidden" name="cloud_payload">` and `<input type="hidden" name="sync_ok" value="true">`, `UI_CallAdvancedHTMLDialog` returns values wrapped in **literal single quotes** (e.g., `sync_ok = "'true'"`, `cloud_payload = "'%7B...%7D'"`).
   - Always strip outer single quotes before `UrlDecode` and `JSON.parse`:
     ```lua
     local function CleanDialogField(v)
         if not v then return "" end
         return tostring(v):gsub("^'", ""):gsub("'$", "")
     end
     ```
3. **Steam Workshop Cloud-Campaign Architecture:**
   - Enables standalone `.scen` Steam Workshop releases to share campaign state (losses, damage, ammo, scores) via Firebase Cloud Functions / Realtime DB or Cloudflare Workers without `.campaign` files, external `.lua` files, or `io.open`.
   - **No silent background HTTP:** Commercial CMO Lua has no headless HTTP/socket API (`Command.CommandSteam` does not expose SteamID to Lua), and `UI_CallAdvancedHTMLDialog` is modal/pausing. Track intra-mission state in scenario-local `ScenEdit_SetKeyValue(..., false)` and sync via two player-initiated modals: **End-of-Mission AAR Upload** (`POST`) and **Start-of-Mission HQ Sync** (`GET` via random Campaign Code or Callsign+PIN), with an offline copy-paste transfer-code fallback.
4. **Live-Verified HTTPS Redirect & Input Scraping (Option 1A):**
   - Verified on live Commercial CMO (`Bv1.10 - Build 1900.24`): calling `window.location.replace("https://...")` inside `UI_CallAdvancedHTMLDialog` navigates WebView2 from `NavigateToString` (`Origin: null`) to a real first-party HTTPS origin (tested with `https://httpbin.org/forms/post`, returning `pressed=OK` and `custname='PEtri'`).
   - `Command.AdvancedDialog` still scrapes `<input>` elements from the navigated HTTPS page back into `return_table` (still wrapped in literal single quotes `'...'`).
   - **Architectural Unlock:** Hosted sync UIs on Firebase Hosting gain full unpartitioned first-party `localStorage`/`IndexedDB` (persisted in `<CMO>\WebView Caches\EBWebView\` across separate `.scen` files and CMO restarts), same-origin API calls, and UI hotfixes without re-uploading `.scen` files. Pass Lua $\rightarrow$ HTTPS page data via the URL `#hash` fragment (not sent to HTTP servers; avoids Chromium cross-site `window.name` clearing).


---

## 31. Bulk Side Clearing (`ScenEdit_DeleteUnit`) & Emptied-Group CTD Quirk (Build 1900.24)

### 1. Observed Crash Mechanism
When bulk-deleting all units on a side in CMO (observed on Build `1900.24`), deleting member `Facility` (or `Ship`) units *before* their parent `Group` objects leaves emptied/zombie `Group` wrappers with zero members and a null `LeadElement`:
* **Single-Unit Airbases (`Spain`, 0 Groups):** Deleting `Aircraft` → `Facility` → `Group` succeeded (`292` aircraft, `53` facilities, `0` groups, `remaining=0`).
* **Multi-Unit Airbases (`Algeria`, 11 Airbase Groups):** Deleting `324` `Aircraft` and `340` `Facility` units (including all `229` member facilities of the 11 airbase groups) succeeded, and **CMO crashed immediately to desktop upon entering the `"Group"` deletion pass** while querying/deleting the now-emptied groups with `ScenEdit_DeleteUnit({ guid = grpGuid }, true)` on a stale `sideObj`.

### 2. Root Causes
1. **Deleting Group Members Individually Leaves Zombie Groups:** Removing every member of a multi-unit airbase or naval group does not cleanly purge the group entry before subsequent Lua calls, leaving `LeadElement = null` inside `Command_Core`.
2. **Stale `sideObj` Across Bulk Deletions:** Holding a single `VP_GetSide(...)` wrapper across hundreds of deletions and then calling `sideObj:unitsBy("Group")` operates against mutated internal collections.
3. **`includeMembers = true` on Non-Groups / Emptied Groups:** Calling the 2-argument form `ScenEdit_DeleteUnit({ guid = guid }, true)` on already-emptied groups (or non-group units) triggers an unhandled native/.NET exception inside `Command_Core` that bypasses Lua `pcall`.

### 3. Safe Canonical Side-Clearing Pattern
Always delete **`Aircraft` first**, then **intact `Group` objects with `includeMembers = true`**, then remaining standalone **`Ship` / `Submarine` / `Satellite` / `Facility`** units using the 1-argument `ScenEdit_DeleteUnit({ guid = guid })`, **re-fetching `VP_GetSide(...)` at the start of every pass**, and never calling `ScenEdit_DeleteUnit` on a `Group` in any fallback sweep:

```lua
local DELETE_ORDER = {
    { unitType = "Aircraft",  includeMembers = false },
    { unitType = "Group",     includeMembers = true  },
    { unitType = "Ship",      includeMembers = false },
    { unitType = "Submarine", includeMembers = false },
    { unitType = "Satellite", includeMembers = false },
    { unitType = "Facility",  includeMembers = false },
}

for _, pass in ipairs(DELETE_ORDER) do
    local sideObj = VP_GetSide({ side = TARGET_SIDE }) -- Re-fetch every pass
    local list = (sideObj and sideObj:unitsBy(pass.unitType)) or {}
    for _, u in ipairs(list) do
        if pass.includeMembers then
            ScenEdit_DeleteUnit({ guid = u.guid }, true)
        else
            ScenEdit_DeleteUnit({ guid = u.guid })
        end
    end
end
```

---

## 32. Offline Terrain & Coastline Validation via `GIS\Terrain\SRTM30Plus\*.bgd`

### 1. Problem
`ScenEdit_AddUnit` aborts placement with:
* `"This point appears to be underwater. Placement aborted!"` when placing land facilities near harbors/lagoons/peninsulas (even if Google Maps shows coastal dockland, because CMO evaluates ~30 arc-second ≈ 0.5 NM cells).
* `"You cannot place a ship overland!"` when placing ships/submarines within ~0.5–2 NM of rugged coastlines, headlands, or small islands.

### 2. Binary Grid Format (`*.bgd`)
CMO stores global elevation/bathymetry tiles in `GIS\Terrain\SRTM30Plus\*.bgd` (MapWindow Binary Grid Data):
* **Header:** `558` bytes total. The first `48` bytes unpack as little-endian `<iiddddii`:
  * `ncols` (`int32`, typically `4800`)
  * `nrows` (`int32`, typically `6000` or `5400`)
  * `dx`, `dy` (`double`, `0.008333333333333333` deg = 30 arc-seconds)
  * `xllcenter`, `yllcenter` (`double`, center of SW pixel, e.g., `-20 + dx/2`, `-10 + dy/2` in `w20n40.bgd`)
  * `dataType` (`int32`, `1` = 32-bit signed integer meters), `nodata` (`int32`)
* **Raster Payload:** Starts at byte `fileSize - (ncols * nrows * 4)` (`558`), stored **north-to-south (row 0 = northernmost)** as little-endian `int32` elevations in meters (`>= 0` = land, `< 0` = water/bathymetry).

### 3. Python Lookup Helper
```python
class BGD:
    def __init__(self, path):
        self.f = open(path, "rb")
        self.ncols, self.nrows, self.dx, self.dy, self.xll, self.yll, *_ = struct.unpack("<iiddddii", self.f.read(48))
        self.hdr_size = os.path.getsize(path) - (self.ncols * self.nrows * 4)

    def elev(self, lat, lon):
        col = int(round((lon - self.xll) / self.dx))
        row = self.nrows - 1 - int(round((lat - self.yll) / self.dy))
        self.f.seek(self.hdr_size + (row * self.ncols + col) * 4)
        return struct.unpack("<i", self.f.read(4))[0]
```
* **Placement Rules Verified Against CMO:**
  * Land facilities (and every `COMPACT_OFFSETS` point + 1-cell margin): require `min_elev > 0` m.
  * Water-placeable piers/docks: require `elev < 0` m.
  * Ships & submarines: require `elev < 0` m, 3×3 neighborhood `max_elev < 0` m, and distance `>= 3.0 NM` from any cell with `elev >= 0` m (and `elev <= -50` m for submerged submarines).

---

## 33. DB3K Loadout Weapon Chain & Aviation Magazine Filtering

### 1. Correct DB3K Join Path (`DataLoadoutWeapons` -> `DataWeaponRecord` -> `DataWeapon`)
In `DB3K_519.db3`, **`DataLoadoutWeapons.ComponentID` does NOT point directly to `DataWeapon.ID`** — it points to **`DataWeaponRecord.ID`**:
```sql
SELECT dw.ID, dw.Name, dw.Type, dwr.DefaultLoad, dlw.Optional
FROM DataLoadoutWeapons dlw
JOIN DataWeaponRecord dwr ON dwr.ID = dlw.ComponentID
JOIN DataWeapon dw        ON dw.ID  = dwr.ComponentID
WHERE dlw.ID = <loadout_id>;
```
Using `dlw.ComponentID = dw.ID` directly yields bogus/unrelated weapons! Always join through `DataWeaponRecord`, and check `dw.Type IN (3001, 3002, 3003, 3004)` so required **targeting/FLIR/recon/datalink/EW pods (`3001`), drop/conformal tanks (`3002`/`3004`), and buddy stores (`3003`)** are stocked alongside missiles/bombs — CMO will block rearming a loadout if any non-optional store or pod is missing from the base/ship magazine.

### 2. Shipboard `AviationMagazine` Caveat (`1298 Yu-7 [External Tubes]`)
In `DataMagazine`, Chinese-designed frigates/corvettes (e.g., C28A `2976` and Type 056A `4977`) mark `1298 Yu-7 [External Tubes]` (`Capacity = 12`) with `AviationMagazine = 1`.
* **Never trust `m.isaviationmagazine` alone** when provisioning embarked helicopter magazines, or `ScenEdit_AddWeaponToUnitMagazine` may pick the 12-slot torpedo tube magazine instead of the `10,000`-capacity `1302 Helicopter Magazine`.
* Filter explicitly by verified aviation magazine DBID (`{ 1185, 1375, 1302, 342, 1371, 1504, 1612, 212 }`) or `capacity >= 1000`.

### 3. Composite Airbase Bunker Provisioning (`unitlist`, `mag_guid` & `rawget` Sandbox Limit)
* **`rawget` is `nil` in CMO's Lua Sandbox:** Calling `rawget(...)` inside CMO throws `attempt to call a nil value (global 'rawget')`. Furthermore, `unit.magazines[i]` uses lowercase `mag_guid` at runtime even though `CMO_Intellisense` stubs `mag_GUID`.
* **Sandbox-Safe & LuaLS-Clean Pattern:** Read untyped or differently-cased wrapper properties via a `pcall` helper:
  ```lua
  local function SafeField(tbl, key)
      if tbl == nil then return nil end
      local ok, val = pcall(function() return tbl[key] end)
      if ok then return val end
      return nil
  end
  ```
  Then resolve `mGuid = SafeField(m, "mag_guid") or SafeField(m, "mag_GUID")` and `memberGuids = SafeField(u, "unitlist") or (u.group and SafeField(u.group, "unitlist"))` (falling back to `sideObj:unitsBy("Facility")` matching `u.group.name == baseName`), and distribute `(targetQty - existingQty)` evenly across all member Ammo Bunkers (`325`/`322`).


---

## 34. Campaign Statistics (`side.losses`, `side.expenditures`), Scenario Metadata & Endgame Sequencing

When building After-Action Reports (AARs) and end-of-campaign debrief dashboards (such as EGS), CMO exposes aggregate combat ledgers directly on `LuaWrapper_Side` and `LuaWrapper_Scenario` with zero mid-game polling cost.

### 34.1 `side.losses` and `side.expenditures` Read-Only Tables

Querying `local s = VP_GetSide({ side = "UK" })` exposes two read-only array tables maintained natively by the engine:

| Property | Return Schema | Description |
| :--- | :--- | :--- |
| `s.losses` | `{ { type, dbid, name, number }, ... }` | Cumulative losses incurred by the side to date, grouped by DB3000 class. |
| `s.expenditures` | `{ { type, dbid, name, number }, ... }` | Cumulative weapons, countermeasures, and expendable stores (e.g., missiles, bombs, chaff, sonobuoys) used by the side to date. |

Companion scenario/custom helpers:
- `ScenEdit_AddCustomLoss(side, table)` — Injects a custom loss record into the side's native loss ledger.
- `VP_GetScenario():ResetLossExp()` — Clears all recorded losses and expenditures (useful during editor test resets; see `reset-score-and-losses.lua`).
- `VP_GetScenario():ResetScore()` — Resets scenario side scores and scoring logs.

#### Defensive Type Normalization & Diagnostic Probe
Across different CMO patch branches and wrapper builds, `entry.type` in `losses` / `expenditures` may be serialized either as a descriptive string (`"Aircraft"`, `"Ship"`, `"Submarine"`, `"Facility"`, `"Weapon"`) or as a numeric engine enum, and empty ledgers may return `{}` or `nil`. Always read defensively via `pcall` and normalize `entry.type`, and verify on the target CMO build using this console diagnostic snippet:

```lua
-- Console Probe: Verify live side.losses / side.expenditures & unit.damage schema
local function NormalizeEntryType(t)
    if type(t) == "string" then return t end
    local enumMap = { [0] = "Aircraft", [1] = "Ship", [2] = "Submarine", [3] = "Facility", [4] = "Weapon" }
    return enumMap[tonumber(t)] or tostring(t or "Unknown")
end

for _, sName in ipairs({ "UK", "Argentina" }) do
    local ok, s = pcall(VP_GetSide, { side = sName })
    if ok and s then
        print("=== SIDE: " .. sName .. " | Score: " .. tostring(ScenEdit_GetScore(sName)) .. " ===")
        for _, loss in ipairs(type(s.losses) == "table" and s.losses or {}) do
            print(string.format("  LOSS | rawType=%s (%s) | dbid=%s | name=%s | num=%s",
                tostring(loss.type), NormalizeEntryType(loss.type), tostring(loss.dbid), tostring(loss.name), tostring(loss.number)))
        end
        for _, exp in ipairs(type(s.expenditures) == "table" and s.expenditures or {}) do
            print(string.format("  EXP  | rawType=%s (%s) | dbid=%s | name=%s | num=%s",
                tostring(exp.type), NormalizeEntryType(exp.type), tostring(exp.dbid), tostring(exp.name), tostring(exp.number)))
        end
    end
end
```

### 34.2 Native Limitations Requiring Event-Driven KVS Tracking

1. **Class-Level Aggregation Only:** `side.losses` summarizes losses by DB3000 class (`dbid`, `name`, `number`). It does **not** preserve individual hull names (e.g., *HMS Daring* vs *HMS Dragon*), exact Zulu timestamps, or killer attribution. For named casualty rosters and battle timelines, attach a lightweight `Unit is Destroyed` trigger (`ScenEdit_UnitX()`) to append notable losses to the Key-Value Store.
2. **Scripted Deletions Do Not Pollute `side.losses`:** Units removed cleanly via `ScenEdit_DeleteUnit(...)` (such as GCE ground-unit infiltration in `GCE/consumption.lua` or NSAP ambient traffic culling in `NSAP/nsap-engine.lua`) are **not** counted as combat losses in `side.losses`. Conversely, if an abstracted system consumes units cleanly, any summary metrics for those consumed units must be stored explicitly in KVS.

### 34.3 Scenario Metadata & Surviving Fleet Battle Damage Assessment (BDA)

- **Scenario Wrapper (`VP_GetScenario()`):** Exposes `scen.Title` (string), `scen.StartTime` (string), and `scen.Duration` (`days:hours:minutes:seconds` string), complementing `ScenEdit_CurrentTime()` and `ScenEdit_GetScore(side)`.
- **Verified `unit.damage` Read Properties:** In CMO's `LuaWrapper_ActiveUnit`, `unit.damage` exposes:
  - `dp_percent_now`: Accumulated **damage percentage** (`0` = intact / 100% hull integrity, `100` = destroyed; hull integrity is `100 - dp_percent_now`).
  - `startdp` and `dp`: Maximum baseline DP and current accumulated DP (fallback `(dp / startdp) * 100` if `dp_percent_now` is nil).
  - `fires` and `flood`: String states — intact vessels report `"NoFire"` and `"NoFlooding"` respectively (see `defend-luzon-reference-library.lua` lines 13864–13873).
- **Live Endgame Fleet BDA:** To build a ship-by-ship status roster at campaign end without background polling, enumerate live surviving ships and submarines once via `side:unitsBy("Ship", nil, nil)` and `side:unitsBy("Submarine", nil, nil)` (always passing all 3 arguments per §27.12), fetch each hull via `ScenEdit_GetUnit({ guid = desc.guid })`, and inspect `unit.damage`. Optionally pairing live hulls with a lightweight `Unit is Destroyed` KVS log filtered to `Ship` and `Submarine` (`EGS_LOSS_LOG`) recovers sunk ship names without needing an init snapshot.

### 34.4 Endgame Modal Sequencing (`UI_CallAdvancedHTMLDialog` Before `ScenEdit_EndScenario`)

- **Critical Ordering Rule:** Always present the interactive HTML After-Action Report via `UI_CallAdvancedHTMLDialog(title, html, buttons)` **before** invoking `ScenEdit_EndScenario()`.
- Calling `ScenEdit_EndScenario()` transitions CMO out of active simulation state and immediately ends/locks the scenario session, which can interrupt or prevent interactive modal review and custom button handling.
- Presenting the modal AAR first pauses the simulation clock, guarantees full multi-tab review (per §11.2 / §11.4), and lets the player confirm scenario conclusion (`pressed == "Conclude Campaign & End Scenario"`) before `ScenEdit_EndScenario()` executes — or safely return to the map for post-action inspection if they click `"Return to Map"` or close via `[X]`.

---

## 35. Contact Type Strings (`CMO__Contact.type`) & Helicopter NOE Altitude Control

### 35.1 `CMO__Contact.type` / `.typed` vs. `CMO__Unit.type`

`ScenEdit_GetContacts(side)` returns `CMO__Contact` wrappers whose `.type` strings come from CMO's `ContactType` enum—**not** `UnitType` strings (`"Ship"`, `"Aircraft"`, `"Facility"`, `"Submarine"`):

- Verified live console values & `CMO_FuncAndClasses.lua` mappings:
  - Ground/Base contacts: `"Fixed Facility"` (`typed = 7`), `"Mobile"` (mobile ground units), `"AirBase"` (`typed = 19`), `"Naval Base"` (`typed = 20`)
  - Naval/Sub contacts: `"Surface"` (`typed = 2`), `"Subsurface"` (`typed = 3`)
  - Air/Weapon contacts: `"Air"` (`typed = 0`), `"Missile"` / `"GuidedWeapon"` / `"Weapon"` (`typed = 1`)
- **Substring ordering pitfall:** `"AirBase"` contains `"Air"` and `"Naval Base"` has naval wording, so any normalizer checking substrings MUST test `"facility"`, `"mobile"`, `"base"`, `"airfield"`, `"land"` **before** `"air"` or `"surface"` (`"subsurface"` before `"surface"`), with numeric `c.typed` fallback. Filtering `normType ~= "Weapon"` also prevents reactive mission generators from launching strikes at in-flight rockets or missiles.

### 35.2 Nap-of-the-Earth (NOE) Altitude Control via Patrol Missions

- In `CMO_FuncAndClasses.lua`, `CMO__StrikeMission` does not expose `TransitAltitudeAircraft` / `AttackAltitudeAircraft` / `*TerrainFollowingAircraft`, whereas `CMO__PatrolMission` (`ScenEdit_AddMission(side, name, "Patrol", { type = "land", zone = rpNames })` + `ScenEdit_SetMission(...)`) exposes all six:
  - `TransitAltitudeAircraft` (meters AGL/MSL or preset), `TransitTerrainFollowingAircraft = true`
  - `StationAltitudeAircraft`, `StationTerrainFollowingAircraft = true`
  - `AttackAltitudeAircraft`, `AttackTerrainFollowingAircraft = true`
- For low-altitude attack helicopters (`AH-64E`, `Mi-28NE`, `Mi-24`), spawning a localized 4-RP `"Patrol"` (`type = "land"`, e.g. `10 NM` box, `30 m` AGL terrain-following) forces nap-of-the-earth transit, station, and attack routing under long-range SAM radar horizons while avoiding mixed fixed-wing/helo altitude overrides.

### 35.3 Clean-Start & Pre-Release Reset APIs

Verified in `CMO_FuncAndClasses.lua` (`L314`, `L317`, `L3143`):
- **`Tool_ResetMessageLog(true)`** — Clears the in-game CMO Message Log window (Lua equivalent of `Ctrl+M` / *Game -> Clear Message Log*). Returns `boolean`.
- **`VP_GetScenario():ResetLossExp()`** — Resets losses and weapon expenditures across **all** sides cleanly.
- **`VP_GetScenario():ResetScore()`** — Resets scores across **all** sides cleanly.
- Both `releasemode.lua` (`v2`) and `devmode.lua` (`v2`) invoke these after resetting subsystem state so test runs and Steam Workshop releases begin with zero leftover losses, scores, or init log clutter.

### 35.4 Side-Transfer Behavior (`ScenEdit_SetUnitSide` & Editor Side Change) and `u.hostFacility` vs `u.base`

Verified live during `Entre Dos Tierras` `Spain` ↔ `Spain NPC` split testing (`split-units.md`):

- **Moving a parent Ship/Airbase does NOT move embarked/hosted children:** Reassigning a carrier, LPD, frigate, submarine, or airbase to another side in the Scenario Editor UI (or via `ScenEdit_SetUnitSide`) leaves all hosted aircraft, embarked boats (`RHIB`/`LCM`), and docked ROVs inside `u.hostedUnits` / `u.embarkedUnits` still owned by the **original** side (`Spain` kept `Aircraft=263`, `32` boats, `12` ROVs while `Spain NPC` reported `Aircraft=0` even though `L-61` had `ac=16, boats=7` and `Morón AB` had `ac=45`). Children must be explicitly queried via `u.hostedUnits` / `u.embarkedUnits` and transferred individually.
- **`u.hostFacility` is NOT the parent Ship/Airbase unit:** On a parked/docked aircraft or boat, `u.hostFacility` points to the internal Hangar/Dock sub-component (e.g. `Hangar (8x Very Large Aircraft (26.1-75m))`), whereas `u.base` points to the actual parent Airbase or Ship unit wrapper (`u.base.guid` / `u.base.name`). Passing `u.hostFacility.guid` to `ScenEdit_HostUnitToParent` fails — always use `u.hostFacility ~= nil` strictly as a boolean "is docked/parked" check and pass `u.base.guid` (or parent unit GUID from `hostedUnits`/`embarkedUnits`) to `ScenEdit_HostUnitToParent`.
- **Composite/Grouped Airbase Zombie-`Group` Trap (`u.base.side == oldSide`):** Aircraft hosted at a grouped airbase have `u.base` bound to the **Airbase `Group` wrapper** (`type == "Group"`), whereas shipboard aircraft have `u.base` bound directly to the **`Ship` hull** (`type == "Ship"` — immune even when the ship belongs to a Task Group). Transferring member facilities individually dissolves the old-side `Group` into an orphaned zombie `Group` on `fromSide`. Even after transferring the aircraft to `toSide`, `u.hostFacility` stays non-nil while `u.base` remains glued to the zombie `fromSide` `Group` GUID, graying out all Air Ops operational buttons (`Launch individually`, `Ready / Arm`, `Assign to mission`) and blanking `Loadout Details`.
- **`ScenEdit_SetUnit({ base = ... })` Silently No-Ops on Parked Aircraft (Verified Live):** Calling `ScenEdit_SetUnit({ guid = ac.guid, base = newGroupGuid })` on a parked aircraft with a stale cross-side `Group` `.base` returns `ok=true` without modifying `.base`. Only **`ScenEdit_HostUnitToParent({ HostedUnitNameOrID = ac.guid, SelectedHostNameOrID = newGroupGuid })`** rebinds `.base` to the rebuilt `toSide` Group GUID—and preserves `condition = "Parked"`, `readytime = 0`, and hangar hosting cleanly. Reserve `ScenEdit_SetUnit({ base = ... })` for airborne/underway units.
- **`ScenEdit_SetUnitSide` drops old-side Groups and requires `side`:** Passing `ScenEdit_SetUnitSide({ side = curSide, guid = ..., newside = ... })` (per `CMO__SideDescription`, where `side` is required by LuaLS) breaks old-side group membership (`GCE Dédalo`, MCM groups, composite bases) and can clear `.base` on airborne flights. Safe multi-domain side transfer pattern:
  1. Snapshot all units, `group.name`, `group.lead`, `isHosted`, `u.base` (`guid`, `name`, `type`), and recursive `hostedUnits`/`embarkedUnits` before any transfer.
  2. Transfer host platforms (`Facility` → `Ship` → `Submarine`) before `Aircraft` / docked boats / ROVs.
  3. Rebuild unhosted groups (`ScenEdit_SetUnit({ guid = ..., group = groupName })`) with the original group lead assigned first, recording each rebuilt group's new `toSide` GUID (`u.group.guid`) by group name.
  4. Re-host any parked/docked child (`isHosted`) whose `hostFacility == nil`, `base == nil`, or `base.side ~= toSide` via `ScenEdit_HostUnitToParent` pointing at the rebuilt `toSide` Group GUID (or `parentGuid` for single-unit hosts). For airborne/underway units with missing or stale `.base`, restore via `ScenEdit_SetUnit({ guid = ..., base = resolvedParentGuid })`. Run a final straggler sweep on `fromSide`.

### 35.5 NLua `userdata` Wrappers on `ScenEdit_UnitY()` and Trigger Objects

- **The Pitfall:** In CMO's NLua runtime (observed live on Bv1.10 / Build 1900.27 during `Entre Dos Tierras` 4-hour playtesting), `ScenEdit_UnitY()` (and its nested `.unit` property, as well as `VP_GetSides()` entries) can return **NLua `.NET userdata` wrappers** whose `type(v)` evaluates to **`"userdata"`**, NOT `"table"`.
- **Exact Failure Mode:** Guarding killer attribution with `if type(uY) == "table" then ...` silently fails in Lua even when a Spanish `Mk54 LHT` torpedo destroys `022 Akram Pacha`, causing killer attribution to fall back to `'unknown' (nil)` and blocking side posture reactions.
- **The Fix:** Always define and use an `IsObject(v)` helper before indexing CMO event wrappers or side list entries:
  ```lua
  local function IsObject(v)
      local t = type(v)
      return t == "table" or t == "userdata"
  end

  local uY = ScenEdit_UnitY and ScenEdit_UnitY() or (UnitY and UnitY()) or nil
  local killerObj = nil
  if IsObject(uY) then
      local nested = SafeField(uY, "unit", nil)
      killerObj = IsObject(nested) and nested or uY
  end
  ```

### 35.6 Submarine LACM (`3M-14`) Runway WRA Defaults & `ScenEdit_SetDoctrineWRA`

- **The Pitfall:** In DB3000 (`v519+`), submarine-launched land-attack cruise missiles such as **`SS-N-30 [3M14TE Klub]` (`DBID 3272`)** and **`SS-N-30A Sagaris [3M14 Kalibr]` (`DBID 2713`)** default in mission/side WRA to **`Do Not Use`** (`0`) against runway-class target types: `Runway_Facility_Unspecified` (`5200`), `Runway` (`5201`), `Runway_Grade_Taxiway` (`5202`), `Runway_Access_Point` (`5203`), and `Air_Base_Single_Unit_Airfield` (`5801`).
- **Symptom:** Even with `WCS Land = WEAPONS FREE` on the Land Strike mission and missiles loaded in torpedo tubes, submarines hold fire (`Automatic fire is NOT allowed, Weapon Release Authorization (WRA) says Do not use weapon against this target type`), while UI Weapon Allocation shows `1x can FIRE (manual weapon allocation)`.
- **The Fix:** Explicitly unlock those `TargetTypeWRA` codes (`5200`–`5203`, `5801`) on the strike mission via `ScenEdit_SetDoctrineWRA` with the 4-element ordered array `{ qty_salvo, shooter_salvo, firing_range, self_defense }`:
  ```lua
  for _, wDbid in ipairs({ 3272, 2713 }) do
      for _, tType in ipairs({ 5200, 5201, 5202, 5203, 5801 }) do
          ScenEdit_SetDoctrineWRA(
              { side = "Algeria", mission = "ALG SUB STRIKE 1", weapon_dbid = wDbid, target_type = tType },
              { 2, "max", "max", "inherit" }
          )
      end
  end
  ```

### 35.7 Dynamic Strike Missions (`StrikeAutoPlanner`), ATGM UCAVs, & `ScenEdit_SpecialMessage` Observer Isolation

- **CMO Strike Auto-Planner & Composite-Airbase Ghost Flightplan Spam (`StrikeAutoPlanner`):**
  - **CRITICAL WARNING (`StrikeAutoPlanner = false` = Pre-Generated Only):** In CMO Bv1.10+ (Build 1900.27), `StrikeAutoPlanner = false` corresponds to checking **"Use pre-generated flightplans only (no auto-generation by Mission AI)"**. NEVER set `StrikeAutoPlanner = false` on dynamic Lua `Strike` missions unless flightplans have been manually pre-generated, or aircraft will never launch! Leave `StrikeAutoPlanner` enabled/unset (`true` default) so Mission AI generates flightplans automatically.
  - **Composite-Airbase Ghost Flightplan Spam:** On strikes flying out of composite airbases (e.g., `ALG BASE STRIKE 1` from Mecheria AB, `OMG_ALGERI_LAND_03` from Bousfer, `OMG_ALGERI_WAVE_04` from Laghouat/Tindouf), CMO Bv1.10 frequently logs `"The flightpan for aircraft ... is set to land at a unit that no longer exists"` at takeoff and spams `"Flight ... has one or more flightplan errors that prevents it from taking off!"` every simulation minute even **while the flights are already airborne** (`Flight Rouge38`, `Flight Sword57`, `Bousfer Su-30MKA #17-#18`, `Laghouat Su-34ME #5-#8`, `Tindouf Su-30MKA #13-#14` all departed and flew normally).
  - **Fix for Slow ATGM UCAVs:** Fixed-wing ATGM UCAVs (`Orion-E`, `CH-5`, `Wing Loong II`) should use a localized `Patrol` (`type = "Land"`) 4-RP box (`CreateUcavLandPatrolAndAssign`) rather than a `Strike` mission, avoiding Strike planner stalls completely.
- **Exclude ARM/`SEAD` Loadouts From Non-Emitter `GROUND_STRIKE` Targets:**
  - Never draft `SEAD`-only ARM loadouts (e.g., `Su-35S` with `Kh-31PD ARM`) onto `GROUND_STRIKE` missions targeting non-radar structures like composite AirBases (`OMG_ALGERI_LAND_03`). CMO immediately rejects launch with `"cannot launch! Reason: No contacts can be engaged by the available weapons ... (Weapon Release Authorization - Target Type)"`. Gate `{ "STRIKE", "SEAD" }` behind `isSamOrRadar` so non-emitter strikes draft `{ "STRIKE" }` only.
- **Isolate `"UCAV"` Role From `"STRIKE"`:**
  - Never give ATGM UCAVs or attack helicopters dual `roles = { "UCAV", "STRIKE" }`. If `"STRIKE"` is included, any fallback call `DraftUnitsForRole(inv, { "STRIKE", "SEAD" }, ...)` silently drafts UCAVs anyway, bypassing `UcavMaxRangeNM` caps and `isBaseTarget` exclusions and mixing 120 kt drones into Mach 2 fast-jet strikes. Keep UCAVs solely on `"UCAV"` and draft manned `"STRIKE"` packages separately.
- **`ScenEdit_SpecialMessage("playerside", ...)` Pauses Hands-Off Observer Runs:**
  - Calling `ScenEdit_SpecialMessage("playerside", html)` routes to whichever side the editor/player is currently viewing (such as `"Nature"` during hands-off soak tests), popping up and pausing simulation playback.
  - **The Fix:** When `DWE_CONFIG.PlayerSide` is configured explicitly (e.g., `"Spain"`), send `ScenEdit_SpecialMessage(playerSide, html)` with NO fallback to `"playerside"`.

### 35.8 Benchmarking Findings: Lua Overhead, Biologics & `DevMode`/`DWE` Confounder (`perf-profiler.lua`)

- **Controlled 20-Sim-Minute A/B Benchmarks (`Entre dos Tierras`, CMO Bv1.10 Build 1900.27, ~1,900 units):**
  - **Direct Lua CPU across all 5 subsystems (`MAD v11`, `OMG v19`, `NSAP v19`, `ESC v36`, `DWE v7`):** Only **`2.86–3.67 s`** total over `140–179 s` wall time (`~1.8–2.1%` of runtime). Lua script execution is negligible.
  - **Biologics Test (`DevMode` event OFF on both runs):** Run 9 (`0` biologics, `Sub=23`) took **`144 s` (`8.3x`)** vs Run 13 (`8` biologics, `Sub=31`) **`140 s` (`8.6x`)** — proving `0` vs `8` biologics in a 20-min window caused **no measurable slowdown** (the earlier Run 9 vs Run 7/10 gap came from a hidden `DevMode` confounder).
  - **The Real `+28 s` (`+20%`) Confounder (`T+1s` `devmode.lua` / `releasemode.lua` Sequence — SOLVED):**
    - Every run where `"DevMode"` fired at `T+1s` (Runs 7, 8, 10, 12) took **`166–179 s` (avg `170.3 s`, `7.0x`)**, whereas steady-state runs with `"DevMode"` OFF (Runs 9, 13, 14, 15) averaged **`143.0 s` (`8.4x`)**.
    - Isolated component tests (`"DevMode"` OFF):
      - `MAD.Reset()` (IADS/OECM): **`146 s` (`8.2x`)** — cleared.
      - `DWE.Reset(); DWE.Init()` (Rain `3–7 mm/h`, Clouds `0.2–0.5`, 3 CEZ polygons): **`96 s` (`12.5x`, `Wpn=9`)** — cleared.
      - **`NSAP.Cleanup(); NSAP.Init()` (28 fresh ships + 14 air + 3 bio spawned):** **`159 s` (`7.5x`, `42 s` in `0–5m` vs `30 s` baseline)** — **confirmed primary cause (`+16 s`, `+12 s` in `0–5m` alone)** due to simultaneous C# A\* maritime pathfinding around coastlines/NFZs and fresh contact classification of 45 new Neutral/Nature units. The remaining `~11 s` in `"DevMode"` ON runs is the live `T+1s` reset running inside the timed window plus brief modal-close delay.
    - This `NSAP` re-seed hit is strictly a **one-time `T+1s` startup burst**, not an ongoing steady-state drag.
  - **Benchmarking Discipline:** Always verify `devmode` / `releasemode` one-shot `T+1s` events match identical states across every A/B run (and verify the exact event Description in Editor, e.g., `"DevMode"` vs `"EVT_DevMode"`), otherwise an accidental mismatch introduces a `~20%` systematic shift.

### 35.9 Cargo 2.0 Lua API Mechanics (`createUnitCargo`, `unit.cargo`, Naming & Container Proxies)

Verified live against **CMO Build v1.10 / DB3K v519** on `Zaragoza AB (Ala 15 / Ala 31)`:

- **`unit:createUnitCargo(type, dbid, customname)` Verified Type Enum:**
  | `type` | DB Table | Honors `customname`? | Live Probe Notes |
  | :---: | :--- | :---: | :--- |
  | `1` | `DataMount` | **No** | Uses DB name (e.g., `dbid=4186` → `'Generic Cargo (1 ton)'`, `mass=1, area=1, pax=0`). |
  | `2` | `DataGroundUnit` | **Yes** | Real `mass`/`area`/`pax` (e.g., `dbid=3` `AAVP-7A1` → `29.1t, 25.9638 m²`). |
  | `3` | `DataFacility` | **Yes** | Real `mass`/`area`/`pax` (e.g., `dbid=4186` `SAM Sec` → `0.9t, 1.44 m², pax=9, paradrop=True`). |
  | `4` | `DataContainer` | **No** | e.g., `dbid=1` `ISO 10ft Container` (`1.2t, 7.314 m²`). `.name` is read-only (`Property set method not found`), `ScenEdit_SetUnit` throws a `.NET exception`, and container userdata has **no** nested `c.cargo` or `c:createUnitCargo(...)` method. |
  | `5, 7, 8` | *(unused / invalid)* | — | Return `nil` on `dbid=1`. |
  | `6` | `DataAircraft` | **Yes** | Reports `mass=0, area=0, pax=0` (aircraft cargo entry). |

- **`unit.cargo` Structure Quirk (Do NOT iterate `unit.cargo` directly as items!):**
  - `unit.cargo` is an **array of host wrapper tables**, NOT a flat list of cargo items. For a single-unit host like an airbase or ship:
    - `unit.cargo[1]` is a snapshot table with the host's own `name` and `guid` (mutating `unit.cargo[1].name` only mutates the Lua copy, NOT the unit!).
    - `unit.cargo[1].cargo` holds the actual array of `{ name, guid, dbid, ... }` cargo items.
  - To inspect or delete safely:
    ```lua
    local list = (u.cargo and u.cargo[1] and u.cargo[1].cargo) or {}
    for _, entry in ipairs(list) do
        local obj = u:getUnitCargo(entry.guid) -- live CMO__CargoItem userdata
        u:deleteUnitCargo(entry.guid)
    end
    ```
  - **Note on `print()`:** CMO's `print()` accepts **only one argument**; passing multiple comma-separated arguments raises `Invalid arguments to method call`. Always concatenate with `..` or `string.format(...)`.

- **`ScenEdit_UpdateUnitCargo` for Mounts:**
  - `ScenEdit_UpdateUnitCargo({ guid = u.guid, mode = "add_cargo", cargo = { { qty, mountDbid } } })` works cleanly for `DataMount` items (e.g., `3595` `Mistral III MANPADS`, `3674` `Mistral III ATLAS`, `2884` `Infantry Section`), and `mode = "remove_cargo"` removes them.

- **Narrative ISO 10ft Container Proxy Pattern:**
  - Because `type = 4` (`ISO 10ft Container`) ignores `customname`, cannot be renamed after creation, and cannot nest items via Lua, use **`type = 2`, `dbid = 326` (`Generic Pickup Truck`: `5.0t, 7.87 m², 1 crew`)** with `customname = "ISO 10ft: <Narrative Label>"`!
  - Fits realistically inside **A.400M Atlas [T.23]** (`Cargo, 37t / 70 m² / 24 crew` → 4–7 containers per sortie) and **A-15 Cantabria** (`3,900t / 800 m² / 12 crew` → up to 12 containers because `Cargo_Crew = 12` is the binding cap).
  - **Composite Group Quirk:** Calling `unit:createUnitCargo(...)` on a Composite Group (e.g., `Base Naval de Rota`) throws a `.NET exception`. Always target a single-unit airfield, a specific member facility, or the ship itself (e.g., `A-15 Cantabria`).
