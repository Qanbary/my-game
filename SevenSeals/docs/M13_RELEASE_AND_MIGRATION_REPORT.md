# M13 — Release & Save Migration Report

## Backups Created Before M13
- `SevenSeals_Backup_Pre_M13_Client_2026-12-09.zip` (90 files, 293,016 bytes — archived in `SevenSeals_Archives`)
- `SevenSeals_Backup_Pre_M13_Server_2026-12-09.zip` (14 files, 46,537 bytes — archived in `SevenSeals_Archives`)

## Save Migration (`SAVE_VERSION` 3 → 4)
- `player_state_service.gd` bumps `SAVE_VERSION` from `3` to `4` with non-destructive `v1/v2/v3 → v4` migration in `_migrate_save_dict()`.
- `SSNEWorldSim.deserialize_state()` safely falls back to seeded M13 defaults when loading older v1–v3 saves without erasing any player, quest, inventory, or M12 discovery progress.

## Verification Summary
- **VERIFIED**: `m13_living_world_data.json` referential integrity (0 errors across all regions, factions, and canonical items).
- **VERIFIED**: Static GDScript autoload & symbol verification across all modified/new client scripts (0 errors).
- **VERIFIED**: Live Server M13 Integration Test Suite (`Server/tests/test_m13_living_world.py` — 6/6 PASS).
- **VERIFIED**: Live Server M8 Regression Test Suite (`Server/tests/test_m8_persistent_world.py` — 7/7 PASS).
- **NOT_VERIFIED**: On-device Android execution in Godot 4.7.2-stable after FolderSync.
