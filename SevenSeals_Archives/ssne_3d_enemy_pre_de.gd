class_name SSNE3DEnemy
extends CharacterBody3D
## Seven Seals — Phase 3 (Audited & Hardened): 3D Diablo-Isometric Pixel-Art Enemy Controller
## - High-craft Sprite3D shaded by real 3D lights + grounded contact shadow disc
## - AI states: PATROL -> CHASE -> WINDUP (crimson telegraph ring) -> ATTACK -> RECOVER -> DEAD
## - Overhead 3D dark-iron health bar (billboard_keep_scale + render_priority, zero z-fighting)

signal enemy_defeated(enemy_name: String, xp_reward: int, siglos_reward: int)
signal hit_camera_shake(intensity: float)

enum State { PATROL, CHASE, WINDUP, RECOVER, DEAD }

const GRAVITY: float = 24.0

var enemy_name_fa: String = "راهزن جاده شاهی"
var tex_path: String = "res://assets/enemies/eny_road_bandit_ast_b1_042.png"
var max_hp: int = 68
var hp: int = 68
var attack_damage: int = 12
var move_speed: float = 4.2
var aggro_radius: float = 9.5
var leash_radius: float = 15.0
var attack_range: float = 2.25
var xp_reward: int = 30
var siglos_reward: int = 14
var respawn_delay: float = 26.0
var sprite_pixel_size: float = 0.0195

var home_pos: Vector3 = Vector3.ZERO
var _state: int = State.PATROL
var _state_timer: float = 0.0
var _patrol_target: Vector3 = Vector3.ZERO
var _knockback_vel: Vector3 = Vector3.ZERO
var _walk_t: float = 0.0
var _t: float = 0.0
var _facing_right: bool = false
var _sprite_base_y: float = 1.15
var _rng := RandomNumberGenerator.new()

var _sprite: Sprite3D = null
var _shadow_disc: MeshInstance3D = null
var _telegraph_ring: MeshInstance3D = null
var _hp_root: Node3D = null
var _hp_fill: MeshInstance3D = null
var _name_lbl: Label3D = null
var _col_shape: CollisionShape3D = null


func _ready() -> void:
	add_to_group("enemies_3d")
	_rng.randomize()
	home_pos = global_position
	hp = max_hp
	_pick_patrol_target()
	_build_visual_rig()
	_update_hp_bar()


func _build_visual_rig() -> void:
	_col_shape = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44
	cap.height = 1.55
	_col_shape.shape = cap
	_col_shape.position = Vector3(0.0, 0.80, 0.0)
	add_child(_col_shape)

	# Contact Shadow Disc
	_shadow_disc = MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.58
	sc.bottom_radius = 0.58
	sc.height = 0.014
	sc.radial_segments = 14
	_shadow_disc.mesh = sc
	_shadow_disc.position = Vector3(0.0, 0.046, 0.0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.01, 0.01, 0.02, 0.50)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_disc.material_override = smat
	_shadow_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shadow_disc)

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

	# High-Craft 3D Pixel-Art Enemy Sprite
	_sprite = Sprite3D.new()
	if ResourceLoader.exists(tex_path):
		_sprite.texture = load(tex_path) as Texture2D
	_sprite.pixel_size = sprite_pixel_size
	_sprite.centered = true
	var tex_h: float = float(_sprite.texture.get_height()) if _sprite.texture != null else 128.0
	_sprite_base_y = (tex_h * 0.5 - 4.0) * sprite_pixel_size + 0.04
	_sprite.position = Vector3(0.0, _sprite_base_y, 0.0)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.shaded = true
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_sprite)

	# Overhead Dark-Iron HP Bar + Crimson Name Label (billboard_keep_scale enabled so bar scales properly!)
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
	_name_lbl.modulate = Color(0.98, 0.62, 0.48, 1.0)
	_name_lbl.outline_modulate = Color(0.04, 0.02, 0.03, 1.0)
	_name_lbl.pixel_size = 0.0076
	_hp_root.add_child(_name_lbl)


func _pick_patrol_target() -> void:
	var ang: float = _rng.randf_range(0.0, TAU)
	var dist: float = _rng.randf_range(1.6, 3.6)
	_patrol_target = home_pos + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)


func _get_player() -> SSNE3DPlayer:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0] as SSNE3DPlayer
	return null


func _physics_process(delta: float) -> void:
	_t += delta

	if _state == State.DEAD:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_respawn()
		return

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

	var dist_from_home: float = Vector2(global_position.x - home_pos.x, global_position.z - home_pos.z).length()
	var desired_vel := Vector3.ZERO

	if _state == State.PATROL:
		_telegraph_ring.visible = false
		if dist_to_player <= aggro_radius:
			_state = State.CHASE
		else:
			var to_patrol: Vector3 = _patrol_target - global_position
			to_patrol.y = 0.0
			if to_patrol.length() < 0.7:
				_state_timer -= delta
				if _state_timer <= 0.0:
					_pick_patrol_target()
					_state_timer = _rng.randf_range(1.4, 2.8)
			else:
				desired_vel = to_patrol.normalized() * (move_speed * 0.45)

	elif _state == State.CHASE:
		_telegraph_ring.visible = false
		if dist_to_player > aggro_radius * 1.45 or dist_from_home > leash_radius:
			_state = State.PATROL
			_patrol_target = home_pos
		elif dist_to_player <= attack_range:
			_state = State.WINDUP
			_state_timer = 0.46
			_telegraph_ring.visible = true
			if _sprite != null:
				_sprite.modulate = Color(1.25, 0.65, 0.55, 1.0)
		else:
			desired_vel = to_player.normalized() * move_speed

	elif _state == State.WINDUP:
		_state_timer -= delta
		var pulse: float = 1.0 + 0.14 * sin(_t * 28.0)
		_telegraph_ring.scale = Vector3(pulse, 0.10, pulse)
		if _state_timer <= 0.0:
			_telegraph_ring.visible = false
			if _sprite != null:
				_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
			if p != null and dist_to_player <= attack_range + 0.75:
				p.take_player_hit(attack_damage, global_position)
			_state = State.RECOVER
			_state_timer = 0.72

	elif _state == State.RECOVER:
		_state_timer -= delta
		if _state_timer <= 0.0:
			_state = State.CHASE if dist_to_player <= aggro_radius * 1.3 else State.PATROL

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)
	velocity.x = desired_vel.x + _knockback_vel.x
	velocity.z = desired_vel.z + _knockback_vel.z
	move_and_slide()

	if absf(velocity.x) > 0.25:
		_facing_right = velocity.x > 0.0
	if _sprite != null:
		_sprite.flip_h = not _facing_right
		var spd: float = Vector2(desired_vel.x, desired_vel.z).length()
		if spd > 0.3:
			_walk_t += delta * 10.0
			_sprite.position.y = _sprite_base_y + absf(sin(_walk_t)) * 0.09
		else:
			_sprite.position.y = _sprite_base_y + sin(_t * 2.8) * 0.02


func take_damage(amount: int, knockback_dir: Vector3, is_crit: bool = false) -> void:
	if _state == State.DEAD:
		return
	hp = maxi(0, hp - amount)
	_update_hp_bar()

	var kb_dir: Vector3 = Vector3(knockback_dir.x, 0.0, knockback_dir.z)
	if kb_dir.length() > 0.01:
		_knockback_vel = kb_dir.normalized() * (8.5 if is_crit else 6.0)

	if _state == State.PATROL:
		_state = State.CHASE

	if _sprite != null:
		_sprite.modulate = Color(2.4, 0.85, 0.65, 1.0)
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.16)

	var spark_col: Color = Color(1.0, 0.84, 0.26) if is_crit else Color(1.0, 0.34, 0.16)
	SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 1.05, 0.0), spark_col, 3.8 if is_crit else 2.8)
	var dmg_txt: String = "%d!" % amount if is_crit else str(amount)
	SSNE3DCombatVFX.spawn_floating_damage(get_parent() as Node3D, global_position, dmg_txt, Color(1.0, 0.86, 0.28) if is_crit else Color(0.98, 0.92, 0.84), is_crit)

	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact", -2.5 if is_crit else -4.5)
	hit_camera_shake.emit(0.32 if is_crit else 0.18)

	if hp <= 0:
		_die()


func _die() -> void:
	_state = State.DEAD
	_state_timer = respawn_delay
	_telegraph_ring.visible = false
	_hp_root.visible = false
	_shadow_disc.visible = false
	if _col_shape != null:
		_col_shape.disabled = true

	SSNE3DCombatVFX.spawn_hit_burst(get_parent() as Node3D, global_position + Vector3(0.0, 0.9, 0.0), Color(0.96, 0.22, 0.14), 4.2)
	SSNE3DCombatVFX.spawn_loot_drop(get_parent() as Node3D, global_position, siglos_reward, xp_reward)
	enemy_defeated.emit(enemy_name_fa, xp_reward, siglos_reward)

	if _sprite != null:
		var tw := create_tween()
		tw.tween_property(_sprite, "modulate:a", 0.0, 0.35)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_sprite):
				_sprite.visible = false
		)


func _respawn() -> void:
	global_position = home_pos
	hp = max_hp
	_state = State.PATROL
	_knockback_vel = Vector3.ZERO
	if _col_shape != null:
		_col_shape.disabled = false
	if _shadow_disc != null:
		_shadow_disc.visible = true
	if _hp_root != null:
		_hp_root.visible = true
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
