# SEVEN SEALS — D-01 FOLDERSYNC SAFETY PLAN
**Date:** 2026-12-14  
**Target Environment:** Google Drive <-> Android FolderSync <-> Godot 4.7.2-stable (Samsung Galaxy S20 FE)

## 1. Active Production Source of Truth (`scripts/world/`)
Every active `.gd` file in `scripts/world/` now has **exactly one** copy in Google Drive:
- `scripts/world/chenar_village_world.gd` (`87,726` bytes — Stages 1–7 + Fix Pack 2 + s8)
- `scripts/world/ssne_terrain_zoning_kit.gd` (`19,862` bytes — v3 splatmap + repeat_disable)
- `scripts/world/ssne_zagros_atmosphere_polish_kit.gd` (`10,475` bytes — Fix Pack 1 soft radial halos & smoke)
- `scripts/world/ssne_zagros_ground_details_kit.gd` (`29,982` bytes — v3 terraced heightmap + cloud shadows)

## 2. Archive & Backup Policy (Outside Active Script Directories)
- All dated backups and archived duplicates from Operation D-01 live exclusively in:
  `docs/project_audit/d01_backup_archive_20261214/`
- Historical `.bak_*` files remaining in `scripts/world/` and `scripts/character/` have non-`.gd` extensions so Godot ignores them and FolderSync will not overwrite active `.gd` scripts; however, they should be relocated to an external archive folder in a future scheduled hygiene pass (not deleted).

## 3. FolderSync Operating Rules (Zero Overwrite Risk)
1. **Always close Godot completely** on Android before running FolderSync so `.godot/` caches and open script buffers do not clash.
2. **Never upload a new `.gd` file to Drive before renaming or moving the previous `.gd` file** (Google Drive permits duplicate filenames in the same folder, which breaks deterministic FolderSync).
3. **Never create Google Docs (`.tmp_gdoc` / `.gdoc_unused`) inside `scripts/` or `scenes/`.**
4. **Sync Direction:** Use Drive -> Local one-way sync after AI-assisted Drive updates, or verify conflict resolution is set to preserve newest only when no duplicate filenames exist.
