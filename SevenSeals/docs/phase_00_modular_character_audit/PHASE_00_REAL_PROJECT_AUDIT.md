# SEVEN SEALS — PHASE 00: REAL PROJECT AUDIT

**Audit Date:** 2026-12-10  
**Target Stack:** Godot 4.7.2-stable · GDScript · Compatibility (`gl_compatibility`) · Android Smartphone-Only (Samsung Galaxy S20 FE, `720x1280` portrait / `1280x720` landscape)  
**Audit Scope:** Full forensic inspection of `Game/Client/` (65 `.gd` scripts, 351 `.png` assets, 24 `.json` data files, and `project.godot`).

## 1. Verification Status Legend
- **[INSPECTED & CONFIRMED]**: Directly read from files on disk and measured programmatically.
- **[INFERRED]**: Architectural consequence derived from inspected code relationships.
- **[NOT VERIFIED]**: Requires live Android runtime execution on Galaxy S20 FE.
- **[RECOMMENDED]**: Proposed Phase 01–09 production architecture.

## 2. Engine, Autoloads & Active Architecture [INSPECTED & CONFIRMED]
From `project.godot`:
- Engine features: `PackedStringArray("4.7", "GL Compatibility")`, `renderer/rendering_method = "gl_compatibility"`, `renderer/rendering_method.mobile = "gl_compatibility"`.
- Viewport: `720x1280` Portrait primary.
- **11 Active Autoloads**: `SSNEEventBus`, `SSNEDiagnostics`, `SSNESettings`, `SSNELocalization`, `SSNEContentData`, `SSNEAudio`, `SSNEPlayerState`, `SSNEQuestSystem`, `SSNEWorldSim`, `SSNESceneFlow`, `SSNEOnlineClient`.

### Dual-Architecture Finding (Active 2.5D Ortho-3D vs. Legacy 2D)
1. **Active Production Runtime (`Node3D` + Orthographic 3/4 Camera)**:
   - Player: `scripts/world/ssne_3d_player.gd` (`SSNE3DPlayer extends CharacterBody3D`, 40,786 B).
   - World base & 7 Book I regions: `scripts/world/ssne_3d_region_base.gd`, `scripts/world/ssne_art_bible.gd`, `scripts/world/ssne_3d_arch_kit.gd`, `scripts/world/ssne_3d_pixel_materials.gd`, `scripts/world/ssne_3d_combat_vfx.gd`, `scripts/world/ssne_3d_enemy.gd`, and `scenes/world/*.gd` (7 Book I regions + `phase02_test_courtyard.gd`).
   - HUD & Inventory UI: `scripts/world/ssne_3d_diablo_hud.gd` (28,813 B), `scripts/world/ssne_diablo_inventory_modal.gd` (34,486 B), `scripts/world/ssne_item_catalog.gd` (15,653 B).
2. **Legacy 2D Top-Down Stack (Still Present, Partially Orphaned)**:
   - `scripts/player/player_controller.gd` (34,317 B) & `scripts/player/player_visual_temp.gd` (7,904 B) — referenced only by legacy `scenes/character/player.tscn`.
   - `scripts/camera/ortho_camera_2d.gd` (1,649 B).
   - `ssne_core/online/remote_player_avatar.gd` (1,737 B) — still extends `Node2D` with a hardcoded static `Sprite2D` (`chr_wanderer_ast_b1_004.png`), incompatible with the active 3D-orthographic world scenes.

## 3. Existing Paper-Doll & Character System Audit [INSPECTED & CONFIRMED]
- **Implementation**: `SSNE3DPlayer._build_visual_rig()` stacks **6 `Sprite3D` layers** (`body`, `armor`, `head`, `cloak`, `shield`, `weapon`) at `pixel_size = 0.0228`, `billboard = BILLBOARD_FIXED_Y`, `texture_filter = TEXTURE_FILTER_NEAREST`, `alpha_cut = ALPHA_CUT_DISCARD`.
- **Directional Coverage Defect**: Only **2 views** exist (`front` 3/4 and `back` 3/4) in `assets/characters/paperdoll/` (`1024x1024`, 8x8 grid of `128x128` frames). Left/Right facing is achieved via `flip_h`, yielding only **4 effective viewing directions** and **inverting weapon/shield handedness** whenever the player faces left.
- **Animation Coverage Defect**: Only 8 rows exist (`IDLE`, `RUN`, `ATTACK_1`, `ATTACK_2`, `ATTACK_3`, `DODGE`, `SEAL_CAST`, `HURT/DEATH`). States `BLOCK`, `PARRY`, `STAGGER`, and `INTERACT` reuse rows `0, 2, 7, 6` instead of dedicated artwork. Zero animations exist for Walk vs. Run vs. Sprint, Start/Stop, Turning, Bow/Ranged, Weapon Draw/Sheathe, Shield Back-Retrieval, or Clothing/Armor Equip/Unequip.
- **Shadow State**: Round blob contact shadow discs were removed from player, NPCs, and enemies; real directional sunlight shadows (`cast_shadow = SHADOW_CASTING_SETTING_ON`) are active on character sprites.

## 4. Critical Broken Dependencies & Gaps [INSPECTED & CONFIRMED]
1. **Split Item ID Namespaces & Unpersisted Visual Equipment (CRITICAL)**:
   - `SSNEPlayerState` (`ssne_core/player_state/player_state_service.gd`, `SAVE_VERSION = 6`, `user://ssne_save_v1.json`), `scripts/economy/crafting_service.gd` (25 IDs), and `scripts/economy/merchant_catalog.gd` (31 IDs) use canonical uppercase IDs (`EQP-WPN-AKINAKES`, `EQP-ARM-BRONZE-SCALE`, `EQP-SHD-WICKER-SPARA`, `EQP-ACC-TRAVEL-CLOAK`) with **4 persisted slots** (`weapon`, `armor`, `shield`, `accessory`).
   - `SSNE3DPlayer`, `SSNEItemCatalog` (23 items), and `SSNEDiabloInventoryModal` use lowercase IDs (`bronze_akinakes`, `bronze_lamellar`, `spara_lapis`, `headband_lapis`, `cloak_lapis`) stored in **in-memory-only** `visual_gear` and `bag_items`.
   - `_on_player_state_equipment_changed()` in `ssne_3d_player.gd` calls `_apply_visual_gear()` **without reading `SSNEPlayerState.equipped`**, and `visual_gear` is **never serialized to `user://ssne_save_v1.json`**. Result: equipped gear in the Diablo modal does not persist across restarts, and crafted/purchased `EQP-*` items do not render on the player.
2. **Exact Byte-for-Byte Duplicate PNGs (3 Pairs)**:
   - `assets/animations/anim_player_attack_1_ast_b1_031.png` == `assets/animations/anim_player_attack_2_ast_b1_032.png`
   - `assets/animations/anim_player_craft_ast_b1_040.png` == `assets/animations/anim_player_gather_ast_b1_039.png`
   - `assets/items/eq_shield_bronze_ast_b1_088.png` == `assets/ui/ico_shield_ast_b1_176.png`
3. **15 Procedural Placeholder Character PNGs (`742B–961B`)**:
   - Includes `chr_player_base_ast_b1_022.png` through `chr_player_gear_ast_b1_026.png` and 10 ambient villager/guard sprites (`chr_smith`, `chr_potter`, `chr_healer`, `chr_caravan_guard`, etc.).
4. **Online Avatar Mismatch**:
   - `ssne_core/online/remote_player_avatar.gd` is `Node2D` and cannot render inside active `Node3D` regions or replicate modular equipment.

## 5. Existing Assets Classification Summary [INSPECTED & CONFIRMED]
- **Reusable Without Modification**: 42 item/UI icons (`assets/icons/items/` 24 PNGs + `assets/items/` 18 PNGs at `64x64`), 11 high-craft `128x128` static NPC portraits (`10–15 KB`), and all `SSNEArtBible` / `MASTER_SCALE_LOCK_C2` world constants.
- **Reusable as Transitional / Reference Only**: 20 existing `assets/characters/paperdoll/` sheets (reusable for 2D UI preview during transition, but lack 16 directions and anatomical separation); 20 NPC `4x3` sheets and 12 Enemy/Boss `4x5` sheets (front-3/4 single direction only).
- **Duplicate / Obsolete**: `hero_layer_weapon_front/back.png` (superseded by `_sword_`), `player_traveler_*_sheet_128_n.png` (unused normal maps), and the 3 duplicate PNG pairs above.
- **Not Verified on Device**: Actual Android VRAM peak, shader compile hitching, and FPS on Samsung Galaxy S20 FE (`ANDROID RUNTIME VERIFIED: PENDING`).

## 6. Backup & Recovery Status [INSPECTED & CONFIRMED]
- Pre-3D-rig 2D layered PNG `ssne_3d_player.gd` restored locally and synced to Drive.
- All prior backups intact: `pre_visual_reset_backup_20261210`, `pre_stage_c2_backup_20261210`, `pre_stage_de_backup_20261210`, `pre_stage_f_backup_20261210`, `pre_remove_blob_shadow_20261210`, `pre_3d_pixel_rig_20261210`.
- Zero production runtime scripts or PNG assets were overwritten during Phase 00 audit generation.
