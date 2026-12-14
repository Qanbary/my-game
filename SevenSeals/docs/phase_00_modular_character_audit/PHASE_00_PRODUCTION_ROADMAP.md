# SEVEN SEALS — PHASE 00: PRODUCTION ROADMAP (PHASES 01–09)

Strict dependency-ordered production plan extending the existing Seven Seals Godot 4.7.2 (`gl_compatibility`) codebase while preserving all working M13–M20 systems, save compatibility, and smartphone-only workflow.

## Phase 01: Base Body, Anatomy, Directional Standard & Attachment Anchors
- **Dependencies**: Phase 00 owner approval.
- **Code & Asset Deliverables**: `scripts/character/ssne_direction_resolver.gd`, `data/book1/character_modular/hero_anchors_16dir.json`, `assets/characters/modular/base_hero/` (10 anatomical base parts + minimal linen garment across 16 directions for Idle & Walk), `tools/validate_modular_sprites.py`.
- **Integration Points**: `ssne_3d_player.gd` direction input pipeline (`_screen_dir_to_world_3d` / camera basis).
- **Validation & Acceptance**: All 16 sectors resolve smoothly with `±4°` hysteresis; zero `flip_h` handedness bugs; foot pivot locked to `4px` pad (`pixel_size = 0.0228`).
- **Backup**: Snapshot `scripts/world/ssne_3d_player.gd` and `assets/characters/paperdoll/` to `pre_phase_01_backup`.

## Phase 02: Layer Composition & Modular Equipment Rendering
- **Dependencies**: Phase 01.
- **Code & Asset Deliverables**: `scripts/character/ssne_character_rig_composer.gd`, `data/book1/character_modular/layer_draw_order_16dir.json`, initial modular layer sets for 12 slots (`head_helm`, `face_mask`, `torso_under`, `torso_armor`, `cloak`, `arms_hands`, `legs`, `feet`, `waist_belt`, `back_carry`, `main_hand_weapon`, `off_hand_shield`).
- **Integration Points**: `ssne_3d_player.gd` visual rig replacement (preserving 2D preview hook for `ssne_diablo_inventory_modal.gd`).
- **Validation & Acceptance**: Any combination of 12 slots composes with zero Z-fighting or wrong front/back occlusion across all 16 directions; hair masking works for full helms vs. headbands.
- **Backup**: Pre-Phase 02 script & asset snapshot + Drive archival.

## Phase 03: Movement & Combat Animation Reconstruction
- **Dependencies**: Phase 02.
- **Code & Asset Deliverables**: `scripts/character/ssne_anim_state_machine.gd` (dual upper/lower-body layer support), `data/book1/character_modular/animation_manifest.json`, dedicated 16-dir sheets for Walk, Run, Sprint, Start/Stop, Turn, Light/Heavy Attacks, Block, Parry, Dodge, Directional Hit React, Stagger, Knockdown, Death.
- **Integration Points**: `ssne_3d_player.gd` combat/locomotion controller, `ssne_3d_combat_vfx.gd`, `SSNEAudio`.
- **Validation & Acceptance**: Zero reused placeholder rows for Block/Parry/Stagger/Interact; stride-synced footstep SFX/dust; hitstop and cancel windows match weapon archetypes.
- **Backup**: Pre-Phase 03 snapshot.

## Phase 04: Clothing & Armor Equip/Unequip Animation
- **Dependencies**: Phase 02, Phase 03.
- **Code & Asset Deliverables**: Upper-body equip/unequip animation overlays (`equip_head_reach`, `equip_face_wrap`, `equip_armor_strap`, `equip_cloak_drape`, `equip_gloves_pull`, `equip_boots_kneel`, `equip_belt_fasten`, `equip_backpack_sling`) + SFX hooks.
- **Integration Points**: `ssne_diablo_inventory_modal.gd` & `ssne_3d_player.gd` equip/unequip triggers.
- **Validation & Acceptance**: Visual equipment state never contradicts inventory state; equip animations interrupt cleanly if attacked in combat.
- **Backup**: Pre-Phase 04 snapshot.

## Phase 05: Weapons, Sheaths, Shields & Physical Interaction
- **Dependencies**: Phase 03, Phase 04.
- **Code & Asset Deliverables**: `COMBAT_READINESS` (`STOWED`/`DRAWN`) state machine, waist sheath (`hip_sheath_l`) & back shield/bow/quiver sockets, `weapon_draw_sheathe` (7f), `shield_back_retrieve_stow` (8f), `bow_aim_draw_release` (7f), `interact_pickup_tool` (6f) across 16 directions.
- **Integration Points**: `ssne_3d_player.gd`, `ssne_3d_combat_vfx.gd`, ranged projectile spawner.
- **Validation & Acceptance**: Sword transfers seamlessly from waist sheath to right hand; shield transfers from back to left arm; bow draws arrow from back quiver; two-handed weapons auto-stow shield to back.
- **Backup**: Pre-Phase 05 snapshot.

## Phase 06: Complete Book I Item & Equipment Production
- **Dependencies**: Phase 05.
- **Code & Asset Deliverables**: Unified `data/book1/character_modular/equipment_catalog_v2.json` mapping all Book I canonical `EQP-*` / `ITM-*` items (clothing, footwear, belts, pouches, backpacks, quivers, tools, bows, melee weapons, shields, armor, helms) to modular sprite sets and `64×64` icons.
- **Integration Points**: `ssne_item_catalog.gd`, `merchant_catalog.gd`, `crafting_service.gd`, `data/book1/items.json`.
- **Validation & Acceptance**: 100% of Book I merchant, crafted, and quest-reward equipment renders visibly on the hero with zero missing asset IDs.
- **Backup**: Pre-Phase 06 catalog & asset backup.

## Phase 07: Inventory, Stats, Persistence & Online Integration
- **Dependencies**: Phase 06.
- **Code & Asset Deliverables**: Unify `SSNEPlayerState.equipped` to 12 slots with safe migration (`SAVE_VERSION 6 -> 7`, preserving backward load of v6 saves); remove split in-memory `visual_gear` desync; upgrade `ssne_diablo_inventory_modal.gd` to display all 12 slots + bag side-by-side; upgrade `ssne_core/online/remote_player_avatar.gd` from `Node2D` to `Node3D` using `SSNECharacterRigComposer` for synced remote equipment.
- **Integration Points**: `player_state_service.gd`, `ssne_3d_player.gd`, `ssne_diablo_inventory_modal.gd`, `online_client_service.gd`, `remote_player_avatar.gd`.
- **Validation & Acceptance**: Equip/unequip persists across save/load and scene transitions; crafted/bought items appear immediately in bag & on character; remote players replicate gear in 3D regions.
- **Backup**: Mandatory backup of `player_state_service.gd` and sample `ssne_save_v1.json` before migration.

## Phase 08: NPC, Enemy & Boss Equipment Adaptation
- **Dependencies**: Phase 02, Phase 06.
- **Code & Asset Deliverables**: Replace the 15 `742B–961B` procedural placeholder NPC PNGs using `SSNECharacterRigComposer` presets; upgrade `ssne_3d_enemy.gd` & `ssne_3d_region_base.gd` to support multi-directional facing and modular weapon/armor overlays on humanoid guards, bandits, vanguard, and bosses.
- **Integration Points**: `ssne_3d_region_base.gd`, `ssne_3d_enemy.gd`, 7 Book I region scripts.
- **Validation & Acceptance**: Zero procedural placeholder sprites remain; NPCs and enemies share consistent pixel density (`MASTER_SCALE_LOCK_C2`) and directional readability with the hero.
- **Backup**: Pre-Phase 08 NPC/enemy asset snapshot.

## Phase 09: Integration, Android Performance & Final Acceptance
- **Dependencies**: Phases 01–08.
- **Code & Asset Deliverables**: Texture atlas packing/LRU memory limiter (`< 150 MB` VRAM), full `validate_modular_sprites.py` pass across all Book I assets, cleanup/archival of obsolete legacy 2D files (`player_controller.gd`, duplicate PNGs) only after owner sign-off, and on-device Samsung Galaxy S20 FE acceptance checklist.
- **Integration Points**: Full Book I playthrough (Persis → Crown in Dust Finale) on Android `gl_compatibility`.
- **Validation & Acceptance**: Stable 60 FPS on Galaxy S20 FE in both Portrait (`720×1280`) and Landscape (`1280×720`), zero parse/runtime errors, zero visual clipping/Z-fighting, explicit `ANDROID RUNTIME VERIFIED` + `OWNER ACCEPTED` sign-off.
- **Backup**: Final pre-release full Client archive.
