# Project Guidelines & Memory Instructions

## Knowledge Preservation & Reference Files Rule

**MANDATORY INSTRUCTION**:
Whenever you learn, discover, or reverse-engineer anything new during any task or troubleshooting step in this workspace:
1. **Always document the findings** in one of the files under:
   `d:\SteamLibrary\steamapps\common\Command - Modern Operations\Lua\Development\Global\Falklands Systems\Reference files\`
2. **Choose the appropriate reference file**:
   - `cmo-engine-mechanics-reference.md`: Engine internals, Lua API quirks, database tables/schema, mount/VLS mechanics, magazine handling, SpecialMessage/MsgBox behavior, assembly/runtime mechanics.
   - `dbids.md`: Specific database IDs (DBIDs) for weapons, ships, aircraft, mounts, facilities.
   - `GUIDs.md`: Scenario entity GUIDs, reference points, and triggers.
   - `Design document.md`: Scenario architecture, event flows, scoring, and higher-level system design.
3. **If no suitable file exists**, create a new, well-named Markdown reference file in that folder (e.g., `Reference files/<topic>-reference.md`).
4. **Be thorough**: Include code examples, schema tables, edge cases, workarounds, and exact failure modes.
5. **KISS principle**:  Keep it simple stupid. Do not over-engineer or add unnecessary complication.
6. **Its okay to ask**: When in doubt user prefers Agent asks the user for opinion or clarification of intent.

## CMO API & Intellisense Verification Rule

**MANDATORY INSTRUCTION**:
Before using any CMO Lua function, parameter name, return field, or wrapper property in any script or console snippet:
1. **Always verify it actually exists** in the workspace intellisense reference:
   `d:\SteamLibrary\steamapps\common\Command - Modern Operations\Lua\Development\CMO_Intellisense\library\CMO_FuncAndClasses.lua`
2. **Cross-check known engine quirks** in `CMO-DEV\9. Reference Files\cmo-engine-mechanics-reference.md` (e.g., stripped globals like `load`/`rawget`, stub arrays like `sideObj.standardzones` needing `getstandardzone(guid)`, or parameters that behave differently between `ScenEdit_AddUnit` and `ScenEdit_SetUnit`).
3. **Never assume or guess** undocumented parameter or field names (such as `homebase` instead of `base` on `ScenEdit_SetUnit`, or `.airborne` instead of `.condition`/`.hostFacility`/`.isOperating`).


