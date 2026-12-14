# SEVEN SEALS — CHARACTER & EQUIPMENT FORENSIC AUDIT
**Audit Date:** 2026-12-14

## 1. Chronological Evolution of Character Systems
1. **Legacy 2D/2.5D Paper-Doll & Sprite3D (`player_visual_temp.gd` / `PaperDollRig3D`):** Original 128px pixel-art sprite presentation (M1–M11). Still present as a hidden/fallback node (`PaperDollRig3D`) in `ssne_3d_region_base.gd` / `chenar_village_world.gd`.
2. **Modular 16-Direction PNG Sprite Track (Phases 00–05, Dec 10–11, 2026):**
   - Scripts in `scripts/character/`: `ssne_modular_base_body.gd`, `ssne_modular_equipment_composer.gd`, `ssne_animation_state_machine.gd`, `ssne_equipment_interaction_controller.gd`, `ssne_combat_action_bridge.gd`, `ssne_direction_resolver.gd`.
   - Assets: `pilot_*_phase05_combat_a/b_16dir.png`, `base_hero_*_16dir.png` sheets.
   - **Status:** **FROZEN & ARCHIVED** per Master 3D Visual Direction Reset. Preserved intact and recoverable; not active in 3D production scenes.
3. **3D Low-Poly Humanoid Rig (`scripts/character/ssne_lowpoly_humanoid_rig.gd`, Dec 12–13, 2026):**
   - 118.8 KB procedural 26-joint anatomical skeleton (`Joint_Pelvis`..`Joint_Head`, 12 upper-limb joints, 8 lower-limb joints) with clinical 8-phase walk IK, spring-mass run, 3-hit sword combos, 2H greatsword/axe/spear/shield toggles, scabbards, and `ImmediateMesh` slash trails.
   - **Status:** **ACTIVE IN PRODUCTION** (Chenar Village player + 20 NPCs + enemies) and **ACTIVE IN ISOLATED VERTICAL SLICE**.
4. **3D Modular 22-Socket Equipment Controller (`scripts/character/ssne_3d_modular_equipment.gd`, Dec 14, 2026):**
   - Attaches non-destructively onto `SSNELowPolyHumanoidRig` without duplicating the skeleton.
   - Adds 22 canonical skeletal attachment sockets, sculpted facial readability (`apply_facial_and_silhouette_polish()`), beveled lamellar armor, cheek-guarded Kulah helmet, double-tier pauldrons, backpack, bow/quiver, hip lantern, and Drawn/Sheathed state toggle.
   - **Status:** **ACTIVE ONLY IN ISOLATED VERTICAL SLICE** (`persis_3d_vertical_slice.gd`). Not yet connected to production `ssne_3d_player.gd`.

## 2. Parallel Character Implementations & Coexistence Assessment
The project currently contains **three parallel character architectures**:
- **Active Production:** `SSNELowPolyHumanoidRig` (3D) inside `ssne_3d_player.gd` / `chenar_village_world.gd` (with legacy `Sprite3D` hidden).
- **Isolated Next-Gen:** `SSNELowPolyHumanoidRig` + `SSNE3DModularEquipment` (22 sockets) inside `persis_3d_vertical_slice.gd`.
- **Frozen Legacy:** Modular 16-direction PNG sprite scripts (`ssne_modular_*.gd`) and `phase02_test_courtyard.tscn`.

**Can they coexist safely?** **YES**, because `SSNE3DModularEquipment` is a standalone `RefCounted` controller that wraps `SSNELowPolyHumanoidRig`, and the legacy 2D modular scripts are not autoloaded or instanced by 3D scenes. However, keeping 11 `.bak` files of `ssne_lowpoly_humanoid_rig.gd` in `scripts/character/` creates clutter and should eventually be moved to an archive folder (outside this read-only audit).
