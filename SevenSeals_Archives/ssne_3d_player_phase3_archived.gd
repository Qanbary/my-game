class_name SSNE3DPlayer
extends CharacterBody3D
## Seven Seals — Phase 3: High-Craft 3D Diablo-Isometric Pixel-Art Player Controller
## - Detailed Persian warrior sprite (player_traveler_b1.png) + contact shadow + warm lantern light
## - Real 3D melee combat hitbox + 20% critical strikes + dynamic blade flash light
## - 3D Ancient Seal Shockwave AoE ability (trigger_seal_burst) with cooldown & dynamic glow
## - Dodge i-frames, damage intake, knockback & automatic sanctuary revival

signal nearby_interactable_changed(action_key: String, display_label: String)
signal combat_feedback(message: String)
signal hit_camera_shake(intensity: float)
signal seal_cooldown_changed(remaining: float, total: float)

const HERO_TEX_PATH: String = "res://assets/characters/player_traveler_b1.png"
const MOVE_SPEED: float = 7.6
const DODGE_SPEED: float = 16.4
const GRAVITY: float = 24.0
const CAMERA_YAW_DEG: float = 32.0
const SEAL_COOLDOWN_SEC: float = 4.5

var joystick_input: Vector2 = Vector2.ZERO
var facing_right: bool = true
var interactables: Array = []
var active_interact_key: String = ""
var active_interact_label: String = ""
var sanctuary_spawn_pos: Vector3 = Vector3(0.0, 0.25, 3.0)

var _sprite: Sprite3D = null
var _lantern: OmniLight3D = null
var _combat_flash: OmniLight3D = null
var _slash_mesh: MeshInstance3D = null
var _walk_t: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.ZERO
var _knockback_vel: Vector3 = Vector3.ZERO
var _attack_cd: float = 0.0
var _seal_cd: float = 0.0
var _hurt_iframes: float = 0.0
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("player")
	_rng.randomize()
	_build_visual_rig()


func _build_visual_rig() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.55
	col.shape = cap
	col.position = Vector3(0.0, 0.80, 0.0)
	add_child(col)

	# Grounded contact shadow disc
	var sh := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.56
	sc.bottom_radius = 0.56
	sc.height = 0.02
	sc.radial_segments = 14
	sh.mesh = sc
	sh.position = Vector3(0.0, 0.03, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.01, 0.01, 0.02, 0.48)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = smat
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sh)

	# High-craft Persian Hero Sprite3D
	_sprite = Sprite3D.new()
	_sprite.name = "HeroSprite3D"
	if ResourceLoader.exists(HERO_TEX_PATH):
		_sprite.texture = load(HERO_TEX_PATH) as Texture2D
	_sprite.pixel_size = 0.0195
	_sprite.centered = true
	_sprite.position = Vector3(0.0, 1.15, 0.0)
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
	_combat_flash.omni_range = 8.5
	_combat_flash.omni_attenuation = 1.5
	_combat_flash.shadow_enabled = false
	add_child(_combat_flash)

	# 3D Slash Arc Feedback Mesh
	_slash_mesh = MeshInstance3D.new()
	var sm := TorusMesh.new()
	sm.inner_radius = 0.92
	sm.outer_radius = 1.38
	_slash_mesh.mesh = sm
	_slash_mesh.scale = Vector3(1.15, 0.14, 1.15)
	_slash_mesh.position = Vector3(0.0, 0.95, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.78, 0.34, 0.88)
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
	return _dodge_timer > 0.0 or _hurt_iframes > 0.0


func trigger_attack() -> void:
	if _attack_cd > 0.0:
		return
	_attack_cd = 0.30
	if SSNEAudio != null:
		SSNEAudio.play_sfx("melee_slash", -4.0)

	# Dynamic blade light flash
	if _combat_flash != null:
		_combat_flash.light_color = Color(1.0, 0.68, 0.24)
		_combat_flash.light_energy = 2.6
		var ltw := create_tween()
		ltw.tween_property(_combat_flash, "light_energy", 0.0, 0.16)

	if _slash_mesh != null:
		_slash_mesh.visible = true
		_slash_mesh.rotation.y = 0.0 if facing_right else PI
		var tw := create_tween()
		tw.tween_property(_slash_mesh, "rotation:y", _slash_mesh.rotation.y + 2.8, 0.15)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_slash_mesh):
				_slash_mesh.visible = false
		)

	# Real 3D Melee Hit Detection against nearby enemies
	var base_dmg: int = SSNEPlayerState.get_effective_melee_damage(24) if SSNEPlayerState != null else 24
	var hits: int = 0
	var any_crit: bool = false
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		var en: SSNE3DEnemy = node as SSNE3DEnemy
		if en == null or en.hp <= 0:
			continue
		var diff: Vector3 = en.global_position - global_position
		diff.y = 0.0
		if diff.length() <= 3.55:
			var is_crit: bool = _rng.randf() < 0.22
			var dmg: int = int(round(float(base_dmg) * (1.55 if is_crit else 1.0)))
			en.take_damage(dmg, diff, is_crit)
			hits += 1
			if is_crit:
				any_crit = true

	if hits > 0:
		combat_feedback.emit("ضربه بحرانی شمشیر!" if any_crit else "ضربه دقیق به دشمن!")
	else:
		combat_feedback.emit("ضربه شمشیر هخامنشی!")


func trigger_seal_burst() -> void:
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

	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp", -1.5)

	SSNE3DCombatVFX.spawn_seal_shockwave(get_parent() as Node3D, global_position, 5.4)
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
		if diff.length() <= 5.4:
			en.take_damage(seal_dmg, diff * 1.6, true)
			hits += 1

	if hits > 0:
		combat_feedback.emit("موج مُهر آتش %d دشمن را در هم کوبید!" % hits)
	else:
		combat_feedback.emit("موج مُهر آتش آزاد شد!")


func trigger_dodge() -> void:
	if _dodge_timer > 0.0:
		return
	if SSNEPlayerState != null and SSNEPlayerState.stamina < 10.0:
		return
	if SSNEPlayerState != null:
		SSNEPlayerState.consume_stamina(10.0)
	_dodge_timer = 0.24
	var dir_2d: Vector2 = _get_combined_input()
	if dir_2d.length() < 0.1:
		dir_2d = Vector2(1.0 if facing_right else -1.0, 0.0)
	_dodge_dir = _screen_dir_to_world_3d(dir_2d.normalized())
	combat_feedback.emit("جاخالی سریع!")


func take_player_hit(damage: int, from_pos: Vector3) -> void:
	if is_invulnerable():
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
		_sprite.modulate = Color(2.0, 0.45, 0.45, 1.0)
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.20)

	if SSNEPlayerState != null and SSNEPlayerState.hp <= 0:
		SSNEPlayerState.heal(SSNEPlayerState.max_hp)
		global_position = sanctuary_spawn_pos
		_knockback_vel = Vector3.ZERO
		SSNE3DCombatVFX.spawn_seal_shockwave(get_parent() as Node3D, sanctuary_spawn_pos, 3.6)
		combat_feedback.emit("پناهگاه سنگ سیاه تو را به میدان بازگرداند!")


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


func _physics_process(delta: float) -> void:
	_t += delta
	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)
	if _hurt_iframes > 0.0:
		_hurt_iframes = maxf(0.0, _hurt_iframes - delta)
	if _seal_cd > 0.0:
		_seal_cd = maxf(0.0, _seal_cd - delta)
		seal_cooldown_changed.emit(_seal_cd, SEAL_COOLDOWN_SEC)

	if SSNEPlayerState != null:
		SSNEPlayerState.regenerate_stamina(delta, 18.0)

	if _lantern != null:
		_lantern.light_energy = 1.72 + 0.14 * sin(_t * 7.8) + 0.08 * cos(_t * 14.1)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)

	if _dodge_timer > 0.0:
		_dodge_timer = maxf(0.0, _dodge_timer - delta)
		velocity.x = _dodge_dir.x * DODGE_SPEED
		velocity.z = _dodge_dir.z * DODGE_SPEED
	else:
		var inp: Vector2 = _get_combined_input()
		if inp.length() > 0.05:
			var move_vec: Vector3 = _screen_dir_to_world_3d(inp)
			velocity.x = move_vec.x * MOVE_SPEED * inp.length() + _knockback_vel.x
			velocity.z = move_vec.z * MOVE_SPEED * inp.length() + _knockback_vel.z
			if absf(inp.x) > 0.1:
				facing_right = inp.x > 0.0
			_walk_t += delta * 11.5
		else:
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta) + _knockback_vel.x
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta) + _knockback_vel.z
			_walk_t = 0.0

	move_and_slide()

	if _sprite != null:
		_sprite.flip_h = not facing_right
		var bob: float = absf(sin(_walk_t)) * 0.11 if _walk_t > 0.0 else sin(_t * 2.4) * 0.025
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
