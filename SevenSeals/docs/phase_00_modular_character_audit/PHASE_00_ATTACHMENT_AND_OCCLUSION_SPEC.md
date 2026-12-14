# SEVEN SEALS — PHASE 00: ATTACHMENT, OCCLUSION & ITEM INTERACTION SPEC

## 1. Real Dynamic Attachment Architecture
No equipment sprite is drawn at a fixed screen coordinate. Every equipped or carried item binds to a named **Socket Anchor** defined in `hero_anchors_16dir.json`, evaluated every animation frame:
```text
EffectiveSocket(item, dir_16, anim_id, frame_idx, action_state) ->
  { offset_px: Vector2i, rot_deg: float, z_slot: String, visible: bool, mask_clip: String }
```
- **Inputs**: `dir_16` (`0..15`), `anim_id`, `frame_idx`, `action_state` (`IDLE`, `MOVE`, `COMBAT`, `EQUIP`, `INTERACT`), `combat_readiness` (`PEACEFUL_STOWED` vs. `DRAWN_READY`), and co-equipped item flags (e.g., `has_backpack`, `has_full_helm`, `two_handed_active`).
- **Four Strictly Separated Runtime States** (Inventory and visuals must never contradict):
  1. **Inventory Ownership State** (`SSNEPlayerState.inventory`): What items the player owns in bag/storage.
  2. **Visual Equipment State** (`SSNEPlayerState.equipped_v2`): Which item ID is assigned to each of the 12 slots (persisted in save file).
  3. **Combat Readiness State** (`STOWED` vs. `DRAWN`): Determines whether equipped weapon sits in `hip_sheath_l` / `back_diagonal` or in `hand_r_grip`, and whether equipped shield sits on `back_shield_mount` or `hand_l_forearm`.
  4. **Character Action State** (`IDLE`, `WALK`, `RUN`, `ATTACK`, `BLOCK`, `EQUIP_ANIM`, `DRAW_ANIM`, `INTERACT`): Drives current upper/lower body frames and temporary socket handoffs (e.g., moving sword from `hip_sheath_l` to `hand_r_grip` on frame 4 of `weapon_draw`).

## 2. Deterministic 16-Direction Draw Order (Occlusion Rules)
Depth layers are sorted from back (`0`) to front (`18`) dynamically based on viewing quadrant:

| Depth | South Quadrant (`S, SSE, SE, SSW, SW`) | West/East Profile (`W, WSW, WNW` / `E, ESE, ENE`) | North Quadrant (`N, NNE, NE, NNW, NW`) |
| :---: | :--- | :--- | :--- |
| 0–2 | `back_stowed_shield` → `back_pack_body` → `quiver_arrows` | `far_arm` → `far_weapon_or_shield` → `back_pack_body` | `weapon_held` (if front-extended) → `shield_held` (if front) |
| 3–4 | `cloak_back` → `hip_sheath_l` (far on SE) | `cloak_back` → `far_leg` | `face_mask` (hidden) → `torso_under` → `torso_armor` |
| 5–7 | `base_legs` → `trousers` → `boots` | `base_torso` → `torso_under` → `torso_armor` | `base_legs` → `trousers` → `boots` |
| 8–10 | `base_torso` → `torso_under` → `torso_armor` | `near_leg` → `boots` → `waist_belt` | `arm_l` / `arm_r` (upper/lower) → `bracers` / `gloves` |
| 11–12 | `waist_belt` → `back_straps_front` → `cloak_front_collar` | `head_face` → `hair_beard` → `head_helm` | `head_back` → `hair_back` → `head_helm_back` |
| 13–14 | `head_face` → `hair_beard` → `face_mask` → `head_helm` | `near_arm` → `near_bracer_glove` | `cloak_back` → `waist_belt_back` → `hip_sheath_l` |
| 15–16 | `arm_l` / `arm_r` → `bracers` / `gloves` → `hip_pouch_r` | `hip_sheath_l` (near on W) / `hip_pouch_r` (near on E) | `back_pack_body` → `quiver_arrows` |
| 17–18 | `shield_held` → `weapon_held` → `weapon_smear_vfx` | `near_weapon_or_shield` → `weapon_smear_vfx` | `back_stowed_weapon` → `back_stowed_shield` |

## 3. Worked Socket Transfer Examples
### Example A: Drawing a Sword from Waist Sheath (`weapon_draw_sheathe`, 7 frames)
1. **Frame 0–1 (Reach)**: Upper-body overlay activates over Idle/Walk; `arm_r` crosses torso toward `hip_sheath_l`; sword remains socketed in `hip_sheath_l` (rendered with scabbard).
2. **Frame 2 (Grip Contact)**: `hand_r_grip` locks onto hilt at `hip_sheath_l`; SFX `blade_draw_start` triggers.
3. **Frame 3–4 (Socket Transfer)**: Sword transfers from `hip_sheath_l` → `hand_r_grip` (`sheath_empty` sprite swaps into `hip_sheath_l`); blade slides clear along diagonal draw vector; SFX `blade_draw_shing` triggers.
4. **Frame 5–6 (Combat Ready)**: `arm_r` arcs outward into `COMBAT_READY` guard; `combat_readiness` switches to `DRAWN`; upper-body overlay blends cleanly back to Idle/Walk/Attack.

### Example B: Retrieving a Shield from the Back (`shield_back_retrieve_stow`, 8 frames)
1. **Frame 0–2 (Shoulder Reach)**: `arm_l` reaches over/behind left shoulder toward `back_shield_mount`; shield stays on `back_shield_mount` (Z-ordered behind torso on S views, in front of backpack on N views).
2. **Frame 3–4 (Unlatch & Socket Transfer)**: Leather strap SFX triggers; shield detaches from `back_shield_mount` → `hand_l_forearm` and swings cleanly past the left flank (never clipping through torso).
3. **Frame 5–7 (Forearm Lock)**: `arm_l` brings shield forward across chest into braced guard (`shield_held` moves to front Z-layer `17` on S/W views); `combat_readiness` updates to shield active.

## 4. Detailed Item Interaction Sequences (All 9 Required Categories)
1. **Putting On / Removing Helmet (`equip_head_reach`, 6f)**: Both hands rise to crown (f1–2) → item attaches/detaches at `head_crown` and `hide_hair_mode` updates (f3, metallic/cloth SFX) → hands lower (f4–5).
2. **Wearing / Removing Armor (`equip_armor_strap`, 10f)**: Arms raise to chest/shoulders (f1–3) → `torso_armor` + pauldrons toggle at `torso_core` (f4–6, lamellar clink SFX) → hands fasten waist/side straps (f7–9).
3. **Putting On Gloves & Boots (`equip_gloves_pull` 7f / `equip_boots_kneel` 8f)**: For gloves, left hand pulls right cuff then right hand pulls left cuff (`bracer/glove` swap at f3 & f5); for boots, hero kneels/lifts foot, swaps `foot_l`/`foot_r` at f4, stands at f7.
4. **Fastening a Belt (`equip_belt_fasten`, 6f)**: Hands sweep around waist from sides to navel (f1–2) → `waist_belt` + buckle + hip sheath/pouch mount at `waist_pelvis` (f3, buckle click SFX) → hands release (f4–5).
5. **Putting On / Removing Backpack (`equip_backpack_sling`, 9f)**: Right shoulder dips, arm threads strap (f1–3) → `back_pack_body` + `back_straps_front` mount at `back_upper_pack` (f4–5, leather creak SFX) → both hands settle front chest straps over armor (f6–8).
6. **Drawing & Sheathing Sword (`weapon_draw_sheathe`, 7f)**: Detailed in Example A above; reverse sequence (`sheathe`) inserts blade tip into `hip_sheath_l` on f3 and swaps to `sheath_full` on f5.
7. **Retrieving & Carrying Shield (`shield_back_retrieve_stow`, 8f)**: Detailed in Example B above; auto-stows to back when switching to two-handed weapon (`bow`, `heavy_spear`) or entering peaceful settlement sheath mode.
8. **Taking an Arrow from a Quiver (`bow_aim_draw_release`, 7f)**: `arm_l` extends bow forward (`bow_l` active) while `arm_r` reaches back to `quiver_arrows` (f0–1, fletching rustle SFX) → arrow spawns in `hand_r_grip` and nocks onto string (f2–3) → full draw tension hold (f4) → release spawns projectile + bowstring snap (f5–6).
9. **Picking Up & Storing a Tool (`interact_pickup_tool`, 6f)**: Hero leans/crouches toward ground/table target (f1–2) → `hand_r_tool` displays picked item (f3, pickup chime) → hand tucks tool into `hip_pouch_r` or `back_pack_body` (f4–5) as `SSNEPlayerState.inventory` updates atomically.
