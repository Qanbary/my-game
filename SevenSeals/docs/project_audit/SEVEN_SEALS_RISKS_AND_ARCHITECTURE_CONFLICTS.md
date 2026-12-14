# SEVEN SEALS — TECHNICAL RISKS & ARCHITECTURAL CONFLICTS
**Audit Date:** 2026-12-14

| Severity | Risk / Conflict | Evidence | Practical Consequence |
| :--- | :--- | :--- | :--- |
| **CRITICAL** | **Duplicate Active Filenames in Google Drive (`scripts/world/`)** | Drive currently holds 3 files named `chenar_village_world.gd`, 2 named `ssne_terrain_zoning_kit.gd`, 2 named `ssne_zagros_atmosphere_polish_kit.gd`, plus 6 `.tmp_gdoc_20261214` / `.gdoc_unused` docs. | FolderSync on Android may overwrite the newest script with an older duplicate, causing regressions or parse errors. |
| **CRITICAL** | **Persis 3D Vertical Slice Not Yet Device-Tested** | `persis_3d_vertical_slice.tscn/.gd` (v2) and `ssne_3d_modular_equipment.gd` (v2) are statically validated only. | Unseen runtime/visual issues on Galaxy S20 FE ES 3.0 could block benchmark sign-off. |
| **HIGH** | **3 Parallel Character Pipelines & Isolated Equipment** | Production uses `SSNELowPolyHumanoidRig` without `SSNE3DModularEquipment`; Vertical Slice uses 22-socket controller; legacy 2D modular scripts remain in `scripts/character/`. | Equipment ownership and visual parity diverge between production and Vertical Slice until promoted. |
| **HIGH** | **Mixed Visual Direction Across 7 Production Regions** | `chenar_village` is full 3D terraced low-poly; `persis_3d_vertical_slice` is isolated 3D isometric; the other 6 regions (`royal_road`, `nameless_ruin`, etc.) still reflect earlier M1–M12/2.5D setups. | Inconsistent visual identity across Book I until phased migration begins. |
| **MEDIUM** | **Heavy Backup Clutter Inside Live Code Folders** | 11 `.bak_*` files of `ssne_lowpoly_humanoid_rig.gd` in `scripts/character/` and 15+ `.bak_*` files in `scripts/world/`. | Slows FolderSync, confuses human/AI navigation, and risks accidental edits to backups. |
| **MEDIUM** | **`project.godot` Locked to `default_texture_filter=0` (Nearest)** | Verified in `project.godot` (`DEC-P1-03`). | Intended for 128px pixel art; may cause aliasing on smooth 3D UI/textures unless overridden per-material. |
| **MEDIUM** | **Server Code Outside Synchronized Client Drive Root** | `Server/` not found in client root; public deployment pending. | Online features (`SSNEOnlineClient`) cannot be verified end-to-end from this Drive snapshot. |
| **LOW** | **100% Procedural 3D Geometry (No `.glb` Pipeline Yet)** | All 3D characters and buildings are built via GDScript `BoxMesh`/`CylinderMesh`/`SurfaceTool`. | Fast iteration and tiny APK size, but limits organic silhouette fidelity for hero characters and boss monsters. |
