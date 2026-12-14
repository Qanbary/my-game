extends RefCounted
class_name SSNE3DModularEquipment
## ==============================================================================
## SEVEN SEALS — BOOK I: MODULAR 3D EQUIPMENT & CHARACTER RECONSTRUCTION (V2)
## ==============================================================================
## Attaches cleanly onto any live SSNELowPolyHumanoidRig (26-joint anatomical rig)
## without duplicating the character skeleton or touching the production player.
## V2 Reconstruction Upgrades:
## - Sculpted facial readability overlay (brow ridge, nose bridge, Achaemenid beard/hair)
## - Refined heroic armor thickness, beveled lamellar cuirass, double-tier pauldrons
## - Distinct Equipped / Held / Carried / Stored states (drawn in hand vs. sheathed)
## - All 22 canonical skeletal attachment sockets preserved & synced with SSNEPlayerState
## - OpenGL ES 3.0 Mobile Safe
## ==============================================================================

const RIG_CLASS = preload("res://scripts/character/ssne_lowpoly_humanoid_rig.gd")

var _rig: Node3D = null
var _sockets: Dictionary = {}
var _attached_meshes: Dictionary = {}
var _equipped_ids: Dictionary = {}
var _weapon_drawn: bool = false
var _mat_metal: ShaderMaterial = null
var _mat_leather: ShaderMaterial = null
var _mat_cloth: ShaderMaterial = null
var _mat_wood: ShaderMaterial = null
var _mat_skin: ShaderMaterial = null


func attach_to_rig(rig: Node3D) -> bool:
	if rig == null or not is_instance_valid(rig):
		return false
	_rig = rig
	_mat_metal = RIG_CLASS._make_sculptural_mat(0.34, 0.74, 0.28)
	_mat_leather = RIG_CLASS._make_sculptural_mat(0.80, 0.0, 0.16)
	_mat_cloth = RIG_CLASS._make_sculptural_mat(0.90, 0.0, 0.14)
	_mat_wood = RIG_CLASS._make_sculptural_mat(0.84, 0.0, 0.14)
	_mat_skin = RIG_CLASS._make_sculptural_mat(0.76, 0.0, 0.18)
	_register_canonical_sockets()
	return true


func _find_joint(jname: String) -> Node3D:
	if _rig == null:
		return null
	var n: Node = _rig.find_child(jname, true, false)
	return n as Node3D


func _ensure_socket(socket_name: String, parent_joint: Node3D, local_pos: Vector3, local_rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	if parent_joint == null:
		return null
	var existing: Node = parent_joint.get_node_or_null(socket_name)
	if existing is Node3D:
		_sockets[socket_name] = existing as Node3D
		return existing as Node3D
	var sock := Node3D.new()
	sock.name = socket_name
	sock.position = local_pos
	sock.rotation_degrees = local_rot_deg
	parent_joint.add_child(sock)
	_sockets[socket_name] = sock
	return sock


func _register_canonical_sockets() -> void:
	_sockets.clear()
	var j_pelvis: Node3D = _find_joint("Joint_Pelvis")
	var j_chest: Node3D = _find_joint("Joint_Chest")
	var j_neck: Node3D = _find_joint("Joint_Neck")
	var j_head: Node3D = _find_joint("Joint_Head")
	var j_sh_l: Node3D = _find_joint("Joint_Shoulder_L")
	var j_sh_r: Node3D = _find_joint("Joint_Shoulder_R")
	var j_fa_l: Node3D = _find_joint("Joint_ForearmTwist_L")
	var j_fa_r: Node3D = _find_joint("Joint_ForearmTwist_R")
	var j_wr_l: Node3D = _find_joint("Joint_Wrist_L")
	var j_wr_r: Node3D = _find_joint("Joint_Wrist_R")
	var j_hip_l: Node3D = _find_joint("Joint_Hip_L")
	var j_hip_r: Node3D = _find_joint("Joint_Hip_R")
	var j_an_l: Node3D = _find_joint("Joint_Ankle_L")
	var j_an_r: Node3D = _find_joint("Joint_Ankle_R")

	# 1-3. Head & Neck
	_ensure_socket("Socket_Headwear", j_head, Vector3(0.0, 0.165, 0.0))
	_ensure_socket("Socket_Helmet", j_head, Vector3(0.0, 0.145, 0.0))
	_ensure_socket("Socket_Neck", j_neck, Vector3(0.0, 0.04, 0.0))

	# 4-7. Torso & Shoulders
	_ensure_socket("Socket_TorsoClothing", j_chest, Vector3(0.0, 0.08, 0.0))
	_ensure_socket("Socket_ChestArmor", j_chest, Vector3(0.0, 0.085, 0.0))
	_ensure_socket("Socket_Shoulder_L", j_sh_l, Vector3(-0.022, 0.022, 0.0))
	_ensure_socket("Socket_Shoulder_R", j_sh_r, Vector3(0.022, 0.022, 0.0))

	# 8-11. Arms & Gloves
	_ensure_socket("Socket_Arm_L", j_fa_l, Vector3(0.0, -0.13, 0.0))
	_ensure_socket("Socket_Arm_R", j_fa_r, Vector3(0.0, -0.13, 0.0))
	_ensure_socket("Socket_Glove_L", j_wr_l, Vector3(0.0, -0.02, 0.0))
	_ensure_socket("Socket_Glove_R", j_wr_r, Vector3(0.0, -0.02, 0.0))

	# 12-15. Waist, Belt & Tools
	_ensure_socket("Socket_Waist", j_pelvis, Vector3(0.0, 0.08, 0.0))
	_ensure_socket("Socket_Belt", j_pelvis, Vector3(0.0, 0.085, 0.0))
	_ensure_socket("Socket_BeltAccessory", j_pelvis, Vector3(0.185, 0.04, -0.02))
	_ensure_socket("Socket_UtilityTool", j_pelvis, Vector3(0.16, 0.02, 0.09))

	# 16-19. Legs & Boots
	_ensure_socket("Socket_Leg_L", j_hip_l, Vector3(0.0, -0.20, 0.0))
	_ensure_socket("Socket_Leg_R", j_hip_r, Vector3(0.0, -0.20, 0.0))
	_ensure_socket("Socket_Boot_L", j_an_l, Vector3(0.0, 0.0, 0.0))
	_ensure_socket("Socket_Boot_R", j_an_r, Vector3(0.0, 0.0, 0.0))

	# 20-25. Back, Backpack, Cloak, Quiver & Shield Storage
	_ensure_socket("Socket_Back", j_chest, Vector3(0.0, 0.14, 0.16))
	_ensure_socket("Socket_Backpack", j_chest, Vector3(0.0, 0.10, 0.18))
	_ensure_socket("Socket_Cloak", j_chest, Vector3(0.0, 0.23, 0.02))
	_ensure_socket("Socket_Quiver", j_chest, Vector3(-0.11, 0.14, 0.17), Vector3(8.0, 0.0, 26.0))
	var existing_shield_back: Node3D = _find_joint("ShieldBackSocket")
	if existing_shield_back != null:
		_sockets["Socket_ShieldStorage"] = existing_shield_back
	else:
		_ensure_socket("Socket_ShieldStorage", j_chest, Vector3(-0.02, 0.15, 0.165), Vector3(5.0, -90.0, -6.0))

	# 26-29. Main Hand, Off Hand, Bow & Weapon Sheath
	var existing_wpn: Node3D = _find_joint("WeaponSocket")
	if existing_wpn != null:
		_sockets["Socket_MainHand"] = existing_wpn
	else:
		_ensure_socket("Socket_MainHand", j_wr_r, Vector3(0.0, -0.056, -0.022))

	var existing_shld: Node3D = _find_joint("ShieldSocket")
	if existing_shld != null:
		_sockets["Socket_OffHand"] = existing_shld
	else:
		_ensure_socket("Socket_OffHand", j_fa_l, Vector3(-0.06, -0.08, 0.0))

	_ensure_socket("Socket_Bow", j_wr_l, Vector3(-0.03, -0.04, -0.04), Vector3(0.0, 0.0, 12.0))

	var existing_scab: Node3D = _find_joint("ScabbardWeaponSocket")
	if existing_scab != null:
		_sockets["Socket_WeaponSheath"] = existing_scab
	else:
		_ensure_socket("Socket_WeaponSheath", j_pelvis, Vector3(-0.175, 0.02, 0.02), Vector3(-44.0, -8.0, -10.0))


## V2 Character Reconstruction: Adds sculpted facial readability & Achaemenid beard/hair silhouette
func apply_facial_and_silhouette_polish(skin_col: Color, hair_col: Color, with_beard: bool = true, beard_length: float = 1.0) -> void:
	var j_head: Node3D = _find_joint("Joint_Head")
	if j_head == null:
		return
	var old_face: Node = j_head.get_node_or_null("V2_FacialSculpt")
	if old_face != null:
		old_face.queue_free()

	var froot := Node3D.new()
	froot.name = "V2_FacialSculpt"
	j_head.add_child(froot)

	# Defined brow ridge & nose bridge for clear 3/4 isometric facial readability
	_add_mesh(froot, "BrowRidge", RIG_CLASS._build_faceted_box(Vector3(0.115, 0.024, 0.032), Vector3(0.0, 0.132, -0.106), skin_col.darkened(0.08), 601), _mat_skin)
	_add_mesh(froot, "NoseBridge", RIG_CLASS._build_faceted_prism(4, 0.016, 0.022, 0.010, 0.014, 0.082, 0.130, skin_col, 602), _mat_skin, Vector3(0.0, 0.0, -0.112))
	# Sculpted Achaemenid hair crown & side locks
	_add_mesh(froot, "HairBackFlow", RIG_CLASS._build_faceted_prism(7, 0.112, 0.092, 0.098, 0.088, 0.04, 0.19, hair_col, 603), _mat_cloth, Vector3(0.0, 0.01, 0.032))

	if with_beard:
		var bh: float = 0.095 * beard_length
		# Iconic squared-tapered Achaemenid beard + moustache
		_add_mesh(froot, "Moustache", RIG_CLASS._build_faceted_box(Vector3(0.092, 0.022, 0.034), Vector3(0.0, 0.068, -0.106), hair_col, 604), _mat_cloth)
		_add_mesh(froot, "BeardMain", RIG_CLASS._build_faceted_prism(6, 0.062, 0.044, 0.082, 0.056, 0.055 - bh, 0.065, hair_col, 605), _mat_cloth, Vector3(0.0, 0.0, -0.088))


func set_weapon_drawn(drawn: bool) -> void:
	_weapon_drawn = drawn
	if _rig != null and _rig.has_method("set_combat_drawn"):
		_rig.call("set_combat_drawn", drawn)


func is_weapon_drawn() -> bool:
	return _weapon_drawn


func get_socket(socket_name: String) -> Node3D:
	return _sockets.get(socket_name, null) as Node3D


func get_socket_names() -> Array:
	return _sockets.keys()


func get_equipped_ids() -> Dictionary:
	return _equipped_ids.duplicate()


func _add_mesh(parent: Node3D, mname: String, mesh: ArrayMesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = mname
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _clear_attached(slot_key: String) -> void:
	if not _attached_meshes.has(slot_key):
		return
	var nodes: Variant = _attached_meshes[slot_key]
	if nodes is Array:
		for n_var in (nodes as Array):
			var n: Node = n_var as Node
			if n != null and is_instance_valid(n):
				n.queue_free()
	elif nodes is Node and is_instance_valid(nodes as Node):
		(nodes as Node).queue_free()
	_attached_meshes.erase(slot_key)


## Equip or detach a modular 3D item cleanly without rebuilding the base character
func equip_slot(slot_key: String, item_id: String) -> void:
	if _rig == null or not is_instance_valid(_rig):
		return
	_clear_attached(slot_key)
	if item_id.is_empty():
		_equipped_ids.erase(slot_key)
		_sync_native_rig_toggles()
		return
	_equipped_ids[slot_key] = item_id

	var bronze := Color(0.74, 0.56, 0.30)
	var bronze_dark := Color(0.52, 0.38, 0.20)
	var gold := Color(0.88, 0.72, 0.34)
	var leather := Color(0.36, 0.22, 0.13)
	var lapis := Color(0.18, 0.34, 0.58)
	var crimson := Color(0.64, 0.18, 0.16)

	match slot_key:
		"helmet":
			var sock: Node3D = get_socket("Socket_Helmet")
			if sock != null:
				var root := Node3D.new()
				root.name = "Equip_Helmet_" + item_id
				# Sculpted Achaemenid Bronze Kulah Helmet with cheek-guards, brow band & fluted crest
				_add_mesh(root, "Dome", RIG_CLASS._build_faceted_prism(8, 0.120, 0.130, 0.084, 0.094, -0.02, 0.135, bronze, 501), _mat_metal)
				_add_mesh(root, "Crown", RIG_CLASS._build_faceted_prism(8, 0.084, 0.094, 0.024, 0.026, 0.13, 0.215, gold, 502), _mat_metal)
				_add_mesh(root, "BrowBand", RIG_CLASS._build_faceted_prism(8, 0.128, 0.138, 0.124, 0.134, -0.032, 0.008, gold, 503), _mat_metal)
				_add_mesh(root, "CrestPlume", RIG_CLASS._build_faceted_box(Vector3(0.028, 0.082, 0.155), Vector3(0.0, 0.205, 0.028), crimson, 504), _mat_cloth)
				for side: float in [-1.0, 1.0]:
					_add_mesh(root, "CheekGuard_%.0f" % side, RIG_CLASS._build_faceted_box(Vector3(0.022, 0.088, 0.068), Vector3(side * 0.108, -0.055, -0.015), bronze_dark, 505), _mat_metal)
				sock.add_child(root)
				_attached_meshes[slot_key] = [root]

		"neck":
			var sock: Node3D = get_socket("Socket_Neck")
			if sock != null:
				var torc := _add_mesh(sock, "Equip_Torc", RIG_CLASS._build_faceted_prism(8, 0.084, 0.084, 0.080, 0.080, -0.015, 0.018, gold, 511), _mat_metal)
				_attached_meshes[slot_key] = [torc]

		"chest_armor":
			var sock: Node3D = get_socket("Socket_ChestArmor")
			if sock != null:
				var root := Node3D.new()
				root.name = "Equip_ChestArmor_" + item_id
				# Multi-tiered Achaemenid Lamellar Cuirass with chest plate, abdominal lames & lapis sash
				_add_mesh(root, "UpperCuirass", RIG_CLASS._build_faceted_prism(6, 0.194, 0.142, 0.228, 0.154, -0.02, 0.155, bronze, 521), _mat_metal)
				_add_mesh(root, "LowerLames", RIG_CLASS._build_faceted_prism(6, 0.178, 0.132, 0.194, 0.142, -0.11, -0.015, bronze_dark, 524), _mat_metal)
				_add_mesh(root, "WingedSunEmblem", RIG_CLASS._build_faceted_box(Vector3(0.125, 0.068, 0.028), Vector3(0.0, 0.072, -0.156), gold, 522), _mat_metal)
				_add_mesh(root, "LapisWaistSash", RIG_CLASS._build_faceted_prism(6, 0.186, 0.138, 0.184, 0.136, -0.125, -0.085, lapis, 523), _mat_cloth)
				sock.add_child(root)
				_attached_meshes[slot_key] = [root]

		"shoulders":
			var sl: Node3D = get_socket("Socket_Shoulder_L")
			var sr: Node3D = get_socket("Socket_Shoulder_R")
			var arr: Array = []
			if sl != null:
				var lroot := Node3D.new()
				lroot.name = "Equip_Pauldron_L"
				_add_mesh(lroot, "Cap", RIG_CLASS._build_faceted_prism(6, 0.094, 0.098, 0.064, 0.068, -0.035, 0.068, bronze, 531), _mat_metal, Vector3(-0.015, 0.012, 0.0), Vector3(0.0, 0.0, 14.0))
				_add_mesh(lroot, "Trim", RIG_CLASS._build_faceted_prism(6, 0.098, 0.102, 0.094, 0.098, -0.048, -0.022, gold, 533), _mat_metal, Vector3(-0.015, 0.012, 0.0), Vector3(0.0, 0.0, 14.0))
				sl.add_child(lroot)
				arr.append(lroot)
			if sr != null:
				var rroot := Node3D.new()
				rroot.name = "Equip_Pauldron_R"
				_add_mesh(rroot, "Cap", RIG_CLASS._build_faceted_prism(6, 0.094, 0.098, 0.064, 0.068, -0.035, 0.068, bronze, 532), _mat_metal, Vector3(0.015, 0.012, 0.0), Vector3(0.0, 0.0, -14.0))
				_add_mesh(rroot, "Trim", RIG_CLASS._build_faceted_prism(6, 0.098, 0.102, 0.094, 0.098, -0.048, -0.022, gold, 534), _mat_metal, Vector3(0.015, 0.012, 0.0), Vector3(0.0, 0.0, -14.0))
				sr.add_child(rroot)
				arr.append(rroot)
			_attached_meshes[slot_key] = arr

		"bracers":
			var al: Node3D = get_socket("Socket_Arm_L")
			var ar: Node3D = get_socket("Socket_Arm_R")
			var arr: Array = []
			if al != null:
				arr.append(_add_mesh(al, "Equip_Bracer_L", RIG_CLASS._build_faceted_prism(8, 0.052, 0.054, 0.060, 0.062, -0.09, 0.07, bronze, 541), _mat_metal))
			if ar != null:
				arr.append(_add_mesh(ar, "Equip_Bracer_R", RIG_CLASS._build_faceted_prism(8, 0.052, 0.054, 0.060, 0.062, -0.09, 0.07, bronze, 542), _mat_metal))
			_attached_meshes[slot_key] = arr

		"gloves":
			var gl: Node3D = get_socket("Socket_Glove_L")
			var gr: Node3D = get_socket("Socket_Glove_R")
			var arr: Array = []
			if gl != null:
				arr.append(_add_mesh(gl, "Equip_Glove_L", RIG_CLASS._build_faceted_box(Vector3(0.072, 0.082, 0.054), Vector3(0.0, -0.025, 0.0), leather, 545), _mat_leather))
			if gr != null:
				arr.append(_add_mesh(gr, "Equip_Glove_R", RIG_CLASS._build_faceted_box(Vector3(0.072, 0.082, 0.054), Vector3(0.0, -0.025, 0.0), leather, 546), _mat_leather))
			_attached_meshes[slot_key] = arr

		"belt_accessory":
			var sock: Node3D = get_socket("Socket_BeltAccessory")
			if sock != null:
				var root := Node3D.new()
				root.name = "Equip_BeltPouch"
				_add_mesh(root, "Pouch", RIG_CLASS._build_faceted_box(Vector3(0.085, 0.125, 0.095), Vector3(0.0, -0.04, 0.0), leather, 551), _mat_leather)
				_add_mesh(root, "Clasp", RIG_CLASS._build_faceted_box(Vector3(0.032, 0.028, 0.024), Vector3(0.042, -0.02, 0.0), gold, 552), _mat_metal)
				sock.add_child(root)
				_attached_meshes[slot_key] = [root]

		"backpack":
			var sock: Node3D = get_socket("Socket_Backpack")
			if sock != null:
				var root := Node3D.new()
				root.name = "Equip_TravelerPack"
				_add_mesh(root, "PackBody", RIG_CLASS._build_faceted_box(Vector3(0.28, 0.34, 0.16), Vector3(0.0, -0.04, 0.06), leather, 561), _mat_leather)
				_add_mesh(root, "Bedroll", RIG_CLASS._build_faceted_prism(7, 0.068, 0.068, 0.068, 0.068, -0.17, 0.17, crimson, 562), _mat_cloth, Vector3(0.0, 0.16, 0.06), Vector3(0.0, 0.0, 90.0))
				_add_mesh(root, "BrassBuckle", RIG_CLASS._build_faceted_box(Vector3(0.055, 0.055, 0.025), Vector3(0.0, 0.02, 0.145), gold, 563), _mat_metal)
				sock.add_child(root)
				_attached_meshes[slot_key] = [root]

		"bow_quiver":
			var qsock: Node3D = get_socket("Socket_Quiver")
			var arr: Array = []
			if qsock != null:
				var qroot := Node3D.new()
				qroot.name = "Equip_Quiver"
				_add_mesh(qroot, "QuiverTube", RIG_CLASS._build_faceted_prism(6, 0.042, 0.042, 0.054, 0.054, -0.26, 0.18, leather, 571), _mat_leather)
				_add_mesh(qroot, "QuiverRim", RIG_CLASS._build_faceted_prism(6, 0.058, 0.058, 0.058, 0.058, 0.15, 0.19, gold, 572), _mat_metal)
				for ai: int in range(3):
					var ax: float = (float(ai) - 1.0) * 0.022
					_add_mesh(qroot, "Arrow_%d" % ai, RIG_CLASS._build_faceted_prism(4, 0.006, 0.006, 0.006, 0.006, 0.18, 0.34, Color(0.76, 0.62, 0.42), 573 + ai), _mat_wood, Vector3(ax, 0.0, 0.0))
					_add_mesh(qroot, "Fletch_%d" % ai, RIG_CLASS._build_faceted_box(Vector3(0.024, 0.055, 0.008), Vector3(ax, 0.32, 0.0), crimson, 576 + ai), _mat_cloth)
				_add_mesh(qroot, "BowLimbTop", RIG_CLASS._build_faceted_prism(5, 0.018, 0.014, 0.012, 0.010, 0.0, 0.44, Color(0.46, 0.28, 0.14), 580), _mat_wood, Vector3(0.07, 0.02, 0.02), Vector3(14.0, 0.0, -18.0))
				_add_mesh(qroot, "BowLimbBot", RIG_CLASS._build_faceted_prism(5, 0.012, 0.010, 0.018, 0.014, -0.44, 0.0, Color(0.46, 0.28, 0.14), 581), _mat_wood, Vector3(0.07, 0.02, 0.02), Vector3(-14.0, 0.0, 18.0))
				qsock.add_child(qroot)
				arr.append(qroot)
			_attached_meshes[slot_key] = arr

		"utility_tool":
			var sock: Node3D = get_socket("Socket_UtilityTool")
			if sock != null:
				var lroot := Node3D.new()
				lroot.name = "Equip_HipLantern"
				_add_mesh(lroot, "LanternCap", RIG_CLASS._build_faceted_prism(6, 0.048, 0.048, 0.018, 0.018, 0.02, 0.07, bronze, 591), _mat_metal)
				_add_mesh(lroot, "LanternGlass", RIG_CLASS._build_faceted_prism(6, 0.036, 0.036, 0.040, 0.040, -0.08, 0.02, Color(0.98, 0.78, 0.34), 592), _mat_metal)
				_add_mesh(lroot, "LanternBase", RIG_CLASS._build_faceted_prism(6, 0.042, 0.042, 0.042, 0.042, -0.10, -0.08, bronze, 593), _mat_metal)
				sock.add_child(lroot)
				_attached_meshes[slot_key] = [lroot]

	_sync_native_rig_toggles()


func unequip_slot(slot_key: String) -> void:
	equip_slot(slot_key, "")


func _sync_native_rig_toggles() -> void:
	if _rig == null or not _rig.has_method("sync_visual_gear"):
		return
	var weapon_id: String = str(_equipped_ids.get("weapon", ""))
	var weapon_type: String = "sword"
	if weapon_id.contains("greatsword") or weapon_id.contains("shamshir"):
		weapon_type = "greatsword"
	elif weapon_id.contains("axe") or weapon_id.contains("sagaris"):
		weapon_type = "axe"
	elif weapon_id.contains("spear"):
		weapon_type = "spear"
	elif weapon_id.contains("mace"):
		weapon_type = "mace"
	elif weapon_id.contains("dagger"):
		weapon_type = "dagger"

	var vg: Dictionary = {
		"weapon": weapon_id,
		"shield": str(_equipped_ids.get("shield", "")),
		"accessory": str(_equipped_ids.get("cloak", "")),
		"head": "" if _equipped_ids.has("helmet") else str(_equipped_ids.get("headwear", "headband_lapis")),
		"armor": "" if _equipped_ids.has("chest_armor") else "",
	}
	_rig.call("sync_visual_gear", vg, weapon_type)


## Syncs modular 3D sockets from the authoritative SSNEPlayerState inventory ownership
func sync_from_player_state(host_node: Node) -> bool:
	if host_node == null or not host_node.is_inside_tree():
		return false
	var ps: Node = host_node.get_node_or_null("/root/SSNEPlayerState")
	if ps == null:
		return false

	var eq_var: Variant = ps.get("equipped")
	if typeof(eq_var) != TYPE_DICTIONARY:
		eq_var = ps.get("equipped_items")
	if typeof(eq_var) != TYPE_DICTIONARY:
		return false

	var eq: Dictionary = eq_var as Dictionary
	if eq.is_empty():
		return false

	var slot_map: Dictionary = {
		"weapon": "weapon",
		"main_hand": "weapon",
		"shield": "shield",
		"off_hand": "shield",
		"head": "helmet",
		"helmet": "helmet",
		"chest": "chest_armor",
		"armor": "chest_armor",
		"shoulders": "shoulders",
		"cloak": "cloak",
		"back": "backpack",
		"bag": "belt_accessory",
		"bracers": "bracers",
		"gloves": "gloves",
		"neck": "neck",
	}
	for src_k in eq.keys():
		var mapped: String = str(slot_map.get(str(src_k), ""))
		var val: String = str(eq[src_k])
		if not mapped.is_empty() and not val.is_empty():
			equip_slot(mapped, val)
	return true
