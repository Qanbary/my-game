# SEVEN SEALS — CURRENT IMPLEMENTATION & PRODUCTION STATUS
**Audit Date:** 2026-12-14  
**Project Root:** Godot 4.7.2-stable (`project.godot`, `gl_compatibility`, `run/main_scene = "res://scenes/boot/boot_scene.tscn"`)

## 1. Core Autoloads (Verified in `project.godot`)
All 11 autoload singletons are registered in `project.godot`:
1. `SSNEEventBus` -> `res://ssne_core/event_bus/event_bus.gd`
2. `SSNEDiagnostics` -> `res://ssne_core/diagnostics/diagnostics_service.gd`
3. `SSNESettings` -> `res://ssne_core/settings/settings_service.gd`
4. `SSNELocalization` -> `res://ssne_core/localization/localization_service.gd`
5. `SSNEContentData` -> `res://ssne_core/data/content_data_service.gd`
6. `SSNEAudio` -> `res://ssne_core/audio/audio_service.gd`
7. `SSNEPlayerState` -> `res://ssne_core/player_state/player_state_service.gd`
8. `SSNEQuestSystem` -> `res://ssne_core/quests/quest_system_service.gd`
9. `SSNEWorldSim` -> `res://scripts/world/world_simulation_service.gd`
10. `SSNESceneFlow` -> `res://ssne_core/scene_flow/scene_flow_service.gd`
11. `SSNEOnlineClient` -> `res://ssne_core/online/online_client_service.gd`

## 2. Feature Classification Matrix

| Domain | Feature | Classification | Supporting Evidence |
| :--- | :--- | :--- | :--- |
| **World** | 7 Book I Regions (`persis`, `royal_road`, `nameless_ruin`, `royal_court`, `red_pass`, `west_watchpost`, `crown_in_dust`) | **IMPLEMENTED AND CONNECTED** | All 7 `.tscn` + `.gd` pairs exist in `scenes/world/`. |
| **World** | Chenar Village (`chenar_village.tscn` / `chenar_village_world.gd`) | **IMPLEMENTED AND CONNECTED** | 3D terraced village verified running on Android (10 screenshots, 2026-12-14). |
| **World** | Persis 3D Vertical Slice (`persis_3d_vertical_slice.tscn/.gd`) | **IMPLEMENTED BUT NOT CONNECTED** | Intentionally isolated development scene; not linked from production menus/portals. |
| **World** | World Map & Minimap | **IMPLEMENTED AND CONNECTED** | `SSNEScrollMinimap` (`ssne_scroll_minimap.gd`) active in Chenar; compact mini-map active in Vertical Slice. |
| **World** | World Simulation / Calendar / Weather | **IMPLEMENTED AND CONNECTED** | `SSNEWorldSim` autoload + `ssne_persian_calendar.gd` + rain/snow toggles in Chenar. |
| **Player** | 3D Player Controller & Locomotion | **IMPLEMENTED AND CONNECTED** | Active in `ssne_3d_region_base.gd` / Chenar; isolated isometric controller in Vertical Slice. |
| **Player** | 26-Joint 3D Rig (`ssne_lowpoly_humanoid_rig.gd`) | **IMPLEMENTED AND CONNECTED** | Active on player & 20 NPCs in Chenar and Vertical Slice. |
| **Player** | 22-Socket 3D Modular Equipment (`ssne_3d_modular_equipment.gd`) | **IMPLEMENTED BUT NOT CONNECTED** | Connected in isolated `persis_3d_vertical_slice.gd`; NOT yet wired into production `ssne_3d_player.gd`. |
| **Player** | Combat, Skills & Seven Seals | **PARTIALLY IMPLEMENTED** | 3-hit melee combo, block, dodge, enemy squad (`SSNE3DEnemy`) active in Chenar; full Seven Seals skill tree is `DOCUMENTED ONLY` (`docs/M14_*`). |
| **Player** | Save / Load Persistence (`SSNEPlayerState`) | **IMPLEMENTED AND CONNECTED** | Autoload active; schema migration across v1/v2 not independently runtime-audited. |
| **NPCs/Enemies** | 3D Living NPCs & Schedules | **IMPLEMENTED AND CONNECTED** | 20 living 3D NPCs with time-of-day anchors & social barks active in `chenar_village_world.gd`. |
| **NPCs/Enemies** | Enemies & Bosses | **PARTIALLY IMPLEMENTED** | 4-archetype bandit camp (`SSNE3DEnemy`) active in Chenar; multi-phase bosses in other regions `UNKNOWN — NOT VERIFIED`. |
| **Gameplay** | Quests & Dialogue | **IMPLEMENTED AND CONNECTED** | `SSNEQuestSystem` + `show_quest_dlg` + 4 quest givers active in Chenar. |
| **Gameplay** | Merchants, Vendors & Harvesting | **IMPLEMENTED AND CONNECTED** | 5 vendors + 6 harvestable shrubs + 7 workshop stations active in Chenar. |
| **Gameplay** | Crafting, P2P Trade, Guilds, PvP | **DOCUMENTED ONLY / LOCAL STUB** | Documented in `M13`/`M14`/`TRACEABILITY_MATRIX.md`; client-side runtime integration `NOT VERIFIED`. |
