class_name SSNE3DPlayer
extends CharacterBody3D
## Seven Seals — Phase 8: AAA 6-Layer Paper-Doll + 5-Weapon Archetype Combat + Bag & Realistic Defense
## - 6 real-time synchronized 128x128 (8x8 = 64 frames) Sprite3D layers x 2 views (FRONT 3/4 + BACK 3/4)
## - 5 Distinct Visual Weapon Archetypes (sword, spear, hammer, axe, dagger), each with 3 randomized
##   attack movements, unique swing SFX per move, unique enemy hit SFX per weapon, and weapon-authentic
##   speed/reach/knockback/hitstop!
## - Realistic Shield Block & Weapon Parry defense engine with metallic sparks, damage mitigation & stagger.
## - Integrated Bag Inventory (`bag_items`) with live equip/unequip/swap synced to Diablo/WoW HUD.

signal nearby_interactable_changed(action_key: String, display_label: String)
signal combat_feedback(message: String)
signal hit_camera_shake(intensity: float)
signal seal_cooldown_changed(remaining: float, total: float)
signal visual_gear_changed(gear_state: Dictionary)
signal inventory_changed()

const LAYER_DIR: String = "res://assets/characters/paperdoll/"
const DIR_RESOLVER_16 = preload("res://scripts/character/ssne_direction_resolver.gd")
const MODULAR_BASE_BODY = preload("res://scripts/character/ssne_modular_base_body.gd")
const MODULAR_EQUIP_COMPOSER = preload("res://scripts/character/ssne_modular_equipment_composer.gd")
const MODULAR_ANIM_FSM = preload("res://scripts/character/ssne_animation_state_machine.gd")
const MODULAR_INTERACTION_CTRL = preload("res://scripts/character/ssne_equipment_interaction_controller.gd")
const FALLBACK_FRONT_SHEET: String = "res://assets/characters/player_traveler_sheet_128.png"
const FALLBACK_BACK_SHEET: String = "res://assets/characters/player_traveler_back_sheet_128.png"
const HERO_FALLBACK_STATIC: String = "res://assets/characters/player_traveler_b1.png"
const SHEET_COLS: int = 8
const SHEET_ROWS: int = 8

const MOVE_SPEED: float = 7.6
const DODGE_SPEED: float = 16.8
const GRAVITY: float = 24.0
const CAMERA_YAW_DEG: float = 35.264
const SEAL_COOLDOWN_SEC: float = 4.5
const COMBO_WINDOW_SEC: float = 0.85

const LAYER_NAMES: Array = ["body", "armor", "head", "cloak", "shield", "weapon"]
const WEAPON_ARCHETYPES: Array = ["sword", "spear", "hammer", "axe", "dagger"]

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
	BLOCK,
	PARRY,
	STAGGER,
	INTERACT,
}

const ANIM_SPECS: Dictionary = {
	AnimState.IDLE: {
		"row": 0, "start_col": 0, "loop": true,
		"durations": [0.20, 0.18, 0.22, 0.18, 0.14, 0.20, 0.20, 0.18],
	},
	AnimState.RUN: {
		"row": 1, "start_col": 0, "loop": true,
		"durations": [0.092, 0.086, 0.090, 0.094, 0.092, 0.086, 0.090, 0.094],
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
		"durations": [0.075, 0.065, 0.060, 0.070, 0.075, 0.070, 0.070],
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
	AnimState.BLOCK: {
		"row": 0, "start_col": 0, "loop": false,
		"durations": [0.10, 0.14, 0.10],
	},
	AnimState.PARRY: {
		"row": 2, "start_col": 0, "loop": false,
		"durations": [0.07, 0.12, 0.10],
	},
	AnimState.STAGGER: {
		"row": 7, "start_col": 0, "loop": false,
		"durations": [0.12, 0.16, 0.14],
	},
	AnimState.INTERACT: {
		"row": 6, "start_col": 0, "loop": false,
		"durations": [0.10, 0.12, 0.10],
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
var active_seal_key: String = "fire"
var _move_speed_ratio: float = 1.0

# Equipped paper-doll items (empty "" = unequipped / visibly removed from hero!)
var visual_gear: Dictionary = {
	"weapon": "bronze_akinakes",
	"armor": "bronze_lamellar",
	"shield": "spara_lapis",
	"head": "headband_lapis",
	"accessory": "cloak_lapis",
}

# Bag Inventory: stores item_ids not currently equipped on the character!
var bag_items: Array = []

var _rig_root: Node3D = null
var use_modular_base_rig: bool = false
var _dir_resolver_16 = null
var _modular_base_body: Node3D = null
var _modular_equipment_composer: Node3D = null
var _modular_anim_fsm = null
var _modular_interaction_ctrl = null
var facing_dir_16: int = 0
var _layer_sprites: Dictionary = {}   # layer_name -> Sprite3D
var _layer_tex_front: Dictionary = {} # layer_name -> Texture2D
var _layer_tex_back: Dictionary = {}  # layer_name -> Texture2D
var _weapon_tex_front: Dictionary = {} # weapon_type -> Texture2D
var _weapon_tex_back: Dictionary = {}  # weapon_type -> Texture2D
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
var _block_flash_val: float = 0.0

var _last_attack_move: int = 0        # 1, 2, or 3 (non-repeating random move!)
var _current_attack_move: int = 1
var _combo_reset_timer: float = 0.0
var _attack_buffered: bool = false
var _attack_swing_sfx_fired: bool = false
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
	if bag_items.is_empty():
		bag_items = SSNEItemCatalog.get_starter_bag_ids()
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

	# Real directional light shadow is cast by the character sprite (round blob disc removed)

	_dir_resolver_16 = DIR_RESOLVER_16.new()
	_modular_anim_fsm = MODULAR_ANIM_FSM.new()
	_modular_base_body = MODULAR_BASE_BODY.new()
	_modular_base_body.name = "ModularBaseBody16Dir"
	_modular_base_body.position = Vector3.ZERO
	_modular_base_body.visible = use_modular_base_rig
	add_child(_modular_base_body)
	_modular_equipment_composer = MODULAR_EQUIP_COMPOSER.new()
	_modular_equipment_composer.name = "ModularEquipmentComposer16Dir"
	_modular_equipment_composer.bind_base_body(_modular_base_body)
	_modular_base_body.add_child(_modular_equipment_composer)
	_modular_interaction_ctrl = MODULAR_INTERACTION_CTRL.new()
	_modular_interaction_ctrl.bind_systems(_modular_anim_fsm, _modular_equipment_composer)

	_rig_root = Node3D.new()
	_rig_root.name = "PaperDollRig3D"
	_rig_root.position = Vector3(0.0, 1.24, 0.0)
	_rig_root.visible = not use_modular_base_rig
	add_child(_rig_root)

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

		# Preload all 5 weapon archetype sprite sheets (Front & Back)!
		for wtype in WEAPON_ARCHETYPES:
			var wf: String = LAYER_DIR + "hero_layer_weapon_%s_front.png" % wtype
			var wb: String = LAYER_DIR + "hero_layer_weapon_%s_back.png" % wtype
			if ResourceLoader.exists(wf):
				_weapon_tex_front[wtype] = load(wf) as Texture2D
			if ResourceLoader.exists(wb):
				_weapon_tex_back[wtype] = load(wb) as Texture2D
	else:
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

	_lantern = OmniLight3D.new()
	_lantern.name = "HeroLanternLight"
	_lantern.position = Vector3(0.0, 2.05, 0.35)
	_lantern.light_color = Color(1.0, 0.72, 0.38)
	_lantern.light_energy = 0.62
	_lantern.omni_range = 8.5
	_lantern.omni_attenuation = 1.38
	_lantern.shadow_enabled = false
	add_child(_lantern)

	_combat_flash = OmniLight3D.new()
	_combat_flash.name = "CombatFlashLight"
	_combat_flash.position = Vector3(0.0, 1.25, 0.0)
	_combat_flash.light_color = Color(1.0, 0.68, 0.24)
	_combat_flash.light_energy = 0.0
	_combat_flash.omni_range = 9.0
	_combat_flash.omni_attenuation = 1.45
	_combat_flash.shadow_enabled = false
	add_child(_combat_flash)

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
# MODULAR PAPER-DOLL EQUIPMENT & BAG INVENTORY API
# ==============================================================================

func set_modular_base_preview(enabled: bool) -> void:
	use_modular_base_rig = enabled
	if _modular_base_body != null:
		_modular_base_body.visible = enabled
	if _rig_root != null:
		_rig_root.visible = not enabled


func get_modular_anchor_world_pos(anchor_name: String) -> Vector3:
	if _modular_base_body != null and _modular_base_body.has_method("get_anchor_local_offset_3d"):
		return global_position + (_modular_base_body.get_anchor_local_offset_3d(anchor_name) as Vector3)
	return global_position


func set_modular_equipment_preview(enabled: bool, equip_pilot_set: bool = true, combat_stance: bool = true) -> void:
	set_modular_base_preview(enabled)
	if enabled and _modular_equipment_composer != null:
		if equip_pilot_set:
			_modular_equipment_composer.equip_pilot_showcase_set(combat_stance)
		else:
			_modular_equipment_composer.sync_from_legacy_visual_gear(visual_gear, false)
		_modular_equipment_composer.apply_unified_pose(facing_dir_16, "idle", 0)


func set_modular_weapon_stance(drawn: bool) -> void:
	if _modular_equipment_composer != null:
		_modular_equipment_composer.set_combat_stance(drawn, drawn)


func set_modular_hide_helmet(hidden: bool) -> void:
	if _modular_equipment_composer != null:
		_modular_equipment_composer.set_hide_helmet(hidden)


func get_modular_equipment_debug_report() -> Dictionary:
	if _modular_equipment_composer != null and _modular_equipment_composer.has_method("get_debug_report"):
		return _modular_equipment_composer.get_debug_report() as Dictionary
	return {"status": "not_initialized"}


func get_modular_debug_report() -> Dictionary:
	if _modular_base_body != null and _modular_base_body.has_method("get_debug_report"):
		return _modular_base_body.get_debug_report() as Dictionary
	return {"status": "not_initialized"}


func begin_modular_equip_interaction(item_id: String) -> bool:
	if _modular_interaction_ctrl == null or _is_dying or _hurt_iframes > 0.0:
		return false
	_modular_interaction_ctrl.seed_ownership_state(bag_items, visual_gear)
	return _modular_interaction_ctrl.begin_equip_transaction(item_id)


func begin_modular_unequip_interaction(slot_id: String) -> bool:
	if _modular_interaction_ctrl == null or _is_dying or _hurt_iframes > 0.0:
		return false
	_modular_interaction_ctrl.seed_ownership_state(bag_items, visual_gear)
	return _modular_interaction_ctrl.begin_unequip_transaction(slot_id)


func interrupt_modular_interaction(reason: String = "interrupted") -> void:
	if _modular_interaction_ctrl != null and _modular_interaction_ctrl.has_active_transaction():
		_modular_interaction_ctrl.interrupt_and_rollback(reason)


func get_modular_interaction_debug_report() -> Dictionary:
	if _modular_interaction_ctrl != null and _modular_interaction_ctrl.has_method("get_debug_report"):
		return _modular_interaction_ctrl.get_debug_report() as Dictionary
	return {"status": "not_initialized"}


func get_equipped_weapon_type() -> String:
	var wid: String = str(visual_gear.get("weapon", ""))
	if wid.is_empty():
		return ""
	var info: Dictionary = SSNEItemCatalog.get_item(wid)
	return str(info.get("weapon_type", "sword"))


func get_layer_texture(lname: String, back: bool) -> Texture2D:
	if lname == "weapon":
		var wtype: String = get_equipped_weapon_type()
		if not wtype.is_empty():
			var wtex: Texture2D = (_weapon_tex_back.get(wtype, null) if back else _weapon_tex_front.get(wtype, null)) as Texture2D
			if wtex != null:
				return wtex
	return (_layer_tex_back.get(lname, null) if back else _layer_tex_front.get(lname, null)) as Texture2D


func equip_item_from_bag(item_id: String) -> bool:
	var info: Dictionary = SSNEItemCatalog.get_item(item_id)
	if info.is_empty():
		return false
	var slot: String = str(info.get("slot", ""))
	if not visual_gear.has(slot):
		return false

	var bag_idx: int = bag_items.find(item_id)
	if bag_idx != -1:
		bag_items.remove_at(bag_idx)

	var prev_id: String = str(visual_gear.get(slot, ""))
	if not prev_id.is_empty() and prev_id != item_id:
		bag_items.append(prev_id)

	visual_gear[slot] = item_id
	_apply_visual_gear()
	_sync_sprite_facing()
	visual_gear_changed.emit(visual_gear.duplicate())
	inventory_changed.emit()

	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -3.0, 1.08)
	combat_feedback.emit("تجهیز شد: %s" % str(info.get("name_fa", item_id)))
	return true


func unequip_slot_to_bag(slot: String) -> bool:
	if not visual_gear.has(slot):
		return false
	var cur_id: String = str(visual_gear.get(slot, ""))
	if cur_id.is_empty():
		return false

	visual_gear[slot] = ""
	bag_items.append(cur_id)
	_apply_visual_gear()
	_sync_sprite_facing()
	visual_gear_changed.emit(visual_gear.duplicate())
	inventory_changed.emit()

	var info: Dictionary = SSNEItemCatalog.get_item(cur_id)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -4.0, 0.90)
	combat_feedback.emit("به کیف منتقل شد: %s" % str(info.get("name_fa", cur_id)))
	return true


func set_visual_gear(slot: String, variant_id: String) -> void:
	if not visual_gear.has(slot):
		return
	if variant_id.is_empty():
		unequip_slot_to_bag(slot)
	else:
		equip_item_from_bag(variant_id)


func strip_all_gear() -> void:
	for slot in ["weapon", "armor", "shield", "head", "accessory"]:
		var cur_id: String = str(visual_gear.get(slot, ""))
		if not cur_id.is_empty():
			bag_items.append(cur_id)
			visual_gear[slot] = ""
	_apply_visual_gear()
	_sync_sprite_facing()
	visual_gear_changed.emit(visual_gear.duplicate())
	inventory_changed.emit()
	combat_feedback.emit("تمام تجهیزات به کیف منتقل شد — نمایش کالبد پایه!")


func equip_full_kit() -> void:
	var target_kit: Dictionary = {
		"weapon": "bronze_akinakes",
		"armor": "bronze_lamellar",
		"shield": "spara_lapis",
		"head": "headband_lapis",
		"accessory": "cloak_lapis",
	}
	for slot in target_kit.keys():
		var want_id: String = str(target_kit[slot])
		if str(visual_gear.get(slot, "")) != want_id:
			equip_item_from_bag(want_id)
	combat_feedback.emit("ست کامل جنگجوی هخامنشی پوشیده شد!")


func get_combat_stats() -> Dictionary:
	var dmg: int = 0
	var def_b: int = 0
	var speed_mult: float = 1.0
	var reach: float = 2.85
	var crit_bonus: float = 0.0
	var block_chance: float = 0.0
	var weapon_type: String = ""

	for slot in visual_gear.keys():
		var iid: String = str(visual_gear[slot])
		if iid.is_empty():
			continue
		var info: Dictionary = SSNEItemCatalog.get_item(iid)
		if info.is_empty():
			continue
		dmg += int(info.get("dmg", 0))
		def_b += int(info.get("def", 0))
		crit_bonus += float(info.get("crit_bonus", 0.0))
		block_chance += float(info.get("block_chance", 0.0))
		if slot == "weapon":
			speed_mult = float(info.get("speed_mult", 1.0))
			reach = float(info.get("reach", 3.85))
			weapon_type = str(info.get("weapon_type", "sword"))

	return {
		"dmg": dmg,
		"def": def_b,
		"speed_mult": speed_mult,
		"reach": reach,
		"crit_bonus": crit_bonus,
		"block_chance": clampf(block_chance, 0.0, 0.72),
		"weapon_type": weapon_type,
	}


func get_visual_gear_bonuses() -> Dictionary:
	var st: Dictionary = get_combat_stats()
	return {"dmg": int(st["dmg"]), "def": int(st["def"])}


func _on_player_state_equipment_changed() -> void:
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
	var hurt_col := Color(
		1.0 + _hurt_tint_val * 0.85 + _block_flash_val * 0.45,
		1.0 - _hurt_tint_val * 0.45 + _block_flash_val * 0.40,
		1.0 - _hurt_tint_val * 0.45 + _block_flash_val * 0.12,
		1.0
	)

	var body_sp: Sprite3D = _layer_sprites.get("body", null) as Sprite3D
	if body_sp != null:
		body_sp.visible = true
		body_sp.modulate = hurt_col

	for slot in slot_to_layer.keys():
		var lname: String = str(slot_to_layer[slot])
		var sp: Sprite3D = _layer_sprites.get(lname, null) as Sprite3D
		if sp == null:
			continue
		var iid: String = str(visual_gear.get(slot, ""))
		if iid.is_empty():
			sp.visible = false
		else:
			sp.visible = true
			var info: Dictionary = SSNEItemCatalog.get_item(iid)
			var base_tint: Color = info.get("tint", Color(1, 1, 1, 1)) as Color
			sp.modulate = Color(base_tint.r * hurt_col.r, base_tint.g * hurt_col.g, base_tint.b * hurt_col.b, 1.0)

	_sync_layer_z_order()
	if _modular_equipment_composer != null:
		_modular_equipment_composer.sync_from_legacy_visual_gear(visual_gear, true)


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
		sp.position = Vector3(0.0, 0.0, float(prio) * 0.002)


# ==============================================================================
# DIRECTIONAL SYNC, RANDOMIZED 3-MOVE COMBAT & REALISTIC AUDIO/DEFENSE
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
			var target_tex: Texture2D = get_layer_texture(lname, facing_back)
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
	_start_randomized_weapon_attack()


func _start_randomized_weapon_attack() -> void:
	_attack_buffered = false
	_attack_swing_sfx_fired = false
	_attack_hit_fired = false

	var stats: Dictionary = get_combat_stats()
	var spd: float = float(stats["speed_mult"])
	var wtype: String = str(stats["weapon_type"])
	_attack_cd = clampf(0.16 / maxf(spd, 0.55), 0.09, 0.26)

	var inp: Vector2 = _get_combined_input()
	if inp.length() > 0.12:
		_update_facing_from_screen_dir(inp)
	else:
		_auto_face_nearest_enemy(float(stats["reach"]) + 1.2)

	# Non-repeating RANDOM selection among the weapon's 3 distinct realistic movements!
	var candidates: Array = [1, 2, 3]
	candidates.erase(_last_attack_move)
	var picked_move: int = int(candidates[_rng.randi_range(0, candidates.size() - 1)])
	_last_attack_move = picked_move
	_current_attack_move = picked_move
	_combo_reset_timer = COMBO_WINDOW_SEC

	var target_state: int = AnimState.ATTACK_1
	if picked_move == 2:
		target_state = AnimState.ATTACK_2
	elif picked_move == 3:
		target_state = AnimState.ATTACK_3

	_enter_state(target_state, true)

	# Weapon-authentic forward lunge!
	var lunge_base: float = 4.6
	if wtype == "dagger":
		lunge_base = 6.2
	elif wtype == "spear":
		lunge_base = 5.6
	elif wtype == "hammer":
		lunge_base = 3.4
	elif wtype == "axe":
		lunge_base = 4.2
	_lunge_vel = _screen_dir_to_world_3d(facing_dir_2d) * (lunge_base * (1.15 if picked_move == 3 else 1.0))


func _play_weapon_swing_sfx() -> void:
	if _attack_swing_sfx_fired:
		return
	_attack_swing_sfx_fired = true
	if SSNEAudio == null:
		return
	var wtype: String = get_equipped_weapon_type()
	var pitch_jit: float = _rng.randf_range(0.95, 1.06)
	if wtype.is_empty():
		SSNEAudio.play_sfx("melee_slash", -6.0, 1.25 * pitch_jit)
	else:
		var sfx_key: String = "swing_%s_%d" % [wtype, _current_attack_move]
		var vol: float = -1.5 if wtype in ["hammer", "axe"] else -2.8
		SSNEAudio.play_sfx(sfx_key, vol, pitch_jit)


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

	var stats: Dictionary = get_combat_stats()
	var wtype: String = str(stats["weapon_type"])
	var has_weapon: bool = not wtype.is_empty()
	var world_face: Vector3 = _screen_dir_to_world_3d(facing_dir_2d)
	var move_name: String = SSNEItemCatalog.get_move_name_fa(wtype, _current_attack_move)

	# Weapon-specific combat flash color
	var flash_col := Color(1.0, 0.72, 0.28)
	if wtype == "spear":
		flash_col = Color(0.56, 0.88, 1.0)
	elif wtype == "hammer":
		flash_col = Color(1.0, 0.56, 0.16)
	elif wtype == "axe":
		flash_col = Color(1.0, 0.34, 0.20)
	elif wtype == "dagger":
		flash_col = Color(0.78, 0.62, 1.0)
	elif not has_weapon:
		flash_col = Color(0.85, 0.90, 1.0)

	if _combat_flash != null:
		_combat_flash.position = Vector3(world_face.x * 0.95, 1.25, world_face.z * 0.95)
		_combat_flash.light_color = flash_col
		_combat_flash.light_energy = 3.6 if wtype in ["hammer", "axe"] else (2.6 if has_weapon else 1.4)
		var ltw := create_tween()
		ltw.tween_property(_combat_flash, "light_energy", 0.0, 0.18)

	if _slash_mesh != null and has_weapon:
		_slash_mesh.visible = true
		var smat: StandardMaterial3D = _slash_mesh.material_override as StandardMaterial3D
		if smat != null:
			smat.albedo_color = Color(flash_col.r, flash_col.g, flash_col.b, 0.76)
			smat.emission = flash_col
		var s_scale: float = float(stats["reach"]) * 0.32
		_slash_mesh.scale = Vector3(s_scale, 0.14, s_scale)
		var base_yaw: float = atan2(world_face.x, world_face.z)
		_slash_mesh.rotation.y = base_yaw - 1.15
		var tw := create_tween()
		var sweep: float = 3.4 if wtype in ["axe", "hammer"] else 2.5
		tw.tween_property(_slash_mesh, "rotation:y", _slash_mesh.rotation.y + sweep, 0.14)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_slash_mesh):
				_slash_mesh.visible = false
		)

	var base_dmg: int = (SSNEPlayerState.get_effective_melee_damage(20) if SSNEPlayerState != null else 20) + int(stats["dmg"])
	var move_mult: float = 1.22 if _current_attack_move == 3 else (1.08 if _current_attack_move == 2 else 1.0)
	var hit_radius: float = float(stats["reach"])
	var crit_chance: float = 0.18 + float(stats["crit_bonus"])
	var kb_mult: float = 1.95 if wtype == "hammer" else (1.40 if wtype == "axe" else (1.15 if wtype == "spear" else 0.85))
	var cone_dot: float = 0.25 if wtype == "spear" else (-0.18 if wtype in ["axe", "hammer"] else -0.10)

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
			var in_arc: bool = dist <= 1.85 or (diff.normalized().dot(world_face) > cone_dot)
			if not in_arc:
				continue
			var is_crit: bool = _rng.randf() < crit_chance
			var dmg: int = int(round(float(base_dmg) * move_mult * (1.58 if is_crit else 1.0)))
			en.take_damage(dmg, diff * kb_mult, is_crit, wtype if has_weapon else "sword")
			# Weapon-authentic status consequences connected to real enemy gameplay states
			if wtype == "dagger" and (is_crit or _current_attack_move == 3):
				en.apply_status("bleeding", 3.6, 4.0)
			elif wtype == "hammer" and (_current_attack_move == 3 or is_crit):
				en.apply_status("stagger", 1.1, 0.0)
				if is_crit:
					en.apply_status("armor_break", 4.5, 0.0)
			elif wtype == "axe" and is_crit:
				en.apply_status("armor_break", 4.0, 0.0)
			elif wtype == "spear" and _current_attack_move == 3:
				en.apply_status("slow", 3.2, 0.0)
			hits += 1
			if is_crit:
				any_crit = true

	if hits > 0:
		# Weapon-Specific Enemy Hit Impact Sound!
		if SSNEAudio != null:
			var hit_sfx: String = ("hit_" + wtype) if has_weapon else "hit_unarmed"
			SSNEAudio.play_sfx(hit_sfx, -1.2 if any_crit else -2.4, _rng.randf_range(0.94, 1.06))

		var hs: float = 0.085 if wtype == "hammer" else (0.062 if wtype == "axe" else (0.028 if wtype == "dagger" else 0.048))
		_hitstop_timer = hs * (1.30 if any_crit else 1.0)

		var shake: float = 0.34 if wtype == "hammer" else (0.24 if wtype == "axe" else (0.14 if wtype == "dagger" else 0.20))
		if any_crit or wtype in ["hammer", "axe"]:
			hit_camera_shake.emit(shake * (1.28 if any_crit else 1.0))

		if any_crit:
			combat_feedback.emit("ضربه بحرانی! %s" % move_name)
		else:
			combat_feedback.emit("%s — اصابت دقیق!" % move_name)
	else:
		combat_feedback.emit(move_name)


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


func set_active_seal(seal_key: String) -> void:
	active_seal_key = seal_key.to_lower()


func trigger_interact_anim() -> void:
	if not _is_dying and not _is_action_locked():
		_enter_state(AnimState.INTERACT, true)


func _execute_seal_release_frame() -> void:
	if _seal_burst_fired:
		return
	_seal_burst_fired = true

	var art_b = preload("res://scripts/world/ssne_art_bible.gd")
	var spec: Dictionary = art_b.get_seal_spec(active_seal_key)
	var p_col: Color = spec.get("primary", Color(0.98, 0.44, 0.12)) as Color
	var s_name: String = str(spec.get("name_fa", "مُهر آتش"))
	var sfx_id: String = str(spec.get("sfx", "seal_stamp"))

	if SSNEAudio != null:
		SSNEAudio.play_sfx(sfx_id, -1.5)

	if _combat_flash != null:
		_combat_flash.position = Vector3(0.0, 1.35, 0.0)
		_combat_flash.light_color = Color(p_col.r, p_col.g, p_col.b)
		_combat_flash.light_energy = 4.2
		var ltw := create_tween()
		ltw.tween_property(_combat_flash, "light_energy", 0.0, 0.35)

	SSNE3DCombatVFX.spawn_seal_effect(get_parent() as Node3D, global_position, active_seal_key, 5.6)
	hit_camera_shake.emit(0.42)

	if active_seal_key == "wisdom" and SSNEPlayerState != null:
		SSNEPlayerState.heal(maxi(12, int(SSNEPlayerState.max_hp * 0.18)))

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
			en.take_damage(seal_dmg, diff * 1.6, true, "hammer")
			if active_seal_key == "fire":
				en.apply_status("burning", 4.0, 5.0)
			elif active_seal_key == "blood":
				en.apply_status("bleeding", 4.0, 5.0)
				if SSNEPlayerState != null:
					SSNEPlayerState.heal(6)
			elif active_seal_key == "memory":
				en.apply_status("slow", 4.5, 0.0)
			elif active_seal_key == "oath":
				en.apply_status("armor_break", 5.0, 0.0)
			elif active_seal_key == "shadow":
				en.apply_status("stunned", 1.4, 0.0)
			elif active_seal_key == "fate":
				en.apply_status("stagger", 1.3, 0.0)
			hits += 1

	if hits > 0:
		_hitstop_timer = 0.065
		combat_feedback.emit("موج %s %d دشمن را در هم کوبید!" % [s_name, hits])
	else:
		combat_feedback.emit("موج %s آزاد شد!" % s_name)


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

	var stats: Dictionary = get_combat_stats()
	var has_shield: bool = not str(visual_gear.get("shield", "")).is_empty()
	var wtype: String = str(stats["weapon_type"])
	var def_val: int = int(stats["def"])
	var block_prob: float = float(stats["block_chance"])

	var kb: Vector3 = global_position - from_pos
	kb.y = 0.0

	# REALISTIC DEFENSE: Active Shield Block & Steel Weapon Parry!
	if block_prob > 0.01 and _rng.randf() < block_prob:
		_hurt_iframes = 0.42
		_block_flash_val = 1.0
		_apply_visual_gear()

		if has_shield:
			var is_heavy: bool = damage >= 18
			var blocked_dmg: int = maxi(1, int(round(float(damage) * 0.20)))
			if SSNEPlayerState != null:
				SSNEPlayerState.apply_damage(blocked_dmg)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("block_heavy" if is_heavy else "block_shield", -1.5, _rng.randf_range(0.95, 1.05))
			if kb.length() > 0.01:
				_knockback_vel = kb.normalized() * (3.2 if is_heavy else 1.8)
			_enter_state(AnimState.BLOCK, true)
			SSNE3DCombatVFX.spawn_weapon_impact(get_parent() as Node3D, global_position + Vector3(0.0, 1.05, 0.0), "shield", kb, is_heavy)
			SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, "دفع سپر! (-%d)" % blocked_dmg, Color(0.98, 0.84, 0.36), false)
			hit_camera_shake.emit(0.22)
			combat_feedback.emit("سپر اسپارا ضربه دشمن را دفع کرد!")
		else:
			var parry_dmg: int = maxi(1, int(round(float(damage) * 0.12)))
			if SSNEPlayerState != null:
				SSNEPlayerState.apply_damage(parry_dmg)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("parry_steel", -1.2, _rng.randf_range(0.96, 1.08))
			_hitstop_timer = 0.048
			_enter_state(AnimState.PARRY, true)
			SSNE3DCombatVFX.spawn_parry_flash(get_parent() as Node3D, global_position + Vector3(0.0, 1.10, 0.0))
			hit_camera_shake.emit(0.18)
			combat_feedback.emit("پاری فولادین با %s!" % SSNEItemCatalog.get_weapon_type_label_fa(wtype))
		return

	# Standard hit mitigated by Armor Defense
	_hurt_iframes = 0.55
	if kb.length() > 0.01:
		_knockback_vel = kb.normalized() * 6.5

	var final_dmg: int = maxi(2, damage - int(floor(float(def_val) * 0.45)))
	if SSNEPlayerState != null:
		SSNEPlayerState.apply_damage(final_dmg)

	if SSNEAudio != null:
		var has_armor: bool = not str(visual_gear.get("armor", "")).is_empty()
		SSNEAudio.play_sfx("block_heavy" if has_armor and def_val >= 10 else "hit_impact", -2.2, _rng.randf_range(0.94, 1.04))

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

	if _is_in_attack_state():
		if _anim_frame_idx == 1 and not _attack_swing_sfx_fired:
			_play_weapon_swing_sfx()
		elif _anim_frame_idx == 2 and not _attack_hit_fired:
			_execute_melee_impact_frame()
	elif _anim_state == AnimState.SEAL_CAST and _anim_frame_idx == 2 and not _seal_burst_fired:
		_execute_seal_release_frame()

	var spec: Dictionary = ANIM_SPECS.get(_anim_state, ANIM_SPECS[AnimState.IDLE])
	var durations: Array = spec["durations"] as Array
	var cur_dur: float = float(durations[clampi(_anim_frame_idx, 0, durations.size() - 1)])

	# Apply weapon-authentic attack speed scaling & stride-synced locomotion cadence (zero foot sliding!)
	if _is_in_attack_state():
		var spd: float = float(get_combat_stats()["speed_mult"])
		cur_dur = cur_dur / maxf(spd, 0.55)
	elif _anim_state == AnimState.RUN:
		cur_dur = cur_dur / clampf(_move_speed_ratio, 0.55, 1.15)

	_anim_timer += delta
	if _anim_timer < cur_dur:
		return
	_anim_timer -= cur_dur

	var next_idx: int = _anim_frame_idx + 1
	if next_idx < durations.size():
		_anim_frame_idx = next_idx
		_apply_sprite_frame()
		if _anim_state == AnimState.RUN and (_anim_frame_idx == 1 or _anim_frame_idx == 5):
			if _shadow_disc != null:
				_shadow_disc.scale = Vector3(1.08, 1.0, 1.08)
			SSNE3DCombatVFX.spawn_footstep_dust(get_parent() as Node3D, global_position)
	else:
		if bool(spec["loop"]):
			_anim_frame_idx = 0
			_apply_sprite_frame()
		else:
			if _anim_state == AnimState.DEATH:
				_complete_sanctuary_revival()
			elif _is_in_attack_state() and _attack_buffered:
				_start_randomized_weapon_attack()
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

	if _hurt_tint_val > 0.0 or _block_flash_val > 0.0:
		_hurt_tint_val = maxf(0.0, _hurt_tint_val - delta * 5.0)
		_block_flash_val = maxf(0.0, _block_flash_val - delta * 6.0)
		_apply_visual_gear()

	if SSNEPlayerState != null:
		SSNEPlayerState.regenerate_stamina(delta, 18.0)

	if _lantern != null:
		_lantern.light_energy = 0.62 + 0.06 * sin(_t * 7.8) + 0.04 * cos(_t * 14.1)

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
			_move_speed_ratio = clampf(inp.length(), 0.45, 1.0)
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
	if _dir_resolver_16 != null:
		var snap_16: bool = _is_in_attack_state() or _anim_state == AnimState.BLOCK or _anim_state == AnimState.PARRY
		facing_dir_16 = _dir_resolver_16.update_from_screen_dir(facing_dir_2d, delta, snap_16)
		if _modular_base_body != null and use_modular_base_rig:
			var h_spd: float = Vector2(velocity.x, velocity.z).length()
			var is_spr: bool = h_spd >= MOVE_SPEED * 0.92
			var is_dg: bool = _dodge_timer > 0.0 or _anim_state == AnimState.DODGE
			var is_ht: bool = _anim_state == AnimState.HURT or _anim_state == AnimState.STAGGER
			if _modular_interaction_ctrl != null:
				_modular_interaction_ctrl.set_combat_locked(is_ht or is_dg or _is_dying)
			var pose_spec: Dictionary = _modular_anim_fsm.update_from_physics(delta, h_spd, facing_dir_16, is_spr, is_dg, is_ht) if _modular_anim_fsm != null else {"anim_source": "idle", "frame_col": 0, "hframes": 4}
			if _modular_interaction_ctrl != null:
				_modular_interaction_ctrl.tick()
			if _modular_equipment_composer != null:
				_modular_equipment_composer.apply_unified_pose_ex(facing_dir_16, str(pose_spec["anim_source"]), int(pose_spec["frame_col"]), int(pose_spec["hframes"]))
			else:
				_modular_base_body.apply_pose_ex(facing_dir_16, str(pose_spec["anim_source"]), int(pose_spec["frame_col"]), int(pose_spec["hframes"]))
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
