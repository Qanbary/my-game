class_name SSNE3DEnemy
extends CharacterBody3D

const TACTICAL_ENGINE = preload("res://scripts/world/ssne_tactical_combat_engine.gd")
## Seven Seals — 3D Articulated Enemy Controller (ES 3.0 Safe)
## - Supports 3D Low-Poly Articulated Humanoid Rig (sword_shield, archer, mage, bruiser) + legacy Sprite3D fallback
## - Ranged projectiles for Archer (arrow) and Mage (arcane firebolt)
## - Crimson-Gold 3D Target Selection Ring (set_targeted)
## - Lootable Corpse State: stays on ground with golden loot sparkle/beacon until looted, then fades & respawns

signal enemy_defeated(enemy_name: String, xp_reward: int, siglos_reward: int)
signal hit_camera_shake(intensity: float)
signal loot_changed(enemy: SSNE3DEnemy)

enum State { PATROL, ALERT, CHASE, WINDUP, ATTACK, RECOVER, STAGGER, VULNERABLE, RETREAT, DEAD }

const LOWPOLY_RIG = preload("res://scripts/character/ssne_lowpoly_humanoid_rig.gd")
const GRAVITY: float = 24.0

var enemy_name_fa: String = "راهزن جاده شاهی"
var enemy_archetype: String = "sword_shield"  # "sword_shield", "archer", "mage", "bruiser"
var archetype_label_fa: String = "شمشیر و سپر"
var use_lowpoly_rig: bool = false
var tex_path: String = "res://assets/enemies/eny_road_bandit_ast_b1_042.png"
var max_hp: int = 85
var hp: int = 85
var attack_damage: int = 10
var move_speed: float = 3.9
var aggro_radius: float = 7.5
var leash_radius: float = 16.0
var attack_range: float = 2.35
var xp_reward: int = 30
var siglos_reward: int = 16
var respawn_delay: float = 24.0
var sprite_pixel_size: float = 0.0190
var is_boss: bool = false
var boss_phase: int = 1

# Lootable Drop System
var loot_table: Array = []   # Array of item_id strings from SSNEItemCatalog
var loot_items: Array = []   # Active unlooted drops: [{"type":"coins"|"item", "item_id":String, "qty":int}]
var is_lootable: bool = false

var home_pos: Vector3 = Vector3.ZERO
var _state: int = State.PATROL
var _state_timer: float = 0.0
var _patrol_target: Vector3 = Vector3.ZERO
var _knockback_vel: Vector3 = Vector3.ZERO
var _walk_t: float = 0.0
var _t: float = 0.0
var _facing_right: bool = false
var _yaw: float = 0.0
var _sprite_base_y: float = 1.15
var _has_anim_sheet: bool = false
var _anim_frame: int = 0
var _anim_timer: float = 0.0
var _hurt_flash_timer: float = 0.0
var _leash_returning: bool = false
var _strafe_sign: float = 1.0
var _base_rig_scale: Vector3 = Vector3.ONE
var _is_targeted: bool = false
var _statuses: Dictionary = {}   # status_key -> {"time": float, "tick": float, "dps": float}
var _rng := RandomNumberGenerator.new()

var _sprite: Sprite3D = null
var _lp_rig: Node3D = null
var _weapon_attach_root: Node3D = null
var _shadow_disc: MeshInstance3D = null
var _telegraph_ring: MeshInstance3D = null
var _target_ring: MeshInstance3D = null
var _loot_ring: MeshInstance3D = null
var _loot_label: Label3D = null
var _stun_halo: Node3D = null
var _hp_root: Node3D = null
var _hp_fill: MeshInstance3D = null
var _name_lbl: Label3D = null
var _col_shape: CollisionShape3D = null


func _ready() -> void:
	add_to_group("enemies_3d")
	_rng.randomize()
	home_pos = global_position
	hp = max_hp
	_yaw = _rng.randf_range(-PI, PI)
	_pick_patrol_target()
	_build_visual_rig()
	_update_hp_bar()


func is_alive() -> bool:
	return _state != State.DEAD and hp > 0


func has_unlooted_items() -> bool:
	return _state == State.DEAD and is_lootable and not loot_items.is_empty()


func get_loot_items() -> Array:
	return loot_items.duplicate(true)


func set_targeted(active: bool) -> void:
	_is_targeted = active
	if _target_ring != null and is_instance_valid(_target_ring):
		_target_ring.visible = active and is_alive()


func take_loot_at(idx: int) -> Dictionary:
	if idx < 0 or idx >= loot_items.size():
		return {}
	var taken: Dictionary = loot_items[idx] as Dictionary
	loot_items.remove_at(idx)
	loot_changed.emit(self)
	if loot_items.is_empty():
		_finish_looting_corpse()
	return taken


func clear_all_loot() -> void:
	loot_items.clear()
	loot_changed.emit(self)
	_finish_looting_corpse()


func _finish_looting_corpse() -> void:
	is_lootable = false
	if _loot_ring != null and is_instance_valid(_loot_ring):
		_loot_ring.visible = false
	if _loot_label != null and is_instance_valid(_loot_label):
		_loot_label.visible = false
	# Begin respawn countdown after corpse is fully looted
	_state_timer = minf(_state_timer, respawn_delay)
	if _lp_rig != null and is_instance_valid(_lp_rig):
		var tw := create_tween()
		tw.tween_property(_lp_rig, "scale", Vector3(0.01, 0.01, 0.01), 0.45)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_lp_rig):
				_lp_rig.visible = false
		)
	elif _sprite != null and is_instance_valid(_sprite):
		var tw2 := create_tween()
		tw2.tween_property(_sprite, "modulate:a", 0.0, 0.40)
		tw2.tween_callback(func() -> void:
			if is_instance_valid(_sprite):
				_sprite.visible = false
		)


func _build_visual_rig() -> void:
	_col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 1.65
	_col_shape.shape = cap
	_col_shape.position = Vector3(0.0, 0.85, 0.0)
	add_child(_col_shape)

	# Crimson-Gold Target Selection Ring (visible when player targets this enemy)
	_target_ring = MeshInstance3D.new()
	var trm := TorusMesh.new()
	trm.inner_radius = 0.68
	trm.outer_radius = 0.84
	trm.rings = 20
	trm.ring_segments = 8
	_target_ring.mesh = trm
	_target_ring.scale = Vector3(1.0, 0.10, 1.0)
	_target_ring.position = Vector3(0.0, 0.07, 0.0)
	var trmat := StandardMaterial3D.new()
	trmat.albedo_color = Color(1.0, 0.24, 0.16, 0.90)
	trmat.emission_enabled = true
	trmat.emission = Color(1.0, 0.30, 0.14)
	trmat.emission_energy_multiplier = 2.6
	trmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	trmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_target_ring.material_override = trmat
	_target_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_target_ring.visible = false
	add_child(_target_ring)

	# Golden Loot Ring + Floating Label (visible when enemy is dead & has unlooted drops)
	_loot_ring = MeshInstance3D.new()
	var lrm := TorusMesh.new()
	lrm.inner_radius = 0.62
	lrm.outer_radius = 0.78
	lrm.rings = 18
	lrm.ring_segments = 8
	_loot_ring.mesh = lrm
	_loot_ring.scale = Vector3(1.0, 0.12, 1.0)
	_loot_ring.position = Vector3(0.0, 0.09, 0.0)
	var lrmat := StandardMaterial3D.new()
	lrmat.albedo_color = Color(1.0, 0.84, 0.24, 0.92)
	lrmat.emission_enabled = true
	lrmat.emission = Color(1.0, 0.78, 0.20)
	lrmat.emission_energy_multiplier = 3.0
	lrmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lrmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_loot_ring.material_override = lrmat
	_loot_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_loot_ring.visible = false
	add_child(_loot_ring)

	_loot_label = Label3D.new()
	_loot_label.text = "🎒 غنیمت — لمس کنید"
	_loot_label.position = Vector3(0.0, 1.45, 0.0)
	_loot_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_loot_label.no_depth_test = true
	_loot_label.render_priority = 6
	_loot_label.font_size = 24
	_loot_label.outline_size = 6
	_loot_label.modulate = Color(1.0, 0.88, 0.34, 1.0)
	_loot_label.outline_modulate = Color(0.05, 0.03, 0.02, 1.0)
	_loot_label.pixel_size = 0.0080
	_loot_label.visible = false
	add_child(_loot_label)

	# Crimson Attack Windup Telegraph Ring
	_telegraph_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.16
	tm.rings = 16
	tm.ring_segments = 8
	_telegraph_ring.mesh = tm
	_telegraph_ring.scale = Vector3(1.0, 0.10, 1.0)
	_telegraph_ring.position = Vector3(0.0, 0.08, 0.0)
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.95, 0.14, 0.12, 0.82)
	tmat.emission_enabled = true
	tmat.emission = Color(1.0, 0.18, 0.12)
	tmat.emission_energy_multiplier = 3.0
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_telegraph_ring.material_override = tmat
	_telegraph_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	if use_lowpoly_rig:
		_build_lowpoly_bandit_rig()
	else:
		# Legacy 3D Pixel-Art Enemy Sprite
		_sprite = Sprite3D.new()
		var base_name: String = tex_path.get_file().get_basename()
		var sheet_path: String = "res://assets/animations/enemies/%s_sheet.png" % base_name
		if ResourceLoader.exists(sheet_path):
			_sprite.texture = load(sheet_path) as Texture2D
			_sprite.hframes = 4
			_sprite.vframes = 5
			_sprite.frame_coords = Vector2i(0, 0)
			_has_anim_sheet = true
		elif ResourceLoader.exists(tex_path):
			_sprite.texture = load(tex_path) as Texture2D
			_has_anim_sheet = false
		_sprite.pixel_size = sprite_pixel_size
		_sprite.centered = true
		var cell_h: float = (float(_sprite.texture.get_height()) / 5.0) if (_has_anim_sheet and _sprite.texture != null) else (float(_sprite.texture.get_height()) if _sprite.texture != null else 128.0)
		_sprite_base_y = (cell_h * 0.5 - 4.0) * sprite_pixel_size + 0.04
		_sprite.position = Vector3(0.0, _sprite_base_y, 0.0)
		_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		_sprite.shaded = true
		_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(_sprite)

	# 3D Spinning Dizzy Stars Halo (visible during Stun / سرگیجه)
	_stun_halo = Node3D.new()
	_stun_halo.name = "StunDizzyHalo"
	_stun_halo.position = Vector3(0.0, 2.26, 0.0)
	_stun_halo.visible = false
	add_child(_stun_halo)

	var halo_ring := MeshInstance3D.new()
	var hrm := TorusMesh.new()
	hrm.inner_radius = 0.34
	hrm.outer_radius = 0.38
	hrm.rings = 16
	hrm.ring_segments = 6
	halo_ring.mesh = hrm
	halo_ring.scale = Vector3(1.0, 0.22, 1.0)
	var hrmat := StandardMaterial3D.new()
	hrmat.albedo_color = Color(1.0, 0.86, 0.24, 0.85)
	hrmat.emission_enabled = true
	hrmat.emission = Color(1.0, 0.82, 0.20)
	hrmat.emission_energy_multiplier = 2.6
	hrmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hrmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_ring.material_override = hrmat
	halo_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stun_halo.add_child(halo_ring)

	for si in range(3):
		var ang: float = float(si) * (TAU / 3.0)
		var star := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.085
		sm.height = 0.17
		sm.radial_segments = 8
		sm.rings = 5
		star.mesh = sm
		star.position = Vector3(cos(ang) * 0.38, 0.04, sin(ang) * 0.38)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(1.0, 0.96, 0.42, 1.0)
		smat.emission_enabled = true
		smat.emission = Color(1.0, 0.88, 0.24)
		smat.emission_energy_multiplier = 3.5
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		star.material_override = smat
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stun_halo.add_child(star)

	# Overhead Dark-Iron HP Bar + Crimson Name Label
	_hp_root = Node3D.new()
	_hp_root.position = Vector3(0.0, 2.55, 0.0)
	add_child(_hp_root)

	var bg := MeshInstance3D.new()
	var bgm := QuadMesh.new()
	bgm.size = Vector2(1.44, 0.17)
	bg.mesh = bgm
	var bgmat := StandardMaterial3D.new()
	bgmat.albedo_color = Color(0.05, 0.04, 0.05, 0.92)
	bgmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bgmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bgmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bgmat.billboard_keep_scale = true
	bgmat.no_depth_test = true
	bgmat.render_priority = 1
	bg.material_override = bgmat
	bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_root.add_child(bg)

	_hp_fill = MeshInstance3D.new()
	var fm := QuadMesh.new()
	fm.size = Vector2(1.34, 0.10)
	_hp_fill.mesh = fm
	_hp_fill.position = Vector3.ZERO
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.86, 0.14, 0.14, 1.0)
	fmat.emission_enabled = true
	fmat.emission = Color(0.94, 0.18, 0.14)
	fmat.emission_energy_multiplier = 1.4
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fmat.billboard_keep_scale = true
	fmat.no_depth_test = true
	fmat.render_priority = 2
	_hp_fill.material_override = fmat
	_hp_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hp_root.add_child(_hp_fill)

	_name_lbl = Label3D.new()
	_name_lbl.text = enemy_name_fa
	_name_lbl.position = Vector3(0.0, 0.28, 0.0)
	_name_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_lbl.no_depth_test = true
	_name_lbl.font_size = 24
	_name_lbl.outline_size = 6
	_name_lbl.modulate = Color(1.0, 0.56, 0.42, 1.0)
	_name_lbl.outline_modulate = Color(0.04, 0.02, 0.03, 1.0)
	_name_lbl.pixel_size = 0.0078
	_hp_root.add_child(_name_lbl)


func _build_lowpoly_bandit_rig() -> void:
	_lp_rig = LOWPOLY_RIG.new()
	_lp_rig.name = "LowPolyBandit3D"
	var sc: float = 1.07 if enemy_archetype == "bruiser" else (0.97 if enemy_archetype == "archer" else 1.0)
	_lp_rig.scale = Vector3.ONE * sc
	add_child(_lp_rig)

	var cfg: Dictionary = {
		"skin": Color(0.76, 0.57, 0.42),
		"tunic": Color(0.24, 0.18, 0.17),
		"cloak": Color(0.48, 0.12, 0.12),
		"trim": Color(0.78, 0.58, 0.24),
		"boot": Color(0.18, 0.13, 0.10),
		"belt": Color(0.26, 0.16, 0.10),
		"hair": Color(0.12, 0.09, 0.08),
		"has_cloak": true,
		"has_hood": true,
		"is_hero": false,
		"seed": abs(enemy_name_fa.hash()) % 997,
	}
	match enemy_archetype:
		"archer":
			cfg["tunic"] = Color(0.22, 0.26, 0.18)
			cfg["cloak"] = Color(0.18, 0.28, 0.18)
			cfg["trim"] = Color(0.84, 0.68, 0.30)
			cfg["has_hood"] = true
		"mage":
			cfg["tunic"] = Color(0.18, 0.12, 0.28)
			cfg["cloak"] = Color(0.32, 0.10, 0.42)
			cfg["trim"] = Color(0.36, 0.82, 0.94)
			cfg["has_hood"] = true
		"bruiser":
			cfg["tunic"] = Color(0.30, 0.14, 0.12)
			cfg["cloak"] = Color(0.56, 0.14, 0.10)
			cfg["trim"] = Color(0.92, 0.72, 0.28)
			cfg["has_hood"] = false
		_:  # sword_shield
			cfg["tunic"] = Color(0.26, 0.20, 0.18)
			cfg["cloak"] = Color(0.52, 0.14, 0.14)
			cfg["trim"] = Color(0.82, 0.64, 0.28)
			cfg["has_hood"] = false

	_lp_rig.build_character(cfg)

	# Attach signature 3D archetype weapon meshes directly to the bandit rig
	_weapon_attach_root = Node3D.new()
	_weapon_attach_root.name = "ArchetypeWeapons"
	_lp_rig.add_child(_weapon_attach_root)

	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.76, 0.78, 0.82)
	metal_mat.metallic = 0.72
	metal_mat.roughness = 0.32

	var bronze_mat := StandardMaterial3D.new()
	bronze_mat.albedo_color = Color(0.80, 0.60, 0.26)
	bronze_mat.metallic = 0.65
	bronze_mat.roughness = 0.36

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.42, 0.26, 0.14)
	wood_mat.roughness = 0.82

	match enemy_archetype:
		"archer":
			# Curved Composite Bow held on left side + Quiver on back
			var bow_root := Node3D.new()
			bow_root.position = Vector3(-0.34, 1.15, -0.32)
			bow_root.rotation_degrees = Vector3(12.0, 15.0, -8.0)
			_weapon_attach_root.add_child(bow_root)
			var upper_limb := MeshInstance3D.new()
			var ulm := BoxMesh.new()
			ulm.size = Vector3(0.045, 0.56, 0.06)
			upper_limb.mesh = ulm
			upper_limb.position = Vector3(0.0, 0.26, -0.05)
			upper_limb.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
			upper_limb.material_override = wood_mat
			bow_root.add_child(upper_limb)
			var lower_limb := MeshInstance3D.new()
			var llm := BoxMesh.new()
			llm.size = Vector3(0.045, 0.56, 0.06)
			lower_limb.mesh = llm
			lower_limb.position = Vector3(0.0, -0.26, -0.05)
			lower_limb.rotation_degrees = Vector3(16.0, 0.0, 0.0)
			lower_limb.material_override = wood_mat
			bow_root.add_child(lower_limb)
			var bstring := MeshInstance3D.new()
			var bsm := CylinderMesh.new()
			bsm.top_radius = 0.009
			bsm.bottom_radius = 0.009
			bsm.height = 1.02
			bstring.mesh = bsm
			bstring.position = Vector3(0.0, 0.0, 0.05)
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(0.92, 0.88, 0.78)
			bstring.material_override = smat
			bow_root.add_child(bstring)
			# Quiver on back
			var quiver := MeshInstance3D.new()
			var qm := CylinderMesh.new()
			qm.top_radius = 0.08
			qm.bottom_radius = 0.06
			qm.height = 0.58
			quiver.mesh = qm
			quiver.position = Vector3(0.14, 1.32, 0.24)
			quiver.rotation_degrees = Vector3(10.0, 0.0, -18.0)
			quiver.material_override = wood_mat
			_weapon_attach_root.add_child(quiver)

		"mage":
			# Tall Arcane Staff with glowing turquoise/violet crystal orb
			var staff := Node3D.new()
			staff.position = Vector3(0.36, 1.05, -0.26)
			staff.rotation_degrees = Vector3(8.0, 0.0, -6.0)
			_weapon_attach_root.add_child(staff)
			var pole := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.028
			pm.bottom_radius = 0.032
			pm.height = 1.92
			pole.mesh = pm
			pole.material_override = wood_mat
			staff.add_child(pole)
			var orb := MeshInstance3D.new()
			var om := SphereMesh.new()
			om.radius = 0.14
			om.height = 0.28
			om.radial_segments = 12
			om.rings = 8
			orb.mesh = om
			orb.position = Vector3(0.0, 1.04, 0.0)
			var omat := StandardMaterial3D.new()
			omat.albedo_color = Color(0.42, 0.88, 1.0, 0.95)
			omat.emission_enabled = true
			omat.emission = Color(0.54, 0.36, 1.0)
			omat.emission_energy_multiplier = 3.2
			orb.material_override = omat
			staff.add_child(orb)

		"bruiser":
			# Heavy Sagaris Battle Axe
			var axe := Node3D.new()
			axe.position = Vector3(0.38, 1.08, -0.34)
			axe.rotation_degrees = Vector3(-42.0, 0.0, -8.0)
			_weapon_attach_root.add_child(axe)
			var haft := MeshInstance3D.new()
			var hm := CylinderMesh.new()
			hm.top_radius = 0.028
			hm.bottom_radius = 0.030
			hm.height = 1.15
			haft.mesh = hm
			haft.material_override = wood_mat
			axe.add_child(haft)
			var head := MeshInstance3D.new()
			var hdm := BoxMesh.new()
			hdm.size = Vector3(0.06, 0.34, 0.42)
			head.mesh = hdm
			head.position = Vector3(0.0, 0.44, -0.10)
			head.material_override = metal_mat
			axe.add_child(head)

		_:  # sword_shield
			# Persian Sword on right + Round Bronze Shield on left
			var sword := Node3D.new()
			sword.position = Vector3(0.36, 1.04, -0.36)
			sword.rotation_degrees = Vector3(-52.0, 0.0, -6.0)
			_weapon_attach_root.add_child(sword)
			var blade := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.045, 0.82, 0.10)
			blade.mesh = bm
			blade.position = Vector3(0.0, 0.40, 0.0)
			blade.material_override = metal_mat
			sword.add_child(blade)
			var guard := MeshInstance3D.new()
			var gm := BoxMesh.new()
			gm.size = Vector3(0.24, 0.05, 0.08)
			guard.mesh = gm
			guard.material_override = bronze_mat
			sword.add_child(guard)

			var shield := MeshInstance3D.new()
			var shm := CylinderMesh.new()
			shm.top_radius = 0.38
			shm.bottom_radius = 0.38
			shm.height = 0.07
			shm.radial_segments = 16
			shield.mesh = shm
			shield.position = Vector3(-0.38, 1.08, -0.26)
			shield.rotation_degrees = Vector3(90.0, 18.0, 0.0)
			var shmat := StandardMaterial3D.new()
			shmat.albedo_color = Color(0.46, 0.14, 0.14)
			shmat.metallic = 0.35
			shmat.roughness = 0.48
			shield.material_override = shmat
			_weapon_attach_root.add_child(shield)
			var boss_rim := MeshInstance3D.new()
			var brm := SphereMesh.new()
			brm.radius = 0.11
			brm.height = 0.14
			boss_rim.mesh = brm
			boss_rim.position = Vector3(0.0, 0.05, 0.0)
			boss_rim.material_override = bronze_mat
			shield.add_child(boss_rim)


func _fire_ranged_projectile(target_player: SSNE3DPlayer, dmg_out: int, dmg_type: String = "physical") -> void:
	var parent_3d: Node3D = get_parent() as Node3D
	if parent_3d == null or target_player == null or not is_instance_valid(target_player):
		return
	var proj := MeshInstance3D.new()
	var start_pos: Vector3 = global_position + Vector3(0.0, 1.35, 0.0)
	var proj_spd: float = 13.5 if enemy_archetype == "mage" else 17.5
	var aimed_pt: Vector3 = TACTICAL_ENGINE.compute_predictive_aim(start_pos, target_player.global_position, target_player.velocity, proj_spd, 0.45 if enemy_archetype == "mage" else 0.58)
	var end_pos: Vector3 = aimed_pt + Vector3(0.0, 1.05, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.emission_enabled = true

	if enemy_archetype == "mage":
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		sm.radial_segments = 10
		sm.rings = 6
		proj.mesh = sm
		pmat.albedo_color = Color(0.68, 0.32, 1.0, 1.0)
		pmat.emission = Color(0.56, 0.28, 1.0)
		pmat.emission_energy_multiplier = 3.5
	else:
		# Archer Arrow
		var cm := CylinderMesh.new()
		cm.top_radius = 0.022
		cm.bottom_radius = 0.022
		cm.height = 0.82
		proj.mesh = cm
		pmat.albedo_color = Color(1.0, 0.78, 0.28, 1.0)
		pmat.emission = Color(1.0, 0.56, 0.16)
		pmat.emission_energy_multiplier = 2.4

	proj.material_override = pmat
	proj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent_3d.add_child(proj)
	proj.global_position = start_pos
	var dir_v: Vector3 = (end_pos - start_pos)
	if dir_v.length() > 0.05:
		proj.look_at(end_pos, Vector3.UP)
		if enemy_archetype != "mage":
			proj.rotate_object_local(Vector3.RIGHT, PI * 0.5)

	var dist: float = maxf(1.0, start_pos.distance_to(end_pos))
	var flight_t: float = clampf(dist / 16.0, 0.16, 0.52)
	var origin_snap: Vector3 = global_position
	var tw := parent_3d.create_tween()
	tw.tween_property(proj, "global_position", end_pos, flight_t)
	tw.tween_callback(func() -> void:
		if is_instance_valid(proj):
			proj.queue_free()
		if is_instance_valid(target_player) and is_alive():
			var d_hit: float = target_player.global_position.distance_to(end_pos)
			if d_hit <= 2.35:
				target_player.take_player_hit(dmg_out, origin_snap, dmg_type)
	)


func _pick_patrol_target() -> void:
	var ang: float = _rng.randf_range(0.0, TAU)
	var dist: float = _rng.randf_range(0.9, 2.2)
	_patrol_target = home_pos + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)


func _get_player() -> SSNE3DPlayer:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as SSNE3DPlayer
	return null


func _physics_process(delta: float) -> void:
	_t += delta

	if _state == State.DEAD:
		if is_lootable:
			if _loot_ring != null and is_instance_valid(_loot_ring):
				var lp: float = 1.0 + 0.12 * sin(_t * 5.0)
				_loot_ring.scale = Vector3(lp, 0.12, lp)
			if _loot_label != null and is_instance_valid(_loot_label):
				_loot_label.position.y = 1.38 + sin(_t * 3.2) * 0.08
		_state_timer -= delta
		if _state_timer <= 0.0:
			_respawn()
		return

	if _target_ring != null and is_instance_valid(_target_ring) and _target_ring.visible:
		var tp: float = 1.0 + 0.08 * sin(_t * 6.5)
		_target_ring.scale = Vector3(tp, 0.10, tp)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	var p: SSNE3DPlayer = _get_player()
	var dist_to_player: float = 999.0
	var to_player: Vector3 = Vector3.ZERO
	if p != null:
		to_player = p.global_position - global_position
		to_player.y = 0.0
		dist_to_player = to_player.length()

	_step_statuses(delta)
	if _hurt_flash_timer > 0.0:
		_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - delta)

	var dist_from_home: float = Vector2(global_position.x - home_pos.x, global_position.z - home_pos.z).length()
	var desired_vel := Vector3.ZERO
	var speed_mult: float = 0.55 if _statuses.has("slow") else (1.18 if (is_boss and boss_phase >= 2) else 1.0)
	var eff_speed: float = move_speed * speed_mult

	var is_stunned_now: bool = (_state == State.STAGGER) or _statuses.has("stunned")
	if _stun_halo != null and is_instance_valid(_stun_halo):
		_stun_halo.visible = is_stunned_now and is_alive()
		if _stun_halo.visible:
			_stun_halo.rotation.y += delta * 5.2
	if _lp_rig != null and is_instance_valid(_lp_rig) and is_alive():
		_lp_rig.rotation_degrees.z = (sin(_t * 8.5) * 6.5) if is_stunned_now else lerpf(_lp_rig.rotation_degrees.z, 0.0, minf(1.0, delta * 10.0))

	if _state == State.STAGGER or _state == State.VULNERABLE:
		_telegraph_ring.visible = false
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state = State.CHASE if dist_to_player <= aggro_radius * 1.3 else State.PATROL

	elif _state == State.PATROL:
		_telegraph_ring.visible = false
		if _leash_returning:
			if hp < max_hp:
				hp = mini(max_hp, hp + maxi(1, int(ceil(float(max_hp) * 0.22 * delta))))
				_update_hp_bar()
			if dist_from_home <= 1.8:
				_leash_returning = false
		if not _leash_returning and dist_to_player <= aggro_radius:
			_state = State.ALERT
			_state_timer = 0.22
			_anim_frame = 0
			_strafe_sign = 1.0 if _rng.randf() > 0.5 else -1.0
			_alert_nearby_allies(7.5)
		else:
			var to_patrol: Vector3 = _patrol_target - global_position
			to_patrol.y = 0.0
			if to_patrol.length() < 0.65:
				_leash_returning = false
				_state_timer -= delta
				if _state_timer <= 0.0:
					_pick_patrol_target()
					_state_timer = _rng.randf_range(2.0, 4.2)
			else:
				var spd_f: float = 0.92 if _leash_returning else 0.42
				desired_vel = to_patrol.normalized() * (eff_speed * spd_f)

	elif _state == State.ALERT:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state = State.CHASE

	elif _state == State.CHASE:
		_telegraph_ring.visible = false
		if dist_to_player > aggro_radius * 1.65 or dist_from_home > leash_radius:
			_state = State.PATROL
			_leash_returning = true
			_patrol_target = home_pos
		elif attack_range > 3.5 and dist_to_player < 3.4 and dist_from_home < leash_radius * 0.85:
			# Tactical Ranged Kiting: Archers & Mages create distance when player closes in
			_state = State.RETREAT
			_state_timer = _rng.randf_range(0.65, 1.05)
		elif dist_to_player <= attack_range:
			_state = State.WINDUP
			_state_timer = 0.44 if (is_boss and boss_phase >= 2) else (1.08 if enemy_archetype == "mage" else (0.72 if enemy_archetype == "archer" else (0.64 if enemy_archetype == "bruiser" else 0.50)))
			_anim_frame = 0
			_telegraph_ring.visible = true
			if _sprite != null:
				_sprite.modulate = Color(1.22, 0.70, 0.58, 1.0)
		else:
			var chase_dir: Vector3 = to_player.normalized()
			var sep_vec: Vector3 = _compute_separation_steering()
			desired_vel = (chase_dir + sep_vec * 0.72).normalized() * eff_speed

	elif _state == State.WINDUP:
		_state_timer -= delta
		var pulse: float = 1.0 + 0.14 * sin(_t * 28.0)
		_telegraph_ring.scale = Vector3(pulse, 0.10, pulse)
		if _state_timer <= 0.0:
			_telegraph_ring.visible = false
			if _sprite != null:
				_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if p != null:
				var dmg_out: int = int(round(float(attack_damage) * (1.25 if (is_boss and boss_phase >= 2) else 1.0)))
				if attack_range > 3.5:
					var proj_dmg_type: String = "shadow" if enemy_archetype == "mage" else "physical"
					_fire_ranged_projectile(p, dmg_out, proj_dmg_type)
				elif dist_to_player <= attack_range + 0.85:
					p.take_player_hit(dmg_out, global_position)
			_state = State.ATTACK
			_state_timer = 0.28
			_anim_frame = 0

	elif _state == State.ATTACK:
		_state_timer -= delta
		if _state_timer <= 0.0:
			if is_boss or enemy_archetype == "bruiser":
				_state = State.VULNERABLE
				_state_timer = 0.90 if is_boss else 0.78
			elif attack_range > 3.5 and dist_to_player < 4.2 and dist_from_home < leash_radius * 0.85:
				_state = State.RETREAT
				_state_timer = _rng.randf_range(0.65, 1.00)
			else:
				_state = State.RECOVER
				_state_timer = 0.85 if attack_range > 3.5 else 0.62

	elif _state == State.RECOVER or _state == State.RETREAT:
		_state_timer -= delta
		if _state == State.RETREAT and to_player.length() > 0.1:
			var away: Vector3 = -to_player.normalized()
			var strafe := Vector3(-away.z, 0.0, away.x) * (_strafe_sign * 0.42)
			var sep_r: Vector3 = _compute_separation_steering()
			desired_vel = (away + strafe + sep_r * 0.55).normalized() * (eff_speed * 0.78)
		elif _state == State.RECOVER:
			var sep_idle: Vector3 = _compute_separation_steering()
			if sep_idle.length_squared() > 0.04:
				desired_vel = sep_idle * (eff_speed * 0.45)
		if _state_timer <= 0.0:
			_state = State.CHASE if dist_to_player <= aggro_radius * 1.4 else State.PATROL

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)
	velocity.x = desired_vel.x + _knockback_vel.x
	velocity.z = desired_vel.z + _knockback_vel.z
	move_and_slide()

	if absf(velocity.x) > 0.22:
		_facing_right = velocity.x > 0.0
	elif p != null and dist_to_player <= aggro_radius * 1.5:
		_facing_right = to_player.x > 0.0

	var spd: float = Vector2(desired_vel.x, desired_vel.z).length()
	if _lp_rig != null and is_instance_valid(_lp_rig):
		var face_vec: Vector3 = to_player if (p != null and (_state != State.PATROL or dist_to_player <= aggro_radius * 1.4)) else desired_vel
		if Vector2(face_vec.x, face_vec.z).length() > 0.12:
			var target_yaw: float = atan2(-face_vec.x, -face_vec.z)
			_yaw = lerp_angle(_yaw, target_yaw, minf(1.0, delta * 10.0))
		_lp_rig.rotation.y = _yaw
		var lp_st: String = "idle"
		if _hurt_flash_timer > 0.0:
			lp_st = "hurt"
		elif _state == State.WINDUP or _state == State.ATTACK:
			lp_st = "attack_1"
		elif spd > 0.25:
			lp_st = "run"
		if _lp_rig.has_method("update_pose"):
			_lp_rig.update_pose(delta, lp_st, clampf(spd / maxf(1.0, eff_speed), 0.0, 1.0), 0.0, _t)

	if _sprite != null:
		_sprite.flip_h = not _facing_right
		if _has_anim_sheet:
			_sprite.position.y = _sprite_base_y
			_update_enemy_sheet_frame(delta, spd)
		else:
			if spd > 0.3:
				_walk_t += delta * 10.0
				_sprite.position.y = _sprite_base_y + absf(sin(_walk_t)) * 0.06
			else:
				_sprite.position.y = _sprite_base_y


func _update_enemy_sheet_frame(delta: float, move_spd: float) -> void:
	if _hurt_flash_timer > 0.0:
		_sprite.frame_coords = Vector2i(0, 4)
		return
	if _state == State.DEAD:
		_sprite.frame_coords = Vector2i(3, 4)
		return
	if _state == State.STAGGER or _state == State.VULNERABLE:
		_sprite.frame_coords = Vector2i(1, 4)
		return
	if _state == State.WINDUP:
		var prog: float = clampf(1.0 - (_state_timer / 0.52), 0.0, 0.99)
		_sprite.frame_coords = Vector2i(int(prog * 4.0), 2)
		return
	if _state == State.ATTACK:
		var prog: float = clampf(1.0 - (_state_timer / 0.28), 0.0, 0.99)
		_sprite.frame_coords = Vector2i(int(prog * 4.0), 3)
		return
	var row: int = 1 if move_spd > 0.25 else 0
	var dur: float = 0.13 if row == 1 else 0.28
	_anim_timer += delta
	if _anim_timer >= dur:
		_anim_timer -= dur
		_anim_frame = (_anim_frame + 1) % 4
	_sprite.frame_coords = Vector2i(_anim_frame, row)


func apply_status(status_key: String, duration: float = 3.5, dps: float = 0.0) -> void:
	if _state == State.DEAD:
		return
	var sk: String = status_key.to_lower()
	_statuses[sk] = {"time": duration, "tick": 0.85, "dps": dps}
	var label_map: Dictionary = {
		"bleeding": "خونریزی!",
		"poison": "مسموم!",
		"burning": "آتش‌گرفته!",
		"stagger": "تزلزل!",
		"stunned": "گیج شد!",
		"armor_break": "زره شکست!",
		"slow": "کند شد!",
	}
	SSNE3DCombatVFX.spawn_status_pulse(get_parent() as Node3D, global_position, sk, str(label_map.get(sk, "")))
	if sk == "stunned":
		_telegraph_ring.visible = false
		_state = State.STAGGER
		_state_timer = maxf(_state_timer, duration)
	elif sk == "stagger":
		_telegraph_ring.visible = false
		_state = State.STAGGER
		_state_timer = maxf(_state_timer, minf(duration, 1.8))


func _step_statuses(delta: float) -> void:
	if _statuses.is_empty():
		return
	var expired: Array = []
	for sk in _statuses.keys():
		var st: Dictionary = _statuses[sk] as Dictionary
		st["time"] = float(st["time"]) - delta
		if float(st["dps"]) > 0.0:
			st["tick"] = float(st["tick"]) - delta
			if float(st["tick"]) <= 0.0:
				st["tick"] = 0.90
				var tick_dmg: int = maxi(1, int(round(float(st["dps"]))))
				hp = maxi(0, hp - tick_dmg)
				_update_hp_bar()
				SSNE3DCombatVFX.spawn_status_pulse(get_parent() as Node3D, global_position, str(sk), "-%d" % tick_dmg)
				if hp <= 0:
					_die()
					return
		if float(st["time"]) <= 0.0:
			expired.append(sk)
	for k in expired:
		_statuses.erase(k)


func take_damage(amount: int, knockback_dir: Vector3, is_crit: bool = false, weapon_type: String = "sword") -> void:
	if _state == State.DEAD:
		return
	var mult: float = 1.0
	if _statuses.has("armor_break"):
		mult *= 1.35
	if _state == State.VULNERABLE:
		mult *= 1.25
	var final_amt: int = maxi(1, int(round(float(amount) * mult)))
	hp = maxi(0, hp - final_amt)
	_update_hp_bar()
	_hurt_flash_timer = 0.16

	if is_boss and boss_phase == 1 and hp > 0 and hp <= int(max_hp * 0.5):
		boss_phase = 2
		SSNE3DCombatVFX.spawn_boss_phase_transition(get_parent() as Node3D, global_position, enemy_name_fa)
		hit_camera_shake.emit(0.45)

	var kb_dir: Vector3 = Vector3(knockback_dir.x, 0.0, knockback_dir.z)
	if kb_dir.length() > 0.01:
		_knockback_vel = kb_dir.normalized() * ((5.0 if is_boss else 7.2) if is_crit else (3.0 if is_boss else 4.8))

	_leash_returning = false
	if _state == State.PATROL or _state == State.ALERT:
		_state = State.CHASE
		_alert_nearby_allies(7.5)

	if _lp_rig != null and is_instance_valid(_lp_rig) and hp > 0:
		var punch_s: float = 0.14 if is_crit else 0.09
		_lp_rig.scale = Vector3(1.0 + punch_s, 1.0 - punch_s * 0.85, 1.0 + punch_s)
		var rtw := create_tween()
		rtw.tween_property(_lp_rig, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _sprite != null:
		_sprite.modulate = Color(2.2, 0.85, 0.65, 1.0)
		var base_mod: Color = Color(1.12, 0.88, 0.88, 1.0) if (is_boss and boss_phase >= 2) else Color(1.0, 1.0, 1.0, 1.0)
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate", base_mod, 0.16)

	SSNE3DCombatVFX.spawn_weapon_impact(get_parent() as Node3D, global_position + Vector3(0.0, 1.05, 0.0), weapon_type, kb_dir, is_crit)
	var dmg_txt: String = "%d!" % final_amt if is_crit else str(final_amt)
	SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, dmg_txt, Color(1.0, 0.86, 0.28) if is_crit else Color(0.98, 0.92, 0.84), is_crit)

	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact", -2.5 if is_crit else -4.5)
	hit_camera_shake.emit(0.28 if is_crit else 0.16)

	if hp <= 0:
		_die()


func _generate_loot_drops() -> void:
	loot_items.clear()
	# Always drop Siglos coins
	var coin_drop: int = maxi(4, siglos_reward + _rng.randi_range(-3, 6))
	loot_items.append({"type": "coins", "item_id": "siglos_coins", "qty": coin_drop})

	var pool: Array = loot_table.duplicate()
	if pool.is_empty():
		match enemy_archetype:
			"archer":
				pool = ["mat_leather", "gloves_leather", "bracers_iron", "food_sangak"]
			"mage":
				pool = ["potion_elixir", "necklace_lapis", "earring_lapis", "cloak_crimson"]
			"bruiser":
				pool = ["sagaris_axe", "belt_royal", "boots_zagros", "bag_leather_pouch", "earring_amber"]
			_:
				pool = ["bronze_akinakes", "spara_crimson", "shoulders_bronze", "mat_iron_ore", "food_kebab"]

	# Pick 2 to 3 distinct items from pool so every kill feels rewarding to loot
	var want_count: int = mini(pool.size(), _rng.randi_range(2, 3))
	for _i in range(want_count):
		if pool.is_empty():
			break
		var pick_idx: int = _rng.randi_range(0, pool.size() - 1)
		var iid: String = str(pool[pick_idx])
		pool.remove_at(pick_idx)
		var qty: int = _rng.randi_range(1, 2) if (iid.begins_with("mat_") or iid.begins_with("food_") or iid.begins_with("potion_")) else 1
		loot_items.append({"type": "item", "item_id": iid, "qty": qty})
	is_lootable = not loot_items.is_empty()


func _die() -> void:
	_state = State.DEAD
	_state_timer = 55.0  # Keep lootable corpse available for 55s (shortens to respawn_delay once looted)
	_is_targeted = false
	if _target_ring != null:
		_target_ring.visible = false
	_telegraph_ring.visible = false
	if _stun_halo != null:
		_stun_halo.visible = false
	_hp_root.visible = false
	if _shadow_disc != null:
		_shadow_disc.visible = false
	if _col_shape != null:
		_col_shape.disabled = true

	_generate_loot_drops()

	SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 0.9, 0.0), Color(0.96, 0.22, 0.14), 4.2)
	SSNE3DCombatVFX.spawn_loot_drop(get_parent() as Node3D, global_position, siglos_reward, xp_reward)
	enemy_defeated.emit(enemy_name_fa, xp_reward, siglos_reward)

	_statuses.clear()

	# Show golden loot ring & clickable loot prompt above corpse
	if is_lootable:
		if _loot_ring != null:
			_loot_ring.visible = true
		if _loot_label != null:
			_loot_label.visible = true

	if _lp_rig != null and is_instance_valid(_lp_rig):
		var tw := create_tween()
		tw.tween_property(_lp_rig, "rotation_degrees:x", -82.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_lp_rig, "position:y", 0.18, 0.34)
	elif _sprite != null:
		if _has_anim_sheet:
			_sprite.frame_coords = Vector2i(3, 4)
		_sprite.modulate = Color(0.75, 0.68, 0.64, 0.88)


func _respawn() -> void:
	global_position = home_pos
	hp = max_hp
	boss_phase = 1
	_statuses.clear()
	loot_items.clear()
	is_lootable = false
	_is_targeted = false
	_state = State.PATROL
	_knockback_vel = Vector3.ZERO
	if _col_shape != null:
		_col_shape.disabled = false
	if _shadow_disc != null:
		_shadow_disc.visible = true
	if _hp_root != null:
		_hp_root.visible = true
	if _target_ring != null:
		_target_ring.visible = false
	if _loot_ring != null:
		_loot_ring.visible = false
	if _loot_label != null:
		_loot_label.visible = false
	if _stun_halo != null:
		_stun_halo.visible = false
	if _lp_rig != null and is_instance_valid(_lp_rig):
		var sc: float = 1.07 if enemy_archetype == "bruiser" else (0.97 if enemy_archetype == "archer" else 1.0)
		_lp_rig.visible = true
		_lp_rig.scale = Vector3.ONE * sc
		_lp_rig.position = Vector3.ZERO
		_lp_rig.rotation_degrees.x = 0.0
	if _sprite != null:
		_sprite.visible = true
		_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_update_hp_bar()


func _update_hp_bar() -> void:
	if _hp_fill == null:
		return
	var ratio: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	_hp_fill.scale.x = maxf(0.01, ratio)
	_hp_fill.visible = hp > 0


func _compute_separation_steering() -> Vector3:
	var sep := Vector3.ZERO
	var tree: SceneTree = get_tree()
	if tree == null:
		return sep
	var min_d_sq: float = 1.65 * 1.65
	for node in tree.get_nodes_in_group("enemies_3d"):
		if node == self or not (node is SSNE3DEnemy):
			continue
		var other: SSNE3DEnemy = node as SSNE3DEnemy
		if not is_instance_valid(other) or other._state == State.DEAD:
			continue
		var diff: Vector3 = global_position - other.global_position
		diff.y = 0.0
		var d_sq: float = diff.length_squared()
		if d_sq > 0.0004 and d_sq < min_d_sq:
			var d: float = sqrt(d_sq)
			sep += (diff / d) * ((1.65 - d) / 1.65)
	if sep.length_squared() > 1.0:
		sep = sep.normalized()
	return sep


func _alert_nearby_allies(radius: float) -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var r_sq: float = radius * radius
	for node in tree.get_nodes_in_group("enemies_3d"):
		if node == self or not (node is SSNE3DEnemy):
			continue
		var ally: SSNE3DEnemy = node as SSNE3DEnemy
		if not is_instance_valid(ally) or ally._state != State.PATROL or ally._leash_returning:
			continue
		var diff: Vector3 = ally.global_position - global_position
		diff.y = 0.0
		if diff.length_squared() <= r_sq:
			ally._state = State.ALERT
			ally._state_timer = ally._rng.randf_range(0.18, 0.36)
			ally._strafe_sign = 1.0 if ally._rng.randf() > 0.5 else -1.0


func get_facing_forward() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw)).normalized()


func is_front_shield_active() -> bool:
	return enemy_archetype == "sword_shield" and is_alive() and not is_stunned_or_vulnerable()


func is_stunned_or_vulnerable() -> bool:
	return _state == State.STAGGER or _state == State.VULNERABLE or _statuses.has("stunned")


func is_interruptible_windup() -> bool:
	return _state == State.WINDUP and is_alive() and (attack_range > 3.5 or enemy_archetype == "bruiser" or is_boss)


func get_interrupt_cast_label_fa() -> String:
	if not is_interruptible_windup():
		return ""
	if enemy_archetype == "mage":
		return "⚡ در حال ورد جادویی — با یورش رعدآسا قطع کن!"
	if enemy_archetype == "archer":
		return "🏹 در حال نشانه‌گیری — قابل قطع!"
	return "⚔ ضربه سنگین — قابل قطع!"


func apply_interrupt_break(vuln_sec: float = 2.6) -> bool:
	if not is_interruptible_windup():
		return false
	_state = State.VULNERABLE
	_state_timer = maxf(_state_timer, vuln_sec)
	if _telegraph_ring != null:
		_telegraph_ring.visible = false
	if _sprite != null:
		_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
	if get_parent() != null:
		SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 1.15, 0.0), Color(0.26, 0.88, 1.0), 3.4)
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position + Vector3(0.0, 1.65, 0.0), "⚡ قطع شد! (آسیب‌پذیر)", Color(0.32, 0.94, 1.0), true)
	return true
