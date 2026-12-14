# SEVEN SEALS — PHASE 00: MODULAR 2D LAYERED PNG CHARACTER ARCHITECTURE

**Scope:** Multi-directional (16-dir), layered transparent PNG character & equipment composition architecture extending `SSNE3DPlayer` inside Godot 4.7.2-stable (`gl_compatibility`) without converting characters to 3D.

## 1. Architectural Principle: Extend, Do Not Duplicate
Rather than building a disconnected engine, Phase 01–07 extends the active `SSNE3DPlayer` (`scripts/world/ssne_3d_player.gd`) with three focused, reusable components:
1. **`SSNECharacterRigComposer` (`scripts/character/ssne_character_rig_composer.gd`)**: Manages the modular `Sprite3D` layer stack, per-direction Z-order tables, anchor offsets, and equipment visibility/masking rules.
2. **`SSNEDirectionResolver` (`scripts/character/ssne_direction_resolver.gd`)**: Converts camera-relative world vectors into 16 discrete sectors (`S`..`SSE`, `22.5°` steps) with `±4°` hysteresis and smooth intermediate-sector stepping.
3. **`SSNEAnimStateMachine` (`scripts/character/ssne_anim_state_machine.gd`)**: Separates **Lower-Body Locomotion** from **Upper-Body Action/Equip/Draw** layers, synchronizing frame events (footstep, swing SFX, impact hitstop, sheath transfer) with gameplay state.

## 2. Modular Body Architecture (10 Composable Anatomical Parts)
The base character is anatomically complete with a minimal neutral Achaemenid linen under-garment so all clothing, armor, accessories, packs, and weapons attach/detach cleanly without baking outfit permutations.

| Body Part ID | Anchor Name | Pivot Convention | Notes & Equipment Interaction |
| :--- | :--- | :--- | :--- |
| `base_pelvis_garment` | `pelvis_root` | `(64, 124)` bottom-center | Anchors waist belt, hip sheath, hip pouch, trousers |
| `base_leg_l` / `base_leg_r` | `hip_l` / `hip_r` | Hip socket offset | Independent far/near depth sorting per 16 directions |
| `base_foot_l` / `base_foot_r` | `foot_l` / `foot_r` | Ground contact `y = 124` (4px pad) | Hosts sandals, shoes, or high boots (overlaps lower shin) |
| `base_torso` | `torso_core` | Mid-spine | Hosts `torso_under`, `torso_armor`, `cloak`, `back_carry` |
| `base_neck` | `neck_base` | Top of sternum | Bridges torso collar and head pivot cleanly |
| `base_head_face` | `head_pivot` | Chin/neck join | Hosts `face_mask` (hidden on `N/NNE/NNW`) |
| `base_hair_beard` | `head_crown` | Crown & jaw | Masked selectively by `hide_hair_mode` (`none`/`top`/`full`) |
| `base_arm_l_upper/lower` | `shoulder_l` / `elbow_l` | Left shoulder | Hosts `bracer_l`, `glove_l`, `off_hand_shield`, `bow_l` |
| `base_arm_r_upper/lower` | `shoulder_r` / `elbow_r` | Right shoulder | Hosts `bracer_r`, `glove_r`, `main_hand_weapon`, `tool_r` |
| `base_hands_detail` | `hand_l_grip` / `hand_r_grip` | Palm center | Renders fingers over weapon hilt / bow grip when facing front |

## 3. 16-Direction Standard & Camera-Relative Mapping
- **Camera Basis**: Orthographic 3/4 Isometric (`pitch = -38°`, `yaw = 35.264°`, `MASTER_SCALE_LOCK_C2`).
- **Direction Ordering (Clockwise from Camera-Front)**: `0:S (0°)`, `1:SSW (22.5°)`, `2:SW (45°)`, `3:WSW (67.5°)`, `4:W (90°)`, `5:WNW (112.5°)`, `6:NW (135°)`, `7:NNW (157.5°)`, `8:N (180°)`, `9:NNE (202.5°)`, `10:NE (225°)`, `11:ENE (247.5°)`, `12:E (270°)`, `13:ESE (292.5°)`, `14:SE (315°)`, `15:SSE (337.5°)`.
- **Hysteresis & Transitions**: Quantize `atan2(screen_dir.x, screen_dir.y)` with a `±4°` deadband around sector boundaries. When turning `>45°` during locomotion, step through 1–2 intermediate sectors (`45ms` each) to eliminate jarring snaps; during combat lock-on (`ATTACK`, `BLOCK`, `PARRY`), snap directly to the enemy azimuth.
- **Mirroring Policy**:
  - **Prohibited**: `main_hand_weapon`, `off_hand_shield`, `hip_sheath_l`, `hip_pouch_r`, `quiver_strap`, `bow_draw`, and all attack/parry swings **must never use `flip_h`** (preserves right-handed weapon & left-arm shield across all 16 angles).
  - **Controlled Reuse Allowed**: Purely symmetrical base layers (`torso_neutral`, `helm_sym`, `boots_sym`) may reuse mirrored pairs (`SSW↔SSE`, `SW↔SE`, `WSW↔ESE`, `W↔E`, `WNW↔ENE`, `NW↔NE`, `NNW↔NNE`) **only** when their shading matches the neutral ambient pass and the sprite is lit dynamically by `ArtBibleKeyLight`.

## 4. Technical Production Pipeline & File Organization
Fits directly inside the existing `Game/Client/` layout without creating a disconnected tree:
```text
assets/characters/modular/
  base_hero/
    meta/hero_anchors_16dir.json          # Exact (x,y,z_layer) anchors per dir & anim frame
    sheets/body_loco_16dir.png            # 128x128 cells, transparent PNG, 4px foot pad
    sheets/body_combat_16dir.png
    sheets/body_interact_8dir.png
  equipment/
    head/<item_sprite_id>_16dir.png
    torso/<item_sprite_id>_16dir.png
    cloak/<item_sprite_id>_16dir.png
    hands/<item_sprite_id>_16dir.png
    legs/<item_sprite_id>_16dir.png
    feet/<item_sprite_id>_16dir.png
    waist/<item_sprite_id>_16dir.png
    back/<item_sprite_id>_16dir.png
    weapons/<weapon_id>_16dir.png
    shields/<shield_id>_16dir.png
data/book1/character_modular/
  equipment_catalog_v2.json               # Unified canonical IDs bridging EQP-* & visual layers
  layer_draw_order_16dir.json             # Deterministic Z-order table for all 16 directions
  animation_manifest.json                 # Frame durations, cancel windows, SFX/VFX hooks
```

### Naming, Alignment & Export Rules
- **Cell Size**: `128×128 px` standard (`192×192 px` for large bosses), strictly `pixel_size = 0.0228` (`MASTER_SCALE_LOCK_C2`), `foot_pad = 4 px` (`y = 124`), horizontal center `x = 64`.
- **Palette & Outlines**: Locked to `MASTER_ART_BIBLE_V1` Achaemenid earthy sandstone/bronze/lapis/crimson palette; dark warm-umber outer silhouette outline (`#1E1510`) with zero pure `#000000` black crush and zero anti-aliased alpha halos (`ALPHA_CUT_DISCARD` safe).
- **Filtering**: `TEXTURE_FILTER_NEAREST` everywhere, mipmaps OFF on sprite sheets.
- **Automated Asset Validator (`tools/validate_modular_sprites.py`)**: Checks PNG dimensions are multiples of `128`, verifies zero empty required frames, validates `foot_pad` within `3–6px`, checks SHA256 duplicates, and cross-checks every `sprite_set_id` in `equipment_catalog_v2.json` exists on disk.

## 5. Galaxy S20 FE (`gl_compatibility`) Performance Budget
- **Runtime Composition vs. Pre-Baking**: Pre-combining 12 equipment slots × 16 directions × 10+ animations would explode into tens of thousands of PNGs. **Runtime layered composition** using 10–14 lightweight `Sprite3D` nodes (or a single per-character `256×256` dirty-flagged `SubViewport` compositor when `>12` layers are active) keeps memory minimal.
- **Atlas & VRAM Budget**:
  - Per equipment atlas (16 dirs × 8 frames = 128 cells of `128×128` = `2048×1024` RGBA8 = ~8 MB uncompressed, ~1.5–2 MB VRAM with lossless/ETC2 or `1024×1024` split by animation bank).
  - Load only **currently equipped** item sheets in memory (`max 10–12 active textures` ≈ `18–28 MB` VRAM total for the hero), unloading unequipped sheets via `ResourceLoader` LRU cache.
  - Strictly within Samsung Galaxy S20 FE (Adreno 650, 6–8 GB RAM) safe ceiling of `< 150 MB` total scene VRAM at 60 FPS.
