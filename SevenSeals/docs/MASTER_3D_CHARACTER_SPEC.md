# SEVEN SEALS — MASTER 3D CHARACTER SPECIFICATION
**Primary Production Rig:** `res://scripts/character/ssne_lowpoly_humanoid_rig.gd` (`class_name SSNELowPolyHumanoidRig`)
**Modular Equipment Extension:** `res://scripts/character/ssne_3d_modular_equipment.gd` (`class_name SSNE3DModularEquipment`)

## 1. Anatomical Proportions & Geometry
- **Standing Height:** `~1.78m` (Pelvis root at `y = 0.92m`; thigh `0.41m`, shin `0.395m`, ankle height `0.076m`).
- **Mesh Construction:** 100% 3D flat-shaded faceted prisms (`6–8` radial segments for limbs/torso, anatomically contoured deltoids, quadriceps/hamstrings, patella, calves, and wrapped Persian leather boots). No `Sprite3D` billboards, no Minecraft/voxel boxes.
- **Shading:** Shared ES 3.0-safe sculptural PBR shader (`_get_sculptural_shader()`) with `/ PI` (`0.31831`) normalized diffuse lighting, cool shadow tint, and warm golden rim light to keep characters visually distinct from sunlit ground.

## 2. 26-Joint Anatomical Skeleton
- **Axial Core (6):** `Joint_Pelvis` -> `Joint_SpineLower` -> `Joint_SpineUpper` -> `Joint_Chest` -> `Joint_Neck` -> `Joint_Head`.
- **Upper Limbs L/R (12):** `Joint_Clavicle_L/R` (2-DOF) -> `Joint_Shoulder_L/R` (3-DOF) -> `Joint_Elbow_L/R` (1-DOF hinge, clamped `+2°..+142°`) -> `Joint_ForearmTwist_L/R` (1-DOF pronation) -> `Joint_Wrist_L/R` (2-DOF) -> `Joint_Fingers_L/R` (1-DOF grip/open-palm).
- **Lower Limbs L/R (8):** `Joint_Hip_L/R` (3-DOF) -> `Joint_Knee_L/R` (1-DOF hinge, clamped `-142°..-2°`) -> `Joint_Ankle_L/R` (2-DOF + subtalar roll) -> `Joint_Toe_L/R` (1-DOF MTP push-off).
- **Secondary Motion:** Articulated front/back tunic skirt flaps, 3-segment flowing faceted cloak (`CloakSeg1..3`), and pendulum left-hip scabbard.

## 3. Skeletal Animation System
- **Locomotion:** Clinical 8-phase walk gait (analytical 2-bone stance IK + 3 foot rockers, zero foot-sliding) smoothly blended into spring-mass run/sprint gait with velocity-locked stride phase and banking turn lean.
- **Combat & Interaction:** `idle`, `walk`, `run`, `talk`, `work`, `attack_1` (forehand cleave), `attack_2` (backhand rising slash), `attack_3` (heavy overhead finisher), `block`, `parry`, `dodge`, `hurt`, `death`, `seal_cast`, plus automatic combat draw/sheathe overlays and 3D world-space `ImmediateMesh` slash trails.
- **Rotation Discipline:** Character root rotates via smooth `lerp_angle` with acceleration/deceleration damping; never snaps instantaneously to input direction.
