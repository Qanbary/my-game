class_name SSNE3DPlayer
extends CharacterBody3D
## Seven Seals — Phase 6: Studio-Grade 128x128 Pixel-Art 3D Diablo Player Controller
## - 8x8 (64-frame) 128x128 layered pixel-art sprite sheet (player_traveler_sheet_128.png)
## - Variable frame-duration timing ("animating on ones and twos") for weighty, responsive motion
## - 3-Hit Melee Combo State Machine (Horizontal Slash -> Upward Cross-Slash -> Heavy Cleave Finisher)
## - Input buffering, frame-accurate impact hits on Smear Frame (F2), combat micro-lunge & Hitstop
## - Dodge Dash with 3D translucent lapis-gold phantom afterimages & i-frames
## - Ancient Seal of Fire Burst cast animation, Hurt recoil, and dramatic Death fall + sanctuary revival

signal nearby_interactable_changed(action_key: String, display_label: String)
signal combat_feedback(message: String)
signal hit_camera_shake(intensity: float)
signal seal_cooldown_changed(remaining: float, total: float)

const HERO_SHEET_PATH: String = "res://assets/characters/player_traveler_sheet_128.png"
const HERO_FALLBACK_PATH: String = "res://assets/characters/player_traveler_b1.png"
const SHEET_COLS: int = 8
const SHEET_ROWS: int = 8

const MOVE_SPEED: float = 7.6
const DODGE_SPEED: float = 16.8
const GRAVITY: float = 24.0
const CAMERA_YAW_DEG: float = 32.0
const SEAL_COOLDOWN_SEC: float = 4.5
const COMBO_WINDOW_SEC: float = 0.78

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

# Variable per-frame durations in seconds (hand-tuned: slow anticipation, blazing smear, weighty follow-through)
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
var interactables: Array = []
var active_interact_key: String = ""
var active_interact_label: String = ""
var sanctuary_spawn_pos: Vector3 = Vector3(0.0, 0.25, 3.0)

var _sprite: Sprite3D = null
var _shadow_disc: MeshInstance3D = null
var _lantern: OmniLight3D = null
var _combat_flash: OmniLight3D = null
var _slash_mesh: MeshInstance3D = null
var _sheet_loaded: bool = false

var _anim_state: int = AnimState.IDLE
var _anim_frame_idx: int = 0
var _anim_timer: float = 0.0
var _hitstop_timer: float = 0.0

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
	_enter_state(AnimState.IDLE, true)


func _build_visual_rig() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.55
	col.shape = cap
	col.position = Vector3(0.0, 0.80, 0.0)
	add_child(col)

	# Grounded contact shadow disc (pulses subtly with footsteps & dodge)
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

	# Studio 128x128 Animated Persian Hero Sprite3D
	_sprite = Sprite3D.new()
	_sprite.name = "HeroSprite3D"
	if ResourceLoader.exists(HERO_SHEET_PATH):
		_sprite.texture = load(HERO_SHEET_PATH) as Texture2D
		_sprite.hframes = SHEET_COLS
		_sprite.vframes = SHEET_ROWS
		_sprite.pixel_size = 0.0228
		_sprite.position = Vector3(0.0, 1.24, 0.0)
		_sheet_loaded = true
	elif ResourceLoader.exists(HERO_FALLBACK_PATH):
		_sprite.texture = load(HERO_FALLBACK_PATH) as Texture2D
		_sprite.pixel_size = 0.0195
		_sprite.position = Vector3(0.0, 1.15, 0.0)
		_sheet_loaded = false
	_sprite.centered = true
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.shaded = true
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_sprite)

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

	# 3D Grounded Slash Arc Feedback Mesh (complements the 2D pixel smear arc in 3D space)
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


func set_joystick_input(raw_dir: Vector2, _snapped: Vector2, strength: float) -> void:
	joystick_input = raw_dir * strength


func is_invulnerable() -> bool:
	return _dodge_timer > 0.0 or _hurt_iframes > 0.0 or _is_dying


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
	if _sprite == null or not _sheet_loaded:
		return
	var spec: Dictionary = ANIM_SPECS.get(_anim_state, ANIM_SPECS[AnimState.IDLE])
	var row: int = int(spec["row"])
	var start_col: int = int(spec["start_col"])
	var col: int = clampi(start_col + _anim_frame_idx, 0, SHEET_COLS - 1)
	_sprite.frame_coords = Vector2i(col, row)


func trigger_attack() -> void:
	if _is_dying or _anim_state == AnimState.SEAL_CAST:
		return
	# Input buffer: if currently swinging, queue the next combo hit seamlessly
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

	# Face toward joystick input if player is aiming
	var inp: Vector2 = _get_combined_input()
	if absf(inp.x) > 0.12:
		facing_right = inp.x > 0.0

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

	# Forward combat micro-lunge in facing direction
	var lunge_dir_2d := Vector2(1.0 if facing_right else -1.0, 0.0)
	if inp.length() > 0.15:
		lunge_dir_2d = inp.normalized()
	var lunge_strength: float = 6.2 if _combo_step == 3 else 4.2
	_lunge_vel = _screen_dir_to_world_3d(lunge_dir_2d) * lunge_strength


func _execute_melee_impact_frame() -> void:
	if _attack_hit_fired:
		return
	_attack_hit_fired = true

	var is_finisher: bool = (_anim_state == AnimState.ATTACK_3)
	var is_combo_2: bool = (_anim_state == AnimState.ATTACK_2)

	if SSNEAudio != null:
		SSNEAudio.play_sfx("melee_slash", -2.5 if is_finisher else -4.0)

	# Dynamic blade flash light synced with pixel smear frame
	if _combat_flash != null:
		_combat_flash.light_color = Color(1.0, 0.42, 0.16) if is_finisher else Color(1.0, 0.72, 0.28)
		_combat_flash.light_energy = 3.8 if is_finisher else 2.6
		var ltw := create_tween()
		ltw.tween_property(_combat_flash, "light_energy", 0.0, 0.18)

	# 3D ground slash arc synced with smear
	if _slash_mesh != null:
		_slash_mesh.visible = true
		var s_scale: float = 1.48 if is_finisher else 1.18
		_slash_mesh.scale = Vector3(s_scale, 0.14, s_scale)
		_slash_mesh.rotation.y = 0.0 if facing_right else PI
		var tw := create_tween()
		var sweep: float = 4.2 if is_finisher else 2.8
		tw.tween_property(_slash_mesh, "rotation:y", _slash_mesh.rotation.y + sweep, 0.15)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_slash_mesh):
				_slash_mesh.visible = false
		)

	# Real 3D Melee Hit Detection with combo scaling
	var base_dmg: int = SSNEPlayerState.get_effective_melee_damage(24) if SSNEPlayerState != null else 24
	var combo_mult: float = 1.50 if is_finisher else (1.15 if is_combo_2 else 1.0)
	var hit_radius: float = 4.35 if is_finisher else 3.65
	var crit_chance: float = 0.40 if is_finisher else 0.22

	var hits: int = 0
	var any_crit: bool = false
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		var en: SSNE3DEnemy = node as SSNE3DEnemy
		if en == null or en.hp <= 0:
			continue
		var diff: Vector3 = en.global_position - global_position
		diff.y = 0.0
		if diff.length() <= hit_radius:
			var is_crit: bool = _rng.randf() < crit_chance
			var dmg: int = int(round(float(base_dmg) * combo_mult * (1.55 if is_crit else 1.0)))
			en.take_damage(dmg, diff * (1.45 if is_finisher else 1.0), is_crit)
			hits += 1
			if is_crit:
				any_crit = true

	if hits > 0:
		# Crunchy Hitstop freeze-frame on contact!
		_hitstop_timer = 0.072 if (any_crit or is_finisher) else 0.042
		if is_finisher:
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
		if is_finisher:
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
		_combat_flash.light_color = Color(1.0, 0.54, 0.16)
		_combat_flash.light_energy = 4.6
		var ltw := create_tween()
		ltw.tween_property(_combat_flash, "light_energy", 0.0, 0.35)

	SSNE3DCombatVFX.spawn_seal_shockwave(get_parent() as Node3D, global_position, 5.6)
	hit_camera_shake.emit(0.45)

	var base_dmg: int = SSNEPlayerState.get_effective_melee_damage(30) if SSNEPlayerState != null else 30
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
		dir_2d = Vector2(1.0 if facing_right else -1.0, 0.0)
	if absf(dir_2d.x) > 0.1:
		facing_right = dir_2d.x > 0.0
	_dodge_dir = _screen_dir_to_world_3d(dir_2d.normalized())
	_enter_state(AnimState.DODGE, true)
	combat_feedback.emit("جاخالی سریع!")


func _spawn_dodge_afterimage() -> void:
	if _sprite == null or _sprite.texture == null or get_parent() == null:
		return
	var ghost := Sprite3D.new()
	ghost.texture = _sprite.texture
	if _sheet_loaded:
		ghost.hframes = SHEET_COLS
		ghost.vframes = SHEET_ROWS
		ghost.frame_coords = _sprite.frame_coords
	ghost.pixel_size = _sprite.pixel_size
	ghost.centered = true
	ghost.flip_h = _sprite.flip_h
	ghost.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	ghost.shaded = false
	ghost.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.modulate = Color(0.52, 0.78, 1.18, 0.58)
	get_parent().add_child(ghost)
	ghost.global_position = _sprite.global_position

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

	if SSNEPlayerState != null:
		SSNEPlayerState.apply_damage(damage)

	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact", -2.0)

	SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 1.0, 0.0), Color(0.95, 0.14, 0.14), 3.0)
	SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, "-%d" % damage, Color(1.0, 0.28, 0.24), false)
	hit_camera_shake.emit(0.36)

	if _sprite != null:
		_sprite.modulate = Color(1.85, 0.55, 0.55, 1.0)
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.20)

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


func _step_animation(delta: float, is_moving: bool) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	# Check frame-accurate combat triggers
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
		# Subtle contact shadow pulse on Run foot-contact frames (F0 & F4)
		if _anim_state == AnimState.RUN and (_anim_frame_idx == 0 or _anim_frame_idx == 4) and _shadow_disc != null:
			_shadow_disc.scale = Vector3(1.10, 1.0, 1.10)
	else:
		if bool(spec["loop"]):
			_anim_frame_idx = 0
			_apply_sprite_frame()
		else:
			# Non-looping action finished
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
		# Allow subtle forward combat lunge while locked in swing/cast
		velocity.x = _lunge_vel.x + _knockback_vel.x
		velocity.z = _lunge_vel.z + _knockback_vel.z
	else:
		var inp: Vector2 = _get_combined_input()
		if inp.length() > 0.05:
			is_moving = true
			var move_vec: Vector3 = _screen_dir_to_world_3d(inp)
			velocity.x = move_vec.x * MOVE_SPEED * inp.length() + _knockback_vel.x
			velocity.z = move_vec.z * MOVE_SPEED * inp.length() + _knockback_vel.z
			if absf(inp.x) > 0.1:
				facing_right = inp.x > 0.0
			if _anim_state != AnimState.RUN:
				_enter_state(AnimState.RUN)
		else:
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta) + _knockback_vel.x
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta) + _knockback_vel.z
			if _anim_state == AnimState.RUN:
				_enter_state(AnimState.IDLE)

	move_and_slide()
	_step_animation(delta, is_moving)

	if _sprite != null:
		_sprite.flip_h = not facing_right
		# No artificial bobbing needed when 128px sheet is active (feet are pixel-locked to ground!)
		if not _sheet_loaded:
			var bob: float = absf(sin(_t * 11.5)) * 0.10 if is_moving else sin(_t * 2.4) * 0.025
			_sprite.position.y = 1.15 + bob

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
