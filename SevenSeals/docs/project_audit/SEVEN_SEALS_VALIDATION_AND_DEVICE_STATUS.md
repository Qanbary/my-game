# SEVEN SEALS — VALIDATION, TESTING & ANDROID DEVICE STATUS
**Audit Date:** 2026-12-14  
**Target Device:** Samsung Galaxy S20 FE (Android, OpenGL ES 3.0 / `gl_compatibility`)

| Test / Validation Type | Target Version | Evidence | Independently Confirmed? | Current Status |
| :--- | :--- | :--- | :--- | :--- |
| **Static GDScript & Shader Audit** | `persis_3d_vertical_slice.gd` (v2), `ssne_3d_modular_equipment.gd` (v2), `chenar_village_world.gd` (s8), `ssne_zagros_terrace_masonry_kit.gd` (v5) | Python regex/AST & ES 3.0 (`dFdx`/`dFdy`) checks run in this session. | **YES (Confirmed)** | **PASSED** |
| **Godot 4.7.2 Boot & Chenar Village Runtime** | `chenar_village.tscn` (s7/s8) on Android | 10 real gameplay screenshots provided by owner on 2026-12-14. | **YES (Confirmed)** | **PASSED** (with 3 polish fixes applied in s8) |
| **Persis 3D Vertical Slice (v2) Runtime** | `scenes/world/persis_3d_vertical_slice.tscn` | Not yet launched on physical Galaxy S20 FE. | **NO** | **PENDING DEVICE TEST** |
| **22-Socket Modular Equipment Runtime** | `ssne_3d_modular_equipment.gd` (v2) | Statically validated; not yet visually verified on device. | **NO** | **PENDING DEVICE TEST** |
| **Server Automated & Live Tests** | `Server/main.py` (M8) | Reported as passed in `docs/TRACEABILITY_MATRIX.md`. | **NO (Reported Only)** | **LOCAL ONLY / PUBLIC DEPLOY PENDING** |
| **Save Schema & Migration Tests** | `SSNEPlayerState` | Documented in `M14_SAVE_MIGRATION_AND_ONLINE_SYNC_SPEC.md`. | **NO** | **NOT VERIFIED** |
| **7-Region End-to-End Playthrough** | Book I Chapters 1–8 | Not tested end-to-end on device after 3D visual reset. | **NO** | **NOT VERIFIED** |

## What Remains Untested on Samsung Galaxy S20 FE
1. Launching and playing `scenes/world/persis_3d_vertical_slice.tscn` (v2) in landscape and portrait.
2. Live attachment/detachment of all 22 modular 3D equipment sockets + Drawn/Sheathed weapon toggle + Equipment Inspection close-up camera.
3. Frame-rate stability of `persis_3d_vertical_slice.tscn` and `chenar_village.tscn` (s8) under sustained mobile play.
4. Verification that FolderSync does not pull duplicate `chenar_village_world.gd` / `ssne_terrain_zoning_kit.gd` files from Google Drive.
