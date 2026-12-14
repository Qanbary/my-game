class_name SSNE3DPixelCharacterRig
extends Node3D
## Seven Seals — Method A: Articulated 3D Pixelated Achaemenid Hero Rig
## - Low-poly heroic 3D proportions (total height ~1.86m, foot pivot strictly at y = 0.0)
## - Procedural 16x16 Nearest-filtered pixel-art textures + stepped Toon shading (gl_compatibility safe)
## - Casts true 360-degree articulated directional sunlight shadows on the ground
## - Live equipment swap (armor, head, cloak, shield, and all 5 weapon archetypes: sword/spear/hammer/axe/dagger)
## - Grounded biomechanical animations for Idle, Walk/Run, 3-Move Combos, Block, Parry, Dodge, Seal Cast, Hurt, Stagger, Interact & Death

const ART_BIBLE = preload("res://scripts/world/ssne_art_bible.gd")

# Shared procedural pixel-art material cache
static var _mat_cache: Dictionary = {}

# Skeleton pivots
var _body_yaw: Node3D = null
var _pelvis: Node3D = null
var _torso: Node3D = null
var _head_pivot: Node3D = null
var _cloak_top: Node3D = null
var _cloak_bot: Node3D = null

var _arm_l_shoulder: Node3D = null
var _arm_l_elbow: Node3D = null
var _arm_r_shoulder: Node3D = null
var _arm_r_elbow: Node3D = null

var _leg_l_hip: Node3D = null
var _leg_l_knee: Node3D = null
var _leg_r_hip: Node3D = null
var _leg_r_knee: Node3D = null

# Dynamic gear groups & tintable materials
var _armor_group: Node3D = null
var _headgear_group: Node3D = null
var _shield_mount: Node3D = null
var _weapon_mount: Node3D = null
var _weapon_meshes: Dictionary = {} # weapon_type -> Node3D

var _armor_mat: StandardMaterial3D = null
var _headgear_mat: StandardMaterial3D = null
var _cloak_mat: StandardMaterial3D = null
var _shield_mat: StandardMaterial3D = null
var _weapon_mat: StandardMaterial3D = null
var _skin_mat: StandardMaterial3D = null
var _tunic_mat: StandardMaterial3D = null

var _current_yaw: float = 0.0
var _walk_phase: float = 0.0
var _idle_time: float = 0.0
var _current_weapon_type: String = "sword"
var _hurt_tint: Color = Color(1.0, 1.0, 1.0, 1.0)
var _gear_tints: Dictionary = {
	"armor": Color(1.0, 1.0, 1.0, 1.0),
	"head": Color(1.0, 1.0, 1.0, 1.0),
	"cloak": Color(1.0, 1.0, 1.0, 1.0),
	"shield": Color(1.0, 1.0, 1.0, 1.0),
	"weapon": Color(1.0, 1.0, 1.0, 1.0),
}


func _ready() -> void:
	_build_materials()
	_build_rig_geometry()


# ==============================================================================
# PROCEDURAL 16x16 PIXEL-ART MATERIALS (NEAREST + STEPPED TOON SHADING)
# ==============================================================================

func _make_pixel_tex(base_col: Color, accent_col: Color, pattern: String, tex_seed: int) -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = tex_seed
	for y in range(16):
		for x in range(16):
			var n: float = rng.randf_range(-0.045, 0.045)
			var c := Color(
				clampf(base_col.r + n, 0.0, 1.0),
				clampf(base_col.g + n, 0.0, 1.0),
				clampf(base_col.b + n, 0.0, 1.0),
				1.0
			)
			if pattern == "lamellar":
				# Layered Achaemenid scale/lamellar plates with dark seams & bronze rivets
				if y % 4 == 0:
					c = c.darkened(0.28)
				elif (x + (y / 4) * 2) % 4 == 0:
					c = c.darkened(0.18)
				elif y % 4 == 1 and (x + (y / 4) * 2) % 4 == 2:
					c = accent_col
			elif pattern == "cloak":
				# Woven wool with gold border at bottom/edges
				if y >= 13 or x == 0 or x == 15:
					c = accent_col
				elif (x + y) % 2 == 0:
					c = c.darkened(0.08)
			elif pattern == "tunic":
				# Woven Persian linen with subtle vertical rib
				if x % 3 == 0:
					c = c.darkened(0.06)
				if y == 14 or y == 15:
					c = accent_col
			elif pattern == "shield":
				# Concentric Achaemenid sunburst & lapis-gold rim
				var dx: float = float(x) - 7.5
				var dy: float = float(y) - 7.5
				var d: float = sqrt(dx * dx + dy * dy)
				if d > 6.2:
					c = accent_col
				elif d < 2.4:
					c = accent_col.lightened(0.12)
				elif int(round(d)) % 2 == 0:
					c = c.darkened(0.14)
			elif pattern == "blade":
				# Forged metal with bright center fuller edge
				if x == 7 or x == 8:
					c = accent_col
				elif x < 4 or x > 11:
					c = c.darkened(0.16)
			elif pattern == "face":
				# Front pixel face (eyes, brows, beard)
				if y >= 10:
					c = accent_col # Trimmed Achaemenid beard
				elif y == 5 and ((x >= 4 and x <= 6) or (x >= 9 and x <= 11)):
					c = accent_col # Brows
				elif y == 6 and (x == 5 or x == 10):
					c = Color(0.08, 0.06, 0.05, 1.0) # Eyes
				elif y <= 2:
					c = accent_col # Hairline
			elif pattern == "leather":
				if y % 5 == 0:
					c = c.darkened(0.20)
				elif x == 7 and y == 7:
					c = accent_col
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _make_pixel_mat(tex: Texture2D, roughness_val: float = 0.78, metallic_val: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	mat.roughness = roughness_val
	mat.metallic = metallic_val
	return mat


func _build_materials() -> void:
	_skin_mat = _make_pixel_mat(_make_pixel_tex(Color(0.80, 0.61, 0.46), Color(0.16, 0.11, 0.08), "solid", 101), 0.86, 0.0)
	_tunic_mat = _make_pixel_mat(_make_pixel_tex(Color(0.82, 0.76, 0.65), Color(0.74, 0.56, 0.22), "tunic", 102), 0.88, 0.0)
	_armor_mat = _make_pixel_mat(_make_pixel_tex(Color(0.58, 0.44, 0.26), Color(0.88, 0.72, 0.34), "lamellar", 103), 0.52, 0.42)
	_headgear_mat = _make_pixel_mat(_make_pixel_tex(Color(0.62, 0.48, 0.28), Color(0.86, 0.70, 0.30), "lamellar", 104), 0.48, 0.46)
	_cloak_mat = _make_pixel_mat(_make_pixel_tex(Color(0.62, 0.14, 0.14), Color(0.86, 0.68, 0.24), "cloak", 105), 0.90, 0.0)
	_shield_mat = _make_pixel_mat(_make_pixel_tex(Color(0.18, 0.32, 0.54), Color(0.86, 0.68, 0.26), "shield", 106), 0.52, 0.38)
	_weapon_mat = _make_pixel_mat(_make_pixel_tex(Color(0.72, 0.70, 0.66), Color(0.95, 0.92, 0.84), "blade", 107), 0.36, 0.65)


func _get_static_mat(key: String) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var mat: StandardMaterial3D
	if key == "face":
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.80, 0.61, 0.46), Color(0.14, 0.09, 0.07), "face", 201), 0.86, 0.0)
	elif key == "hair":
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.15, 0.10, 0.08), Color(0.24, 0.17, 0.13), "solid", 202), 0.88, 0.0)
	elif key == "leather":
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.32, 0.20, 0.12), Color(0.84, 0.66, 0.24), "leather", 203), 0.82, 0.08)
	elif key == "boots":
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.24, 0.15, 0.10), Color(0.42, 0.28, 0.16), "leather", 204), 0.84, 0.05)
	elif key == "trousers":
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.30, 0.26, 0.22), Color(0.45, 0.38, 0.30), "tunic", 205), 0.90, 0.0)
	elif key == "gold":
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.88, 0.70, 0.24), Color(1.0, 0.86, 0.42), "solid", 206), 0.35, 0.68)
	elif key == "wood":
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.44, 0.27, 0.15), Color(0.32, 0.18, 0.10), "tunic", 207), 0.84, 0.0)
	elif key == "crimson_sash":
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.68, 0.14, 0.14), Color(0.88, 0.70, 0.26), "cloak", 208), 0.88, 0.0)
	else:
		mat = _make_pixel_mat(_make_pixel_tex(Color(0.5, 0.5, 0.5), Color(0.7, 0.7, 0.7), "solid", 209), 0.8, 0.0)
	_mat_cache[key] = mat
	return mat


func _add_part(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _add_cyl_part(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, segs: int = 8, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


# ==============================================================================
# ARTICULATED ACHAEMENID 3D RIG CONSTRUCTION (FOOT PIVOT = Y 0.0, HEIGHT ~1.86M)
# ==============================================================================

func _build_rig_geometry() -> void:
	_body_yaw = Node3D.new()
	_body_yaw.name = "BodyYaw"
	add_child(_body_yaw)

	_pelvis = Node3D.new()
	_pelvis.name = "Pelvis"
	_pelvis.position = Vector3(0.0, 0.90, 0.0)
	_body_yaw.add_child(_pelvis)

	# Hip & Waist Belt + Crimson Achaemenid Sash
	_add_part(_pelvis, Vector3(0.36, 0.16, 0.24), Vector3(0.0, 0.02, 0.0), _get_static_mat("leather"))
	_add_part(_pelvis, Vector3(0.10, 0.10, 0.04), Vector3(0.0, 0.02, 0.13), _get_static_mat("gold"))
	_add_part(_pelvis, Vector3(0.38, 0.14, 0.25), Vector3(0.0, -0.09, 0.0), _get_static_mat("crimson_sash"))

	# Torso Pivot
	_torso = Node3D.new()
	_torso.name = "Torso"
	_torso.position = Vector3(0.0, 0.08, 0.0)
	_pelvis.add_child(_torso)

	# Base Tunic Chest (always visible even when unarmored)
	_add_part(_torso, Vector3(0.42, 0.48, 0.24), Vector3(0.0, 0.26, 0.0), _tunic_mat)
	# Tunic Collar Trim
	_add_part(_torso, Vector3(0.24, 0.07, 0.26), Vector3(0.0, 0.49, 0.0), _get_static_mat("gold"))

	# Dynamic Armor Overlay Group (Lamellar Cuirass + Shoulder Pauldrons + Tassets)
	_armor_group = Node3D.new()
	_armor_group.name = "ArmorGroup"
	_torso.add_child(_armor_group)
	_add_part(_armor_group, Vector3(0.46, 0.44, 0.28), Vector3(0.0, 0.27, 0.0), _armor_mat)
	_add_part(_armor_group, Vector3(0.16, 0.14, 0.24), Vector3(-0.29, 0.45, 0.0), _armor_mat, Vector3(0, 0, 14))
	_add_part(_armor_group, Vector3(0.16, 0.14, 0.24), Vector3(0.29, 0.45, 0.0), _armor_mat, Vector3(0, 0, -14))
	_add_part(_armor_group, Vector3(0.16, 0.20, 0.05), Vector3(-0.12, -0.04, 0.13), _armor_mat)
	_add_part(_armor_group, Vector3(0.16, 0.20, 0.05), Vector3(0.12, -0.04, 0.13), _armor_mat)

	# Flowing 2-Segment Cloak (attached to upper back)
	_cloak_top = Node3D.new()
	_cloak_top.name = "CloakTop"
	_cloak_top.position = Vector3(0.0, 0.46, -0.15)
	_torso.add_child(_cloak_top)
	_add_part(_cloak_top, Vector3(0.44, 0.46, 0.045), Vector3(0.0, -0.23, -0.02), _cloak_mat)
	_add_part(_cloak_top, Vector3(0.46, 0.07, 0.07), Vector3(0.0, 0.0, 0.0), _get_static_mat("gold"))

	_cloak_bot = Node3D.new()
	_cloak_bot.name = "CloakBottom"
	_cloak_bot.position = Vector3(0.0, -0.45, -0.02)
	_cloak_top.add_child(_cloak_bot)
	_add_part(_cloak_bot, Vector3(0.50, 0.48, 0.04), Vector3(0.0, -0.24, 0.0), _cloak_mat)

	# Head & Neck Pivot
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 0.52, 0.0)
	_torso.add_child(_head_pivot)
	_add_cyl_part(_head_pivot, 0.075, 0.085, 0.11, Vector3(0.0, 0.04, 0.0), _skin_mat, 8)
	# Head block (face texture on front via thin front plate + skin head + Achaemenid hair/beard)
	_add_part(_head_pivot, Vector3(0.24, 0.26, 0.24), Vector3(0.0, 0.20, 0.0), _skin_mat)
	_add_part(_head_pivot, Vector3(0.23, 0.25, 0.02), Vector3(0.0, 0.20, 0.118), _get_static_mat("face"))
	_add_part(_head_pivot, Vector3(0.26, 0.12, 0.26), Vector3(0.0, 0.29, -0.01), _get_static_mat("hair"))
	_add_part(_head_pivot, Vector3(0.25, 0.16, 0.10), Vector3(0.0, 0.18, -0.10), _get_static_mat("hair"))
	_add_part(_head_pivot, Vector3(0.20, 0.11, 0.10), Vector3(0.0, 0.09, 0.09), _get_static_mat("hair"))

	# Dynamic Headgear Group (Achaemenid Bronze Crested Helm / Royal Diadem)
	_headgear_group = Node3D.new()
	_headgear_group.name = "HeadgearGroup"
	_head_pivot.add_child(_headgear_group)
	_add_part(_headgear_group, Vector3(0.28, 0.15, 0.28), Vector3(0.0, 0.29, 0.0), _headgear_mat)
	_add_part(_headgear_group, Vector3(0.29, 0.05, 0.29), Vector3(0.0, 0.23, 0.0), _get_static_mat("gold"))
	_add_part(_headgear_group, Vector3(0.06, 0.11, 0.30), Vector3(0.0, 0.39, -0.01), _get_static_mat("crimson_sash"))

	# Left Arm (Shield Arm)
	_arm_l_shoulder = Node3D.new()
	_arm_l_shoulder.name = "ArmLShoulder"
	_arm_l_shoulder.position = Vector3(-0.28, 0.42, 0.0)
	_torso.add_child(_arm_l_shoulder)
	_add_part(_arm_l_shoulder, Vector3(0.13, 0.28, 0.13), Vector3(0.0, -0.13, 0.0), _tunic_mat)

	_arm_l_elbow = Node3D.new()
	_arm_l_elbow.name = "ArmLElbow"
	_arm_l_elbow.position = Vector3(0.0, -0.26, 0.0)
	_arm_l_shoulder.add_child(_arm_l_elbow)
	_add_part(_arm_l_elbow, Vector3(0.115, 0.25, 0.115), Vector3(0.0, -0.12, 0.0), _get_static_mat("leather"))
	_add_part(_arm_l_elbow, Vector3(0.10, 0.10, 0.10), Vector3(0.0, -0.26, 0.0), _skin_mat)

	# Shield Mount on Left Forearm
	_shield_mount = Node3D.new()
	_shield_mount.name = "ShieldMount"
	_shield_mount.position = Vector3(-0.10, -0.14, 0.06)
	_arm_l_elbow.add_child(_shield_mount)
	_add_cyl_part(_shield_mount, 0.34, 0.34, 0.055, Vector3.ZERO, _shield_mat, 8, Vector3(0, 0, 90))
	_add_cyl_part(_shield_mount, 0.09, 0.11, 0.09, Vector3(-0.04, 0.0, 0.0), _get_static_mat("gold"), 8, Vector3(0, 0, 90))

	# Right Arm (Weapon Arm)
	_arm_r_shoulder = Node3D.new()
	_arm_r_shoulder.name = "ArmRShoulder"
	_arm_r_shoulder.position = Vector3(0.28, 0.42, 0.0)
	_torso.add_child(_arm_r_shoulder)
	_add_part(_arm_r_shoulder, Vector3(0.13, 0.28, 0.13), Vector3(0.0, -0.13, 0.0), _tunic_mat)

	_arm_r_elbow = Node3D.new()
	_arm_r_elbow.name = "ArmRElbow"
	_arm_r_elbow.position = Vector3(0.0, -0.26, 0.0)
	_arm_r_shoulder.add_child(_arm_r_elbow)
	_add_part(_arm_r_elbow, Vector3(0.115, 0.25, 0.115), Vector3(0.0, -0.12, 0.0), _get_static_mat("leather"))
	_add_part(_arm_r_elbow, Vector3(0.10, 0.10, 0.10), Vector3(0.0, -0.26, 0.0), _skin_mat)

	# Weapon Mount in Right Hand (All 5 Weapon Archetypes prebuilt & toggled cleanly!)
	_weapon_mount = Node3D.new()
	_weapon_mount.name = "WeaponMount"
	_weapon_mount.position = Vector3(0.0, -0.26, 0.06)
	_arm_r_elbow.add_child(_weapon_mount)
	_build_all_weapon_archetypes()

	# Left Leg (Hip -> Thigh -> Knee -> Shin/Greave -> Boot touching y = 0.0)
	_leg_l_hip = Node3D.new()
	_leg_l_hip.name = "LegLHip"
	_leg_l_hip.position = Vector3(-0.115, -0.02, 0.0)
	_pelvis.add_child(_leg_l_hip)
	_add_part(_leg_l_hip, Vector3(0.15, 0.44, 0.16), Vector3(0.0, -0.22, 0.0), _get_static_mat("trousers"))

	_leg_l_knee = Node3D.new()
	_leg_l_knee.name = "LegLKnee"
	_leg_l_knee.position = Vector3(0.0, -0.42, 0.0)
	_leg_l_hip.add_child(_leg_l_knee)
	_add_part(_leg_l_knee, Vector3(0.135, 0.36, 0.145), Vector3(0.0, -0.18, 0.0), _get_static_mat("boots"))
	_add_part(_leg_l_knee, Vector3(0.14, 0.11, 0.24), Vector3(0.0, -0.405, 0.045), _get_static_mat("boots"))

	# Right Leg
	_leg_r_hip = Node3D.new()
	_leg_r_hip.name = "LegRHip"
	_leg_r_hip.position = Vector3(0.115, -0.02, 0.0)
	_pelvis.add_child(_leg_r_hip)
	_add_part(_leg_r_hip, Vector3(0.15, 0.44, 0.16), Vector3(0.0, -0.22, 0.0), _get_static_mat("trousers"))

	_leg_r_knee = Node3D.new()
	_leg_r_knee.name = "LegRKnee"
	_leg_r_knee.position = Vector3(0.0, -0.42, 0.0)
	_leg_r_hip.add_child(_leg_r_knee)
	_add_part(_leg_r_knee, Vector3(0.135, 0.36, 0.145), Vector3(0.0, -0.18, 0.0), _get_static_mat("boots"))
	_add_part(_leg_r_knee, Vector3(0.14, 0.11, 0.24), Vector3(0.0, -0.405, 0.045), _get_static_mat("boots"))


func _build_all_weapon_archetypes() -> void:
	# 1. SWORD (Persian Akinakes / Shamshir)
	var sword := Node3D.new()
	sword.name = "Weapon_sword"
	_weapon_mount.add_child(sword)
	_add_part(sword, Vector3(0.045, 0.045, 0.22), Vector3(0.0, 0.0, 0.04), _get_static_mat("leather"))
	_add_part(sword, Vector3(0.075, 0.075, 0.06), Vector3(0.0, 0.0, -0.08), _get_static_mat("gold"))
	_add_part(sword, Vector3(0.22, 0.055, 0.055), Vector3(0.0, 0.0, 0.16), _get_static_mat("gold"))
	_add_part(sword, Vector3(0.036, 0.095, 0.78), Vector3(0.0, 0.0, 0.56), _weapon_mat)
	_add_part(sword, Vector3(0.030, 0.062, 0.16), Vector3(0.0, 0.0, 1.00), _weapon_mat)
	_weapon_meshes["sword"] = sword

	# 2. SPEAR (Achaemenid Immortal Spear with crimson tassel)
	var spear := Node3D.new()
	spear.name = "Weapon_spear"
	_weapon_mount.add_child(spear)
	_add_cyl_part(spear, 0.028, 0.028, 1.85, Vector3(0.0, 0.0, 0.42), _get_static_mat("wood"), 6, Vector3(90, 0, 0))
	_add_part(spear, Vector3(0.07, 0.07, 0.09), Vector3(0.0, 0.0, -0.50), _get_static_mat("gold"))
	_add_part(spear, Vector3(0.09, 0.09, 0.10), Vector3(0.0, 0.0, 1.24), _get_static_mat("crimson_sash"))
	_add_part(spear, Vector3(0.035, 0.11, 0.34), Vector3(0.0, 0.0, 1.46), _weapon_mat)
	_weapon_meshes["spear"] = spear

	# 3. HAMMER (Heavy Persian War Mace / Gorz)
	var hammer := Node3D.new()
	hammer.name = "Weapon_hammer"
	_weapon_mount.add_child(hammer)
	_add_cyl_part(hammer, 0.034, 0.032, 1.08, Vector3(0.0, 0.0, 0.36), _get_static_mat("wood"), 6, Vector3(90, 0, 0))
	_add_part(hammer, Vector3(0.24, 0.30, 0.24), Vector3(0.0, 0.0, 0.90), _weapon_mat)
	_add_part(hammer, Vector3(0.26, 0.08, 0.26), Vector3(0.0, 0.0, 0.90), _get_static_mat("gold"))
	_weapon_meshes["hammer"] = hammer

	# 4. AXE (Sagaris Persian Battle-Axe)
	var axe := Node3D.new()
	axe.name = "Weapon_axe"
	_weapon_mount.add_child(axe)
	_add_cyl_part(axe, 0.030, 0.028, 1.04, Vector3(0.0, 0.0, 0.34), _get_static_mat("wood"), 6, Vector3(90, 0, 0))
	_add_part(axe, Vector3(0.04, 0.34, 0.26), Vector3(0.0, 0.11, 0.80), _weapon_mat)
	_add_part(axe, Vector3(0.045, 0.14, 0.14), Vector3(0.0, -0.09, 0.80), _get_static_mat("gold"))
	_weapon_meshes["axe"] = axe

	# 5. DAGGER (Fast Curved Persian Khanjar)
	var dagger := Node3D.new()
	dagger.name = "Weapon_dagger"
	_weapon_mount.add_child(dagger)
	_add_part(dagger, Vector3(0.04, 0.04, 0.16), Vector3(0.0, 0.0, 0.03), _get_static_mat("leather"))
	_add_part(dagger, Vector3(0.14, 0.045, 0.045), Vector3(0.0, 0.0, 0.12), _get_static_mat("gold"))
	_add_part(dagger, Vector3(0.028, 0.075, 0.44), Vector3(0.0, 0.0, 0.35), _weapon_mat)
	_weapon_meshes["dagger"] = dagger


# ==============================================================================
# LIVE EQUIPMENT & TINT SYNC (CONNECTED TO BAG / INVENTORY / PAPER-DOLL)
# ==============================================================================

func sync_equipment(visual_gear: Dictionary, weapon_type: String, hurt_col: Color, active_seal_key: String = "fire") -> void:
	_current_weapon_type = weapon_type if _weapon_meshes.has(weapon_type) else "sword"
	_hurt_tint = hurt_col

	var has_armor: bool = not str(visual_gear.get("armor", "")).is_empty()
	var has_head: bool = not str(visual_gear.get("head", "")).is_empty()
	var has_cloak: bool = not str(visual_gear.get("cloak", "")).is_empty()
	var has_shield: bool = not str(visual_gear.get("shield", "")).is_empty()
	var has_weapon: bool = not str(visual_gear.get("weapon", "")).is_empty()

	if _armor_group != null:
		_armor_group.visible = has_armor
	if _headgear_group != null:
		_headgear_group.visible = has_head
	if _cloak_top != null:
		_cloak_top.visible = has_cloak
	if _shield_mount != null:
		_shield_mount.visible = has_shield
	if _weapon_mount != null:
		_weapon_mount.visible = has_weapon
		for wt in _weapon_meshes.keys():
			var wn: Node3D = _weapon_meshes[wt] as Node3D
			if wn != null:
				wn.visible = (wt == _current_weapon_type)

	for slot in ["armor", "head", "cloak", "shield", "weapon"]:
		var iid: String = str(visual_gear.get(slot, ""))
		if iid.is_empty():
			_gear_tints[slot] = Color(1.0, 1.0, 1.0, 1.0)
		else:
			var info: Dictionary = SSNEItemCatalog.get_item(iid)
			_gear_tints[slot] = info.get("tint", Color(1.0, 1.0, 1.0, 1.0)) as Color

	if _skin_mat != null:
		_skin_mat.albedo_color = hurt_col
	if _tunic_mat != null:
		_tunic_mat.albedo_color = hurt_col
	if _armor_mat != null:
		var at: Color = _gear_tints["armor"] as Color
		_armor_mat.albedo_color = Color(at.r * hurt_col.r, at.g * hurt_col.g, at.b * hurt_col.b, 1.0)
	if _headgear_mat != null:
		var ht: Color = _gear_tints["head"] as Color
		_headgear_mat.albedo_color = Color(ht.r * hurt_col.r, ht.g * hurt_col.g, ht.b * hurt_col.b, 1.0)
	if _cloak_mat != null:
		var ct: Color = _gear_tints["cloak"] as Color
		_cloak_mat.albedo_color = Color(ct.r * hurt_col.r, ct.g * hurt_col.g, ct.b * hurt_col.b, 1.0)
	if _shield_mat != null:
		var st: Color = _gear_tints["shield"] as Color
		_shield_mat.albedo_color = Color(st.r * hurt_col.r, st.g * hurt_col.g, st.b * hurt_col.b, 1.0)
	if _weapon_mat != null:
		var wt_col: Color = _gear_tints["weapon"] as Color
		_weapon_mat.albedo_color = Color(wt_col.r * hurt_col.r, wt_col.g * hurt_col.g, wt_col.b * hurt_col.b, 1.0)
		var seal_spec: Dictionary = ART_BIBLE.get_seal_spec(active_seal_key)
		var seal_col: Color = seal_spec.get("color", Color(0.95, 0.56, 0.14)) as Color
		_weapon_mat.emission_enabled = true
		_weapon_mat.emission = seal_col
		_weapon_mat.emission_energy_multiplier = 0.22


# ==============================================================================
# BIOMECHANICAL 3D ANIMATION DRIVER (360-DEGREE NATURAL LOCOMOTION & COMBAT)
# ==============================================================================

func update_pose(delta: float, world_facing: Vector3, anim_state: int, anim_progress: float, move_speed_ratio: float, is_moving: bool) -> void:
	if _body_yaw == null or _pelvis == null:
		return

	_idle_time += delta

	# Smooth 360-degree facing rotation (Godot +Z is forward on our rig)
	if world_facing.length() > 0.05:
		var target_yaw: float = atan2(world_facing.x, world_facing.z)
		_current_yaw = lerp_angle(_current_yaw, target_yaw, minf(1.0, delta * 15.0))
	_body_yaw.rotation.y = _current_yaw

	# Target joint rotations (in radians) & pelvis offset
	var pelv_y: float = 0.90
	var pelv_rot := Vector3.ZERO
	var torso_rot := Vector3.ZERO
	var head_rot := Vector3.ZERO
	var arm_l_s := Vector3(0.08, 0.0, 0.10)
	var arm_l_e := Vector3(-0.32, 0.0, 0.0)
	var arm_r_s := Vector3(0.10, 0.0, -0.10)
	var arm_r_e := Vector3(-0.34, 0.0, 0.0)
	var leg_l_h := Vector3.ZERO
	var leg_l_k := Vector3.ZERO
	var leg_r_h := Vector3.ZERO
	var leg_r_k := Vector3.ZERO
	var cloak_t_x: float = 0.16 + 0.05 * sin(_idle_time * 2.4)
	var cloak_b_x: float = 0.08 + 0.06 * cos(_idle_time * 2.9)

	# State indices match SSNE3DPlayer.AnimState:
	# 0:IDLE, 1:RUN, 2:ATTACK_1, 3:ATTACK_2, 4:ATTACK_3, 5:DODGE, 6:SEAL_CAST,
	# 7:HURT, 8:DEATH, 9:BLOCK, 10:PARRY, 11:STAGGER, 12:INTERACT
	match anim_state:
		0: # IDLE — Grounded warrior breathing & poised stance
			var br: float = sin(_idle_time * 2.6)
			pelv_y = 0.90 + 0.012 * br
			torso_rot = Vector3(0.04 + 0.02 * br, 0.10, 0.0)
			head_rot = Vector3(-0.02 * br, -0.08, 0.0)
			arm_l_s = Vector3(-0.18 + 0.03 * br, 0.14, 0.14)
			arm_l_e = Vector3(-0.55, 0.0, 0.0)
			arm_r_s = Vector3(0.14 - 0.03 * br, -0.10, -0.14)
			arm_r_e = Vector3(-0.46, 0.0, 0.0)
			leg_l_h = Vector3(-0.06, 0.0, 0.04)
			leg_l_k = Vector3(0.10, 0.0, 0.0)
			leg_r_h = Vector3(0.06, 0.0, -0.04)
			leg_r_k = Vector3(0.06, 0.0, 0.0)

		1: # RUN / WALK — Natural opposite-phase stride with true knee bend (zero stiff waddle!)
			var spd: float = clampf(move_speed_ratio, 0.45, 1.15)
			_walk_phase += delta * (8.6 * spd)
			var s: float = sin(_walk_phase)
			var c: float = cos(_walk_phase)
			var stride_amp: float = lerpf(0.38, 0.62, clampf((spd - 0.45) / 0.55, 0.0, 1.0))

			# Double-frequency vertical stride bob (lowest at mid-stride, highest at passing)
			pelv_y = 0.88 + absf(c) * 0.048 * spd
			pelv_rot = Vector3(0.06 * spd, -s * 0.10, c * 0.03)
			torso_rot = Vector3(0.14 * spd, s * 0.14, 0.0)
			head_rot = Vector3(-0.08 * spd, -s * 0.06, 0.0)

			# Left & Right leg swing with realistic knee flexion on swing-through
			leg_l_h = Vector3(-s * stride_amp, 0.0, 0.02)
			leg_l_k = Vector3(maxf(0.06, (s * 0.55 + 0.35) * 0.85 * spd), 0.0, 0.0)
			leg_r_h = Vector3(s * stride_amp, 0.0, -0.02)
			leg_r_k = Vector3(maxf(0.06, (-s * 0.55 + 0.35) * 0.85 * spd), 0.0, 0.0)

			# Opposite-phase arm counter-swing (shield arm stays slightly tighter)
			arm_l_s = Vector3(s * stride_amp * 0.55 - 0.15, 0.10, 0.12)
			arm_l_e = Vector3(-0.62 - maxf(0.0, -s) * 0.25, 0.0, 0.0)
			arm_r_s = Vector3(-s * stride_amp * 0.72 + 0.08, -0.06, -0.14)
			arm_r_e = Vector3(-0.48 - maxf(0.0, s) * 0.32, 0.0, 0.0)

			# Dynamic trailing cloak
			cloak_t_x = 0.44 * spd + 0.08 * sin(_walk_phase * 2.0)
			cloak_b_x = 0.26 * spd + 0.10 * cos(_walk_phase * 2.0)

		2: # ATTACK_1 — Primary Slash / Spear Thrust (windup 0..0.35 -> strike 0.35..0.7 -> recover)
			var p: float = clampf(anim_progress, 0.0, 1.0)
			var swing: float = sin(clampf((p - 0.22) / 0.48, 0.0, 1.0) * PI)
			var wind: float = 1.0 - clampf(p / 0.28, 0.0, 1.0)
			pelv_y = 0.86 - 0.04 * swing
			if _current_weapon_type == "spear":
				torso_rot = Vector3(0.18 * swing, -0.45 * wind + 0.52 * swing, 0.0)
				arm_r_s = Vector3(0.45 * wind - 1.25 * swing, -0.15, -0.10)
				arm_r_e = Vector3(-0.95 * wind - 0.15 * swing, 0.0, 0.0)
			elif _current_weapon_type == "hammer" or _current_weapon_type == "axe":
				torso_rot = Vector3(-0.18 * wind + 0.32 * swing, -0.35 * wind + 0.35 * swing, 0.0)
				arm_r_s = Vector3(-2.15 * wind + 0.55 * swing, -0.18, -0.22)
				arm_r_e = Vector3(-0.55 * wind - 0.18 * swing, 0.0, 0.0)
			else:
				torso_rot = Vector3(0.14 * swing, -0.52 * wind + 0.65 * swing, 0.0)
				arm_r_s = Vector3(-1.10 * wind - 0.35 * swing, -0.55 * wind + 0.85 * swing, -0.45 * wind)
				arm_r_e = Vector3(-0.62 * wind - 0.20 * swing, 0.0, 0.0)
			arm_l_s = Vector3(-0.35, 0.32, 0.18)
			arm_l_e = Vector3(-0.78, 0.0, 0.0)
			leg_l_h = Vector3(-0.28 * swing, 0.0, 0.05)
			leg_l_k = Vector3(0.38 * swing, 0.0, 0.0)
			leg_r_h = Vector3(0.24 * swing, 0.0, -0.05)
			leg_r_k = Vector3(0.22 * swing, 0.0, 0.0)
			cloak_t_x = 0.52 * swing + 0.22

		3: # ATTACK_2 — Reverse Backhand Cleave
			var p2: float = clampf(anim_progress, 0.0, 1.0)
			var sw2: float = sin(clampf((p2 - 0.18) / 0.52, 0.0, 1.0) * PI)
			var wd2: float = 1.0 - clampf(p2 / 0.25, 0.0, 1.0)
			pelv_y = 0.85 - 0.03 * sw2
			torso_rot = Vector3(0.16 * sw2, 0.55 * wd2 - 0.62 * sw2, 0.0)
			arm_r_s = Vector3(-0.85 * wd2 - 0.45 * sw2, 0.72 * wd2 - 0.75 * sw2, -0.35 * sw2)
			arm_r_e = Vector3(-0.50, 0.0, 0.0)
			arm_l_s = Vector3(-0.30, 0.28, 0.20)
			arm_l_e = Vector3(-0.75, 0.0, 0.0)
			leg_l_h = Vector3(0.22 * sw2, 0.0, 0.04)
			leg_l_k = Vector3(0.26 * sw2, 0.0, 0.0)
			leg_r_h = Vector3(-0.26 * sw2, 0.0, -0.04)
			leg_r_k = Vector3(0.36 * sw2, 0.0, 0.0)
			cloak_t_x = 0.58 * sw2 + 0.20

		4: # ATTACK_3 — Heavy Overhead Finisher Slam
			var p3: float = clampf(anim_progress, 0.0, 1.0)
			var rise: float = sin(clampf(p3 / 0.42, 0.0, 1.0) * PI * 0.5) if p3 < 0.42 else 0.0
			var slam: float = clampf((p3 - 0.36) / 0.32, 0.0, 1.0)
			pelv_y = 0.90 + 0.10 * rise - 0.14 * slam
			torso_rot = Vector3(-0.26 * rise + 0.44 * slam, 0.22 * (1.0 - slam), 0.0)
			arm_r_s = Vector3(-2.45 * rise + 0.45 * slam, -0.10, -0.18)
			arm_r_e = Vector3(-0.42 * rise - 0.15 * slam, 0.0, 0.0)
			arm_l_s = Vector3(-0.75 * rise - 0.20 * slam, 0.25, 0.25)
			arm_l_e = Vector3(-0.65, 0.0, 0.0)
			leg_l_h = Vector3(-0.38 * slam, 0.0, 0.06)
			leg_l_k = Vector3(0.56 * slam, 0.0, 0.0)
			leg_r_h = Vector3(0.28 * slam, 0.0, -0.06)
			leg_r_k = Vector3(0.34 * slam, 0.0, 0.0)
			cloak_t_x = 0.65 * slam + 0.25

		5: # DODGE — Low Aerodynamic Dash
			pelv_y = 0.72
			torso_rot = Vector3(0.58, 0.0, 0.0)
			head_rot = Vector3(-0.38, 0.0, 0.0)
			arm_l_s = Vector3(0.45, 0.0, 0.22)
			arm_l_e = Vector3(-0.85, 0.0, 0.0)
			arm_r_s = Vector3(0.55, 0.0, -0.22)
			arm_r_e = Vector3(-0.70, 0.0, 0.0)
			leg_l_h = Vector3(-0.55, 0.0, 0.0)
			leg_l_k = Vector3(0.92, 0.0, 0.0)
			leg_r_h = Vector3(0.48, 0.0, 0.0)
			leg_r_k = Vector3(0.45, 0.0, 0.0)
			cloak_t_x = 0.92
			cloak_b_x = 0.42

		6: # SEAL_CAST — Heroic Seven Seals Channeling Raise
			var ps: float = sin(clampf(anim_progress, 0.0, 1.0) * PI)
			pelv_y = 0.92 + 0.05 * ps
			torso_rot = Vector3(-0.14 * ps, 0.0, 0.0)
			head_rot = Vector3(-0.18 * ps, 0.0, 0.0)
			arm_r_s = Vector3(-2.35 * ps, 0.0, -0.28 * ps)
			arm_r_e = Vector3(-0.22, 0.0, 0.0)
			arm_l_s = Vector3(-1.35 * ps, 0.25, 0.35 * ps)
			arm_l_e = Vector3(-0.45, 0.0, 0.0)
			cloak_t_x = 0.68 * ps + 0.18
			cloak_b_x = 0.36 * ps + 0.10

		7, 11: # HURT / STAGGER — Impact Recoil
			var hr: float = sin(clampf(anim_progress, 0.0, 1.0) * PI)
			pelv_y = 0.84 - 0.04 * hr
			torso_rot = Vector3(-0.34 * hr, 0.16 * hr, 0.0)
			head_rot = Vector3(-0.28 * hr, 0.0, 0.0)
			arm_l_s = Vector3(-0.25 * hr, 0.0, 0.55 * hr)
			arm_r_s = Vector3(-0.25 * hr, 0.0, -0.55 * hr)
			leg_l_h = Vector3(0.18 * hr, 0.0, 0.0)
			leg_l_k = Vector3(0.28 * hr, 0.0, 0.0)
			cloak_t_x = 0.05

		8: # DEATH — Collapse onto ground
			var dp: float = clampf(anim_progress, 0.0, 1.0)
			pelv_y = lerpf(0.90, 0.22, dp)
			pelv_rot = Vector3(lerpf(0.0, 1.38, dp), 0.0, lerpf(0.0, 0.25, dp))
			arm_l_s = Vector3(-0.4 * dp, 0.0, 0.7 * dp)
			arm_r_s = Vector3(-0.4 * dp, 0.0, -0.7 * dp)
			leg_l_k = Vector3(0.45 * dp, 0.0, 0.0)
			leg_r_k = Vector3(0.32 * dp, 0.0, 0.0)

		9: # BLOCK — Braced Shield Guard across Chest
			pelv_y = 0.80
			torso_rot = Vector3(0.12, -0.42, 0.0)
			head_rot = Vector3(-0.06, 0.38, 0.0)
			arm_l_s = Vector3(-0.92, 0.68, -0.10)
			arm_l_e = Vector3(-0.95, 0.0, 0.0)
			arm_r_s = Vector3(0.25, -0.20, -0.25)
			arm_r_e = Vector3(-0.75, 0.0, 0.0)
			leg_l_h = Vector3(-0.32, 0.0, 0.06)
			leg_l_k = Vector3(0.48, 0.0, 0.0)
			leg_r_h = Vector3(0.26, 0.0, -0.06)
			leg_r_k = Vector3(0.32, 0.0, 0.0)

		10: # PARRY — Explosive Outward Deflection Sweep
			var pp: float = sin(clampf(anim_progress, 0.0, 1.0) * PI)
			pelv_y = 0.86
			torso_rot = Vector3(0.08, 0.48 * pp, 0.0)
			arm_l_s = Vector3(-1.10 * pp, -0.55 * pp, 0.45 * pp)
			arm_l_e = Vector3(-0.45, 0.0, 0.0)
			arm_r_s = Vector3(-1.25 * pp, 0.45 * pp, -0.35 * pp)
			arm_r_e = Vector3(-0.35, 0.0, 0.0)
			cloak_t_x = 0.55 * pp + 0.18

		12: # INTERACT — Forward Lean & Hand Reach
			var ip: float = sin(clampf(anim_progress, 0.0, 1.0) * PI)
			pelv_y = 0.86
			torso_rot = Vector3(0.28 * ip, 0.0, 0.0)
			arm_r_s = Vector3(-1.05 * ip, 0.0, -0.08)
			arm_r_e = Vector3(-0.30, 0.0, 0.0)

	# Smoothly blend joints for fluid transitions (zero robotic snapping!)
	var blend: float = minf(1.0, delta * (24.0 if anim_state >= 2 else 16.0))
	_pelvis.position.y = lerpf(_pelvis.position.y, pelv_y, blend)
	_pelvis.rotation = _pelvis.rotation.lerp(pelv_rot, blend)
	_torso.rotation = _torso.rotation.lerp(torso_rot, blend)
	_head_pivot.rotation = _head_pivot.rotation.lerp(head_rot, blend)
	_arm_l_shoulder.rotation = _arm_l_shoulder.rotation.lerp(arm_l_s, blend)
	_arm_l_elbow.rotation = _arm_l_elbow.rotation.lerp(arm_l_e, blend)
	_arm_r_shoulder.rotation = _arm_r_shoulder.rotation.lerp(arm_r_s, blend)
	_arm_r_elbow.rotation = _arm_r_elbow.rotation.lerp(arm_r_e, blend)
	_leg_l_hip.rotation = _leg_l_hip.rotation.lerp(leg_l_h, blend)
	_leg_l_knee.rotation = _leg_l_knee.rotation.lerp(leg_l_k, blend)
	_leg_r_hip.rotation = _leg_r_hip.rotation.lerp(leg_r_h, blend)
	_leg_r_knee.rotation = _leg_r_knee.rotation.lerp(leg_r_k, blend)
	if _cloak_top != null:
		_cloak_top.rotation.x = lerpf(_cloak_top.rotation.x, cloak_t_x, minf(1.0, delta * 12.0))
	if _cloak_bot != null:
		_cloak_bot.rotation.x = lerpf(_cloak_bot.rotation.x, cloak_b_x, minf(1.0, delta * 10.0))
