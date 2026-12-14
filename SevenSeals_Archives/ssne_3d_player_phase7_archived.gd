class_name SSNE3DPlayer
extends CharacterBody3D
## Seven Seals — Phase 7: AAA 6-Layer Modular Paper-Doll 128x128 3D Diablo Player Controller
## - 6 real-time synchronized 128x128 (8x8 = 64 frames) Sprite3D layers x 2 views (FRONT 3/4 + BACK 3/4):
##     body | armor | head | cloak | shield | weapon
## - Equip or unequip EVERY item slot live (weapon, armor, shield, head, accessory/cloak) and see
##   immediate visual changes on the 3D animated character + automatic Front/Back Z-order flipping!
## - 4-way/8-direction isometric facing sync, variable frame durations, 3-hit melee combo,
##   input buffering, smear-synced hits, Hitstop, and multi-layer Dodge phantom afterimages.

signal nearby_interactable_changed(action_key: String, display_label: String)
signal combat_feedback(message: String)
signal hit_camera_shake(intensity: float)
signal seal_cooldown_changed(remaining: float, total: float)
signal visual_gear_changed(gear_state: Dictionary)

const LAYER_DIR: String = "res://assets/characters/paperdoll/"
const FALLBACK_FRONT_SHEET: String = "res://assets/characters/player_traveler_sheet_128.png"
const FALLBACK_BACK_SHEET: String = "res://assets/characters/player_traveler_back_sheet_128.png"
const HERO_FALLBACK_STATIC: String = "res://assets/characters/player_traveler_b1.png"
const SHEET_COLS: int = 8
const SHEET_ROWS: int = 8

const MOVE_SPEED: float = 7.6
const DODGE_SPEED: float = 16.8
const GRAVITY: float = 24.0
const CAMERA_YAW_DEG: float = 32.0
const SEAL_COOLDOWN_SEC: float = 4.5
const COMBO_WINDOW_SEC: float = 0.78

const LAYER_NAMES: Array = ["body", "armor", "head", "cloak", "shield", "weapon"]

# Authentic Achaemenid visual equipment catalog (empty "" = unequipped / visibly removed!)
const VISUAL_GEAR_CATALOG: Dictionary = {
	"weapon": {
		"": {"name_fa": "دست خالی (بدون سلاح)", "tint": Color(1, 1, 1, 1), "dmg_bonus": 0, "def_bonus": 0},
		"bronze_akinakes": {"name_fa": "آکیناکس برنزی پارس", "tint": Color(1.0, 1.0, 1.0, 1.0), "dmg_bonus": 6, "def_bonus": 0},
		"steel_shamshir": {"name_fa": "شمشیر پولادین راه شاهی", "tint": Color(0.86, 0.94, 1.15, 1.0), "dmg_bonus": 12, "def_bonus": 0},
		"fire_seal_blade": {"name_fa": "تیغه آتشین مُهر کهن", "tint": Color(1.38, 0.92, 0.52, 1.0), "dmg_bonus": 18, "def_bonus": 0},
	},
	"armor": {
		"": {"name_fa": "تن‌پوش ساده (بدون زره)", "tint": Color(1, 1, 1, 1), "dmg_bonus": 0, "def_bonus": 0},
		"bronze_lamellar": {"name_fa": "زره برنزی پارس", "tint": Color(1.0, 1.0, 1.0, 1.0), "dmg_bonus": 0, "def_bonus": 6},
		"iron_frontier": {"name_fa": "جوشن پولادین مرزی", "tint": Color(0.76, 0.84, 0.96, 1.0), "dmg_bonus": 0, "def_bonus": 10},
		"immortal_gold": {"name_fa": "زره زرین گارد جاویدان", "tint": Color(1.30, 1.08, 0.62, 1.0), "dmg_bonus": 3, "def_bonus": 14},
	},
	"shield": {
		"": {"name_fa": "بدون سپر", "tint": Color(1, 1, 1, 1), "dmg_bonus": 0, "def_bonus": 0},
		"spara_lapis": {"name_fa": "سپر لاجوردی پارس", "tint": Color(1.0, 1.0, 1.0, 1.0), "dmg_bonus": 0, "def_bonus": 5},
		"spara_crimson": {"name_fa": "سپر سرخ گارد جاویدان", "tint": Color(1.35, 0.62, 0.56, 1.0), "dmg_bonus": 0, "def_bonus": 8},
		"spara_gold": {"name_fa": "سپر خورشیدی زرین", "tint": Color(1.32, 1.12, 0.58, 1.0), "dmg_bonus": 2, "def_bonus": 11},
	},
	"head": {
		"": {"name_fa": "سر برهنه (موی آزاد)", "tint": Color(1, 1, 1, 1), "dmg_bonus": 0, "def_bonus": 0},
		"headband_lapis": {"name_fa": "سربند لاجوردی پارس", "tint": Color(1.0, 1.0, 1.0, 1.0), "dmg_bonus": 0, "def_bonus": 2},
		"headband_crimson": {"name_fa": "سربند سرخ مرزی", "tint": Color(1.42, 0.58, 0.52, 1.0), "dmg_bonus": 2, "def_bonus": 3},
		"crown_bronze": {"name_fa": "تاج‌بند برنزی شاهی", "tint": Color(1.35, 1.10, 0.58, 1.0), "dmg_bonus": 3, "def_bonus": 5},
	},
	"accessory": {
		"": {"name_fa": "بدون شنل", "tint": Color(1, 1, 1, 1), "dmg_bonus": 0, "def_bonus": 0},
		"cloak_lapis": {"name_fa": "شنل لاجوردی پارس", "tint": Color(1.0, 1.0, 1.0, 1.0), "dmg_bonus": 0, "def_bonus": 2},
		"cloak_crimson": {"name_fa": "شنل سرخ گارد جاویدان", "tint": Color(1.52, 0.52, 0.48, 1.0), "dmg_bonus": 2, "def_bonus": 4},
		"cloak_desert": {"name_fa": "شنل شن‌رنگ دیده‌بان", "tint": Color(1.24, 1.06, 0.78, 1.0), "dmg_bonus": 1, "def_bonus": 3},
	},
}

enum AnimState {
	IDLE,
	RUN,
	ATTACK_1,
	ATTACK_2,
	ATTACK_3,
	DODGE,
	SEAL_CAST,
	HURT,
	DEATH,
}

const ANIM_SPECS: Dictionary = {
	AnimState.IDLE: {
		"row": 0, "start_col": 0, "loop": true,
		"durations": [0.20, 0.18, 0.22, 0.18, 0.14, 0.20, 0.20, 0.18],
	},
	AnimState.RUN: {
		"row": 1, "start_col": 0, "loop": true,
		"durations": [0.080, 0.075, 0.080, 0.085, 0.080, 0.075, 0.080, 0.085],
	},
	AnimState.ATTACK_1: {
		"row": 2, "start_col": 0, "loop": false,
		"durations": [0.060, 0.050, 0.055, 0.065, 0.070, 0.075],
	},
	AnimState.ATTACK_2: {
		"row": 3, "start_col": 0, "loop": false,
		"durations": [0.055, 0.050, 0.055, 0.065, 0.070, 0.075],
	},
	AnimState.ATTACK_3: {
		"row": 4, "start_col": 0, "loop": false,
		"durations": [0.085, 0.075, 0.065, 0.075, 0.080, 0.070, 0.075],
	},
	AnimState.DODGE: {
		"row": 5, "start_col": 0, "loop": false,
		"durations": [0.045, 0.050, 0.055, 0.050, 0.045],
	},
	AnimState.SEAL_CAST: {
		"row": 6, "start_col": 0, "loop": false,
		"durations": [0.075, 0.080, 0.095, 0.090, 0.075, 0.070],
	},
	AnimState.HURT: {
		"row": 7, "start_col": 0, "loop": false,
		"durations": [0.075, 0.085, 0.080],
	},
	AnimState.DEATH: {
		"row": 7, "start_col": 3, "loop": false,
		"durations": [0.10, 0.12, 0.12, 0.14, 0.45],
	},
}

var joystick_input: Vector2 = Vector2.ZERO
var facing_right: bool = true
var facing_back: bool = false
var facing_dir_2d: Vector2 = Vector2(0.707, 0.707)
var interactables: Array = []
var active_interact_key: String = ""
var active_interact_label: String = ""
var sanctuary_spawn_pos: Vector3 = Vector3(0.0, 0.25, 3.0)

# Active visual equipment state (editable live from HUD or SSNEPlayerState!)
var visual_gear: Dictionary = {
	"weapon": "bronze_akinakes",
	"armor": "bronze_lamellar",
	"shield": "spara_lapis",
	"head": "headband_lapis",
	"accessory": "cloak_lapis",
}

var _rig_root: Node3D = null
var _layer_sprites: Dictionary = {}   # layer_name -> Sprite3D
var _layer_tex_front: Dictionary = {} # layer_name -> Texture2D
var _layer_tex_back: Dictionary = {}  # layer_name -> Texture2D
var _paperdoll_loaded: bool = false
var _fallback_sprite: Sprite3D = null

var _shadow_disc: MeshInstance3D = null
var _lantern: OmniLight3D = null
var _combat_flash: OmniLight3D = null
var _slash_mesh: MeshInstance3D = null

var _anim_state: int = AnimState.IDLE
var _anim_frame_idx: int = 0
var _anim_timer: float = 0.0
var _hitstop_timer: float = 0.0
var _hurt_tint_val: float = 0.0

var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _attack_buffered: bool = false
var _attack_hit_fired: bool = false
var _seal_burst_fired: bool = false

var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.ZERO
var _afterimage_timer: float = 0.0
var _lunge_vel: Vector3 = Vector3.ZERO
var _knockback_vel: Vector3 = Vector3.ZERO
var _attack_cd: float = 0.0
var _seal_cd: float = 0.0
var _hurt_iframes: float = 0.0
var _is_dying: bool = false
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("player")
	_rng.randomize()
	_build_visual_rig()
	if SSNEPlayerState != null and not SSNEPlayerState.equipment_changed.is_connected(_on_player_state_equipment_changed):
		SSNEPlayerState.equipment_changed.connect(_on_player_state_equipment_changed)
	_apply_visual_gear()
	_enter_state(AnimState.IDLE, true)


func _exit_tree() -> void:
	if SSNEPlayerState != null and SSNEPlayerState.equipment_changed.is_connected(_on_player_state_equipment_changed):
		SSNEPlayerState.equipment_changed.disconnect(_on_player_state_equipment_changed)


func _build_visual_rig() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.55
	col.shape = cap
	col.position = Vector3(0.0, 0.80, 0.0)
	add_child(col)

	# Grounded contact shadow disc
	_shadow_disc = MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.58
	sc.bottom_radius = 0.58
	sc.height = 0.02
	sc.radial_segments = 16
	_shadow_disc.mesh = sc
	_shadow_disc.position = Vector3(0.0, 0.03, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.01, 0.01, 0.02, 0.50)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_disc.material_override = smat
	_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_disc)

	_rig_root = Node3D.new()
	_rig_root.name = "PaperDollRig3D"
	_rig_root.position = Vector3(0.0, 1.24, 0.0)
	add_child(_rig_root)

	# Attempt to load all 6 modular paper-doll layers (Front + Back)
	var body_f_path: String = LAYER_DIR + "hero_layer_body_front.png"
	if ResourceLoader.exists(body_f_path):
		_paperdoll_loaded = true
		for lname in LAYER_NAMES:
			var f_path: String = LAYER_DIR + "hero_layer_%s_front.png" % lname
			var b_path: String = LAYER_DIR + "hero_layer_%s_back.png" % lname
			if ResourceLoader.exists(f_path):
				_layer_tex_front[lname] = load(f_path) as Texture2D
			if ResourceLoader.exists(b_path):
				_layer_tex_back[lname] = load(b_path) as Texture2D

			var sp := Sprite3D.new()
			sp.name = "Layer_" + lname
			sp.texture = _layer_tex_front.get(lname, null) as Texture2D
			sp.hframes = SHEET_COLS
			sp.vframes = SHEET_ROWS
			sp.pixel_size = 0.0228
			sp.centered = true
			sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
			sp.shaded = true
			sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if lname == "body" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_rig_root.add_child(sp)
			_layer_sprites[lname] = sp
	else:
		# Graceful fallback if paperdoll folder is not synced yet
		_paperdoll_loaded = false
		_fallback_sprite = Sprite3D.new()
		_fallback_sprite.name = "HeroFallbackSprite3D"
		if ResourceLoader.exists(FALLBACK_FRONT_SHEET):
			_fallback_sprite.texture = load(FALLBACK_FRONT_SHEET) as Texture2D
			_fallback_sprite.hframes = SHEET_COLS
			_fallback_sprite.vframes = SHEET_ROWS
			_fallback_sprite.pixel_size = 0.0228
		elif ResourceLoader.exists(HERO_FALLBACK_STATIC):
			_fallback_sprite.texture = load(HERO_FALLBACK_STATIC) as Texture2D
			_fallback_sprite.pixel_size = 0.0195
		_fallback_sprite.centered = true
		_fallback_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		_fallback_sprite.shaded = true
		_fallback_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_fallback_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		_fallback_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_rig_root.add_child(_fallback_sprite)

	# Warm Diablo Lantern OmniLight3D
	_lantern = OmniLight3D.new()
	_lantern.name = "HeroLanternLight"
	_lantern.position = Vector3(0.0, 2.05, 0.35)
	_lantern.light_color = Color(1.0, 0.72, 0.38)
	_lantern.light_energy = 1.75
	_lantern.omni_range = 11.5
	_lantern.omni_attenuation = 1.38
	_lantern.shadow_enabled = false
	add_child(_lantern)

	# Dynamic Combat Slash / Impact Flash Light
	_combat_flash = OmniLight3D.new()
	_combat_flash.name = "CombatFlashLight"
	_combat_flash.position = Vector3(0.0, 1.25, 0.0)
	_combat_flash.light_color = Color(1.0, 0.68, 0.24)
	_combat_flash.light_energy = 0.0
	_combat_flash.omni_range = 9.0
	_combat_flash.omni_attenuation = 1.45
	_combat_flash.shadow_enabled = false
	add_child(_combat_flash)

	# 3D Grounded Slash Arc Feedback Mesh
	_slash_mesh = MeshInstance3D.new()
	var sm := TorusMesh.new()
	sm.inner_radius = 0.96
	sm.outer_radius = 1.44
	_slash_mesh.mesh = sm
	_slash_mesh.scale = Vector3(1.18, 0.14, 1.18)
	_slash_mesh.position = Vector3(0.0, 0.95, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.78, 0.34, 0.78)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.56, 0.14)
	mat.emission_energy_multiplier = 3.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_slash_mesh.material_override = mat
	_slash_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_slash_mesh.visible = false
	add_child(_slash_mesh)


# ==============================================================================
# REAL-TIME MODULAR PAPER-DOLL VISUAL EQUIPMENT API
# ==============================================================================

func set_visual_gear(slot: String, variant_id: String) -> void:
	if not VISUAL_GEAR_CATALOG.has(slot):
		return
	var slot_cat: Dictionary = VISUAL_GEAR_CATALOG[slot] as Dictionary
	if not slot_cat.has(variant_id):
		return
	visual_gear[slot] = variant_id
	_apply_visual_gear()
	visual_gear_changed.emit(visual_gear.duplicate())

	var info: Dictionary = slot_cat[variant_id] as Dictionary
	var item_name: String = str(info.get("name_fa", ""))
	if variant_id.is_empty():
		combat_feedback.emit("برداشته شد: %s" % item_name)
	else:
		combat_feedback.emit("پوشیده شد: %s" % item_name)


func strip_all_gear() -> void:
	for slot in ["weapon", "armor", "shield", "head", "accessory"]:
		visual_gear[slot] = ""
	_apply_visual_gear()
	visual_gear_changed.emit(visual_gear.duplicate())
	combat_feedback.emit("تمام تجهیزات برداشته شد — نمایش کالبد پایه!")


func equip_full_kit() -> void:
	visual_gear["weapon"] = "bronze_akinakes"
	visual_gear["armor"] = "bronze_lamellar"
	visual_gear["shield"] = "spara_lapis"
	visual_gear["head"] = "headband_lapis"
	visual_gear["accessory"] = "cloak_lapis"
	_apply_visual_gear()
	visual_gear_changed.emit(visual_gear.duplicate())
	combat_feedback.emit("ست کامل جنگجوی هخامنشی پوشیده شد!")


func get_visual_gear_bonuses() -> Dictionary:
	var dmg: int = 0
	var def_b: int = 0
	for slot in visual_gear.keys():
		var vid: String = str(visual_gear[slot])
		var slot_cat: Dictionary = VISUAL_GEAR_CATALOG.get(slot, {}) as Dictionary
		var info: Dictionary = slot_cat.get(vid, {}) as Dictionary
		dmg += int(info.get("dmg_bonus", 0))
		def_b += int(info.get("def_bonus", 0))
	return {"dmg": dmg, "def": def_b}


func _on_player_state_equipment_changed() -> void:
	# Mirror SSNEPlayerState.equipped changes automatically onto the 3D paper-doll
	if SSNEPlayerState == null:
		return
	var eq: Dictionary = SSNEPlayerState.equipped
	for slot in ["weapon", "armor", "shield", "accessory"]:
		var item_id: String = str(eq.get(slot, ""))
		if item_id.is_empty():
			continue
		var slot_cat: Dictionary = VISUAL_GEAR_CATALOG.get(slot, {}) as Dictionary
		var keys: Array = slot_cat.keys()
		if keys.size() > 1:
			visual_gear[slot] = str(keys[1])
	_apply_visual_gear()


func _apply_visual_gear() -> void:
	if not _paperdoll_loaded:
		return
	var slot_to_layer: Dictionary = {
		"armor": "armor",
		"head": "head",
		"accessory": "cloak",
		"shield": "shield",
		"weapon": "weapon",
	}
	var hurt_col := Color(1.0 + _hurt_tint_val * 0.85, 1.0 - _hurt_tint_val * 0.45, 1.0 - _hurt_tint_val * 0.45, 1.0)

	var body_sp: Sprite3D = _layer_sprites.get("body", null) as Sprite3D
	if body_sp != null:
		body_sp.visible = true
		body_sp.modulate = hurt_col

	for slot in slot_to_layer.keys():
		var lname: String = str(slot_to_layer[slot])
		var sp: Sprite3D = _layer_sprites.get(lname, null) as Sprite3D
		if sp == null:
			continue
		var vid: String = str(visual_gear.get(slot, ""))
		if vid.is_empty():
			sp.visible = false
		else:
			sp.visible = true
			var slot_cat: Dictionary = VISUAL_GEAR_CATALOG.get(slot, {}) as Dictionary
			var info: Dictionary = slot_cat.get(vid, {}) as Dictionary
			var base_tint: Color = info.get("tint", Color(1, 1, 1, 1)) as Color
			sp.modulate = Color(base_tint.r * hurt_col.r, base_tint.g * hurt_col.g, base_tint.b * hurt_col.b, 1.0)

	_sync_layer_z_order()


func _sync_layer_z_order() -> void:
	if not _paperdoll_loaded:
		return
	var is_smear_frame: bool = _is_in_attack_state() and (_anim_frame_idx == 2 or _anim_frame_idx == 3)
	var order_front: Dictionary = {
		"cloak": 0, "body": 1, "armor": 2, "head": 3, "shield": 4, "weapon": 5,
	}
	var order_back: Dictionary = {
		"weapon": 0, "shield": 1, "body": 2, "cloak": 3, "armor": 4, "head": 5,
	}
	var active_order: Dictionary = order_back if facing_back else order_front
	for lname in LAYER_NAMES:
		var sp: Sprite3D = _layer_sprites.get(lname, null) as Sprite3D
		if sp == null:
			continue
		var prio: int = int(active_order.get(lname, 1))
		if lname == "weapon" and is_smear_frame:
			prio = 7
		sp.render_priority = prio
		# Tiny micro-offset along camera-view forward prevents any Adreno GLES3 depth tie
		sp.position = Vector3(0.0, 0.0, float(prio) * 0.002)


# ==============================================================================
# DIRECTIONAL SYNC, ANIMATION STATE MACHINE & COMBAT
# ==============================================================================

func set_joystick_input(raw_dir: Vector2, _snapped: Vector2, strength: float) -> void:
	joystick_input = raw_dir * strength


func is_invulnerable() -> bool:
	return _dodge_timer > 0.0 or _hurt_iframes > 0.0 or _is_dying


func _update_facing_from_screen_dir(dir_2d: Vector2) -> void:
	if dir_2d.length() < 0.08:
		return
	facing_dir_2d = dir_2d.normalized()
	if absf(facing_dir_2d.x) > 0.14:
		facing_right = facing_dir_2d.x > 0.0
	if absf(facing_dir_2d.y) > 0.18:
		facing_back = facing_dir_2d.y < 0.0
	_sync_sprite_facing()


func _sync_sprite_facing() -> void:
	if _paperdoll_loaded:
		for lname in LAYER_NAMES:
			var sp: Sprite3D = _layer_sprites.get(lname, null) as Sprite3D
			if sp == null:
				continue
			sp.flip_h = not facing_right
			var target_tex: Texture2D = (_layer_tex_back.get(lname, null) if facing_back else _layer_tex_front.get(lname, null)) as Texture2D
			if target_tex != null and sp.texture != target_tex:
				sp.texture = target_tex
		_sync_layer_z_order()
	elif _fallback_sprite != null:
		_fallback_sprite.flip_h = not facing_right


func _is_in_attack_state() -> bool:
	return _anim_state == AnimState.ATTACK_1 or _anim_state == AnimState.ATTACK_2 or _anim_state == AnimState.ATTACK_3


func _is_action_locked() -> bool:
	return _is_in_attack_state() or _anim_state == AnimState.SEAL_CAST or _anim_state == AnimState.HURT or _anim_state == AnimState.DEATH


func _enter_state(new_state: int, force: bool = false) -> void:
	if _anim_state == new_state and not force:
		return
	_anim_state = new_state
	_anim_frame_idx = 0
	_anim_timer = 0.0
	_apply_sprite_frame()


func _apply_sprite_frame() -> void:
	var spec: Dictionary = ANIM_SPECS.get(_anim_state, ANIM_SPECS[AnimState.IDLE])
	var row: int = int(spec["row"])
	var start_col: int = int(spec["start_col"])
	var col: int = clampi(start_col + _anim_frame_idx, 0, SHEET_COLS - 1)
	var fc := Vector2i(col, row)

	if _paperdoll_loaded:
		for lname in LAYER_NAMES:
			var sp: Sprite3D = _layer_sprites.get(lname, null) as Sprite3D
			if sp != null:
				sp.frame_coords = fc
		_sync_layer_z_order()
	elif _fallback_sprite != null and _fallback_sprite.hframes > 1:
		_fallback_sprite.frame_coords = fc


func trigger_attack() -> void:
	if _is_dying or _anim_state == AnimState.SEAL_CAST:
		return
	if _is_in_attack_state():
		if _anim_frame_idx >= 2:
			_attack_buffered = true
		return
	if _attack_cd > 0.0:
		return
	_start_next_combo_attack()


func _start_next_combo_attack() -> void:
	_attack_buffered = false
	_attack_hit_fired = false
	_attack_cd = 0.16

	var inp: Vector2 = _get_combined_input()
	if inp.length() > 0.12:
		_update_facing_from_screen_dir(inp)
	else:
		_auto_face_nearest_enemy(4.6)

	if _combo_reset_timer > 0.0:
		_combo_step = (_combo_step % 3) + 1
	else:
		_combo_step = 1
	_combo_reset_timer = COMBO_WINDOW_SEC

	var target_state: int = AnimState.ATTACK_1
	if _combo_step == 2:
		target_state = AnimState.ATTACK_2
	elif _combo_step == 3:
		target_state = AnimState.ATTACK_3

	_enter_state(target_state, true)

	var lunge_strength: float = 6.2 if _combo_step == 3 else 4.2
	_lunge_vel = _screen_dir_to_world_3d(facing_dir_2d) * lunge_strength


func _auto_face_nearest_enemy(max_range: float) -> void:
	var best_diff := Vector3.ZERO
	var best_dist: float = max_range
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		var en: SSNE3DEnemy = node as SSNE3DEnemy
		if en == null or en.hp <= 0:
			continue
		var diff: Vector3 = en.global_position - global_position
		diff.y = 0.0
		var d: float = diff.length()
		if d < best_dist and d > 0.05:
			best_dist = d
			best_diff = diff
	if best_diff.length() > 0.05:
		_update_facing_from_screen_dir(_world_dir_to_screen_2d(best_diff))


func _execute_melee_impact_frame() -> void:
	if _attack_hit_fired:
		return
	_attack_hit_fired = true

	var has_weapon: bool = not str(visual_gear.get("weapon", "")).is_empty()
	var is_finisher: bool = (_anim_state == AnimState.ATTACK_3)
	var is_combo_2: bool = (_anim_state == AnimState.ATTACK_2)
	var world_face: Vector3 = _screen_dir_to_world_3d(facing_dir_2d)

	if SSNEAudio != null:
		SSNEAudio.play_sfx("melee_slash" if has_weapon else "hit_impact", -2.5 if is_finisher else -4.0)

	if _combat_flash != null:
		_combat_flash.position = Vector3(world_face.x * 0.9, 1.25, world_face.z * 0.9)
		_combat_flash.light_color = Color(1.0, 0.42, 0.16) if is_finisher else (Color(1.0, 0.72, 0.28) if has_weapon else Color(0.85, 0.90, 1.0))
		_combat_flash.light_energy = 3.8 if is_finisher else (2.6 if has_weapon else 1.4)
		var ltw := create_tween()
		ltw.tween_property(_combat_flash, "light_energy", 0.0, 0.18)

	if _slash_mesh != null and has_weapon:
		_slash_mesh.visible = true
		var s_scale: float = 1.48 if is_finisher else 1.18
		_slash_mesh.scale = Vector3(s_scale, 0.14, s_scale)
		var base_yaw: float = atan2(world_face.x, world_face.z)
		_slash_mesh.rotation.y = base_yaw - 1.1
		var tw := create_tween()
		var sweep: float = 4.2 if is_finisher else 2.6
		tw.tween_property(_slash_mesh, "rotation:y", _slash_mesh.rotation.y + sweep, 0.15)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_slash_mesh):
				_slash_mesh.visible = false
		)

	var bonuses: Dictionary = get_visual_gear_bonuses()
	var base_dmg: int = (SSNEPlayerState.get_effective_melee_damage(20) if SSNEPlayerState != null else 20) + int(bonuses["dmg"])
	var combo_mult: float = 1.50 if is_finisher else (1.15 if is_combo_2 else 1.0)
	var hit_radius: float = (4.35 if is_finisher else 3.75) if has_weapon else 2.75
	var crit_chance: float = 0.40 if is_finisher else 0.22

	var hits: int = 0
	var any_crit: bool = false
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		var en: SSNE3DEnemy = node as SSNE3DEnemy
		if en == null or en.hp <= 0:
			continue
		var diff: Vector3 = en.global_position - global_position
		diff.y = 0.0
		var dist: float = diff.length()
		if dist <= hit_radius:
			var in_arc: bool = is_finisher or dist <= 1.85 or (diff.normalized().dot(world_face) > -0.25)
			if not in_arc:
				continue
			var is_crit: bool = _rng.randf() < crit_chance
			var dmg: int = int(round(float(base_dmg) * combo_mult * (1.55 if is_crit else 1.0)))
			en.take_damage(dmg, diff * (1.45 if is_finisher else 1.0), is_crit)
			hits += 1
			if is_crit:
				any_crit = true

	if hits > 0:
		_hitstop_timer = 0.072 if (any_crit or is_finisher) else 0.042
		if not has_weapon:
			combat_feedback.emit("ضربه مشت محکم به دشمن!")
		elif is_finisher:
			hit_camera_shake.emit(0.32 if any_crit else 0.22)
			combat_feedback.emit("ضربه تمام‌کننده هخامنشی! (کمبو ۳)")
		elif any_crit:
			hit_camera_shake.emit(0.20)
			combat_feedback.emit("ضربه بحرانی شمشیر!")
		elif is_combo_2:
			combat_feedback.emit("برش معکوس سریع! (کمبو ۲)")
		else:
			combat_feedback.emit("ضربه دقیق به دشمن!")
	else:
		if not has_weapon:
			combat_feedback.emit("ضربه دست خالی!")
		elif is_finisher:
			combat_feedback.emit("چرخِ شمشیر آتشین!")
		elif is_combo_2:
			combat_feedback.emit("برش بالارونده!")
		else:
			combat_feedback.emit("ضربه شمشیر هخامنشی!")


func trigger_seal_burst() -> void:
	if _is_dying:
		return
	if _seal_cd > 0.0:
		combat_feedback.emit("مُهر آتش در حال شارژ است...")
		return
	if SSNEPlayerState != null and SSNEPlayerState.stamina < 18.0:
		combat_feedback.emit("انرژی کافی برای فعال‌سازی مُهر نداری!")
		return
	if SSNEPlayerState != null:
		SSNEPlayerState.consume_stamina(18.0)

	_seal_cd = SEAL_COOLDOWN_SEC
	seal_cooldown_changed.emit(_seal_cd, SEAL_COOLDOWN_SEC)
	_seal_burst_fired = false
	_attack_buffered = false
	_enter_state(AnimState.SEAL_CAST, true)


func _execute_seal_release_frame() -> void:
	if _seal_burst_fired:
		return
	_seal_burst_fired = true

	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp", -1.5)

	if _combat_flash != null:
		_combat_flash.position = Vector3(0.0, 1.35, 0.0)
		_combat_flash.light_color = Color(1.0, 0.54, 0.16)
		_combat_flash.light_energy = 4.6
		var ltw := create_tween()
		ltw.tween_property(_combat_flash, "light_energy", 0.0, 0.35)

	SSNE3DCombatVFX.spawn_seal_shockwave(get_parent() as Node3D, global_position, 5.6)
	hit_camera_shake.emit(0.45)

	var bonuses: Dictionary = get_visual_gear_bonuses()
	var base_dmg: int = (SSNEPlayerState.get_effective_melee_damage(26) if SSNEPlayerState != null else 26) + int(bonuses["dmg"])
	var seal_dmg: int = int(round(float(base_dmg) * 1.45))
	var hits: int = 0
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		var en: SSNE3DEnemy = node as SSNE3DEnemy
		if en == null or en.hp <= 0:
			continue
		var diff: Vector3 = en.global_position - global_position
		diff.y = 0.0
		if diff.length() <= 5.6:
			en.take_damage(seal_dmg, diff * 1.6, true)
			hits += 1

	if hits > 0:
		_hitstop_timer = 0.065
		combat_feedback.emit("موج مُهر آتش %d دشمن را در هم کوبید!" % hits)
	else:
		combat_feedback.emit("موج مُهر آتش آزاد شد!")


func trigger_dodge() -> void:
	if _is_dying or _dodge_timer > 0.0:
		return
	if SSNEPlayerState != null and SSNEPlayerState.stamina < 10.0:
		return
	if SSNEPlayerState != null:
		SSNEPlayerState.consume_stamina(10.0)

	_dodge_timer = 0.25
	_afterimage_timer = 0.0
	_attack_buffered = false
	var dir_2d: Vector2 = _get_combined_input()
	if dir_2d.length() < 0.1:
		dir_2d = facing_dir_2d
	_update_facing_from_screen_dir(dir_2d)
	_dodge_dir = _screen_dir_to_world_3d(facing_dir_2d)
	_enter_state(AnimState.DODGE, true)
	combat_feedback.emit("جاخالی سریع!")


func _spawn_dodge_afterimage() -> void:
	if get_parent() == null:
		return
	var src_sp: Sprite3D = (_layer_sprites.get("body", null) as Sprite3D) if _paperdoll_loaded else _fallback_sprite
	if src_sp == null or src_sp.texture == null:
		return
	var ghost := Sprite3D.new()
	ghost.texture = src_sp.texture
	ghost.hframes = SHEET_COLS
	ghost.vframes = SHEET_ROWS
	ghost.frame_coords = src_sp.frame_coords
	ghost.pixel_size = src_sp.pixel_size
	ghost.centered = true
	ghost.flip_h = src_sp.flip_h
	ghost.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	ghost.shaded = false
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.modulate = Color(0.52, 0.78, 1.18, 0.54)
	get_parent().add_child(ghost)
	ghost.global_position = src_sp.global_position

	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.22)
	tw.tween_callback(ghost.queue_free)


func take_player_hit(damage: int, from_pos: Vector3) -> void:
	if is_invulnerable():
		if not _is_dying:
			SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, "جاخالی!", Color(0.55, 0.88, 1.0), false)
			combat_feedback.emit("جاخالی موفق!")
		return

	_hurt_iframes = 0.55
	var kb: Vector3 = global_position - from_pos
	kb.y = 0.0
	if kb.length() > 0.01:
		_knockback_vel = kb.normalized() * 6.5

	# Apply visual armor/shield defense mitigation!
	var bonuses: Dictionary = get_visual_gear_bonuses()
	var final_dmg: int = maxi(2, damage - int(floor(float(bonuses["def"]) * 0.45)))

	if SSNEPlayerState != null:
		SSNEPlayerState.apply_damage(final_dmg)

	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact", -2.0)

	SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 1.0, 0.0), Color(0.95, 0.14, 0.14), 3.0)
	SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, "-%d" % final_dmg, Color(1.0, 0.28, 0.24), false)
	hit_camera_shake.emit(0.36)

	_hurt_tint_val = 1.0
	_apply_visual_gear()

	if SSNEPlayerState != null and SSNEPlayerState.hp <= 0:
		_is_dying = true
		_attack_buffered = false
		_enter_state(AnimState.DEATH, true)
	else:
		_enter_state(AnimState.HURT, true)


func _complete_sanctuary_revival() -> void:
	_is_dying = false
	if SSNEPlayerState != null:
		SSNEPlayerState.heal(SSNEPlayerState.max_hp)
	global_position = sanctuary_spawn_pos
	_knockback_vel = Vector3.ZERO
	_lunge_vel = Vector3.ZERO
	_hurt_iframes = 1.0
	facing_back = false
	_sync_sprite_facing()
	SSNE3DCombatVFX.spawn_seal_shockwave(get_parent() as Node3D, sanctuary_spawn_pos, 3.6)
	combat_feedback.emit("پناهگاه سنگ سیاه تو را به میدان بازگرداند!")
	_enter_state(AnimState.IDLE, true)


func _get_combined_input() -> Vector2:
	var kb := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
	)
	if joystick_input.length() > 0.05:
		return joystick_input
	return kb.limit_length(1.0)


func _screen_dir_to_world_3d(screen_dir: Vector2) -> Vector3:
	var yaw_rad: float = deg_to_rad(CAMERA_YAW_DEG)
	var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var forward := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	return (right * screen_dir.x + forward * screen_dir.y).normalized()


func _world_dir_to_screen_2d(world_dir: Vector3) -> Vector2:
	var yaw_rad: float = deg_to_rad(CAMERA_YAW_DEG)
	var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var forward := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	var flat := Vector3(world_dir.x, 0.0, world_dir.z)
	if flat.length() < 0.001:
		return facing_dir_2d
	var n: Vector3 = flat.normalized()
	return Vector2(n.dot(right), n.dot(forward)).normalized()


func _step_animation(delta: float, is_moving: bool) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	if _is_in_attack_state() and _anim_frame_idx == 2 and not _attack_hit_fired:
		_execute_melee_impact_frame()
	elif _anim_state == AnimState.SEAL_CAST and _anim_frame_idx == 2 and not _seal_burst_fired:
		_execute_seal_release_frame()

	var spec: Dictionary = ANIM_SPECS.get(_anim_state, ANIM_SPECS[AnimState.IDLE])
	var durations: Array = spec["durations"] as Array
	var cur_dur: float = float(durations[clampi(_anim_frame_idx, 0, durations.size() - 1)])

	_anim_timer += delta
	if _anim_timer < cur_dur:
		return
	_anim_timer -= cur_dur

	var next_idx: int = _anim_frame_idx + 1
	if next_idx < durations.size():
		_anim_frame_idx = next_idx
		_apply_sprite_frame()
		if _anim_state == AnimState.RUN and (_anim_frame_idx == 0 or _anim_frame_idx == 4) and _shadow_disc != null:
			_shadow_disc.scale = Vector3(1.10, 1.0, 1.10)
	else:
		if bool(spec["loop"]):
			_anim_frame_idx = 0
			_apply_sprite_frame()
		else:
			if _anim_state == AnimState.DEATH:
				_complete_sanctuary_revival()
			elif _is_in_attack_state() and _attack_buffered:
				_start_next_combo_attack()
			else:
				_enter_state(AnimState.RUN if is_moving else AnimState.IDLE, true)


func _physics_process(delta: float) -> void:
	_t += delta
	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)
	if _hurt_iframes > 0.0:
		_hurt_iframes = maxf(0.0, _hurt_iframes - delta)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _seal_cd > 0.0:
		_seal_cd = maxf(0.0, _seal_cd - delta)
		seal_cooldown_changed.emit(_seal_cd, SEAL_COOLDOWN_SEC)

	if _hurt_tint_val > 0.0:
		_hurt_tint_val = maxf(0.0, _hurt_tint_val - delta * 5.0)
		_apply_visual_gear()

	if SSNEPlayerState != null:
		SSNEPlayerState.regenerate_stamina(delta, 18.0)

	if _lantern != null:
		_lantern.light_energy = 1.72 + 0.14 * sin(_t * 7.8) + 0.08 * cos(_t * 14.1)

	if _shadow_disc != null:
		_shadow_disc.scale = _shadow_disc.scale.lerp(Vector3.ONE, minf(1.0, delta * 14.0))

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)
	_lunge_vel = _lunge_vel.move_toward(Vector3.ZERO, 22.0 * delta)

	var is_moving: bool = false
	if _is_dying:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
	elif _dodge_timer > 0.0:
		_dodge_timer = maxf(0.0, _dodge_timer - delta)
		velocity.x = _dodge_dir.x * DODGE_SPEED
		velocity.z = _dodge_dir.z * DODGE_SPEED
		_afterimage_timer -= delta
		if _afterimage_timer <= 0.0:
			_afterimage_timer = 0.065
			_spawn_dodge_afterimage()
	elif _is_action_locked():
		velocity.x = _lunge_vel.x + _knockback_vel.x
		velocity.z = _lunge_vel.z + _knockback_vel.z
	else:
		var inp: Vector2 = _get_combined_input()
		if inp.length() > 0.05:
			is_moving = true
			var move_vec: Vector3 = _screen_dir_to_world_3d(inp)
			velocity.x = move_vec.x * MOVE_SPEED * inp.length() + _knockback_vel.x
			velocity.z = move_vec.z * MOVE_SPEED * inp.length() + _knockback_vel.z
			_update_facing_from_screen_dir(inp)
			if _anim_state != AnimState.RUN:
				_enter_state(AnimState.RUN)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta) + _knockback_vel.x
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta) + _knockback_vel.z
			if _anim_state == AnimState.RUN:
				_enter_state(AnimState.IDLE)

	move_and_slide()
	_step_animation(delta, is_moving)
	_sync_sprite_facing()
	_check_nearby_interactables()


func _check_nearby_interactables() -> void:
	var best_key: String = ""
	var best_lbl: String = ""
	var best_d: float = 9999.0
	for item in interactables:
		var d: Dictionary = item as Dictionary
		var p: Vector3 = d["pos"] as Vector3
		var rad: float = float(d.get("radius", 3.3))
		var dist: float = Vector2(global_position.x - p.x, global_position.z - p.z).length()
		if dist <= rad and dist < best_d:
			best_d = dist
			best_key = str(d["key"])
			best_lbl = str(d["label"])

	if best_key != active_interact_key:
		active_interact_key = best_key
		active_interact_label = best_lbl
		nearby_interactable_changed.emit(best_key, best_lbl)
