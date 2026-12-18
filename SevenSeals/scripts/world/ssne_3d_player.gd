class_name SSNE3DPlayer
extends CharacterBody3D
const WoWMath = preload("res://scripts/world/ssne_wow_combat_math.gd")
const CLASS_CATALOG = preload("res://scripts/world/ssne_class_ability_catalog.gd")
const TACTICAL_ENGINE = preload("res://scripts/world/ssne_tactical_combat_engine.gd")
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
signal auto_attack_state_changed(active: bool, target_name: String, swing_progress: float, swing_speed: float, live_dps: float)
signal combat_resource_changed(resource_type: int, current: float, maximum: float, in_combat: bool, last_delta: float)
signal yellow_abilities_changed(state: Dictionary)
signal target_frame_changed(info: Dictionary)

const LAYER_DIR: String = "res://assets/characters/paperdoll/"
const DIR_RESOLVER_16 = preload("res://scripts/character/ssne_direction_resolver.gd")
const MODULAR_BASE_BODY = preload("res://scripts/character/ssne_modular_base_body.gd")
const MODULAR_EQUIP_COMPOSER = preload("res://scripts/character/ssne_modular_equipment_composer.gd")
const MODULAR_ANIM_FSM = preload("res://scripts/character/ssne_animation_state_machine.gd")
const MODULAR_INTERACTION_CTRL = preload("res://scripts/character/ssne_equipment_interaction_controller.gd")
const MODULAR_COMBAT_BRIDGE = preload("res://scripts/character/ssne_combat_action_bridge.gd")
const LOWPOLY_HUMANOID_RIG = preload("res://scripts/character/ssne_lowpoly_humanoid_rig.gd")
const FALLBACK_FRONT_SHEET: String = "res://assets/characters/player_traveler_sheet_128.png"
const FALLBACK_BACK_SHEET: String = "res://assets/characters/player_traveler_back_sheet_128.png"
const HERO_FALLBACK_STATIC: String = "res://assets/characters/player_traveler_b1.png"
const SHEET_COLS: int = 8
const SHEET_ROWS: int = 8

const MOVE_SPEED: float = 7.6
const DODGE_SPEED: float = 16.8
const GRAVITY: float = 24.0
const STAND_JUMP_VELOCITY: float = 8.4
const RUN_JUMP_VELOCITY: float = 8.9
const RUN_JUMP_FORWARD_BOOST: float = 1.16
const JUMP_ANTICIPATION_SEC: float = 0.065
const JUMP_COYOTE_SEC: float = 0.12
const JUMP_BUFFER_SEC: float = 0.14
const LAND_STAND_RECOVERY_SEC: float = 0.14
const LAND_RUN_RECOVERY_SEC: float = 0.10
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
var is_talking: bool = false
var _guard_active_timer: float = 0.0
var _guard_held: bool = false
var _guard_press_t: float = 0.0
var _parry_snap_timer: float = 0.0
var _move_speed_ratio: float = 1.0
var active_camera_yaw_deg: float = CAMERA_YAW_DEG
var third_person_mode: bool = false

const BASE_BAG_SLOTS: int = 20
const MAX_BAG_SOCKETS: int = 3
const GEAR_BAG_SAVE_PATH: String = "user://ssne_equipment_bags.json"

# Equipped character items across all 15 canonical slots (empty "" = unequipped)
var visual_gear: Dictionary = {
	"head": "headband_lapis",
	"shoulders": "shoulders_bronze",
	"necklace": "",
	"accessory": "cloak_lapis",
	"armor": "bronze_lamellar",
	"armband": "",
	"earring_1": "earring_amber",
	"earring_2": "",
	"bracers": "bracers_iron",
	"gloves": "gloves_leather",
	"belt": "belt_royal",
	"trousers": "trousers_linen",
	"boots": "boots_zagros",
	"weapon": "bronze_akinakes",
	"shield": "spara_lapis",
}

# 3 Expandable Bag Sockets (each equipped bag adds +4 / +8 / +12 slots to BASE_BAG_SLOTS)
var equipped_bags: Array = ["bag_leather_pouch", "", ""]

# Bag Inventory: stores item_ids not currently equipped on the character!
var bag_items: Array = []
var bag_stacks: Dictionary = {}

var _rig_root: Node3D = null
var use_modular_base_rig: bool = false
var use_lowpoly_3d_rig: bool = true
var _lowpoly_rig: Node3D = null
var _lowpoly_yaw: float = 0.0
var _dir_resolver_16 = null
var _modular_base_body: Node3D = null
var _modular_equipment_composer: Node3D = null
var _modular_anim_fsm = null
var _modular_interaction_ctrl = null
var _modular_combat_bridge = null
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
var _jump_mode: String = "" # "stand" or "run"
var _jump_anticipation_timer: float = 0.0
var _jump_land_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true
var _air_momentum_xz: Vector2 = Vector2.ZERO
var _dodge_dir: Vector3 = Vector3.ZERO
var _afterimage_timer: float = 0.0
var _lunge_vel: Vector3 = Vector3.ZERO
var _knockback_vel: Vector3 = Vector3.ZERO
var _attack_cd: float = 0.0
var _auto_attack_active: bool = false
var _locked_target: SSNE3DEnemy = null
var _target_ground_ring: MeshInstance3D = null
var _target_ground_ring_mat: StandardMaterial3D = null
var _friendly_target_info: Dictionary = {}
var _swing_timer: float = 0.0
var _current_swing_duration: float = 1.95
var _dps_events: Array = []
var _live_dps: float = 0.0
var _hud_aa_emit_accum: float = 0.0
var _was_aa_active_emitted: bool = false
var _resource_type: int = WoWMath.ResourceType.RAGE
var _combat_resource: float = 100.0
var _combat_resource_max: float = 100.0
var _combat_timer: float = 0.0
var _res_emit_accum: float = 0.0
var _gcd_rem: float = 0.0
var _gcd_total: float = 1.5
var _ab1_cd: float = 0.0
var _ab2_cd: float = 0.0
var _ab3_cd: float = 0.0
var _ab4_cd: float = 0.0
var _ab5_cd: float = 0.0

# Warrior Ability 3: Faravahar Covenant (golden emblem, hand-raised ring, 10s heal-over-time & 70% ward)
var _faravahar_timer: float = 0.0
var _faravahar_duration: float = 10.0
var _faravahar_heal_rate: float = 0.0
var _faravahar_heal_acc: float = 0.0
var _faravahar_resist_pct: float = 0.70
var _faravahar_resist_types: Array = ["physical", "fire", "frost", "shadow", "nature"]
var _faravahar_raise_timer: float = 0.0
var _faravahar_ring_t: float = 0.0
var _faravahar_ring_grabbed: bool = false
var _faravahar_root: Node3D = null
var _faravahar_emblem: MeshInstance3D = null
var _faravahar_ring: MeshInstance3D = null
var _faravahar_ward_ring: MeshInstance3D = null
var _faravahar_sparks: CPUParticles3D = null
var _faravahar_light: OmniLight3D = null

# Warrior Ability 4: Seven Lines of Names (ground seal, 7 name-lines per enemy, root + wave, duration extended when hurt)
var _seven_lines_timer: float = 0.0
var _seven_lines_duration: float = 6.0
var _seven_lines_max_duration: float = 12.0
var _seven_lines_extend_sec: float = 1.0
var _seven_lines_marks_required: int = 7
var _seven_lines_stun_sec: float = 2.0
var _seven_lines_dmg_mult: float = 1.5
var _seven_lines_radius: float = 5.6
var _seven_lines_age: float = 0.0
var _seven_lines_slam_timer: float = 0.0
var _seven_lines_pulse_timer: float = 0.0
var _seven_lines_extend_flash: float = 0.0
var _seven_lines_root: Node3D = null
var _seven_lines_ring: MeshInstance3D = null
var _seven_lines_inner: MeshInstance3D = null
var _seven_lines_strokes: Array = []
var _seven_lines_sparks: CPUParticles3D = null
var _seven_lines_light: OmniLight3D = null
var _seven_lines_marks: Dictionary = {}

# Warrior Ability 5: Execute (two-handed overhead finishing blow, bonus damage under 35% HP, kill resets cooldown and refunds half cost)
var _execute_pose_timer: float = 0.0
var _ab_emit_accum: float = 0.0
var _buffered_ability_slot: int = 0
var _buffered_ability_timer: float = 0.0
const ABILITY_INPUT_BUFFER_SEC: float = 0.22
var _counter_ready_timer: float = 0.0
var _perfect_dodge_cd: float = 0.0
var _seal_cd: float = 0.0
var _hurt_iframes: float = 0.0
var _is_dying: bool = false
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()

# Overhead 3D Quest GPS Guide Arrow (toggled from World Map Quest Drawer)
var _gps_guide_root: Node3D = null
var _gps_arrow_pivot: Node3D = null
var _gps_arrow_mat: StandardMaterial3D = null
var _gps_dist_label: Label3D = null
var _gps_active: bool = false
var _gps_target_pos: Vector3 = Vector3.ZERO

# Race & Class Ability Architecture (Starter: Parsi Warrior / سلحشور)
var player_race_id: String = "parsi"
var player_class_id: String = "warrior"

# Warrior Ability 1: Furious Flurry + Battle Cry + Rage Visual Aura
var _rage_aura_ring: MeshInstance3D = null
var _rage_sparks: CPUParticles3D = null
var _rage_aura_timer: float = 0.0
var _flurry_hits_remaining: int = 0
var _flurry_tick_timer: float = 0.0
var _flurry_interval: float = 0.16
var _flurry_dmg_mult: float = 0.62
var _flurry_target: SSNE3DEnemy = null

# Warrior Ability 2: High-Speed Thunder Charge + 3s Stun
var _charge_active: bool = false
var _charge_target: SSNE3DEnemy = null
var _charge_timer: float = 0.0
var _charge_speed: float = 26.0
var _charge_dmg_mult: float = 1.10
var _charge_stun_sec: float = 3.0
var _charge_afterimage_t: float = 0.0
var _gps_label_fa: String = ""
var _gps_is_turn_in: bool = false


func _ready() -> void:
	add_to_group("player")
	_rng.randomize()
	var loaded_save: bool = load_gear_and_bags()
	_ensure_canonical_gear_and_bags()
	if not loaded_save and bag_items.is_empty():
		bag_items = SSNEItemCatalog.get_starter_bag_ids()
	for bid in bag_items:
		var sid: String = str(bid)
		if not bag_stacks.has(sid):
			var binfo: Dictionary = SSNEItemCatalog.get_item(sid)
			bag_stacks[sid] = int(binfo.get("default_qty", 1))
	_build_visual_rig()
	if SSNEPlayerState != null and not SSNEPlayerState.equipment_changed.is_connected(_on_player_state_equipment_changed):
		SSNEPlayerState.equipment_changed.connect(_on_player_state_equipment_changed)
	_apply_visual_gear()
	_build_gps_guide_rig()
	_build_rage_visual_rig()
	_build_faravahar_visual_rig()
	_build_seven_lines_visual_rig()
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
	_modular_combat_bridge = MODULAR_COMBAT_BRIDGE.new()
	_modular_combat_bridge.bind_systems(_modular_anim_fsm, _modular_equipment_composer)

	_rig_root = Node3D.new()
	_rig_root.name = "PaperDollRig3D"
	_rig_root.position = Vector3(0.0, 1.24, 0.0)
	_rig_root.visible = (not use_modular_base_rig) and (not use_lowpoly_3d_rig)
	add_child(_rig_root)

	_lowpoly_rig = LOWPOLY_HUMANOID_RIG.new()
	_lowpoly_rig.name = "SculpturalLowPolyHero3D"
	_lowpoly_rig.position = Vector3.ZERO
	_lowpoly_rig.visible = use_lowpoly_3d_rig and (not use_modular_base_rig)
	add_child(_lowpoly_rig)
	_lowpoly_rig.build_character({
		"skin": Color(0.84, 0.65, 0.50),
		"tunic": Color(0.89, 0.83, 0.71),
		"cloak": Color(0.16, 0.28, 0.56),
		"trim": Color(0.86, 0.68, 0.30),
		"boot": Color(0.38, 0.24, 0.16),
		"belt": Color(0.42, 0.25, 0.14),
		"hair": Color(0.24, 0.16, 0.12),
		"has_cloak": true,
		"has_hood": false,
		"is_hero": true,
		"seed": 101,
	})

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
	_lantern.light_energy = 0.0
	_lantern.visible = false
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


func get_modular_combat_debug_report() -> Dictionary:
	if _modular_combat_bridge != null and _modular_combat_bridge.has_method("get_debug_report"):
		return _modular_combat_bridge.get_debug_report() as Dictionary
	return {"status": "not_initialized"}


func trigger_modular_weapon_draw() -> bool:
	if use_modular_base_rig and _modular_combat_bridge != null and not _is_dying:
		return _modular_combat_bridge.trigger_weapon_draw()
	return false


func trigger_modular_weapon_sheath() -> bool:
	if use_modular_base_rig and _modular_combat_bridge != null and not _is_dying:
		return _modular_combat_bridge.trigger_weapon_sheath()
	return false


func trigger_modular_bow_shot() -> bool:
	if use_modular_base_rig and _modular_combat_bridge != null and not _is_dying:
		return _modular_combat_bridge.trigger_bow_sequence()
	return false


func get_equipped_weapon_type() -> String:
	var wid: String = str(visual_gear.get("weapon", ""))
	if wid.is_empty():
		return ""
	var info: Dictionary = SSNEItemCatalog.get_item(wid)
	return str(info.get("weapon_type", "sword"))


func is_two_handed_equipped() -> bool:
	var wid: String = str(visual_gear.get("weapon", ""))
	return SSNEItemCatalog.is_two_handed_weapon(wid)


func get_layer_texture(lname: String, back: bool) -> Texture2D:
	if lname == "weapon":
		var wtype: String = get_equipped_weapon_type()
		if not wtype.is_empty():
			var tex_key: String = "sword" if wtype == "greatsword" else wtype
			var wtex: Texture2D = (_weapon_tex_back.get(tex_key, null) if back else _weapon_tex_front.get(tex_key, null)) as Texture2D
			if wtex != null:
				return wtex
	return (_layer_tex_back.get(lname, null) if back else _layer_tex_front.get(lname, null)) as Texture2D


func _ensure_canonical_gear_and_bags() -> void:
	for slot in SSNEItemCatalog.ALL_EQUIP_SLOTS:
		var sk: String = str(slot)
		if not visual_gear.has(sk):
			visual_gear[sk] = ""
	while equipped_bags.size() < MAX_BAG_SOCKETS:
		equipped_bags.append("")
	if equipped_bags.size() > MAX_BAG_SOCKETS:
		equipped_bags.resize(MAX_BAG_SOCKETS)


func get_max_bag_slots() -> int:
	var total: int = BASE_BAG_SLOTS
	for bid in equipped_bags:
		var sid: String = str(bid)
		if not sid.is_empty():
			total += SSNEItemCatalog.get_bag_bonus_slots(sid)
	return total


func get_free_bag_slots() -> int:
	return maxi(0, get_max_bag_slots() - bag_items.size())


func get_bag_item_qty(item_id: String) -> int:
	if not bag_items.has(item_id):
		return 0
	return maxi(1, int(bag_stacks.get(item_id, 1)))


func add_bag_item(item_id: String, qty: int = 1) -> bool:
	var info: Dictionary = SSNEItemCatalog.get_item(item_id)
	if info.is_empty():
		return false
	var cat: String = SSNEItemCatalog.get_item_category(item_id)
	var stackable: bool = (cat == "food" or cat == "material" or cat == "quest")
	if stackable and bag_items.has(item_id):
		bag_stacks[item_id] = get_bag_item_qty(item_id) + maxi(1, qty)
		save_gear_and_bags()
		inventory_changed.emit()
		return true
	if bag_items.size() >= get_max_bag_slots():
		combat_feedback.emit("کیف پر است! فضای خالی یا کیف اضافه نیاز است.")
		return false
	bag_items.append(item_id)
	bag_stacks[item_id] = maxi(1, qty)
	save_gear_and_bags()
	inventory_changed.emit()
	return true


func discard_bag_item(item_id: String, qty: int = -1) -> bool:
	if item_id.is_empty() or not bag_items.has(item_id):
		return false
	var cat: String = SSNEItemCatalog.get_item_category(item_id)
	if cat == "quest":
		combat_feedback.emit("آیتم مأموریت قابل بیرون انداختن نیست.")
		return false
	var info: Dictionary = SSNEItemCatalog.get_item(item_id)
	var name_fa: String = str(info.get("name_fa", item_id))
	var cur_qty: int = get_bag_item_qty(item_id)
	if qty <= 0 or qty >= cur_qty:
		bag_items.erase(item_id)
		bag_stacks.erase(item_id)
	else:
		bag_stacks[item_id] = cur_qty - qty
	save_gear_and_bags()
	inventory_changed.emit()
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -5.0, 0.78)
	combat_feedback.emit("🗑 «%s» از کیف بیرون انداخته شد." % name_fa)
	return true


func equip_bag_in_socket(item_id: String, socket_idx: int = -1) -> bool:
	if not SSNEItemCatalog.is_bag_item(item_id):
		return false
	_ensure_canonical_gear_and_bags()
	var info: Dictionary = SSNEItemCatalog.get_item(item_id)
	var target_idx: int = socket_idx
	if target_idx < 0 or target_idx >= MAX_BAG_SOCKETS:
		target_idx = -1
		for i in range(MAX_BAG_SOCKETS):
			if str(equipped_bags[i]).is_empty():
				target_idx = i
				break
		if target_idx == -1:
			target_idx = 0

	var prev_bag_id: String = str(equipped_bags[target_idx])
	if prev_bag_id == item_id:
		return false

	var new_bonus: int = SSNEItemCatalog.get_bag_bonus_slots(item_id)
	var prev_bonus: int = SSNEItemCatalog.get_bag_bonus_slots(prev_bag_id)
	var projected_max: int = get_max_bag_slots() - prev_bonus + new_bonus
	var bag_idx: int = bag_items.find(item_id)
	var projected_used: int = bag_items.size() - (1 if bag_idx != -1 else 0) + (0 if prev_bag_id.is_empty() else 1)
	if projected_used > projected_max:
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -4.0, 0.72)
		combat_feedback.emit("فضای کافی برای تعویض این کیف وجود ندارد! ابتدا چند آیتم را خالی کنید.")
		return false

	if bag_idx != -1:
		bag_items.remove_at(bag_idx)
		bag_stacks.erase(item_id)
	if not prev_bag_id.is_empty():
		bag_items.append(prev_bag_id)
		bag_stacks[prev_bag_id] = 1

	equipped_bags[target_idx] = item_id
	save_gear_and_bags()
	inventory_changed.emit()
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -2.5, 1.16)
	combat_feedback.emit("کیف نصب شد: %s (+%d اسلات — مجموع %d)" % [str(info.get("name_fa", item_id)), new_bonus, get_max_bag_slots()])
	return true


func unequip_bag_from_socket(socket_idx: int) -> bool:
	_ensure_canonical_gear_and_bags()
	if socket_idx < 0 or socket_idx >= MAX_BAG_SOCKETS:
		return false
	var cur_bag_id: String = str(equipped_bags[socket_idx])
	if cur_bag_id.is_empty():
		return false

	var bonus: int = SSNEItemCatalog.get_bag_bonus_slots(cur_bag_id)
	var new_max: int = get_max_bag_slots() - bonus
	if bag_items.size() + 1 > new_max:
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -4.0, 0.72)
		combat_feedback.emit("فضای کافی برای برداشتن این کیف نیست! ابتدا چند آیتم را خالی کنید.")
		return false

	equipped_bags[socket_idx] = ""
	bag_items.append(cur_bag_id)
	bag_stacks[cur_bag_id] = 1
	save_gear_and_bags()
	inventory_changed.emit()
	var info: Dictionary = SSNEItemCatalog.get_item(cur_bag_id)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -4.0, 0.88)
	combat_feedback.emit("کیف برداشته شد: %s (ظرفیت جدید: %d اسلات)" % [str(info.get("name_fa", cur_bag_id)), get_max_bag_slots()])
	return true


func sort_bag_items() -> void:
	var cat_order: Dictionary = {
		"bag": 0,
		"equipment": 1,
		"food": 2,
		"material": 3,
		"quest": 4,
	}
	var rarity_order: Dictionary = {
		"افسانه‌ای": 0,
		"حماسی": 1,
		"نادر": 2,
		"نامعمول": 3,
		"مأموریت": 4,
		"معمولی": 5,
	}
	bag_items.sort_custom(func(a, b) -> bool:
		var sa: String = str(a)
		var sb: String = str(b)
		var ca: int = int(cat_order.get(SSNEItemCatalog.get_item_category(sa), 9))
		var cb: int = int(cat_order.get(SSNEItemCatalog.get_item_category(sb), 9))
		if ca != cb:
			return ca < cb
		var ia: Dictionary = SSNEItemCatalog.get_item(sa)
		var ib: Dictionary = SSNEItemCatalog.get_item(sb)
		var ra: int = int(rarity_order.get(str(ia.get("rarity", "معمولی")), 9))
		var rb: int = int(rarity_order.get(str(ib.get("rarity", "معمولی")), 9))
		if ra != rb:
			return ra < rb
		return str(ia.get("name_fa", sa)) < str(ib.get("name_fa", sb))
	)
	save_gear_and_bags()
	inventory_changed.emit()
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -3.0, 1.12)
	combat_feedback.emit("آیتم‌های کیف مرتب‌سازی شدند.")


func use_bag_item(item_id: String) -> bool:
	if not bag_items.has(item_id):
		return false
	var info: Dictionary = SSNEItemCatalog.get_item(item_id)
	if info.is_empty():
		return false
	var cat: String = SSNEItemCatalog.get_item_category(item_id)
	if cat == "bag":
		return equip_bag_in_socket(item_id, -1)
	if cat == "equipment":
		return equip_item_from_bag(item_id)
	if cat == "food":
		var heal_hp: int = int(info.get("heal_hp", 0))
		var restore_res: float = float(info.get("restore_res", 0))
		if heal_hp > 0 and SSNEPlayerState != null:
			SSNEPlayerState.heal(heal_hp)
		if restore_res > 0.0:
			_add_combat_resource(restore_res, true)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -2.5, 1.18)
		var qty: int = get_bag_item_qty(item_id) - 1
		if qty <= 0:
			bag_stacks.erase(item_id)
			var idx: int = bag_items.find(item_id)
			if idx >= 0:
				bag_items.remove_at(idx)
		else:
			bag_stacks[item_id] = qty
		save_gear_and_bags()
		combat_feedback.emit("🍖 %s مصرف شد (+%d جان)" % [str(info.get("name_fa", "")), heal_hp])
		inventory_changed.emit()
		return true
	if cat == "quest":
		combat_feedback.emit("📜 %s — آیتم مأموریت است و در کیف نگهداری می‌شود." % str(info.get("name_fa", "")))
		return false
	combat_feedback.emit("🪨 %s — متریال ساخت‌وساز برای آهنگری روستای چنار." % str(info.get("name_fa", "")))
	return false


func equip_item_from_bag(item_id: String, preferred_slot: String = "") -> bool:
	var info: Dictionary = SSNEItemCatalog.get_item(item_id)
	if info.is_empty():
		return false
	if SSNEItemCatalog.is_bag_item(item_id):
		return equip_bag_in_socket(item_id, -1)
	_ensure_canonical_gear_and_bags()
	var slot: String = str(info.get("slot", ""))
	if slot == "earring":
		if preferred_slot == "earring_1" or preferred_slot == "earring_2":
			slot = preferred_slot
		elif str(visual_gear.get("earring_1", "")).is_empty():
			slot = "earring_1"
		elif str(visual_gear.get("earring_2", "")).is_empty():
			slot = "earring_2"
		else:
			slot = "earring_1"
	if not visual_gear.has(slot):
		return false

	# Strict 1H-only Shield Rule: cannot equip any Shield while holding a Two-Handed weapon!
	if slot == "shield" and is_two_handed_equipped():
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -4.0, 0.72)
		combat_feedback.emit("با سلاح دو‌دستی نمی‌توان سپر برداشت! ابتدا سلاح یک‌دستی تجهیز کنید.")
		return false

	var bag_idx: int = bag_items.find(item_id)
	var prev_id: String = str(visual_gear.get(slot, ""))
	var auto_unequip_shield_needed: bool = (slot == "weapon" and SSNEItemCatalog.is_two_handed_weapon(item_id) and not str(visual_gear.get("shield", "")).is_empty())
	var net_bag_delta: int = (-1 if bag_idx != -1 else 0) + (1 if (not prev_id.is_empty() and prev_id != item_id) else 0) + (1 if auto_unequip_shield_needed else 0)
	if bag_items.size() + net_bag_delta > get_max_bag_slots():
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -4.0, 0.72)
		combat_feedback.emit("کیف پر است! فضای خالی برای انتقال سپر یا تجهیز قبلی نیست.")
		return false

	if bag_idx != -1:
		bag_items.remove_at(bag_idx)
		bag_stacks.erase(item_id)

	if not prev_id.is_empty() and prev_id != item_id:
		bag_items.append(prev_id)
		bag_stacks[prev_id] = 1

	# Equipping a Two-Handed weapon automatically unequips any equipped Shield back into the bag!
	var auto_unequipped_shield: bool = false
	if auto_unequip_shield_needed:
		var cur_shield: String = str(visual_gear.get("shield", ""))
		visual_gear["shield"] = ""
		bag_items.append(cur_shield)
		bag_stacks[cur_shield] = 1
		auto_unequipped_shield = true

	visual_gear[slot] = item_id
	_apply_visual_gear()
	_sync_sprite_facing()
	save_gear_and_bags()
	visual_gear_changed.emit(visual_gear.duplicate())
	inventory_changed.emit()

	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -3.0, 1.08)
	if auto_unequipped_shield:
		combat_feedback.emit("تجهیز شد: %s (سپر به کیف منتقل شد)" % str(info.get("name_fa", item_id)))
	else:
		combat_feedback.emit("تجهیز شد: %s" % str(info.get("name_fa", item_id)))
	return true


func unequip_slot_to_bag(slot: String) -> bool:
	if not visual_gear.has(slot):
		return false
	var cur_id: String = str(visual_gear.get(slot, ""))
	if cur_id.is_empty():
		return false
	if bag_items.size() >= get_max_bag_slots():
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -4.0, 0.72)
		combat_feedback.emit("کیف پر است! جایگاه خالی یا کیف اضافه نصب کنید.")
		return false

	visual_gear[slot] = ""
	bag_items.append(cur_id)
	bag_stacks[cur_id] = 1
	_apply_visual_gear()
	_sync_sprite_facing()
	save_gear_and_bags()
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
		equip_item_from_bag(variant_id, slot)


func strip_all_gear() -> void:
	_ensure_canonical_gear_and_bags()
	for slot in SSNEItemCatalog.ALL_EQUIP_SLOTS:
		var sk: String = str(slot)
		var cur_id: String = str(visual_gear.get(sk, ""))
		if not cur_id.is_empty():
			if bag_items.size() < get_max_bag_slots():
				bag_items.append(cur_id)
				bag_stacks[cur_id] = 1
				visual_gear[sk] = ""
	_apply_visual_gear()
	_sync_sprite_facing()
	save_gear_and_bags()
	visual_gear_changed.emit(visual_gear.duplicate())
	inventory_changed.emit()
	combat_feedback.emit("تجهیزات به کیف منتقل شد.")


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
			equip_item_from_bag(want_id, str(slot))
	combat_feedback.emit("ست کامل جنگجوی هخامنشی پوشیده شد!")


func get_combat_stats() -> Dictionary:
	var dmg: int = 0
	var def_b: int = 0
	var hp_bonus: int = 0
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
		hp_bonus += int(info.get("hp_bonus", 0))
		crit_bonus += float(info.get("crit_bonus", 0.0))
		block_chance += float(info.get("block_chance", 0.0))
		if slot == "weapon":
			speed_mult = float(info.get("speed_mult", 1.0))
			reach = float(info.get("reach", 3.85))
			weapon_type = str(info.get("weapon_type", "sword"))

	return {
		"dmg": dmg,
		"def": def_b,
		"hp_bonus": hp_bonus,
		"speed_mult": speed_mult,
		"reach": reach,
		"crit_bonus": crit_bonus,
		"block_chance": clampf(block_chance, 0.0, 0.72),
		"weapon_type": weapon_type,
	}


func get_visual_gear_bonuses() -> Dictionary:
	var st: Dictionary = get_combat_stats()
	return {"dmg": int(st["dmg"]), "def": int(st["def"]), "hp_bonus": int(st.get("hp_bonus", 0))}


func save_gear_and_bags() -> void:
	var payload: Dictionary = {
		"version": 2,
		"visual_gear": visual_gear.duplicate(),
		"equipped_bags": equipped_bags.duplicate(),
		"bag_items": bag_items.duplicate(),
		"bag_stacks": bag_stacks.duplicate(),
	}
	var f := FileAccess.open(GEAR_BAG_SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.close()


func load_gear_and_bags() -> bool:
	if not FileAccess.file_exists(GEAR_BAG_SAVE_PATH):
		return false
	var f := FileAccess.open(GEAR_BAG_SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var raw: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed as Dictionary
	if int(d.get("version", 0)) < 2:
		return false
	if d.get("visual_gear", null) is Dictionary:
		var vg: Dictionary = d["visual_gear"] as Dictionary
		for slot in SSNEItemCatalog.ALL_EQUIP_SLOTS:
			var sk: String = str(slot)
			var iid: String = str(vg.get(sk, ""))
			if iid.is_empty() or SSNEItemCatalog.ITEMS.has(iid):
				visual_gear[sk] = iid
	if d.get("equipped_bags", null) is Array:
		var eb: Array = d["equipped_bags"] as Array
		var clean_bags: Array = []
		for i in range(MAX_BAG_SOCKETS):
			var bid: String = str(eb[i]) if i < eb.size() else ""
			if not bid.is_empty() and not SSNEItemCatalog.is_bag_item(bid):
				bid = ""
			clean_bags.append(bid)
		equipped_bags = clean_bags
	if d.get("bag_items", null) is Array:
		var bi: Array = d["bag_items"] as Array
		var clean_items: Array = []
		for raw_id in bi:
			var sid: String = str(raw_id)
			if SSNEItemCatalog.ITEMS.has(sid):
				clean_items.append(sid)
		bag_items = clean_items
	if d.get("bag_stacks", null) is Dictionary:
		var bs: Dictionary = d["bag_stacks"] as Dictionary
		bag_stacks.clear()
		for k in bs.keys():
			var sk: String = str(k)
			if SSNEItemCatalog.ITEMS.has(sk):
				bag_stacks[sk] = maxi(1, int(bs[k]))
	return true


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
	if _lowpoly_rig != null and _lowpoly_rig.has_method("sync_visual_gear"):
		_lowpoly_rig.sync_visual_gear(visual_gear, get_equipped_weapon_type())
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

func set_joystick_input(raw_dir: Vector2, _snapped: Vector2 = Vector2.ZERO, strength: float = 1.0) -> void:
	joystick_input = raw_dir * strength


func is_invulnerable() -> bool:
	return _dodge_timer > 0.0 or _hurt_iframes > 0.0 or _is_dying


func set_camera_view_context(is_third_person: bool, cam_yaw_deg: float) -> void:
	var switched_to_tps: bool = is_third_person and not third_person_mode
	third_person_mode = is_third_person
	active_camera_yaw_deg = cam_yaw_deg
	if switched_to_tps:
		facing_back = true
		facing_dir_2d = Vector2(0.0, -1.0)
		_sync_sprite_facing()
	elif not is_third_person and _rig_root != null:
		_rig_root.rotation_degrees.z = 0.0


func _update_facing_from_screen_dir(dir_2d: Vector2) -> void:
	if dir_2d.length() < 0.08:
		return
	facing_dir_2d = dir_2d.normalized()
	if absf(facing_dir_2d.x) > 0.14:
		facing_right = facing_dir_2d.x > 0.0
	if third_person_mode:
		if facing_dir_2d.y > 0.30:
			facing_back = false
		elif facing_dir_2d.y < 0.12:
			facing_back = true
	else:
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


func is_auto_attack_active() -> bool:
	return _auto_attack_active


func stop_auto_attack(reason_fa: String = "") -> void:
	var was_on: bool = _auto_attack_active
	var had_tgt: bool = is_instance_valid(_locked_target)
	if had_tgt and _locked_target.has_method("set_targeted"):
		_locked_target.set_targeted(false)
	_auto_attack_active = false
	_locked_target = null
	if was_on or had_tgt:
		if not reason_fa.is_empty():
			combat_feedback.emit(reason_fa)
		_emit_auto_attack_hud_state(true)


func set_locked_enemy_target(en: SSNE3DEnemy, engage_auto_attack: bool = true) -> void:
	if en == null or not is_instance_valid(en) or en.hp <= 0 or en._state == SSNE3DEnemy.State.DEAD:
		return
	if is_instance_valid(_locked_target) and _locked_target != en and _locked_target.has_method("set_targeted"):
		_locked_target.set_targeted(false)
	_friendly_target_info.clear()
	_locked_target = en
	if _locked_target.has_method("set_targeted"):
		_locked_target.set_targeted(true)
	if engage_auto_attack:
		_auto_attack_active = true
		_combat_timer = maxf(_combat_timer, 3.0)
		var diff: Vector3 = _locked_target.global_position - global_position
		diff.y = 0.0
		var prof: Dictionary = _get_wow_combat_profile()
		var reach: float = float(prof["reach"]) + 0.45
		if diff.length() <= reach:
			if diff.length() > 0.08:
				_update_facing_from_screen_dir(_world_dir_to_screen_2d(diff))
			if _swing_timer <= 0.0 and not _is_action_locked() and _dodge_timer <= 0.0 and not _guard_held:
				_swing_timer = float(prof["effective_swing_sec"])
				_start_randomized_weapon_attack()
	_emit_auto_attack_hud_state(true)


func set_friendly_npc_target(info: Dictionary) -> void:
	if is_instance_valid(_locked_target) and _locked_target.has_method("set_targeted"):
		_locked_target.set_targeted(false)
	_locked_target = null
	_auto_attack_active = false
	_friendly_target_info = info.duplicate()
	_emit_auto_attack_hud_state(true)


func clear_friendly_npc_target() -> void:
	if not _friendly_target_info.is_empty():
		_friendly_target_info.clear()
		_emit_auto_attack_hud_state(true)


func _get_wow_combat_profile() -> Dictionary:
	var stats: Dictionary = get_combat_stats()
	var wtype: String = str(stats["weapon_type"])
	var speed_mult: float = float(stats["speed_mult"])
	var is_2h: bool = is_two_handed_equipped()
	var lvl: int = SSNEPlayerState.level if SSNEPlayerState != null else 1
	var base_melee: float = float(SSNEPlayerState.get_effective_melee_damage(20) if SSNEPlayerState != null else 20)
	var gear_dmg: float = float(stats["dmg"])
	var weapon_base: float = maxf(6.0, base_melee * 0.55 + gear_dmg)
	# Authentic WoW Attack Power derived from character level + base melee + gear power
	var attack_power: float = 24.0 + float(lvl) * 10.0 + base_melee * 1.35 + gear_dmg * 1.15
	var haste_pct: float = clampf((speed_mult - 1.0) * 0.35, 0.0, 0.40)
	var base_swing: float = WoWMath.get_base_swing_speed(wtype, speed_mult)
	var eff_swing: float = WoWMath.get_effective_swing_speed(base_swing, haste_pct)
	var hit_pct: float = 0.02 + minf(0.06, float(lvl - 1) * 0.005)
	var expertise_pct: float = 0.01 + (0.02 if wtype in ["sword", "dagger"] else 0.0)
	return {
		"attacker_level": lvl,
		"weapon_type": wtype,
		"is_two_handed": is_2h,
		"weapon_base_dmg": weapon_base,
		"attack_power": attack_power,
		"base_swing_sec": base_swing,
		"effective_swing_sec": eff_swing,
		"haste_pct": haste_pct,
		"hit_pct": hit_pct,
		"expertise_pct": expertise_pct,
		"crit_bonus": float(stats["crit_bonus"]),
		"reach": float(stats["reach"]),
	}


func _find_best_auto_attack_target(max_range: float) -> SSNE3DEnemy:
	var best_en: SSNE3DEnemy = null
	var best_dist: float = max_range
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		var en: SSNE3DEnemy = node as SSNE3DEnemy
		if en == null or en.hp <= 0 or en._state == SSNE3DEnemy.State.DEAD:
			continue
		var diff: Vector3 = en.global_position - global_position
		diff.y = 0.0
		var d: float = diff.length()
		if d < best_dist:
			best_dist = d
			best_en = en
	return best_en


func _is_behind_target(en: SSNE3DEnemy) -> bool:
	if en == null:
		return false
	var to_player: Vector3 = global_position - en.global_position
	to_player.y = 0.0
	if to_player.length_squared() < 0.01:
		return false
	# Determine enemy facing from velocity or sprite facing orientation
	var enemy_fwd := Vector3(1.0 if en._facing_right else -1.0, 0.0, 0.0)
	var flat_vel := Vector3(en.velocity.x, 0.0, en.velocity.z)
	if flat_vel.length() > 0.35:
		enemy_fwd = flat_vel.normalized()
	# Negative dot product means player stands behind enemy's facing hemisphere
	return to_player.normalized().dot(enemy_fwd) < -0.25


func get_target_frame_info() -> Dictionary:
	var prof: Dictionary = _get_wow_combat_profile()
	var in_cbt: bool = _combat_timer > 0.0 or _auto_attack_active
	var base_out: Dictionary = {
		"has_target": false,
		"name_fa": "",
		"level": int(prof["attacker_level"]),
		"is_boss": false,
		"boss_phase": 1,
		"hp": 0,
		"max_hp": 1,
		"hp_pct": 0.0,
		"distance": 0.0,
		"in_melee_range": false,
		"auto_attack": _auto_attack_active,
		"debuffs": [],
		"player_in_combat": in_cbt,
		"player_guarding": _guard_held or _guard_active_timer > 0.0,
		"haste_pct": float(prof["haste_pct"]),
		"combat_timer": _combat_timer,
	}
	if not (is_instance_valid(_locked_target) and _locked_target.hp > 0 and _locked_target._state != SSNE3DEnemy.State.DEAD):
		if not _friendly_target_info.is_empty():
			var fh: Node3D = _friendly_target_info.get("holder", null) as Node3D
			var fpos: Vector3 = fh.global_position if (fh != null and is_instance_valid(fh)) else (_friendly_target_info.get("pos", Vector3.ZERO) as Vector3)
			var fdiff: Vector3 = fpos - global_position
			fdiff.y = 0.0
			var fdist: float = fdiff.length()
			base_out["has_target"] = true
			base_out["is_friendly"] = true
			base_out["name_fa"] = str(_friendly_target_info.get("name_fa", ""))
			base_out["role_fa"] = str(_friendly_target_info.get("role_fa", ""))
			base_out["npc_kind"] = str(_friendly_target_info.get("npc_kind", "npc"))
			base_out["action_key"] = str(_friendly_target_info.get("action_key", ""))
			base_out["distance"] = fdist
			base_out["in_melee_range"] = fdist <= 5.0
		return base_out

	var diff: Vector3 = _locked_target.global_position - global_position
	diff.y = 0.0
	var dist: float = diff.length()
	var reach: float = float(prof["reach"]) + 0.45
	var debuffs: Array = []
	for sk in _locked_target._statuses.keys():
		var st_dict: Dictionary = _locked_target._statuses[sk] as Dictionary
		var rem: float = float(st_dict.get("time", 0.0))
		if rem <= 0.05:
			continue
		var icon_s: String = "✦"
		var lbl_s: String = str(sk)
		match str(sk):
			"armor_break":
				icon_s = "🛡"
				lbl_s = "شکست زره"
			"bleeding":
				icon_s = "🩸"
				lbl_s = "خونریزی"
			"slow":
				icon_s = "❄"
				lbl_s = "کندی"
			"stagger":
				icon_s = "💫"
				lbl_s = "گیجی"
			"stunned":
				icon_s = "💫"
				lbl_s = "سرگیجه"
		debuffs.append({
			"key": str(sk),
			"icon": icon_s,
			"label_fa": lbl_s,
			"remaining": rem,
		})

	base_out["has_target"] = true
	base_out["is_friendly"] = false
	base_out["archetype_fa"] = str(_locked_target.archetype_label_fa) if ("archetype_label_fa" in _locked_target) else ""
	base_out["name_fa"] = _locked_target.enemy_name_fa
	base_out["level"] = int(prof["attacker_level"]) + (2 if _locked_target.is_boss else 0)
	base_out["is_boss"] = _locked_target.is_boss
	base_out["boss_phase"] = _locked_target.boss_phase
	base_out["hp"] = _locked_target.hp
	base_out["max_hp"] = maxi(1, _locked_target.max_hp)
	base_out["hp_pct"] = clampf(float(_locked_target.hp) / float(maxi(1, _locked_target.max_hp)), 0.0, 1.0)
	base_out["distance"] = dist
	base_out["in_melee_range"] = dist <= reach
	base_out["debuffs"] = debuffs
	var is_int_cast: bool = _locked_target.has_method("is_interruptible_windup") and bool(_locked_target.call("is_interruptible_windup"))
	base_out["is_casting_interruptible"] = is_int_cast
	base_out["cast_label_fa"] = str(_locked_target.call("get_interrupt_cast_label_fa")) if (is_int_cast and _locked_target.has_method("get_interrupt_cast_label_fa")) else ""
	return base_out


func _emit_auto_attack_hud_state(force: bool = false) -> void:
	var tgt_name: String = ""
	if is_instance_valid(_locked_target) and _locked_target.hp > 0:
		tgt_name = _locked_target.enemy_name_fa
	var dur: float = maxf(0.5, _current_swing_duration)
	var prog: float = clampf(1.0 - (_swing_timer / dur), 0.0, 1.0)
	if force or _auto_attack_active or _was_aa_active_emitted or _live_dps > 0.05:
		auto_attack_state_changed.emit(_auto_attack_active, tgt_name, prog, dur, _live_dps)
		_was_aa_active_emitted = _auto_attack_active or (_live_dps > 0.05)
	target_frame_changed.emit(get_target_frame_info())


func _step_wow_auto_attack(delta: float) -> void:
	if _swing_timer > 0.0:
		_swing_timer = maxf(0.0, _swing_timer - delta)

	_live_dps = WoWMath.compute_rolling_dps(_dps_events, _t, 6.0)

	if _is_dying:
		if _auto_attack_active:
			stop_auto_attack()
		return

	var prof: Dictionary = _get_wow_combat_profile()
	_current_swing_duration = float(prof["effective_swing_sec"])
	var reach: float = float(prof["reach"])

	if _auto_attack_active:
		# Validate locked target; auto-retarget nearby melee threat if current target died
		var valid_target: bool = is_instance_valid(_locked_target) and _locked_target.hp > 0 and _locked_target._state != SSNE3DEnemy.State.DEAD
		if valid_target:
			var d_cur: float = Vector2(_locked_target.global_position.x - global_position.x, _locked_target.global_position.z - global_position.z).length()
			if d_cur > 28.0:
				valid_target = false
		if not valid_target:
			if is_instance_valid(_locked_target) and _locked_target.has_method("set_targeted"):
				_locked_target.set_targeted(false)
			var next_en: SSNE3DEnemy = _find_best_auto_attack_target(reach + 0.85)
			if next_en != null:
				_locked_target = next_en
				if _locked_target.has_method("set_targeted"):
					_locked_target.set_targeted(true)
			else:
				stop_auto_attack()
				return

		var diff: Vector3 = _locked_target.global_position - global_position
		diff.y = 0.0
		var dist: float = diff.length()
		# WoW Swing Timer fires automatically when in melee reach & swing timer reaches 0.0
		if dist <= reach + 0.45 and _swing_timer <= 0.0 and not _is_action_locked() and _dodge_timer <= 0.0 and not _guard_held:
			if dist > 0.08:
				_update_facing_from_screen_dir(_world_dir_to_screen_2d(diff))
			_swing_timer = _current_swing_duration
			_start_randomized_weapon_attack()

	_hud_aa_emit_accum += delta
	if _hud_aa_emit_accum >= 0.065:
		_hud_aa_emit_accum = 0.0
		_emit_auto_attack_hud_state(false)


func get_combat_resource_state() -> Dictionary:
	var cdef: Dictionary = CLASS_CATALOG.get_class_def(player_class_id)
	return {
		"type": _resource_type,
		"class_id": player_class_id,
		"race_id": player_race_id,
		"label_fa": str(cdef.get("resource_fa", WoWMath.get_resource_label_fa(_resource_type))),
		"resource_color": cdef.get("resource_color", Color(0.20, 0.84, 0.92, 1.0)),
		"avatar_path": str(cdef.get("avatar_path", "res://assets/icons/avatars/avatar_warrior_parsi.png")),
		"current": _combat_resource,
		"max": _combat_resource_max,
		"in_combat": _combat_timer > 0.0 or _auto_attack_active,
	}


func _sync_combat_resource_mode() -> void:
	var cdef: Dictionary = CLASS_CATALOG.get_class_def(player_class_id)
	var res_mode: String = str(cdef.get("resource_mode", ""))
	var wtype: String = get_equipped_weapon_type()
	var target_type: int = WoWMath.ResourceType.ENERGY if res_mode == "energy" else (WoWMath.ResourceType.RAGE if res_mode == "rage" else WoWMath.get_resource_type_for_weapon(wtype))
	if target_type != _resource_type:
		_resource_type = target_type
		_combat_resource_max = WoWMath.RAGE_MAX if _resource_type == WoWMath.ResourceType.RAGE else WoWMath.ENERGY_MAX
		if _resource_type == WoWMath.ResourceType.RAGE:
			_combat_resource = minf(_combat_resource, 25.0) if (_combat_timer > 0.0 or _auto_attack_active) else 0.0
		else:
			_combat_resource = _combat_resource_max
		_sync_stamina_mirror()
		combat_resource_changed.emit(_resource_type, _combat_resource, _combat_resource_max, _combat_timer > 0.0 or _auto_attack_active, 0.0)


func _sync_stamina_mirror() -> void:
	if SSNEPlayerState != null:
		SSNEPlayerState.max_stamina = _combat_resource_max
		SSNEPlayerState.stamina = _combat_resource


func _add_combat_resource(amount: float, show_float_text: bool = false) -> void:
	if amount <= 0.01:
		return
	var prev: float = _combat_resource
	_combat_resource = clampf(_combat_resource + amount, 0.0, _combat_resource_max)
	var gained: float = _combat_resource - prev
	_sync_stamina_mirror()
	combat_resource_changed.emit(_resource_type, _combat_resource, _combat_resource_max, _combat_timer > 0.0 or _auto_attack_active, gained)
	if show_float_text and gained >= 3.0 and get_parent() != null:
		var cdef: Dictionary = CLASS_CATALOG.get_class_def(player_class_id)
		var col: Color = cdef.get("resource_color", Color(0.20, 0.84, 0.92, 1.0)) as Color
		var lbl: String = "+%d %s" % [int(round(gained)), str(cdef.get("resource_fa", WoWMath.get_resource_label_fa(_resource_type)))]
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position + Vector3(0.0, 0.55, 0.0), lbl, col, false)


func _spend_combat_resource(cost: float) -> bool:
	if _combat_resource + 0.01 < cost:
		return false
	_combat_resource = maxf(0.0, _combat_resource - cost)
	_sync_stamina_mirror()
	combat_resource_changed.emit(_resource_type, _combat_resource, _combat_resource_max, _combat_timer > 0.0 or _auto_attack_active, -cost)
	return true


func _step_combat_resource(delta: float) -> void:
	_sync_combat_resource_mode()
	if _auto_attack_active:
		_combat_timer = maxf(_combat_timer, 1.5)
	elif _combat_timer > 0.0:
		_combat_timer = maxf(0.0, _combat_timer - delta)

	var in_combat: bool = _combat_timer > 0.0 or _auto_attack_active
	var prev: float = _combat_resource
	if _resource_type == WoWMath.ResourceType.RAGE:
		# Authentic WoW Rage: decays at -3/sec out of combat, holds steady in combat
		if not in_combat and _combat_resource > 0.0:
			_combat_resource = maxf(0.0, _combat_resource - WoWMath.RAGE_DECAY_PER_SEC * delta)
	else:
		# Authentic WoW Energy: 10/sec * (1 + Haste) continuous regen
		var prof: Dictionary = _get_wow_combat_profile()
		var regen: float = WoWMath.compute_energy_regen_per_sec(float(prof["haste_pct"]))
		if _combat_resource < _combat_resource_max:
			_combat_resource = minf(_combat_resource_max, _combat_resource + regen * delta)

	_sync_stamina_mirror()
	_res_emit_accum += delta
	if absf(_combat_resource - prev) > 0.01 or _res_emit_accum >= 0.25:
		_res_emit_accum = 0.0
		combat_resource_changed.emit(_resource_type, _combat_resource, _combat_resource_max, in_combat, _combat_resource - prev)


func get_yellow_abilities_state() -> Dictionary:
	var s1: Dictionary = CLASS_CATALOG.get_ability_by_slot(player_class_id, 1)
	var s2: Dictionary = CLASS_CATALOG.get_ability_by_slot(player_class_id, 2)
	var s3: Dictionary = CLASS_CATALOG.get_ability_by_slot(player_class_id, 3)
	var s4: Dictionary = CLASS_CATALOG.get_ability_by_slot(player_class_id, 4)
	var s5: Dictionary = CLASS_CATALOG.get_ability_by_slot(player_class_id, 5)
	if s1.is_empty():
		s1 = WoWMath.get_yellow_ability_spec(_resource_type, 1)
	if s2.is_empty():
		s2 = WoWMath.get_yellow_ability_spec(_resource_type, 2)
	var c1: float = float(s1.get("cost", 0))
	var c2: float = float(s2.get("cost", 0))
	var c3: float = float(s3.get("cost", 0))
	var c4: float = float(s4.get("cost", 0))
	var c5: float = float(s5.get("cost", 0))
	var cdef: Dictionary = CLASS_CATALOG.get_class_def(player_class_id)
	return {
		"class_id": player_class_id,
		"race_id": player_race_id,
		"has_fire_seal": bool(cdef.get("has_fire_seal", false)),
		"res_type": _resource_type,
		"gcd_rem": _gcd_rem,
		"gcd_total": maxf(0.5, _gcd_total),
		"ab1": {
			"id": str(s1.get("id", "ab1")),
			"name_fa": str(s1.get("name_fa", "یورش خشمگین")),
			"short_fa": str(s1.get("short_fa", "یورش خشمگین")),
			"icon_path": str(s1.get("icon_path", "res://assets/icons/abilities/warrior_wrath_flurry.png")),
			"accent_color": s1.get("accent_color", Color(1.0, 0.36, 0.14, 0.98)),
			"cost": int(c1),
			"cd_rem": _ab1_cd,
			"cd_total": float(s1.get("cooldown", 6.0)),
			"can_afford": _combat_resource + 0.01 >= c1,
			"ready": _gcd_rem <= 0.0 and _ab1_cd <= 0.0 and (_combat_resource + 0.01 >= c1),
		},
		"ab2": {
			"id": str(s2.get("id", "ab2")),
			"name_fa": str(s2.get("name_fa", "یورش رعدآسا")),
			"short_fa": str(s2.get("short_fa", "یورش رعدآسا")),
			"icon_path": str(s2.get("icon_path", "res://assets/icons/abilities/warrior_thunder_charge.png")),
			"accent_color": s2.get("accent_color", Color(0.98, 0.78, 0.24, 0.98)),
			"cost": int(c2),
			"cd_rem": _ab2_cd,
			"cd_total": float(s2.get("cooldown", 8.5)),
			"can_afford": _combat_resource + 0.01 >= c2,
			"ready": _gcd_rem <= 0.0 and _ab2_cd <= 0.0 and (_combat_resource + 0.01 >= c2),
		},
		"ab3": {
			"id": str(s3.get("id", "warrior_faravahar_covenant")),
			"name_fa": str(s3.get("name_fa", "پیمان فروهر")),
			"short_fa": str(s3.get("short_fa", "پیمان فروهر")),
			"icon_path": str(s3.get("icon_path", "res://assets/icons/abilities/warrior_faravahar_covenant.png")),
			"accent_color": s3.get("accent_color", Color(1.0, 0.84, 0.34, 0.98)),
			"cost": int(c3),
			"cd_rem": _ab3_cd,
			"cd_total": float(s3.get("cooldown", 30.0)),
			"can_afford": _combat_resource + 0.01 >= c3,
			"ready": _gcd_rem <= 0.0 and _ab3_cd <= 0.0 and (_combat_resource + 0.01 >= c3),
		},
		"ab4": {
			"id": str(s4.get("id", "warrior_seven_lines")),
			"name_fa": str(s4.get("name_fa", "هفت‌خط نام‌ها")),
			"short_fa": str(s4.get("short_fa", "هفت‌خط نام‌ها")),
			"icon_path": str(s4.get("icon_path", "res://assets/icons/abilities/warrior_seven_lines.png")),
			"accent_color": s4.get("accent_color", Color(1.0, 0.80, 0.30, 0.98)),
			"cost": int(c4),
			"cd_rem": _ab4_cd,
			"cd_total": float(s4.get("cooldown", 14.0)),
			"can_afford": _combat_resource + 0.01 >= c4,
			"ready": _gcd_rem <= 0.0 and _ab4_cd <= 0.0 and (_combat_resource + 0.01 >= c4),
		},
		"ab5": {
			"id": str(s5.get("id", "warrior_execute")),
			"name_fa": str(s5.get("name_fa", "ضربه نهایی")),
			"short_fa": str(s5.get("short_fa", "ضربه نهایی")),
			"icon_path": str(s5.get("icon_path", "res://assets/icons/abilities/warrior_execute.png")),
			"accent_color": s5.get("accent_color", Color(0.92, 0.24, 0.30, 0.98)),
			"cost": int(c5),
			"cd_rem": _ab5_cd,
			"cd_total": float(s5.get("cooldown", 12.0)),
			"can_afford": _combat_resource + 0.01 >= c5,
			"ready": _gcd_rem <= 0.0 and _ab5_cd <= 0.0 and (_combat_resource + 0.01 >= c5),
		},
	}


func _step_yellow_abilities(delta: float) -> void:
	var changed: bool = false
	if _gcd_rem > 0.0:
		_gcd_rem = maxf(0.0, _gcd_rem - delta)
		changed = true
	if _ab1_cd > 0.0:
		_ab1_cd = maxf(0.0, _ab1_cd - delta)
		changed = true
	if _ab2_cd > 0.0:
		_ab2_cd = maxf(0.0, _ab2_cd - delta)
		changed = true
	if _ab3_cd > 0.0:
		_ab3_cd = maxf(0.0, _ab3_cd - delta)
		changed = true
	if _ab4_cd > 0.0:
		_ab4_cd = maxf(0.0, _ab4_cd - delta)
		changed = true
	if _ab5_cd > 0.0:
		_ab5_cd = maxf(0.0, _ab5_cd - delta)
		changed = true
	_ab_emit_accum += delta
	if _buffered_ability_timer > 0.0:
		_buffered_ability_timer = maxf(0.0, _buffered_ability_timer - delta)
		if _buffered_ability_slot > 0 and not _is_dying and _anim_state != AnimState.SEAL_CAST and _dodge_timer <= 0.0 and not _charge_active and _gcd_rem <= 0.0:
			var fire_slot: int = _buffered_ability_slot
			_buffered_ability_slot = 0
			_buffered_ability_timer = 0.0
			trigger_yellow_ability(fire_slot)
		elif _buffered_ability_timer <= 0.0:
			_buffered_ability_slot = 0
	if changed or _ab_emit_accum >= 0.20:
		_ab_emit_accum = 0.0
		yellow_abilities_changed.emit(get_yellow_abilities_state())


func is_charge_dashing() -> bool:
	return _charge_active


func trigger_yellow_ability(slot_idx: int) -> void:
	if _is_dying:
		return
	if _anim_state == AnimState.SEAL_CAST or _dodge_timer > 0.0 or _charge_active or _gcd_rem > 0.02:
		# Queue tap in short input buffer so mobile combat feels crisp & responsive
		_buffered_ability_slot = slot_idx
		_buffered_ability_timer = ABILITY_INPUT_BUFFER_SEC
		return
	var cspec: Dictionary = CLASS_CATALOG.get_ability_by_slot(player_class_id, slot_idx)
	if not cspec.is_empty():
		var aid: String = str(cspec.get("id", ""))
		if aid == "warrior_wrath_flurry":
			_trigger_warrior_wrath_flurry(cspec)
			return
		elif aid == "warrior_thunder_charge":
			_trigger_warrior_thunder_charge(cspec)
			return
		elif aid == "warrior_faravahar_covenant":
			_trigger_warrior_faravahar_covenant(cspec)
			return
		elif aid == "warrior_seven_lines":
			_trigger_warrior_seven_lines(cspec)
			return
		elif aid == "warrior_execute":
			_trigger_warrior_execute(cspec)
			return
	if _gcd_rem > 0.0:
		combat_feedback.emit("صبر کن (GCD: %.1f ثانیه)" % _gcd_rem)
		return

	var cd_cur: float = _ab1_cd if slot_idx == 1 else _ab2_cd
	if cd_cur > 0.0:
		combat_feedback.emit("مهارت در حال شارژ (%.1f ثانیه)" % cd_cur)
		return

	var spec: Dictionary = WoWMath.get_yellow_ability_spec(_resource_type, slot_idx)
	var prof: Dictionary = _get_wow_combat_profile()
	var reach: float = float(prof["reach"]) + 0.75

	# Resolve target (locked target or nearest alive enemy in melee range)
	var tgt: SSNE3DEnemy = _locked_target if (is_instance_valid(_locked_target) and _locked_target.hp > 0 and _locked_target._state != SSNE3DEnemy.State.DEAD) else null
	if tgt != null:
		var d_t: float = Vector2(tgt.global_position.x - global_position.x, tgt.global_position.z - global_position.z).length()
		if d_t > reach:
			tgt = null
	if tgt == null:
		tgt = _find_best_auto_attack_target(reach)
	if tgt == null:
		combat_feedback.emit("دشمنی در برد %s نیست!" % str(spec["name_fa"]))
		return

	var cost: float = float(spec["cost"])
	if not _spend_combat_resource(cost):
		var r_lbl: String = WoWMath.get_resource_label_fa(_resource_type)
		combat_feedback.emit("%s کافی برای %s نداری! (نیاز: %d)" % [r_lbl, str(spec["name_fa"]), int(cost)])
		return

	# WoW rule: using a melee yellow ability automatically engages Auto-Attack on the target!
	_locked_target = tgt
	_auto_attack_active = true
	_combat_timer = 5.0

	# Start GCD & Ability Cooldown
	_gcd_total = WoWMath.get_gcd_duration(_resource_type, float(prof["haste_pct"]))
	_gcd_rem = _gcd_total
	if slot_idx == 1:
		_ab1_cd = float(spec["cooldown"])
	else:
		_ab2_cd = float(spec["cooldown"])

	# Face target & play crisp signature strike animation (without resetting Auto-Attack swing timer!)
	var diff: Vector3 = tgt.global_position - global_position
	diff.y = 0.0
	if diff.length() > 0.08:
		_update_facing_from_screen_dir(_world_dir_to_screen_2d(diff))
	_current_attack_move = 3 if slot_idx == 1 else 2
	_attack_hit_fired = true
	_attack_swing_sfx_fired = false
	_enter_state(AnimState.ATTACK_3 if slot_idx == 1 else AnimState.ATTACK_2, true)
	_play_weapon_swing_sfx()

	var wtype: String = str(prof["weapon_type"])
	var has_weapon: bool = not wtype.is_empty()
	var syn_key: String = str(spec.get("synergy_status", ""))
	var has_syn: bool = (not syn_key.is_empty()) and tgt._statuses.has(syn_key)
	var tgt_lvl: int = int(prof["attacker_level"]) + (2 if tgt.is_boss else 0)
	var tgt_armor: float = 280.0 if tgt.is_boss else 120.0

	var res: Dictionary = WoWMath.resolve_yellow_ability({
		"attacker_level": int(prof["attacker_level"]),
		"target_level": tgt_lvl,
		"weapon_base_dmg": float(prof["weapon_base_dmg"]),
		"attack_power": float(prof["attack_power"]),
		"weapon_type": wtype,
		"is_two_handed": bool(prof["is_two_handed"]),
		"hit_pct": float(prof["hit_pct"]),
		"expertise_pct": float(prof["expertise_pct"]),
		"crit_bonus": float(prof["crit_bonus"]),
		"target_armor": tgt_armor,
		"armor_broken": tgt._statuses.has("armor_break"),
		"from_behind": _is_behind_target(tgt),
		"has_synergy": has_syn,
	}, spec, _rng)

	if bool(res["avoided"]):
		var av_lbl: String = str(res["label_fa"])
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, tgt.global_position, "%s (%s)" % [av_lbl, str(spec["short_fa"])], Color(0.65, 0.85, 1.0), false)
		combat_feedback.emit("%s — %s!" % [str(spec["name_fa"]), av_lbl])
	else:
		var is_crit: bool = bool(res["is_crit"])
		var dmg: int = int(res["damage"])
		var kb_m: float = 1.65 if slot_idx == 1 else 1.25
		tgt.take_damage(dmg, diff * kb_m, is_crit, wtype if has_weapon else "sword")
		_dps_events.append({"t": _t, "dmg": dmg})
		_live_dps = WoWMath.compute_rolling_dps(_dps_events, _t, 6.0)

		# Golden-Yellow WoW Ability Floating Banner!
		var tag_txt: String = "★ %s %d!" % [str(spec["short_fa"]), dmg] if is_crit else "★ %s" % str(spec["short_fa"])
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, tgt.global_position + Vector3(0.0, 0.45, 0.0), tag_txt, Color(1.0, 0.90, 0.22), is_crit)

		var st_key: String = str(spec.get("status", ""))
		if not st_key.is_empty():
			tgt.apply_status(st_key, float(spec.get("status_dur", 4.0)), float(spec.get("status_dps", 0.0)))

		if SSNEAudio != null:
			var hit_sfx: String = ("hit_" + wtype) if has_weapon else "hit_unarmed"
			SSNEAudio.play_sfx(hit_sfx, -0.6 if is_crit else -1.6, _rng.randf_range(0.90, 1.02))
		_hitstop_timer = 0.075 if is_crit else 0.048
		hit_camera_shake.emit(0.32 if is_crit else 0.20)
		var syn_note: String = " (هم‌افزایی!)" if bool(res.get("synergy_triggered", false)) else ""
		combat_feedback.emit("★ %s%s — %d آسیب%s" % [str(spec["name_fa"]), syn_note, dmg, " (حیاتی!)" if is_crit else ""])

	_emit_auto_attack_hud_state(true)
	yellow_abilities_changed.emit(get_yellow_abilities_state())


func trigger_attack() -> void:
	if _is_dying or _anim_state == AnimState.SEAL_CAST:
		return
	var prof: Dictionary = _get_wow_combat_profile()
	_current_swing_duration = float(prof["effective_swing_sec"])
	var reach: float = float(prof["reach"])

	# WoW Auto-Attack Engagement: tapping Attack near any enemy locks target & toggles/starts Auto-Attack
	var near_en: SSNE3DEnemy = _locked_target if (is_instance_valid(_locked_target) and _locked_target.hp > 0 and _locked_target._state != SSNE3DEnemy.State.DEAD) else null
	if near_en != null:
		var d_locked: float = Vector2(near_en.global_position.x - global_position.x, near_en.global_position.z - global_position.z).length()
		if d_locked > 16.0:
			near_en = null
	if near_en == null:
		near_en = _find_best_auto_attack_target(14.0)

	if near_en != null:
		_locked_target = near_en
		var newly_engaged: bool = not _auto_attack_active
		_auto_attack_active = true
		var diff: Vector3 = near_en.global_position - global_position
		diff.y = 0.0
		var dist: float = diff.length()
		if dist <= reach + 0.45:
			if _swing_timer <= 0.0 and not _is_in_attack_state() and _attack_cd <= 0.0:
				if dist > 0.08:
					_update_facing_from_screen_dir(_world_dir_to_screen_2d(diff))
				_swing_timer = _current_swing_duration
				_start_randomized_weapon_attack()
		elif newly_engaged:
			combat_feedback.emit("حمله خودکار فعال — به %s نزدیک شو" % near_en.enemy_name_fa)
		_emit_auto_attack_hud_state(true)
		return

	# Out-of-combat practice swing (no enemy nearby)
	if _is_in_attack_state() or _attack_cd > 0.0 or _swing_timer > 0.0:
		return
	_swing_timer = _current_swing_duration
	_start_randomized_weapon_attack()
	_emit_auto_attack_hud_state(true)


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
	if use_modular_base_rig and _modular_combat_bridge != null:
		var mod_atk: String = "HEAVY_ATTACK" if picked_move == 3 else ("THRUST_ATTACK" if wtype == "spear" or picked_move == 2 else "LIGHT_ATTACK")
		_modular_combat_bridge.trigger_melee_attack(mod_atk)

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

	var prof: Dictionary = _get_wow_combat_profile()
	var move_mult: float = 1.12 if _current_attack_move == 3 else (1.05 if _current_attack_move == 2 else 1.0)
	var hit_radius: float = float(prof["reach"])
	var kb_mult: float = 1.95 if wtype == "hammer" else (1.55 if wtype == "greatsword" else (1.40 if wtype == "axe" else (1.15 if wtype == "spear" else 0.85)))
	var cone_dot: float = 0.25 if wtype == "spear" else (-0.22 if wtype in ["axe", "hammer", "greatsword"] else -0.10)

	var hits: int = 0
	var avoided_count: int = 0
	var last_avoid_lbl: String = ""
	var any_crit: bool = false
	var any_glancing: bool = false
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
			var tgt_lvl: int = int(prof["attacker_level"]) + (2 if en.is_boss else 0)
			var tgt_armor: float = 280.0 if en.is_boss else 120.0
			var res: Dictionary = WoWMath.resolve_auto_attack({
				"attacker_level": int(prof["attacker_level"]),
				"target_level": tgt_lvl,
				"weapon_base_dmg": float(prof["weapon_base_dmg"]),
				"attack_power": float(prof["attack_power"]),
				"base_swing_sec": float(prof["base_swing_sec"]),
				"is_two_handed": bool(prof["is_two_handed"]),
				"hit_pct": float(prof["hit_pct"]),
				"expertise_pct": float(prof["expertise_pct"]),
				"crit_bonus": float(prof["crit_bonus"]),
				"target_armor": tgt_armor,
				"armor_broken": en._statuses.has("armor_break"),
				"from_behind": _is_behind_target(en),
				"move_mult": move_mult,
			}, _rng)

			if bool(res["avoided"]):
				avoided_count += 1
				last_avoid_lbl = str(res["label_fa"])
				var av_col: Color = Color(0.72, 0.76, 0.84) if int(res["outcome"]) == WoWMath.Outcome.MISS else Color(0.56, 0.86, 1.0)
				SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, en.global_position, last_avoid_lbl, av_col, false)
				continue

			var is_crit: bool = bool(res["is_crit"])
			var is_glancing: bool = bool(res["is_glancing"])
			var dmg: int = int(res["damage"])
			en.take_damage(dmg, diff * kb_mult, is_crit, wtype if has_weapon else "sword")
			_seven_lines_on_weapon_hit(en)
			_dps_events.append({"t": _t, "dmg": dmg})
			_combat_timer = 5.0
			if _resource_type == WoWMath.ResourceType.RAGE:
				var r_gain: float = WoWMath.compute_rage_from_damage_dealt(dmg, int(prof["attacker_level"]), float(prof["base_swing_sec"]), is_crit)
				_add_combat_resource(r_gain, true)
			elif is_crit:
				# Combat Potency / Relentless Strikes style Energy refund on Crit
				_add_combat_resource(6.0, true)
			if is_glancing:
				any_glancing = true
				SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, en.global_position + Vector3(0.0, 0.35, 0.0), "سطحی", Color(0.84, 0.80, 0.68), false)
			# Weapon-authentic status consequences connected to real enemy gameplay states
			if wtype == "dagger" and (is_crit or _current_attack_move == 3):
				en.apply_status("bleeding", 3.6, 4.0)
			elif wtype == "hammer" and (_current_attack_move == 3 or is_crit):
				en.apply_status("stagger", 1.1, 0.0)
				if is_crit:
					en.apply_status("armor_break", 4.5, 0.0)
			elif wtype in ["axe", "greatsword"] and is_crit:
				en.apply_status("armor_break", 4.0, 0.0)
			elif wtype == "spear" and _current_attack_move == 3:
				en.apply_status("slow", 3.2, 0.0)
			hits += 1
			if is_crit:
				any_crit = true

	_live_dps = WoWMath.compute_rolling_dps(_dps_events, _t, 6.0)
	_emit_auto_attack_hud_state(true)

	if hits > 0:
		# Weapon-Specific Enemy Hit Impact Sound!
		if SSNEAudio != null:
			var hit_sfx: String = ("hit_" + wtype) if has_weapon else "hit_unarmed"
			SSNEAudio.play_sfx(hit_sfx, -1.2 if any_crit else -2.4, _rng.randf_range(0.94, 1.06))

		var hs: float = 0.085 if wtype == "hammer" else (0.068 if wtype == "greatsword" else (0.062 if wtype == "axe" else (0.028 if wtype == "dagger" else 0.048)))
		_hitstop_timer = hs * (1.30 if any_crit else 1.0)

		var shake: float = 0.34 if wtype == "hammer" else (0.28 if wtype == "greatsword" else (0.24 if wtype == "axe" else (0.14 if wtype == "dagger" else 0.20)))
		if any_crit or wtype in ["hammer", "axe", "greatsword"]:
			hit_camera_shake.emit(shake * (1.28 if any_crit else 1.0))

		if any_crit:
			combat_feedback.emit("ضربه حیاتی! %s (۲×)" % move_name)
		elif any_glancing:
			combat_feedback.emit("%s — ضربه سطحی" % move_name)
		else:
			combat_feedback.emit("%s — اصابت!" % move_name)
	elif avoided_count > 0:
		combat_feedback.emit("%s — %s!" % [move_name, last_avoid_lbl])
	else:
		combat_feedback.emit(move_name)


func trigger_seal_burst() -> void:
	if not bool(CLASS_CATALOG.get_class_def(player_class_id).get("has_fire_seal", false)):
		return
	if _is_dying:
		return
	if _seal_cd > 0.0:
		combat_feedback.emit("مُهر آتش در حال شارژ است...")
		return
	var seal_cost: float = 25.0 if _resource_type == WoWMath.ResourceType.RAGE else 30.0
	if not _spend_combat_resource(seal_cost):
		var r_lbl: String = WoWMath.get_resource_label_fa(_resource_type)
		combat_feedback.emit("%s کافی نداری! (نیاز: %d)" % [r_lbl, int(seal_cost)])
		return

	_seal_cd = SEAL_COOLDOWN_SEC
	seal_cooldown_changed.emit(_seal_cd, SEAL_COOLDOWN_SEC)
	_seal_burst_fired = false
	_attack_buffered = false
	_enter_state(AnimState.SEAL_CAST, true)
	if use_modular_base_rig and _modular_combat_bridge != null:
		_modular_combat_bridge.trigger_seal_ability(active_seal_key, true)


func set_active_seal(seal_key: String) -> void:
	active_seal_key = seal_key.to_lower()


func trigger_interact_anim() -> void:
	if not _is_dying and not _is_action_locked():
		_enter_state(AnimState.INTERACT, true)
		if use_modular_base_rig and _modular_combat_bridge != null:
			_modular_combat_bridge.trigger_tool_action(true)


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
	var in_cbt: bool = _combat_timer > 0.0 or _auto_attack_active
	var dodge_cost: float = (10.0 if in_cbt else 0.0) if _resource_type == WoWMath.ResourceType.RAGE else 15.0
	if dodge_cost > 0.0 and not _spend_combat_resource(dodge_cost):
		var r_lbl: String = WoWMath.get_resource_label_fa(_resource_type)
		combat_feedback.emit("%s کافی برای جاخالی نداری!" % r_lbl)
		return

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


func take_player_hit(damage: int, from_pos: Vector3, dmg_type: String = "physical") -> void:
	if is_invulnerable():
		if not _is_dying:
			if _dodge_timer > 0.0 and _perfect_dodge_cd <= 0.0:
				_perfect_dodge_cd = 1.1
				_counter_ready_timer = 3.2
				_spawn_ground_impact_ring(global_position, Color(0.24, 0.94, 0.96, 0.88), 0.55, 2.65, 0.34)
				_add_combat_resource(15.0, true)
				if get_parent() != null:
					SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 1.0, 0.0), Color(0.28, 0.90, 1.0), 2.4)
					SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position + Vector3(0.0, 1.4, 0.0), "⚡ جاخالی دقیق! (+۱۵ نفس)", Color(0.36, 0.96, 1.0), true)
				if SSNEAudio != null:
					SSNEAudio.play_sfx("ui_click", -3.0, 1.45)
				combat_feedback.emit("⚡ جاخالی دقیق! +۱۵ نفس و ضدحمله (+۲۵٪ آسیب) فعال شد!")
			else:
				SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, "جاخالی!", Color(0.55, 0.88, 1.0), false)
				combat_feedback.emit("جاخالی موفق!")
		return

	var stats: Dictionary = get_combat_stats()
	var has_shield: bool = not str(visual_gear.get("shield", "")).is_empty()
	var wtype: String = str(stats["weapon_type"])
	var def_val: int = int(stats["def"])
	var block_prob: float = float(stats["block_chance"])

	# Faravahar Covenant Ward: 70% resistance to physical, fire, frost, shadow & nature damage
	var ward_resisted: bool = false
	if _faravahar_timer > 0.0 and _faravahar_resist_pct > 0.0 and _faravahar_resist_types.has(dmg_type):
		var warded: int = maxi(1, int(round(float(damage) * (1.0 - _faravahar_resist_pct))))
		ward_resisted = warded < damage
		damage = warded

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
			_seven_lines_on_player_hurt()
			if SSNEAudio != null:
				SSNEAudio.play_sfx("block_heavy" if is_heavy else "block_shield", -1.5, _rng.randf_range(0.95, 1.05))
			if kb.length() > 0.01:
				_knockback_vel = kb.normalized() * (3.2 if is_heavy else 1.8)
			_enter_state(AnimState.BLOCK, true)
			if use_modular_base_rig and _modular_combat_bridge != null:
				_modular_combat_bridge.trigger_block()
			SSNE3DCombatVFX.spawn_weapon_impact(get_parent() as Node3D, global_position + Vector3(0.0, 1.05, 0.0), "shield", kb, is_heavy)
			SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, "دفع سپر! (-%d)" % blocked_dmg, Color(0.98, 0.84, 0.36), false)
			hit_camera_shake.emit(0.22)
			combat_feedback.emit("سپر اسپارا ضربه دشمن را دفع کرد!")
			_combat_timer = 5.0
			if _resource_type == WoWMath.ResourceType.RAGE:
				var def_lvl: int = SSNEPlayerState.level if SSNEPlayerState != null else 1
				_add_combat_resource(WoWMath.compute_rage_from_damage_taken(blocked_dmg, def_lvl, true), true)
		else:
			var parry_dmg: int = maxi(1, int(round(float(damage) * 0.12)))
			if SSNEPlayerState != null:
				SSNEPlayerState.apply_damage(parry_dmg)
			_seven_lines_on_player_hurt()
			if SSNEAudio != null:
				SSNEAudio.play_sfx("parry_steel", -1.2, _rng.randf_range(0.96, 1.08))
			_hitstop_timer = 0.048
			_enter_state(AnimState.PARRY, true)
			if use_modular_base_rig and _modular_combat_bridge != null:
				_modular_combat_bridge.resolve_parry_result(true)
			SSNE3DCombatVFX.spawn_parry_flash(get_parent() as Node3D, global_position + Vector3(0.0, 1.10, 0.0))
			hit_camera_shake.emit(0.18)
			combat_feedback.emit("پاری فولادین با %s!" % SSNEItemCatalog.get_weapon_type_label_fa(wtype))
			_combat_timer = 5.0
			if _resource_type == WoWMath.ResourceType.RAGE:
				var def_lvl2: int = SSNEPlayerState.level if SSNEPlayerState != null else 1
				_add_combat_resource(WoWMath.compute_rage_from_damage_taken(parry_dmg, def_lvl2, true), true)
		return

	# Standard hit mitigated by Armor Defense
	_hurt_iframes = 0.55
	if kb.length() > 0.01:
		_knockback_vel = kb.normalized() * 6.5

	var final_dmg: int = maxi(2, damage - int(floor(float(def_val) * 0.45)))
	if SSNEPlayerState != null:
		SSNEPlayerState.apply_damage(final_dmg)
	_seven_lines_on_player_hurt()
	_combat_timer = 5.0
	if _resource_type == WoWMath.ResourceType.RAGE:
		var def_lvl3: int = SSNEPlayerState.level if SSNEPlayerState != null else 1
		_add_combat_resource(WoWMath.compute_rage_from_damage_taken(final_dmg, def_lvl3, false), true)

	if SSNEAudio != null:
		var has_armor: bool = not str(visual_gear.get("armor", "")).is_empty()
		SSNEAudio.play_sfx("block_heavy" if has_armor and def_val >= 10 else "hit_impact", -2.2, _rng.randf_range(0.94, 1.04))

	SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.84, 0.32) if ward_resisted else Color(0.95, 0.14, 0.14), 3.0)
	SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, "-%d" % final_dmg, Color(1.0, 0.86, 0.36) if ward_resisted else Color(1.0, 0.28, 0.24), false)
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
	var yaw_rad: float = deg_to_rad(active_camera_yaw_deg)
	var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var forward := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	return (right * screen_dir.x + forward * screen_dir.y).normalized()


func _world_dir_to_screen_2d(world_dir: Vector3) -> Vector2:
	var yaw_rad: float = deg_to_rad(active_camera_yaw_deg)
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
	_update_gps_guide(delta)
	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)
	if _hurt_iframes > 0.0:
		_hurt_iframes = maxf(0.0, _hurt_iframes - delta)
	if _counter_ready_timer > 0.0:
		_counter_ready_timer = maxf(0.0, _counter_ready_timer - delta)
	if _perfect_dodge_cd > 0.0:
		_perfect_dodge_cd = maxf(0.0, _perfect_dodge_cd - delta)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _seal_cd > 0.0:
		_seal_cd = maxf(0.0, _seal_cd - delta)
		seal_cooldown_changed.emit(_seal_cd, SEAL_COOLDOWN_SEC)

	if _hurt_tint_val > 0.0 or _block_flash_val > 0.0:
		_hurt_tint_val = maxf(0.0, _hurt_tint_val - delta * 5.0)
		_block_flash_val = maxf(0.0, _block_flash_val - delta * 6.0)
		_apply_visual_gear()

	_step_combat_resource(delta)
	_step_class_abilities_runtime(delta)

	if _lantern != null and _lantern.visible:
		_lantern.light_energy = 0.32 + 0.04 * sin(_t * 7.8)

	if _shadow_disc != null:
		_shadow_disc.scale = _shadow_disc.scale.lerp(Vector3.ONE, minf(1.0, delta * 14.0))

	var on_floor_now: bool = is_on_floor()
	if on_floor_now:
		_coyote_timer = JUMP_COYOTE_SEC
		if not _was_on_floor and velocity.y <= -1.5:
			_jump_land_timer = LAND_RUN_RECOVERY_SEC if _jump_mode == "run" else LAND_STAND_RECOVERY_SEC
			if SSNEAudio != null:
				SSNEAudio.play_sfx("ui_click", -8.0, 0.62 if _jump_mode == "stand" else 0.72)
		if velocity.y < 0.0:
			velocity.y = 0.0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= GRAVITY * delta
	_was_on_floor = on_floor_now

	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	if _jump_land_timer > 0.0:
		_jump_land_timer = maxf(0.0, _jump_land_timer - delta)
		if _jump_land_timer <= 0.0 and on_floor_now:
			_jump_mode = ""

	# Execute Standing Jump after brief countermovement crouch anticipation
	if _jump_anticipation_timer > 0.0:
		_jump_anticipation_timer = maxf(0.0, _jump_anticipation_timer - delta)
		if _jump_anticipation_timer <= 0.0 and not _is_dying:
			velocity.y = STAND_JUMP_VELOCITY
			_coyote_timer = 0.0
			_air_momentum_xz = Vector2(velocity.x, velocity.z) * 0.25
			if SSNEAudio != null:
				SSNEAudio.play_sfx("ui_click", -6.0, 1.15)

	# Consume buffered jump request if grounded or within coyote window
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and _jump_anticipation_timer <= 0.0 and not _is_dying and _dodge_timer <= 0.0 and not _is_action_locked():
		_jump_buffer_timer = 0.0
		_jump_land_timer = 0.0
		var cur_inp: Vector2 = _get_combined_input()
		var h_speed: float = Vector2(velocity.x, velocity.z).length()
		if h_speed >= 1.2 or cur_inp.length() >= 0.15:
			# RUNNING JUMP: immediate single-leg forward launch with momentum boost
			_jump_mode = "run"
			velocity.y = RUN_JUMP_VELOCITY
			_coyote_timer = 0.0
			var launch_dir: Vector3 = _screen_dir_to_world_3d(cur_inp) if cur_inp.length() >= 0.15 else Vector3(velocity.x, 0.0, velocity.z).normalized()
			var launch_spd: float = maxf(h_speed, MOVE_SPEED * 0.85) * RUN_JUMP_FORWARD_BOOST
			velocity.x = launch_dir.x * launch_spd
			velocity.z = launch_dir.z * launch_spd
			_air_momentum_xz = Vector2(velocity.x, velocity.z)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("ui_click", -5.0, 1.28)
		else:
			# STANDING JUMP: brief countermovement crouch then vertical lift
			_jump_mode = "stand"
			_jump_anticipation_timer = JUMP_ANTICIPATION_SEC

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)
	_lunge_vel = _lunge_vel.move_toward(Vector3.ZERO, 22.0 * delta)

	var is_moving: bool = false
	if _is_dying:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
	elif _charge_active:
		is_moving = true
		_step_thunder_charge_movement(delta)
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
		if not is_on_floor():
			# Airborne: preserve launch momentum with subtle 45% air steering
			if inp.length() > 0.05:
				is_moving = true
				var air_dir: Vector3 = _screen_dir_to_world_3d(inp)
				var air_cap: float = MOVE_SPEED * (RUN_JUMP_FORWARD_BOOST if _jump_mode == "run" else 0.42)
				velocity.x = lerpf(velocity.x, air_dir.x * air_cap * inp.length(), clampf(delta * 3.8, 0.0, 1.0)) + _knockback_vel.x
				velocity.z = lerpf(velocity.z, air_dir.z * air_cap * inp.length(), clampf(delta * 3.8, 0.0, 1.0)) + _knockback_vel.z
				_update_facing_from_screen_dir(inp)
			else:
				velocity.x = lerpf(velocity.x, _air_momentum_xz.x, clampf(delta * 1.2, 0.0, 1.0)) + _knockback_vel.x
				velocity.z = lerpf(velocity.z, _air_momentum_xz.y, clampf(delta * 1.2, 0.0, 1.0)) + _knockback_vel.z
		elif _jump_anticipation_timer > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 32.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 32.0 * delta)
		elif inp.length() > 0.05:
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
	if _rig_root != null:
		var target_lean: float = (-facing_dir_2d.x * 3.6) if (third_person_mode and is_moving) else 0.0
		_rig_root.rotation_degrees.z = lerpf(_rig_root.rotation_degrees.z, target_lean, minf(1.0, delta * 9.0))
	_step_animation(delta, is_moving)
	_sync_sprite_facing()
	if _lowpoly_rig != null and use_lowpoly_3d_rig and not use_modular_base_rig:
		var face_3d: Vector3 = _screen_dir_to_world_3d(facing_dir_2d)
		if face_3d.length() > 0.05:
			var target_yaw: float = atan2(-face_3d.x, -face_3d.z)
			_lowpoly_yaw = lerp_angle(_lowpoly_yaw, target_yaw, minf(1.0, delta * 13.0))
			_lowpoly_rig.rotation.y = _lowpoly_yaw
		if _guard_active_timer > 0.0:
			_guard_active_timer = maxf(0.0, _guard_active_timer - delta)
		if _parry_snap_timer > 0.0:
			_parry_snap_timer = maxf(0.0, _parry_snap_timer - delta)
		if _guard_held:
			_guard_press_t += delta
		var lp_state: String = "idle"
		match _anim_state:
			AnimState.RUN:
				lp_state = "walk" if _move_speed_ratio < 0.58 else "run"
			AnimState.ATTACK_1: lp_state = "attack_1"
			AnimState.ATTACK_2: lp_state = "attack_2"
			AnimState.ATTACK_3: lp_state = "attack_3"
			AnimState.DODGE: lp_state = "dodge"
			AnimState.SEAL_CAST: lp_state = "seal_cast"
			AnimState.BLOCK: lp_state = "block"
			AnimState.PARRY: lp_state = "parry"
			AnimState.HURT, AnimState.STAGGER: lp_state = "hurt"
			AnimState.DEATH: lp_state = "death"
		if _parry_snap_timer > 0.0 and not _is_in_attack_state():
			lp_state = "parry"
		elif (_guard_held or _guard_active_timer > 0.0) and not _is_in_attack_state() and _anim_state != AnimState.DODGE:
			lp_state = "block"
		elif lp_state == "idle" and is_talking:
			lp_state = "talk"
		if not _is_dying and not _is_in_attack_state() and _anim_state != AnimState.DODGE:
			if _jump_anticipation_timer > 0.0:
				lp_state = "jump_stand_prep"
			elif not is_on_floor():
				var is_run_j: bool = (_jump_mode == "run") or (Vector2(velocity.x, velocity.z).length() >= 1.8)
				if velocity.y > 1.25:
					lp_state = "jump_run_up" if is_run_j else "jump_stand_up"
				elif velocity.y < -1.25:
					lp_state = "jump_run_fall" if is_run_j else "jump_stand_fall"
				else:
					lp_state = "jump_run_apex" if is_run_j else "jump_stand_apex"
			elif _jump_land_timer > 0.0:
				lp_state = "jump_run_land" if _jump_mode == "run" else "jump_stand_land"
		if _faravahar_raise_timer > 0.0 and lp_state == "idle" and not is_moving and not _is_dying:
			lp_state = "faravahar"
		if _seven_lines_slam_timer > 0.0 and lp_state == "idle" and not is_moving and not _is_dying:
			lp_state = "seven_lines_slam"
		if _execute_pose_timer > 0.0 and lp_state == "idle" and not is_moving and not _is_dying:
			lp_state = "execute"
		var turn_lean_v: float = clampf(-facing_dir_2d.x, -1.0, 1.0) if is_moving else 0.0
		_lowpoly_rig.update_pose(delta, lp_state, _move_speed_ratio if is_moving else 0.0, turn_lean_v, _t)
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
			if _modular_combat_bridge != null:
				_modular_combat_bridge.tick(facing_dir_16)
			if _modular_equipment_composer != null:
				_modular_equipment_composer.apply_unified_pose_ex(facing_dir_16, str(pose_spec["anim_source"]), int(pose_spec["frame_col"]), int(pose_spec["hframes"]))
			else:
				_modular_base_body.apply_pose_ex(facing_dir_16, str(pose_spec["anim_source"]), int(pose_spec["frame_col"]), int(pose_spec["hframes"]))
	_step_wow_auto_attack(delta)
	_step_yellow_abilities(delta)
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


func set_guard_held(held: bool) -> void:
	if _is_dying:
		_guard_held = false
		return
	if held:
		_guard_held = true
		_guard_press_t = 0.0
	else:
		var was_quick_tap: bool = _guard_held and _guard_press_t < 0.28
		_guard_held = false
		if was_quick_tap:
			_parry_snap_timer = 0.36
			combat_feedback.emit("دفع ضربه (Parry)!")


func _build_gps_guide_rig() -> void:
	if _gps_guide_root != null:
		return
	_gps_guide_root = Node3D.new()
	_gps_guide_root.name = "OverheadQuestGPS"
	_gps_guide_root.position = Vector3(0.0, 2.55, 0.0)
	_gps_guide_root.visible = false
	add_child(_gps_guide_root)

	_gps_arrow_pivot = Node3D.new()
	_gps_arrow_pivot.name = "GPSArrowPivot"
	_gps_guide_root.add_child(_gps_arrow_pivot)

	_gps_arrow_mat = StandardMaterial3D.new()
	_gps_arrow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_gps_arrow_mat.albedo_color = Color(0.24, 0.88, 0.94, 1.0)
	_gps_arrow_mat.no_depth_test = false

	# Arrow shaft pointing along +Z
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(0.11, 0.08, 0.56)
	var shaft := MeshInstance3D.new()
	shaft.mesh = shaft_mesh
	shaft.material_override = _gps_arrow_mat
	shaft.position = Vector3(0.0, 0.0, -0.06)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gps_arrow_pivot.add_child(shaft)

	# Arrow cone tip pointing along +Z
	var tip_mesh := CylinderMesh.new()
	tip_mesh.top_radius = 0.01
	tip_mesh.bottom_radius = 0.22
	tip_mesh.height = 0.42
	tip_mesh.radial_segments = 12
	var tip := MeshInstance3D.new()
	tip.mesh = tip_mesh
	tip.material_override = _gps_arrow_mat
	tip.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	tip.position = Vector3(0.0, 0.0, 0.36)
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gps_arrow_pivot.add_child(tip)

	# Floating distance label
	_gps_dist_label = Label3D.new()
	_gps_dist_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_gps_dist_label.position = Vector3(0.0, 0.34, 0.0)
	_gps_dist_label.font_size = 24
	_gps_dist_label.outline_size = 6
	_gps_dist_label.modulate = Color(0.96, 0.94, 0.86, 1.0)
	_gps_dist_label.outline_modulate = Color(0.04, 0.05, 0.07, 0.95)
	_gps_dist_label.pixel_size = 0.0065
	_gps_guide_root.add_child(_gps_dist_label)


func set_gps_guide_target(active: bool, target_pos: Vector3 = Vector3.ZERO, label_fa: String = "", is_turn_in: bool = false) -> void:
	_gps_active = active
	_gps_target_pos = target_pos
	_gps_label_fa = label_fa
	_gps_is_turn_in = is_turn_in
	if _gps_guide_root != null:
		_gps_guide_root.visible = _gps_active
	if _gps_arrow_mat != null:
		_gps_arrow_mat.albedo_color = Color(1.0, 0.84, 0.24, 1.0) if _gps_is_turn_in else Color(0.24, 0.88, 0.94, 1.0)


func is_gps_guide_active() -> bool:
	return _gps_active


func _update_gps_guide(_delta: float) -> void:
	if _gps_guide_root == null:
		return
	if not _gps_active:
		_gps_guide_root.visible = false
		return
	_gps_guide_root.visible = true
	_gps_guide_root.position.y = 2.52 + sin(_t * 3.8) * 0.10
	var dx: float = _gps_target_pos.x - global_position.x
	var dz: float = _gps_target_pos.z - global_position.z
	var dist: float = sqrt(dx * dx + dz * dz)
	if _gps_arrow_pivot != null and dist > 0.2:
		var world_yaw: float = atan2(dx, dz)
		_gps_arrow_pivot.rotation.y = world_yaw - rotation.y
	if _gps_dist_label != null:
		var prefix: String = "؟ تحویل" if _gps_is_turn_in else "🧭 مسیر"
		_gps_dist_label.text = "%s (%d متر)" % [prefix, int(round(dist))]


func request_jump() -> bool:
	if _is_dying or _dodge_timer > 0.0 or _is_action_locked():
		return false
	_jump_buffer_timer = JUMP_BUFFER_SEC
	return true


# ==============================================================================
# CLASS ABILITY RUNTIME — WARRIOR (سلحشور): RAGE VISUALS, FLURRY & THUNDER CHARGE
# ==============================================================================
func _build_rage_visual_rig() -> void:
	# Emissive Crimson-Amber Rage Aura Ring around Hero's feet (ES 3.0 safe)
	_rage_aura_ring = MeshInstance3D.new()
	_rage_aura_ring.name = "WarriorRageAuraRing"
	var rm := TorusMesh.new()
	rm.inner_radius = 0.72
	rm.outer_radius = 0.96
	rm.rings = 20
	rm.ring_segments = 8
	_rage_aura_ring.mesh = rm
	_rage_aura_ring.scale = Vector3(1.0, 0.10, 1.0)
	_rage_aura_ring.position = Vector3(0.0, 0.09, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.24, 0.08, 0.90)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.34, 0.08)
	rmat.emission_energy_multiplier = 3.4
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rage_aura_ring.material_override = rmat
	_rage_aura_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rage_aura_ring.visible = false
	add_child(_rage_aura_ring)

	# Rising Fiery Rage Embers (CPUParticles3D — 100% OpenGL ES 3.0 safe!)
	_rage_sparks = CPUParticles3D.new()
	_rage_sparks.name = "WarriorRageSparks"
	_rage_sparks.position = Vector3(0.0, 0.95, 0.0)
	_rage_sparks.amount = 22
	_rage_sparks.lifetime = 0.62
	_rage_sparks.emitting = false
	_rage_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rage_sparks.emission_sphere_radius = 0.55
	_rage_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_rage_sparks.spread = 28.0
	_rage_sparks.gravity = Vector3(0.0, 2.2, 0.0)
	_rage_sparks.initial_velocity_min = 1.4
	_rage_sparks.initial_velocity_max = 3.2
	_rage_sparks.scale_amount_min = 0.6
	_rage_sparks.scale_amount_max = 1.3
	var smesh := BoxMesh.new()
	smesh.size = Vector3(0.075, 0.075, 0.075)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.42, 0.10, 1.0)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.28, 0.06)
	smat.emission_energy_multiplier = 3.6
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = smat
	_rage_sparks.mesh = smesh
	add_child(_rage_sparks)


func _build_faravahar_visual_rig() -> void:
	_faravahar_root = Node3D.new()
	_faravahar_root.name = "WarriorFaravaharWard"
	_faravahar_root.visible = false
	add_child(_faravahar_root)

	# Golden winged Faravahar emblem hovering above the hero's head (additive billboard)
	_faravahar_emblem = MeshInstance3D.new()
	_faravahar_emblem.name = "FaravaharEmblem"
	var qm := QuadMesh.new()
	qm.size = Vector2(2.15, 2.15)
	_faravahar_emblem.mesh = qm
	_faravahar_emblem.position = Vector3(0.0, 3.15, 0.0)
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.cull_mode = BaseMaterial3D.CULL_DISABLED
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	emat.albedo_color = Color(1.0, 0.96, 0.86, 1.0)
	var em_path: String = "res://assets/icons/abilities/faravahar_emblem.png"
	if ResourceLoader.exists(em_path):
		emat.albedo_texture = load(em_path) as Texture2D
	_faravahar_emblem.material_override = emat
	_faravahar_emblem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faravahar_root.add_child(_faravahar_emblem)

	# Golden covenant ring lowered from the emblem into the hero's raised palm
	_faravahar_ring = MeshInstance3D.new()
	_faravahar_ring.name = "FaravaharCovenantRing"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.14
	tm.outer_radius = 0.21
	tm.rings = 18
	tm.ring_segments = 8
	_faravahar_ring.mesh = tm
	_faravahar_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_faravahar_ring.position = Vector3(0.0, 2.85, 0.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.86, 0.36, 0.96)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.76, 0.24)
	rmat.emission_energy_multiplier = 3.8
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_faravahar_ring.material_override = rmat
	_faravahar_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faravahar_root.add_child(_faravahar_ring)

	# Golden ward ring around the hero's feet for the 10-second protection window
	_faravahar_ward_ring = MeshInstance3D.new()
	_faravahar_ward_ring.name = "FaravaharWardRing"
	var wm := TorusMesh.new()
	wm.inner_radius = 1.22
	wm.outer_radius = 1.40
	wm.rings = 24
	wm.ring_segments = 8
	_faravahar_ward_ring.mesh = wm
	_faravahar_ward_ring.position = Vector3(0.0, 0.10, 0.0)
	_faravahar_ward_ring.scale = Vector3(1.0, 0.12, 1.0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(1.0, 0.80, 0.30, 0.72)
	wmat.emission_enabled = true
	wmat.emission = Color(1.0, 0.72, 0.22)
	wmat.emission_energy_multiplier = 2.6
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_faravahar_ward_ring.material_override = wmat
	_faravahar_ward_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faravahar_root.add_child(_faravahar_ward_ring)

	# Rising golden motes during the ward
	_faravahar_sparks = CPUParticles3D.new()
	_faravahar_sparks.name = "FaravaharSparks"
	_faravahar_sparks.position = Vector3(0.0, 0.55, 0.0)
	_faravahar_sparks.amount = 26
	_faravahar_sparks.lifetime = 1.5
	_faravahar_sparks.emitting = false
	_faravahar_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_faravahar_sparks.emission_sphere_radius = 1.1
	_faravahar_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_faravahar_sparks.spread = 16.0
	_faravahar_sparks.gravity = Vector3(0.0, 0.9, 0.0)
	_faravahar_sparks.initial_velocity_min = 0.6
	_faravahar_sparks.initial_velocity_max = 1.5
	_faravahar_sparks.scale_amount_min = 0.5
	_faravahar_sparks.scale_amount_max = 1.1
	var smesh := BoxMesh.new()
	smesh.size = Vector3(0.055, 0.055, 0.055)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.86, 0.40, 1.0)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.74, 0.22)
	smat.emission_energy_multiplier = 4.0
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smesh.material = smat
	_faravahar_sparks.mesh = smesh
	_faravahar_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faravahar_root.add_child(_faravahar_sparks)

	# Warm golden light around the emblem (no shadows -> cheap on OpenGL ES 3.0)
	_faravahar_light = OmniLight3D.new()
	_faravahar_light.name = "FaravaharLight"
	_faravahar_light.position = Vector3(0.0, 2.3, 0.0)
	_faravahar_light.light_color = Color(1.0, 0.80, 0.40)
	_faravahar_light.light_energy = 2.2
	_faravahar_light.omni_range = 6.5
	_faravahar_light.shadow_enabled = false
	_faravahar_root.add_child(_faravahar_light)


func _build_seven_lines_visual_rig() -> void:
	_seven_lines_root = Node3D.new()
	_seven_lines_root.name = "WarriorSevenLinesSeal"
	_seven_lines_root.visible = false
	add_child(_seven_lines_root)

	# Outer golden sigil ring drawn on the earth under the warrior
	_seven_lines_ring = MeshInstance3D.new()
	_seven_lines_ring.name = "SevenLinesRing"
	var tm := TorusMesh.new()
	tm.inner_radius = 2.02
	tm.outer_radius = 2.20
	tm.rings = 40
	tm.ring_segments = 8
	_seven_lines_ring.mesh = tm
	_seven_lines_ring.position = Vector3(0.0, 0.06, 0.0)
	_seven_lines_ring.scale = Vector3(1.0, 0.10, 1.0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.72, 0.22, 0.86)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.62, 0.16)
	rmat.emission_energy_multiplier = 1.5
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_seven_lines_ring.material_override = rmat
	_seven_lines_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seven_lines_root.add_child(_seven_lines_ring)

	# Thin inner guide circle of the seal
	_seven_lines_inner = MeshInstance3D.new()
	_seven_lines_inner.name = "SevenLinesInnerCircle"
	var im := TorusMesh.new()
	im.inner_radius = 0.52
	im.outer_radius = 0.56
	im.rings = 28
	im.ring_segments = 6
	_seven_lines_inner.mesh = im
	_seven_lines_inner.position = Vector3(0.0, 0.055, 0.0)
	_seven_lines_inner.scale = Vector3(1.0, 0.10, 1.0)
	var imat := StandardMaterial3D.new()
	imat.albedo_color = Color(1.0, 0.82, 0.36, 0.58)
	imat.emission_enabled = true
	imat.emission = Color(1.0, 0.72, 0.24)
	imat.emission_energy_multiplier = 1.2
	imat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_seven_lines_inner.material_override = imat
	_seven_lines_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seven_lines_root.add_child(_seven_lines_inner)

	# Seven radiant tally strokes placed radially around the ring
	_seven_lines_strokes.clear()
	for i in range(7):
		var ang: float = -PI * 0.5 + TAU * float(i) / 7.0
		var sm := MeshInstance3D.new()
		sm.name = "SevenLineStroke%d" % (i + 1)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.085, 0.025, 0.78)
		sm.mesh = bm
		sm.position = Vector3(cos(ang) * 1.44, 0.075, sin(ang) * 1.44)
		sm.rotation.y = -ang
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.16, 0.11, 0.04, 0.58)
		smat.emission_enabled = true
		smat.emission = Color(1.0, 0.72, 0.22)
		smat.emission_energy_multiplier = 0.05
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.material_override = smat
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_seven_lines_root.add_child(sm)
		_seven_lines_strokes.append(sm)

	# Rising golden motes during the seal
	_seven_lines_sparks = CPUParticles3D.new()
	_seven_lines_sparks.name = "SevenLinesSparks"
	_seven_lines_sparks.position = Vector3(0.0, 0.35, 0.0)
	_seven_lines_sparks.amount = 34
	_seven_lines_sparks.lifetime = 1.7
	_seven_lines_sparks.emitting = false
	_seven_lines_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_seven_lines_sparks.emission_sphere_radius = 2.0
	_seven_lines_sparks.direction = Vector3(0.0, 1.0, 0.0)
	_seven_lines_sparks.spread = 18.0
	_seven_lines_sparks.gravity = Vector3(0.0, 0.55, 0.0)
	_seven_lines_sparks.initial_velocity_min = 0.45
	_seven_lines_sparks.initial_velocity_max = 1.25
	_seven_lines_sparks.scale_amount_min = 0.5
	_seven_lines_sparks.scale_amount_max = 1.05
	var pmesh := BoxMesh.new()
	pmesh.size = Vector3(0.05, 0.05, 0.05)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(1.0, 0.86, 0.40, 1.0)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.74, 0.22)
	pmat.emission_energy_multiplier = 4.0
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmesh.material = pmat
	_seven_lines_sparks.mesh = pmesh
	_seven_lines_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seven_lines_root.add_child(_seven_lines_sparks)

	_seven_lines_light = OmniLight3D.new()
	_seven_lines_light.name = "SevenLinesLight"
	_seven_lines_light.position = Vector3(0.0, 0.9, 0.0)
	_seven_lines_light.light_color = Color(1.0, 0.78, 0.34)
	_seven_lines_light.light_energy = 0.0
	_seven_lines_light.omni_range = 7.5
	_seven_lines_light.shadow_enabled = false
	_seven_lines_root.add_child(_seven_lines_light)


func _trigger_warrior_wrath_flurry(spec: Dictionary) -> void:
	if _ab1_cd > 0.0:
		combat_feedback.emit("یورش خشمگین در حال بازیابی است (%.1f ثانیه)" % _ab1_cd)
		return
	var cost: float = float(spec.get("cost", 0))
	if cost > 0.01 and not _spend_combat_resource(cost):
		combat_feedback.emit("خشم کافی نیست!")
		return

	var prof: Dictionary = _get_wow_combat_profile()
	var reach: float = maxf(float(prof["reach"]) + 1.4, float(spec.get("range_max", 4.8)))
	var tgt: SSNE3DEnemy = _locked_target if (is_instance_valid(_locked_target) and _locked_target.hp > 0 and _locked_target._state != SSNE3DEnemy.State.DEAD) else null
	if tgt != null:
		var d0: float = Vector2(tgt.global_position.x - global_position.x, tgt.global_position.z - global_position.z).length()
		if d0 > reach:
			tgt = null
	if tgt == null:
		tgt = _find_best_auto_attack_target(reach)
	if tgt == null:
		combat_feedback.emit("دشمنی در برد یورش خشمگین نیست! نزدیک‌تر شوید یا از یورش رعدآسا استفاده کنید.")
		return

	# Activate Cooldown, Auto-Attack & Rage Gain
	_ab1_cd = float(spec.get("cooldown", 6.0))
	_gcd_rem = 0.45
	_combat_timer = 5.5
	set_locked_enemy_target(tgt, true)
	var rgain: float = float(spec.get("rage_gain", 12.0))
	if rgain > 0.0:
		_add_combat_resource(rgain, true)

	# Activate Rage Visual State + Battle Cry!
	_rage_aura_timer = float(spec.get("rage_aura_sec", 3.2))
	var cries: Array = spec.get("war_cries_fa", ["هیاهو!"]) as Array
	var cry_txt: String = str(cries[_rng.randi_range(0, maxi(0, cries.size() - 1))]) if not cries.is_empty() else "هیاهو!"
	if get_parent() != null:
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position + Vector3(0.0, 1.35, 0.0), "🗣 " + cry_txt, Color(1.0, 0.36, 0.14), true)
		SSNE3DCombatVFX.spawn_seal_effect(get_parent() as Node3D, global_position, "fire", 2.4)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_burst", -2.0, 0.72)
		SSNEAudio.play_sfx("hit_impact", -4.5, 0.56)
	hit_camera_shake.emit(0.32)

	# Roll 3 to 5 rapid physical weapon strikes!
	var hmin: int = int(spec.get("hits_min", 3))
	var hmax: int = int(spec.get("hits_max", 5))
	_flurry_hits_remaining = _rng.randi_range(hmin, hmax)
	_flurry_interval = float(spec.get("hit_interval", 0.16))
	_flurry_dmg_mult = float(spec.get("dmg_mult", 0.62))
	_flurry_target = tgt
	_flurry_tick_timer = 0.01  # Fire first strike almost immediately!

	combat_feedback.emit("🔥 %s (%d ضربه پیاپی)!" % [str(spec.get("name_fa", "یورش خشمگین")), _flurry_hits_remaining])
	yellow_abilities_changed.emit(get_yellow_abilities_state())


func _execute_single_flurry_strike() -> void:
	var prof: Dictionary = _get_wow_combat_profile()
	var reach: float = float(prof["reach"]) + 2.0
	var tgt: SSNE3DEnemy = _flurry_target
	if not (is_instance_valid(tgt) and tgt.hp > 0 and tgt._state != SSNE3DEnemy.State.DEAD):
		tgt = _find_best_auto_attack_target(reach)
		_flurry_target = tgt
	if tgt == null:
		_flurry_hits_remaining = 0
		return

	var diff: Vector3 = tgt.global_position - global_position
	diff.y = 0.0
	if diff.length() > reach + 1.2:
		_flurry_hits_remaining = 0
		return

	if diff.length() > 0.08:
		_update_facing_from_screen_dir(_world_dir_to_screen_2d(diff))
		_lunge_vel = diff.normalized() * 3.8

	# Cycle rapidly through weapon attack animations
	_current_attack_move = ((_current_attack_move) % 3) + 1
	var anim_st: int = AnimState.ATTACK_1 if _current_attack_move == 1 else (AnimState.ATTACK_2 if _current_attack_move == 2 else AnimState.ATTACK_3)
	_attack_hit_fired = true
	_attack_swing_sfx_fired = true
	_enter_state(anim_st, true)

	var wtype: String = get_equipped_weapon_type()
	var has_weapon: bool = not wtype.is_empty()
	var race_def: Dictionary = CLASS_CATALOG.get_race(player_race_id)
	var race_atk_mult: float = float(race_def.get("atk_mult", 1.0))
	var ap: float = float(prof.get("attack_power", 30.0)) * race_atk_mult
	var wbase: float = float(prof.get("weapon_base_dmg", 14.0))
	var base_min: float = maxf(6.0, wbase * 0.85 * _flurry_dmg_mult)
	var base_max: float = maxf(10.0, wbase * 1.18 * _flurry_dmg_mult)
	var tgt_fwd: Vector3 = tgt.call("get_facing_forward") as Vector3 if tgt.has_method("get_facing_forward") else Vector3.FORWARD
	var tgt_sh: bool = bool(tgt.call("is_front_shield_active")) if tgt.has_method("is_front_shield_active") else false
	var pos_mod: Dictionary = TACTICAL_ENGINE.evaluate_positional(global_position, tgt.global_position, tgt_fwd, tgt_sh)
	var tgt_cc: bool = bool(tgt.call("is_stunned_or_vulnerable")) if tgt.has_method("is_stunned_or_vulnerable") else false
	_spawn_ground_impact_ring(global_position, Color(1.0, 0.36, 0.14, 0.85), 0.65, 3.15, 0.28)
	var syn_mod: Dictionary = TACTICAL_ENGINE.evaluate_synergy("warrior_wrath_flurry", tgt_cc, _counter_ready_timer > 0.0)
	if bool(syn_mod.get("consumed_counter", false)):
		_counter_ready_timer = 0.0

	var rolled: float = (_rng.randf_range(base_min, base_max) + ap * 0.14) * float(pos_mod.get("dmg_mult", 1.0)) * float(syn_mod.get("dmg_mult", 1.0))
	var is_crit: bool = _rng.randf() < clampf(0.12 + float(prof.get("crit_bonus", 0.0)) + 0.10 + float(pos_mod.get("crit_bonus", 0.0)), 0.05, 0.85)
	var dmg: int = maxi(2, int(round(rolled * (1.55 if is_crit else 1.0))))

	tgt.take_damage(dmg, diff.normalized() * 0.45, is_crit, wtype if has_weapon else "sword")
	_seven_lines_on_weapon_hit(tgt)
	if get_parent() != null:
		var combo_tag: String = str(syn_mod.get("combo_tag_fa", ""))
		var pos_tag: String = str(pos_mod.get("tag_fa", ""))
		if not combo_tag.is_empty():
			SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, tgt.global_position + Vector3(0.0, 1.55, 0.0), combo_tag, Color(1.0, 0.72, 0.20), true)
		elif not pos_tag.is_empty():
			SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, tgt.global_position + Vector3(0.0, 1.55, 0.0), pos_tag, pos_mod.get("tag_color", Color(1, 0.85, 0.3)) as Color, false)
	_dps_events.append({"t": _t, "dmg": dmg})
	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact", -4.5 if not is_crit else -2.5, 1.05 + float(_current_attack_move) * 0.08)
	hit_camera_shake.emit(0.18 if is_crit else 0.11)
	_emit_auto_attack_hud_state(true)


func _trigger_warrior_thunder_charge(spec: Dictionary) -> void:
	if _ab2_cd > 0.0:
		combat_feedback.emit("یورش رعدآسا در حال بازیابی است (%.1f ثانیه)" % _ab2_cd)
		return
	var max_r: float = float(spec.get("range_max", 18.5))
	var tgt: SSNE3DEnemy = _locked_target if (is_instance_valid(_locked_target) and _locked_target.hp > 0 and _locked_target._state != SSNE3DEnemy.State.DEAD) else null
	if tgt != null:
		var d0: float = Vector2(tgt.global_position.x - global_position.x, tgt.global_position.z - global_position.z).length()
		if d0 > max_r:
			combat_feedback.emit("هدف بیش از حد دور است! (حداکثر برد: %.0f متر)" % max_r)
			return
	if tgt == null:
		tgt = _find_best_auto_attack_target(max_r)
	if tgt == null:
		combat_feedback.emit("ابتدا روی یک دشمن کلیک کنید تا هدف یورش رعدآسا شود!")
		return

	_ab2_cd = float(spec.get("cooldown", 8.5))
	_gcd_rem = 0.40
	_combat_timer = 5.5
	set_locked_enemy_target(tgt, true)

	_charge_active = true
	_charge_target = tgt
	_charge_speed = float(spec.get("dash_speed", 26.0))
	_charge_dmg_mult = float(spec.get("dmg_mult", 1.10))
	_charge_stun_sec = float(spec.get("stun_sec", 3.0))
	_charge_timer = 0.80
	_charge_afterimage_t = 0.0
	_flurry_hits_remaining = 0

	if SSNEAudio != null:
		SSNEAudio.play_sfx("dodge_whoosh", -1.5, 1.18)
	if get_parent() != null:
		SSNE3DCombatVFX.spawn_footstep_dust(get_parent() as Node3D, global_position)
	combat_feedback.emit("⚡ یورش رعدآسا به سمت %s!" % tgt.enemy_name_fa)
	yellow_abilities_changed.emit(get_yellow_abilities_state())


func _step_thunder_charge_movement(delta: float) -> void:
	_charge_timer -= delta
	if not (is_instance_valid(_charge_target) and _charge_target.hp > 0 and _charge_target._state != SSNE3DEnemy.State.DEAD):
		_charge_active = false
		_charge_target = null
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var to_t: Vector3 = _charge_target.global_position - global_position
	to_t.y = 0.0
	var dist: float = to_t.length()

	if dist <= 2.25 or _charge_timer <= 0.0:
		_complete_thunder_charge_impact()
		return

	var dir: Vector3 = to_t.normalized()
	velocity.x = dir.x * _charge_speed
	velocity.z = dir.z * _charge_speed
	_update_facing_from_screen_dir(_world_dir_to_screen_2d(dir))
	if _anim_state != AnimState.RUN:
		_enter_state(AnimState.RUN)

	_charge_afterimage_t -= delta
	if _charge_afterimage_t <= 0.0:
		_charge_afterimage_t = 0.052
		_spawn_dodge_afterimage()


func _complete_thunder_charge_impact() -> void:
	var tgt: SSNE3DEnemy = _charge_target
	_charge_active = false
	_charge_target = null
	velocity.x = 0.0
	velocity.z = 0.0

	if not (is_instance_valid(tgt) and tgt.hp > 0 and tgt._state != SSNE3DEnemy.State.DEAD):
		return

	var diff: Vector3 = tgt.global_position - global_position
	diff.y = 0.0
	if diff.length() > 0.08:
		_update_facing_from_screen_dir(_world_dir_to_screen_2d(diff))

	# Impact Slam Damage + 3.0 Second Stun (سرگیجه)!
	var prof: Dictionary = _get_wow_combat_profile()
	var wtype: String = get_equipped_weapon_type()
	var has_weapon: bool = not wtype.is_empty()
	var wbase: float = float(prof.get("weapon_base_dmg", 14.0))
	var ap_c: float = float(prof.get("attack_power", 30.0))
	var was_interrupt: bool = tgt.has_method("apply_interrupt_break") and bool(tgt.call("apply_interrupt_break", TACTICAL_ENGINE.INTERRUPT_VULN_SEC))
	_spawn_ground_impact_ring(global_position, Color(0.32, 0.88, 1.0, 0.92), 0.50, 3.60, 0.36)
	var syn_c: Dictionary = TACTICAL_ENGINE.evaluate_synergy("warrior_thunder_charge", was_interrupt, _counter_ready_timer > 0.0)
	if bool(syn_c.get("consumed_counter", false)):
		_counter_ready_timer = 0.0
	var dmg: int = maxi(8, int(round((_rng.randf_range(wbase * 0.90, wbase * 1.22) * _charge_dmg_mult + ap_c * 0.22) * float(syn_c.get("dmg_mult", 1.0)) * (1.20 if was_interrupt else 1.0))))
	tgt.take_damage(dmg, diff.normalized() * 0.35, true, wtype if has_weapon else "hammer")
	_seven_lines_on_weapon_hit(tgt)
	tgt.apply_status("stunned", _charge_stun_sec, 0.0)
	_dps_events.append({"t": _t, "dmg": dmg})

	# Tactical Interrupt Reward: +20 Breath (نفس) refunded when interrupting an enemy cast!
	if was_interrupt:
		_add_combat_resource(TACTICAL_ENGINE.INTERRUPT_BREATH_REFUND, true)
		combat_feedback.emit("⚡ قطع مهارت %s! +۲۰ نفس برگشت و دشمن آسیب‌پذیر شد!" % tgt.enemy_name_fa)

	_current_attack_move = 3
	_attack_hit_fired = true
	_attack_swing_sfx_fired = true
	_enter_state(AnimState.ATTACK_3, true)

	if get_parent() != null:
		SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, tgt.global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.84, 0.24), 3.6)
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, tgt.global_position + Vector3(0.0, 1.4, 0.0), "💫 سرگیجه (۳ ثانیه)", Color(1.0, 0.90, 0.32), true)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact", -1.5, 0.72)
	hit_camera_shake.emit(0.42)
	set_locked_enemy_target(tgt, true)
	combat_feedback.emit("⚡ برخورد رعدآسا! %s برای ۳ ثانیه دچار سرگیجه شد!" % tgt.enemy_name_fa)


func _trigger_warrior_faravahar_covenant(spec: Dictionary) -> void:
	if _ab3_cd > 0.0:
		combat_feedback.emit("پیمان فروهر در حال بازیابی است (%.1f ثانیه)" % _ab3_cd)
		return
	var cost: float = float(spec.get("cost", 20))
	if cost > 0.01 and not _spend_combat_resource(cost):
		combat_feedback.emit("نفس کافی برای پیمان فروهر نداری!")
		return
	_ab3_cd = float(spec.get("cooldown", 30.0))
	_gcd_rem = 0.35
	_combat_timer = maxf(_combat_timer, 5.0)
	_faravahar_duration = maxf(0.5, float(spec.get("ward_sec", 10.0)))
	_faravahar_timer = _faravahar_duration
	_faravahar_resist_pct = clampf(float(spec.get("resist_pct", 0.70)), 0.0, 0.95)
	var rtypes: Array = spec.get("resist_types", ["physical", "fire", "frost", "shadow", "nature"]) as Array
	_faravahar_resist_types = rtypes.duplicate()
	_faravahar_heal_acc = 0.0
	var max_hp_now: float = float(SSNEPlayerState.max_hp) if SSNEPlayerState != null else 100.0
	_faravahar_heal_rate = (max_hp_now * float(spec.get("heal_pct", 0.40))) / _faravahar_duration
	_faravahar_raise_timer = 2.4
	_faravahar_ring_t = 0.0
	_faravahar_ring_grabbed = false
	if _faravahar_root != null and is_instance_valid(_faravahar_root):
		_faravahar_root.visible = true
		if _faravahar_emblem != null:
			_faravahar_emblem.visible = true
			_faravahar_emblem.scale = Vector3.ONE * 0.2
		if _faravahar_ring != null:
			_faravahar_ring.visible = true
			_faravahar_ring.position = Vector3(0.0, 2.85, 0.0)
			_faravahar_ring.scale = Vector3.ONE * 0.55
		if _faravahar_ward_ring != null:
			_faravahar_ward_ring.visible = true
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_burst", -2.5, 0.86)
	if get_parent() != null:
		SSNE3DCombatVFX.spawn_seal_shockwave(get_parent() as Node3D, global_position, 2.4)
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position + Vector3(0.0, 1.5, 0.0), "✦ پیمان فروهر — ۴۰٪ درمان و ۷۰٪ مقاومت", Color(1.0, 0.88, 0.42), true)
	combat_feedback.emit("✦ پیمان فروهر فعال شد! ۴۰٪ درمان در ۱۰ ثانیه و ۷۰٪ مقاومت در برابر آسیب‌ها.")
	yellow_abilities_changed.emit(get_yellow_abilities_state())


func _seven_lines_spawn_enemy_overlay(en: SSNE3DEnemy) -> Node3D:
	var root := Node3D.new()
	root.name = "SevenLinesMarks"
	en.add_child(root)
	root.top_level = true
	root.global_position = en.global_position + Vector3(0.0, 3.05, 0.0)
	root.scale = Vector3(1.0, 1.0, 1.0)
	var quads: Array = []
	var req: int = _seven_lines_marks_required
	for i in range(req):
		var q := MeshInstance3D.new()
		q.name = "NameLine%d" % (i + 1)
		var qm := QuadMesh.new()
		qm.size = Vector2(0.060, 0.27)
		q.mesh = qm
		q.position = Vector3((float(i) - float(req - 1) * 0.5) * 0.135, 0.0, 0.0)
		q.scale = Vector3.ONE
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(1.0, 0.76, 0.26, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.60, 0.14)
		mat.emission_energy_multiplier = 1.25
		q.material_override = mat
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		root.add_child(q)
		quads.append(q)
	root.set_meta("quads", quads)
	return root


func _seven_lines_clear_marks() -> void:
	for k in _seven_lines_marks.keys():
		var e: Dictionary = _seven_lines_marks[k] as Dictionary
		var rt: Variant = e.get("root")
		if is_instance_valid(rt):
			(rt as Node).queue_free()
	_seven_lines_marks.clear()


func _seven_lines_update_stroke_visuals(lit: int, pulse: float) -> void:
	for i in range(_seven_lines_strokes.size()):
		var sm: MeshInstance3D = _seven_lines_strokes[i] as MeshInstance3D
		if sm == null:
			continue
		var smat: StandardMaterial3D = sm.material_override as StandardMaterial3D
		if smat == null:
			continue
		if i < lit or pulse > 0.0:
			smat.albedo_color = Color(1.0, 0.78, 0.28, 0.98)
			smat.emission_energy_multiplier = (2.4 + 1.4 * maxf(0.0, pulse)) * (1.0 + 0.10 * sin(_t * 9.0 + float(i)))
		else:
			smat.albedo_color = Color(0.16, 0.11, 0.04, 0.58)
			smat.emission_energy_multiplier = 0.05


func _seven_lines_on_weapon_hit(en: SSNE3DEnemy) -> void:
	if _seven_lines_timer <= 0.0:
		return
	if not is_instance_valid(en):
		return
	if en.hp <= 0 or en._state == SSNE3DEnemy.State.DEAD:
		return
	var diff: Vector3 = en.global_position - global_position
	diff.y = 0.0
	if diff.length() > _seven_lines_radius + 0.35:
		return
	var eid: int = en.get_instance_id()
	var entry: Dictionary = {}
	if _seven_lines_marks.has(eid):
		entry = _seven_lines_marks[eid] as Dictionary
		var en_old: Variant = entry.get("en")
		var root_old: Variant = entry.get("root")
		if not is_instance_valid(en_old) or not is_instance_valid(root_old):
			_seven_lines_marks.erase(eid)
			entry = {}
	if entry.is_empty():
		var root: Node3D = _seven_lines_spawn_enemy_overlay(en)
		entry = {"en": en, "marks": 0, "root": root}
		_seven_lines_marks[eid] = entry
	entry["marks"] = int(entry["marks"]) + 1
	var marks: int = int(entry["marks"])
	var mark_root: Node3D = entry["root"] as Node3D
	var quads: Array = mark_root.get_meta("quads", []) as Array
	if marks - 1 >= 0 and marks - 1 < quads.size():
		var q: MeshInstance3D = quads[marks - 1] as MeshInstance3D
		if q != null:
			q.visible = true
			q.scale = Vector3(1.9, 1.9, 1.0)
			var tw := q.create_tween()
			tw.tween_property(q, "scale", Vector3.ONE, 0.17).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			var qmat := q.material_override as StandardMaterial3D
			if qmat != null:
				qmat.albedo_color = Color(1.0, 0.88, 0.46, 1.0)
	if marks >= _seven_lines_marks_required:
		entry["marks"] = 0
		for qv in quads:
			var q2 := qv as MeshInstance3D
			if q2 != null:
				q2.visible = false
		_seven_lines_complete(en)


func _seven_lines_complete(en: SSNE3DEnemy) -> void:
	if not is_instance_valid(en) or en.hp <= 0 or en._state == SSNE3DEnemy.State.DEAD:
		return
	var prof: Dictionary = _get_wow_combat_profile()
	var wtype: String = get_equipped_weapon_type()
	var has_weapon: bool = not wtype.is_empty()
	var race_mult: float = float(CLASS_CATALOG.get_race(player_race_id).get("atk_mult", 1.0))
	var wbase: float = float(prof.get("weapon_base_dmg", 14.0))
	var ap: float = float(prof.get("attack_power", 30.0)) * race_mult
	var dmg: int = maxi(8, int(round((wbase * 1.15 + ap * 0.22) * _seven_lines_dmg_mult)))
	var diff: Vector3 = en.global_position - global_position
	diff.y = 0.0
	if diff.length() > 0.05:
		diff = diff.normalized()
	else:
		diff = Vector3.FORWARD
	en.take_damage(dmg, diff * 1.15, true, wtype if has_weapon else "hammer")
	if en.hp > 0 and en._state != SSNE3DEnemy.State.DEAD:
		en.apply_status("stunned", _seven_lines_stun_sec, 0.0)
	_dps_events.append({"t": _t, "dmg": dmg})
	_live_dps = WoWMath.compute_rolling_dps(_dps_events, _t, 6.0)
	_combat_timer = maxf(_combat_timer, 5.0)
	_seven_lines_pulse_timer = 0.60
	_spawn_ground_impact_ring(en.global_position, Color(1.0, 0.86, 0.34, 0.95), 0.40, 2.8, 0.38)
	if get_parent() != null:
		SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, en.global_position + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.86, 0.36), 4.2)
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, en.global_position + Vector3(0.0, 3.55, 0.0), "✦ هفت‌خط کامل! %d" % dmg, Color(1.0, 0.92, 0.52), true)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp", -2.2, 1.05)
	hit_camera_shake.emit(0.40)
	set_locked_enemy_target(en, true)
	combat_feedback.emit("✦ هفت‌خط نام‌ها کامل شد! %s ۲ ثانیه میخ شد و %d آسیب دید." % [en.enemy_name_fa, dmg])


func _seven_lines_on_player_hurt() -> void:
	if _seven_lines_timer <= 0.0 or _seven_lines_extend_sec <= 0.0:
		return
	var before: float = _seven_lines_timer
	_seven_lines_timer = minf(_seven_lines_max_duration, _seven_lines_timer + _seven_lines_extend_sec)
	if _seven_lines_timer > before + 0.01:
		_seven_lines_extend_flash = 0.6
		_spawn_ground_impact_ring(global_position, Color(1.0, 0.86, 0.34, 0.85), 0.5, 2.6, 0.3)
		if get_parent() != null:
			SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position + Vector3(0.0, 1.75, 0.0), "✦ +۱ ثانیه هفت‌خط", Color(1.0, 0.88, 0.40), false)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("ui_click", -4.0, 1.35)


func _build_execute_slash(world_pos: Vector3, dir: Vector3, wounded: bool) -> void:
	if get_parent() == null:
		return
	var parent := get_parent() as Node3D
	var root := Node3D.new()
	root.name = "ExecuteSlashArc"
	parent.add_child(root)
	root.global_position = world_pos
	var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null:
		root.rotation.y = atan2(cam.global_position.x - root.global_position.x, cam.global_position.z - root.global_position.z)
	else:
		root.rotation.y = atan2(dir.x, dir.z)
	var arc_r: float = 1.12
	var col: Color = Color(1.0, 0.24, 0.20, 1.0) if wounded else Color(1.0, 0.58, 0.16, 1.0)
	var emi: Color = Color(1.0, 0.12, 0.10) if wounded else Color(1.0, 0.42, 0.08)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = emi
	mat.emission_energy_multiplier = 3.0
	for i in range(13):
		var t: float = float(i) / 12.0
		var ang: float = lerpf(-1.22, 1.22, t)
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.13, 0.82, 0.10)
		seg.mesh = bm
		seg.material_override = mat
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.position = Vector3(cos(ang) * arc_r, 0.1 + sin(ang) * arc_r, 0.0)
		seg.rotation.z = ang + PI * 0.5
		root.add_child(seg)
	root.scale = Vector3(1.45, 1.45, 1.0)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(0.55, 0.55, 1.0), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "position:y", root.position.y - 0.55, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)


func _trigger_warrior_execute(spec: Dictionary) -> void:
	if _ab5_cd > 0.0:
		combat_feedback.emit("ضربه نهایی در حال بازیابی است (%.1f ثانیه)" % _ab5_cd)
		return
	var prof: Dictionary = _get_wow_combat_profile()
	var reach: float = maxf(float(prof.get("reach", 2.4)) + 0.9, float(spec.get("range_max", 3.8)))
	var tgt: SSNE3DEnemy = _locked_target if (is_instance_valid(_locked_target) and _locked_target.hp > 0 and _locked_target._state != SSNE3DEnemy.State.DEAD) else null
	if tgt != null:
		var d_t: float = Vector2(tgt.global_position.x - global_position.x, tgt.global_position.z - global_position.z).length()
		if d_t > reach:
			tgt = null
	if tgt == null:
		tgt = _find_best_auto_attack_target(reach)
	if tgt == null:
		combat_feedback.emit("دشمنی در برد ضربه نهایی نیست!")
		return
	var cost: float = float(spec.get("cost", 30))
	if cost > 0.01 and not _spend_combat_resource(cost):
		combat_feedback.emit("نفس کافی برای ضربه نهایی نداری! (نیاز: %d)" % int(cost))
		return
	var threshold: float = clampf(float(spec.get("wounded_threshold", 0.35)), 0.0, 0.9)
	var hp_ratio: float = float(tgt.hp) / float(maxi(1, tgt.max_hp))
	var wounded: bool = hp_ratio <= threshold
	var mult: float = float(spec.get("execute_dmg_mult", 4.2)) if wounded else float(spec.get("dmg_mult", 2.0))
	var wtype: String = str(prof.get("weapon_type", ""))
	var has_weapon: bool = not wtype.is_empty()
	var race_mult: float = float(CLASS_CATALOG.get_race(player_race_id).get("atk_mult", 1.0))
	var wbase: float = float(prof.get("weapon_base_dmg", 14.0))
	var ap: float = float(prof.get("attack_power", 30.0)) * race_mult
	var dmg: int = maxi(8, int(round((wbase * 1.15 + ap * 0.22) * mult)))
	var diff: Vector3 = tgt.global_position - global_position
	diff.y = 0.0
	if diff.length() > 0.05:
		diff = diff.normalized()
		_update_facing_from_screen_dir(_world_dir_to_screen_2d(diff))
	else:
		diff = Vector3.FORWARD
	_locked_target = tgt
	_auto_attack_active = true
	_combat_timer = maxf(_combat_timer, 5.0)
	_gcd_total = 0.4
	_gcd_rem = 0.4
	_ab5_cd = float(spec.get("cooldown", 12.0))
	_execute_pose_timer = 0.66
	tgt.take_damage(dmg, diff * 1.6, wounded, wtype if has_weapon else "hammer")
	var killed: bool = tgt.hp <= 0 or tgt._state == SSNE3DEnemy.State.DEAD
	_dps_events.append({"t": _t, "dmg": dmg})
	_live_dps = WoWMath.compute_rolling_dps(_dps_events, _t, 6.0)
	var refunded: int = 0
	if killed and bool(spec.get("kill_reset_cooldown", true)):
		_ab5_cd = 0.0
		var refund: float = cost * clampf(float(spec.get("kill_refund_pct", 0.5)), 0.0, 1.0)
		if refund > 0.01:
			_add_combat_resource(refund, false)
			refunded = int(round(refund))
	var hit_wpos: Vector3 = tgt.global_position + Vector3(0.0, 1.15, 0.0)
	_build_execute_slash(hit_wpos, diff, wounded)
	_spawn_ground_impact_ring(tgt.global_position, Color(1.0, 0.34, 0.26, 0.92) if wounded else Color(1.0, 0.68, 0.28, 0.9), 0.45, 3.2 if wounded else 2.6, 0.40)
	if get_parent() != null:
		var par := get_parent() as Node3D
		SSNE3DCombatVFX.spawn_hit_burst(par, hit_wpos, Color(1.0, 0.28, 0.24) if wounded else Color(1.0, 0.66, 0.28), 5.4 if wounded else 3.8)
		var float_txt: String = ("💀 اجرای نهایی! %d" % dmg) if wounded else ("💀 ضربه نهایی! %d" % dmg)
		SSNE3DCombatVFX.spawn_floating_damage(par, tgt.global_position + Vector3(0.0, 3.45, 0.0), float_txt, Color(1.0, 0.86, 0.36), true)
		if killed and refunded > 0:
			SSNE3DCombatVFX.spawn_floating_damage(par, global_position + Vector3(0.0, 2.05, 0.0), "♻ ضربه نهایی آماده شد +%d نفس" % refunded, Color(0.62, 1.0, 0.72), true)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_burst", -3.0, 0.72 if wounded else 0.9)
		SSNEAudio.play_sfx("seal_stamp", -1.8, 0.86)
		SSNEAudio.play_sfx("hit_impact", -1.4, 0.7)
	hit_camera_shake.emit(0.58 if wounded else 0.40)
	set_locked_enemy_target(tgt, true)
	if killed:
		if refunded > 0:
			combat_feedback.emit("💀 ضربه نهایی! %s از پا درآمد — مهارت فوراً آماده شد و %d نفس برگشت." % [tgt.enemy_name_fa, refunded])
		else:
			combat_feedback.emit("💀 ضربه نهایی! %s از پا درآمد." % tgt.enemy_name_fa)
	elif wounded:
		combat_feedback.emit("💀 اجرای نهایی! %s برای %d آسیب دید (زیر ۳۵٪ جان)." % [tgt.enemy_name_fa, dmg])
	else:
		combat_feedback.emit("💀 ضربه نهایی %s را برای %d آسیب زد." % [tgt.enemy_name_fa, dmg])
	yellow_abilities_changed.emit(get_yellow_abilities_state())


func _trigger_warrior_seven_lines(spec: Dictionary) -> void:
	if _ab4_cd > 0.0:
		combat_feedback.emit("هفت‌خط نام‌ها در حال بازیابی است (%.1f ثانیه)" % _ab4_cd)
		return
	var cost: float = float(spec.get("cost", 25))
	if cost > 0.01 and not _spend_combat_resource(cost):
		combat_feedback.emit("نفس کافی برای هفت‌خط نام‌ها نداری!")
		return
	_ab4_cd = float(spec.get("cooldown", 14.0))
	_gcd_rem = 0.45
	_combat_timer = maxf(_combat_timer, 5.0)
	_seven_lines_duration = maxf(1.0, float(spec.get("line_sec", 6.0)))
	_seven_lines_timer = _seven_lines_duration
	_seven_lines_max_duration = maxf(_seven_lines_duration, float(spec.get("line_max_sec", 12.0)))
	_seven_lines_extend_sec = maxf(0.0, float(spec.get("line_extend_sec", 1.0)))
	_seven_lines_marks_required = clampi(int(spec.get("marks_required", 7)), 3, 7)
	_seven_lines_stun_sec = maxf(0.0, float(spec.get("stun_sec", 2.0)))
	_seven_lines_dmg_mult = maxf(0.1, float(spec.get("dmg_mult", 1.5)))
	_seven_lines_radius = maxf(1.5, float(spec.get("ring_radius", 5.6)))
	_seven_lines_slam_timer = 0.58
	_seven_lines_pulse_timer = 0.55
	_seven_lines_extend_flash = 0.0
	_seven_lines_age = 0.0
	_seven_lines_clear_marks()
	if _seven_lines_root != null and is_instance_valid(_seven_lines_root):
		_seven_lines_root.visible = true
		_seven_lines_root.scale = Vector3(0.35, 1.0, 0.35)
	if _seven_lines_sparks != null:
		_seven_lines_sparks.emitting = true
		_seven_lines_sparks.restart()
	_seven_lines_update_stroke_visuals(0, 1.0)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_burst", -2.8, 0.78)
		SSNEAudio.play_sfx("hit_impact", -3.5, 0.58)
	_spawn_ground_impact_ring(global_position, Color(1.0, 0.84, 0.30, 0.92), 0.45, 5.0, 0.55)
	if get_parent() != null:
		SSNE3DCombatVFX.spawn_seal_shockwave(get_parent() as Node3D, global_position, 2.8)
		SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position + Vector3(0.0, 1.55, 0.0), "✦ هفت‌خط نام‌ها", Color(1.0, 0.88, 0.44), true)
	hit_camera_shake.emit(0.34)
	combat_feedback.emit("✦ هفت‌خط نام‌ها روی خاک نقش بست! با ضربه‌هایت هفت خط را کامل کن.")
	yellow_abilities_changed.emit(get_yellow_abilities_state())


func _step_seven_lines_runtime(delta: float) -> void:
	if _seven_lines_slam_timer > 0.0:
		_seven_lines_slam_timer = maxf(0.0, _seven_lines_slam_timer - delta)
	if _seven_lines_extend_flash > 0.0:
		_seven_lines_extend_flash = maxf(0.0, _seven_lines_extend_flash - delta)
	if _seven_lines_pulse_timer > 0.0:
		_seven_lines_pulse_timer = maxf(0.0, _seven_lines_pulse_timer - delta)
	if _seven_lines_timer <= 0.0:
		if _seven_lines_root != null and is_instance_valid(_seven_lines_root) and _seven_lines_root.visible:
			_seven_lines_root.visible = false
			if _seven_lines_sparks != null:
				_seven_lines_sparks.emitting = false
			if _seven_lines_light != null:
				_seven_lines_light.light_energy = 0.0
			_seven_lines_clear_marks()
		return
	_seven_lines_timer = maxf(0.0, _seven_lines_timer - delta)
	_seven_lines_age += delta
	var stale: Array = []
	for k in _seven_lines_marks.keys():
		var e: Dictionary = _seven_lines_marks[k] as Dictionary
		var en: Variant = e.get("en")
		var rt: Variant = e.get("root")
		if not is_instance_valid(en) or not is_instance_valid(rt):
			stale.append(k)
			continue
		var en_obj: SSNE3DEnemy = en as SSNE3DEnemy
		if en_obj.hp <= 0 or en_obj._state == SSNE3DEnemy.State.DEAD:
			stale.append(k)
			continue
		var rt_node: Node3D = rt as Node3D
		if rt_node != null and rt_node.top_level:
			rt_node.global_position = en_obj.global_position + Vector3(0.0, 3.05, 0.0)
			var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
			if cam != null:
				rt_node.rotation.y = atan2(cam.global_position.x - rt_node.global_position.x, cam.global_position.z - rt_node.global_position.z)
	for k in stale:
		var e2: Dictionary = _seven_lines_marks[k] as Dictionary
		var rt2: Variant = e2.get("root")
		if is_instance_valid(rt2):
			(rt2 as Node).queue_free()
		_seven_lines_marks.erase(k)
	if _seven_lines_timer <= 0.0:
		if get_parent() != null:
			SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position + Vector3(0.0, 1.6, 0.0), "✦ حلقه هفت‌خط خاموش شد", Color(0.86, 0.78, 0.56), false)
		if _seven_lines_root != null and is_instance_valid(_seven_lines_root):
			_seven_lines_root.visible = false
		if _seven_lines_sparks != null:
			_seven_lines_sparks.emitting = false
		if _seven_lines_light != null:
			_seven_lines_light.light_energy = 0.0
		_seven_lines_clear_marks()
		return
	if _seven_lines_root != null and is_instance_valid(_seven_lines_root):
		_seven_lines_root.visible = true
		var f_fade: float = clampf(_seven_lines_timer / 0.65, 0.0, 1.0)
		var intro: float = clampf(_seven_lines_age / 0.32, 0.0, 1.0)
		var ease_i: float = 1.0 - pow(1.0 - intro, 3.0)
		var sc: float = lerpf(0.35, 1.0, ease_i) * (1.0 + 0.018 * sin(_t * 4.6) + 0.05 * _seven_lines_pulse_timer)
		_seven_lines_root.scale = Vector3(sc, 1.0, sc)
		if _seven_lines_ring != null:
			_seven_lines_ring.rotation.y += delta * (0.35 + 1.6 * _seven_lines_pulse_timer)
			_seven_lines_ring.transparency = 1.0 - f_fade
		if _seven_lines_inner != null:
			_seven_lines_inner.rotation.y -= delta * 0.8
			_seven_lines_inner.transparency = 1.0 - f_fade
		var lit: int = 0
		for k in _seven_lines_marks.keys():
			var e3: Dictionary = _seven_lines_marks[k] as Dictionary
			lit = maxi(lit, int(e3.get("marks", 0)))
		_seven_lines_update_stroke_visuals(lit, clampf(_seven_lines_pulse_timer / 0.55, 0.0, 1.0) + clampf(_seven_lines_extend_flash / 0.6, 0.0, 1.0) * 0.5)
		for i in range(_seven_lines_strokes.size()):
			var sm: MeshInstance3D = _seven_lines_strokes[i] as MeshInstance3D
			if sm != null:
				sm.transparency = 1.0 - f_fade
		if _seven_lines_sparks != null:
			_seven_lines_sparks.emitting = true
			_seven_lines_sparks.transparency = 1.0 - f_fade
		if _seven_lines_light != null:
			var le: float = 1.5 + 0.3 * sin(_t * 5.5) + 2.4 * _seven_lines_pulse_timer + 0.8 * _seven_lines_extend_flash
			_seven_lines_light.light_energy = le * f_fade


func _step_class_abilities_runtime(delta: float) -> void:
	if _execute_pose_timer > 0.0:
		_execute_pose_timer = maxf(0.0, _execute_pose_timer - delta)
	# Step Furious Flurry rapid weapon strikes (3..5 hits)
	if _flurry_hits_remaining > 0:
		if _is_dying:
			_flurry_hits_remaining = 0
		else:
			_flurry_tick_timer -= delta
			if _flurry_tick_timer <= 0.0:
				_flurry_hits_remaining -= 1
				_flurry_tick_timer = _flurry_interval
				_execute_single_flurry_strike()

	# Step Visual Rage / Anger State (Crimson Aura Ring + Fiery Sparks + Empowered Scale Pulse)
	if _rage_aura_timer > 0.0:
		_rage_aura_timer = maxf(0.0, _rage_aura_timer - delta)
		if _rage_aura_ring != null and is_instance_valid(_rage_aura_ring):
			_rage_aura_ring.visible = true
			var rp: float = 1.0 + 0.14 * sin(_t * 18.0)
			_rage_aura_ring.scale = Vector3(rp, 0.11, rp)
		if _rage_sparks != null and is_instance_valid(_rage_sparks):
			_rage_sparks.emitting = true
		if _lowpoly_rig != null and is_instance_valid(_lowpoly_rig):
			var sc_pulse: float = 1.06 + 0.025 * sin(_t * 16.0)
			_lowpoly_rig.scale = Vector3.ONE * sc_pulse
	else:
		if _rage_aura_ring != null and is_instance_valid(_rage_aura_ring) and _rage_aura_ring.visible:
			_rage_aura_ring.visible = false
		if _rage_sparks != null and is_instance_valid(_rage_sparks) and _rage_sparks.emitting:
			_rage_sparks.emitting = false
		if _lowpoly_rig != null and is_instance_valid(_lowpoly_rig) and _lowpoly_rig.scale != Vector3.ONE:
			_lowpoly_rig.scale = _lowpoly_rig.scale.lerp(Vector3.ONE, minf(1.0, delta * 8.0))

	# Step Faravahar Covenant: emblem over head, ring lowered into the raised hand, heal-over-time & ward
	if _faravahar_raise_timer > 0.0:
		_faravahar_raise_timer = maxf(0.0, _faravahar_raise_timer - delta)
	if _faravahar_timer > 0.0:
		_faravahar_timer = maxf(0.0, _faravahar_timer - delta)
		var f_elapsed: float = _faravahar_duration - _faravahar_timer
		# Heal 40% of max health smoothly over the ward duration
		if SSNEPlayerState != null and SSNEPlayerState.hp < SSNEPlayerState.max_hp and _faravahar_heal_rate > 0.0:
			_faravahar_heal_acc += _faravahar_heal_rate * delta
			var heal_i: int = int(_faravahar_heal_acc)
			if heal_i > 0:
				_faravahar_heal_acc -= float(heal_i)
				SSNEPlayerState.heal(heal_i)
		_faravahar_ring_t += delta
		if _faravahar_root != null and is_instance_valid(_faravahar_root):
			_faravahar_root.visible = true
			var f_fade: float = clampf(_faravahar_timer / 0.6, 0.0, 1.0)
			if _faravahar_emblem != null:
				var app: float = clampf(f_elapsed / 0.28, 0.0, 1.0)
				_faravahar_emblem.visible = true
				_faravahar_emblem.scale = Vector3.ONE * (0.35 + 0.65 * app) * (1.0 + 0.03 * sin(_t * 4.2))
				_faravahar_emblem.position = Vector3(0.0, 3.15 + 0.06 * sin(_t * 2.4), 0.0)
				_faravahar_emblem.transparency = 1.0 - f_fade
			if _faravahar_ring != null:
				if f_elapsed < 0.85:
					_faravahar_ring.visible = true
					var k: float = clampf((f_elapsed - 0.12) / 0.52, 0.0, 1.0)
					var e: float = k * k * (3.0 - 2.0 * k)
					_faravahar_ring.position = Vector3(lerpf(0.0, 0.34, e), lerpf(2.85, 2.18, e), lerpf(0.0, 0.12, e))
					_faravahar_ring.scale = Vector3.ONE * lerpf(0.55, 1.0, e) * (1.0 + 0.06 * sin(_t * 14.0))
					_faravahar_ring.rotation_degrees = Vector3(90.0, _t * 140.0, 0.0)
				else:
					_faravahar_ring.visible = false
					if not _faravahar_ring_grabbed:
						_faravahar_ring_grabbed = true
						if get_parent() != null:
							SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 1.9, 0.0), Color(1.0, 0.86, 0.36), 3.2)
						if SSNEAudio != null:
							SSNEAudio.play_sfx("seal_stamp", -3.0, 1.15)
			if _faravahar_ward_ring != null:
				_faravahar_ward_ring.visible = true
				var wp: float = 1.0 + 0.06 * sin(_t * 5.2)
				_faravahar_ward_ring.scale = Vector3(wp, 0.12, wp)
				_faravahar_ward_ring.transparency = 1.0 - f_fade
			if _faravahar_sparks != null:
				_faravahar_sparks.emitting = true
				_faravahar_sparks.transparency = 1.0 - f_fade
			if _faravahar_light != null:
				_faravahar_light.visible = true
				_faravahar_light.light_energy = (2.2 + 0.35 * sin(_t * 6.0)) * f_fade
	else:
		if _faravahar_root != null and is_instance_valid(_faravahar_root) and _faravahar_root.visible:
			_faravahar_root.visible = false
			if _faravahar_sparks != null:
				_faravahar_sparks.emitting = false
			if _faravahar_ring != null:
				_faravahar_ring.visible = false
	_step_seven_lines_runtime(delta)


func get_active_tactical_buff_fa() -> String:
	var parts: Array[String] = []
	if _counter_ready_timer > 0.05:
		parts.append("⚡ آماده ضدحمله (+۲۵٪) %.1fث" % _counter_ready_timer)
	if _rage_aura_timer > 0.05:
		parts.append("🔥 هاله خشم سلحشور %.1fث" % _rage_aura_timer)
	if _faravahar_timer > 0.05:
		parts.append("✦ پیمان فروهر (۷۰٪ مقاومت) %.1fث" % _faravahar_timer)
	if _seven_lines_timer > 0.05:
		parts.append("✦ هفت‌خط نام‌ها %.1fث" % _seven_lines_timer)
	return "  •  ".join(parts)


# ==============================================================================
# 3D COMBAT SHOCKWAVE RINGS & LIVE TARGET GROUND RETICLE (OPENGLES 3.0 SAFE)
# ==============================================================================
func _spawn_ground_impact_ring(wpos: Vector3, col: Color, start_r: float = 0.5, end_r: float = 3.0, dur: float = 0.32) -> void:
	if get_parent() == null:
		return
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.78
	tm.outer_radius = 1.0
	tm.rings = 16
	tm.ring_segments = 6
	ring.mesh = tm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = mat
	get_parent().add_child(ring)
	ring.global_position = Vector3(wpos.x, 0.08, wpos.z)
	ring.scale = Vector3(start_r, 0.16, start_r)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(end_r, 0.06, end_r), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(ring.queue_free)


func _update_target_ground_ring(tgt: SSNE3DEnemy, is_interruptible: bool) -> void:
	if tgt == null or not is_instance_valid(tgt) or tgt.hp <= 0:
		if _target_ground_ring != null and is_instance_valid(_target_ground_ring):
			_target_ground_ring.visible = false
		return
	if _target_ground_ring == null or not is_instance_valid(_target_ground_ring):
		if get_parent() == null:
			return
		_target_ground_ring = MeshInstance3D.new()
		_target_ground_ring.name = "TargetGroundReticle3D"
		var tm := TorusMesh.new()
		tm.inner_radius = 0.86
		tm.outer_radius = 1.0
		tm.rings = 20
		tm.ring_segments = 6
		_target_ground_ring.mesh = tm
		_target_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_target_ground_ring_mat = StandardMaterial3D.new()
		_target_ground_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_target_ground_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_target_ground_ring_mat.albedo_color = Color(0.96, 0.34, 0.20, 0.86)
		_target_ground_ring.material_override = _target_ground_ring_mat
		get_parent().add_child(_target_ground_ring)
	_target_ground_ring.visible = true
	var pulse: float = 1.0 + 0.08 * sin(float(Time.get_ticks_msec()) * 0.008)
	var base_r: float = 1.25 if tgt.is_boss else 0.95
	_target_ground_ring.global_position = Vector3(tgt.global_position.x, 0.07, tgt.global_position.z)
	_target_ground_ring.scale = Vector3(base_r * pulse, 0.14, base_r * pulse)
	if _target_ground_ring_mat != null:
		if is_interruptible:
			# Bright pulsing electric turquoise when enemy cast can be interrupted!
			_target_ground_ring_mat.albedo_color = Color(0.22, 0.96, 1.0, 0.95)
		else:
			_target_ground_ring_mat.albedo_color = Color(0.98, 0.78, 0.24, 0.86) if tgt.is_boss else Color(0.96, 0.32, 0.18, 0.84)
