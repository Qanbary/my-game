# SEVEN SEALS — MASTER 3D EQUIPMENT ARCHITECTURE
**Controller:** `res://scripts/character/ssne_3d_modular_equipment.gd` (`class_name SSNE3DModularEquipment`)
**Authoritative Ownership:** `SSNEPlayerState` autoload (existing inventory & equipment ownership preserved).

## 1. Socket-Based Attachment Architecture
Equipment attaches and detaches dynamically to skeletal sockets mounted on `SSNELowPolyHumanoidRig`'s 26 anatomical joints without rebuilding the base character mesh. Every socket inherits exact bone transforms during locomotion, turns, and combat.

## 2. Canonical 22 Skeletal Attachment Sockets
| Category | Socket Node(s) | Parent Joint |
| :--- | :--- | :--- |
| **Head** | `Socket_Headwear`, `Socket_Helmet` | `Joint_Head` |
| **Neck** | `Socket_Neck` | `Joint_Neck` |
| **Torso & Shoulders** | `Socket_TorsoClothing`, `Socket_ChestArmor`, `Socket_Shoulder_L`, `Socket_Shoulder_R` | `Joint_Chest`, `Joint_Shoulder_L/R` |
| **Arms & Hands** | `Socket_Arm_L`, `Socket_Arm_R`, `Socket_Glove_L`, `Socket_Glove_R` | `Joint_ForearmTwist_L/R`, `Joint_Wrist_L/R` |
| **Waist & Belt** | `Socket_Waist`, `Socket_Belt`, `Socket_BeltAccessory`, `Socket_UtilityTool` | `Joint_Pelvis` |
| **Legs & Feet** | `Socket_Leg_L`, `Socket_Leg_R`, `Socket_Boot_L`, `Socket_Boot_R` | `Joint_Hip_L/R`, `Joint_Ankle_L/R` |
| **Back & Cape** | `Socket_Back`, `Socket_Backpack`, `Socket_Cloak`, `Socket_Quiver`, `Socket_ShieldStorage` | `Joint_Chest` (`ShieldBackSocket`) |
| **Weapons** | `Socket_MainHand`, `Socket_OffHand`, `Socket_WeaponSheath`, `Socket_Bow` | `Joint_Wrist_R`, `Joint_Wrist_L`/`ShieldSocket`, `ScabbardWeaponSocket`/`BackScabbardWeaponSocket` |

## 3. Inventory Synchronization Contract
- `sync_from_player_state()` inspects `SSNEPlayerState` equipped slots (if present) and maps item IDs (e.g., `bronze_akinakes`, `steel_shamshir`, `sagaris_axe`, `spara_lapis`, `bronze_lamellar`, `shoulders_bronze`, `cloak_lapis`, `bag_leather_pouch`, `belt_royal`, `crown_bronze`, `boots_zagros`, `gloves_leather`) onto live 3D socket meshes.
- `equip_slot(slot_name, item_id)` and `unequip_slot(slot_name)` allow isolated testing and transactional swapping while preserving `SSNEPlayerState` as the single source of truth.
