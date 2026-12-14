class_name SSNEFacelessGuardianBoss
extends CharacterBody2D
## Complete Multi-Phase Boss Encounter: ENY-BOSS-001 (Faceless Guardian, AST-B1-046).
## Phase 1 (>50% HP): Heavy basalt slam + directional ash lance.
## Phase 2 (<=50% HP): Faster pursuit + telegraphed radial Ash/Ember Shockwave (AST-B1-371).

signal boss_hp_changed(current_hp: int, max_hp: int, phase: int)
signal boss_defeated()

enum State { DORMANT, CHASE, SLAM, SHOCKWAVE, HURT, DEAD }

@export var enemy_id: String = "ENY-BOSS-001"
@export var max_hp: int = 340
@export var move_speed: float = 118.0
@export var aggro_radius: float = 420.0
@export var melee_radius: float = 84.0

var current_hp: int = 340
var phase: int = 1
var state: State = State.DORMANT
var _target_player: Node2D = null
var _attack_cd: float = 0.0
var _shockwave_cd: float = 4.0
var _hurt_timer: float = 0.0
var _walk_phase: float = 0.0

var _sprite: Sprite2D
var _vfx_tex: Texture2D


var _m6_statuses: Dictionary = {}
var _m6_bleed_accum: float = 0.0
var _boss_stun_cd: float = 0.0
var _punish_timer: float = 0.0
var _m17_outgoing_mult: float = 1.0
var _m17_move_mult: float = 1.0
var _is_winding_up: bool = false

func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	current_hp = max_hp
	_vfx_tex = load("res://assets/vfx/vfx_ash_burst_ast_b1_371.png")
	_build_visuals()
	boss_hp_changed.emit(current_hp, max_hp, phase)


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = load("res://assets/enemies/eny_faceless_guardian_ast_b1_046.png")
	_sprite.scale = Vector2(0.82, 0.82)
	_sprite.offset = Vector2(0, -78)
	add_child(_sprite)

	var lbl := Label.new()
	lbl.text = "نگهبان بی‌چهره (ENY-BOSS-001)"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.36, 1.0))
	lbl.position = Vector2(-105, -152)
	lbl.size = Vector2(210, 22)
	add_child(lbl)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_tick_m6_statuses(delta)
	if _boss_stun_cd > 0.0:
		_boss_stun_cd = maxf(0.0, _boss_stun_cd - delta)
	if _attack_cd > 0.0:
		_attack_cd -= delta
	if _shockwave_cd > 0.0:
		_shockwave_cd -= delta
	if _punish_timer > 0.0:
		_punish_timer -= delta
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if _m6_statuses.has("STUN") or _is_winding_up:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if state == State.HURT:
		_hurt_timer -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 950.0 * delta)
		if _m6_statuses.has("SLOW"):
			velocity *= 0.58
		move_and_slide()
		if _hurt_timer <= 0.0:
			_sprite.modulate = Color(1.0, 0.85, 0.75, 1.0) if phase == 2 else Color.WHITE
			state = State.CHASE
		return

	_find_player()
	if _target_player == null or not is_instance_valid(_target_player):
		return

	var dist := global_position.distance_to(_target_player.global_position)
	if state == State.DORMANT:
		if dist <= aggro_radius:
			state = State.CHASE
			boss_hp_changed.emit(current_hp, max_hp, phase)
		return

	if phase == 2 and _shockwave_cd <= 0.0 and dist <= 260.0:
		_perform_ash_shockwave()
		return

	if dist <= melee_radius:
		velocity = Vector2.ZERO
		if _attack_cd <= 0.0:
			_perform_basalt_slam()
	else:
		var spd: float = move_speed * (1.28 if phase == 2 else 1.0) * _m17_move_mult
		var dir := (_target_player.global_position - global_position).normalized()
		velocity = dir * spd
		_sprite.flip_h = dir.x < 0.0
		if _attack_cd <= 0.0 and dist > 150.0 and dist < 340.0:
			_perform_ash_lance(dir)

	move_and_slide()
	if velocity.length() > 8.0:
		_walk_phase += delta * 7.5
		_sprite.position.y = -absf(sin(_walk_phase)) * 4.0
	else:
		_sprite.position.y = 0.0


func take_damage(amount: int, knockback_dir: Vector2) -> void:
	if state == State.DEAD:
		return
	if _m6_statuses.has("ARMOR_BREAK"):
		amount = int(roundf(float(amount) * 1.30))
	if state == State.DORMANT:
		state = State.CHASE
	current_hp = maxi(0, current_hp - amount)
	if phase == 1 and current_hp <= int(max_hp * 0.5):
		phase = 2
		_shockwave_cd = 0.6
		_sprite.modulate = Color(1.0, 0.82, 0.68, 1.0)
	boss_hp_changed.emit(current_hp, max_hp, phase)
	_sprite.modulate = Color(1.0, 0.42, 0.42, 1.0)
	velocity = knockback_dir * 90.0
	if current_hp <= 0:
		_die()
	else:
		state = State.HURT
		_hurt_timer = 0.14


func _perform_basalt_slam() -> void:
	if _is_winding_up or state == State.DEAD:
		return
	_is_winding_up = true
	state = State.SLAM
	_attack_cd = 1.45 if phase == 1 else 1.15
	_sprite.modulate = Color(1.0, 0.68, 0.24, 1.0)
	var windup: float = 0.42 if phase == 1 else 0.36
	SSNEM17EnemyTactics.spawn_telegraph_ring(self, global_position, melee_radius + 22.0, windup, true)
	await get_tree().create_timer(windup).timeout
	if not is_instance_valid(self) or state == State.DEAD:
		_is_winding_up = false
		return
	if not _m6_statuses.has("STUN"):
		var base_slam: int = 20 if phase == 1 else 26
		var final_dmg: int = maxi(1, int(roundf(float(base_slam) * _m17_outgoing_mult)))
		if _target_player != null and is_instance_valid(_target_player) and global_position.distance_to(_target_player.global_position) <= melee_radius + 24.0:
			if _target_player.has_method("take_damage"):
				_target_player.call("take_damage", final_dmg)
		_spawn_burst_fx(global_position + Vector2(0, -16), 1.15)
	_is_winding_up = false
	_punish_timer = 1.65
	state = State.CHASE
	_sprite.modulate = Color(0.82, 0.92, 1.0, 1.0) if phase == 2 else Color.WHITE


func _perform_ash_lance(dir: Vector2) -> void:
	_attack_cd = 2.1 if phase == 1 else 1.6
	var proj := Area2D.new()
	proj.global_position = global_position + Vector2(0, -32) + dir * 28.0
	proj.collision_layer = 0
	proj.collision_mask = 2

	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 15.0
	col.shape = c
	proj.add_child(col)

	var spr := Sprite2D.new()
	spr.texture = _vfx_tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.45, 0.45)
	proj.add_child(spr)

	get_parent().add_child(proj)
	proj.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.call("take_damage", 18)
			if is_instance_valid(proj):
				proj.queue_free()
	)
	var tw := proj.create_tween()
	tw.tween_property(proj, "global_position", proj.global_position + dir * 360.0, 0.78)
	tw.tween_callback(func() -> void:
		if is_instance_valid(proj):
			proj.queue_free()
	)


func _perform_ash_shockwave() -> void:
	state = State.SHOCKWAVE
	_shockwave_cd = 5.2
	_attack_cd = 1.5
	velocity = Vector2.ZERO
	# Brief visual telegraph
	_sprite.modulate = Color(1.0, 0.45, 0.15, 1.0)
	await get_tree().create_timer(0.45).timeout
	if not is_instance_valid(self) or state == State.DEAD:
		return
	_spawn_burst_fx(global_position + Vector2(0, -18), 2.4)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact")
	if _target_player != null and is_instance_valid(_target_player):
		if global_position.distance_to(_target_player.global_position) <= 175.0 and _target_player.has_method("take_damage"):
			_target_player.call("take_damage", 28)
	_sprite.modulate = Color(1.0, 0.85, 0.75, 1.0)
	state = State.CHASE


func _spawn_burst_fx(pos: Vector2, target_scale: float) -> void:
	if _vfx_tex == null:
		return
	var fx := Sprite2D.new()
	fx.texture = _vfx_tex
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = pos
	fx.scale = Vector2(0.3, 0.3)
	get_parent().add_child(fx)
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(target_scale, target_scale), 0.36)
	tw.tween_property(fx, "modulate:a", 0.0, 0.38)
	tw.set_parallel(false)
	tw.tween_callback(fx.queue_free)


func _die() -> void:
	state = State.DEAD
	_spawn_burst_fx(global_position + Vector2(0, -24), 2.8)
	boss_hp_changed.emit(0, max_hp, phase)
	SSNEQuestSystem.notify_enemy_defeated(enemy_id)
	boss_defeated.emit()
	queue_free()


func _find_player() -> void:
	if _target_player != null and is_instance_valid(_target_player):
		return
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_target_player = players[0] as Node2D

# --- M6 TACTICAL STATUS EFFECTS (BLEED / SLOW / ARMOR_BREAK / STAGGERED) ---

func apply_status_effect(status_id: String, duration: float) -> void:
	if state == State.DEAD:
		return
	var res: Dictionary = SSNEM17EnemyTactics.apply_unified_status(_m6_statuses, status_id, duration, true, _boss_stun_cd)
	_boss_stun_cd = float(res.get("boss_stun_cd", _boss_stun_cd))
	if not bool(res.get("applied", false)):
		return
	var applied_dur: float = float(res.get("duration", duration))
	if status_id == "STAGGERED" or status_id == "STUN":
		_hurt_timer = maxf(_hurt_timer, minf(applied_dur, 0.95))
		state = State.HURT
	if _sprite != null:
		_sprite.modulate = SSNEM17EnemyTactics.get_status_tint(_m6_statuses)


func _tick_m6_statuses(delta: float) -> void:
	var tick: Dictionary = SSNEM17EnemyTactics.tick_unified_statuses(_m6_statuses, _m6_bleed_accum, delta)
	_m6_bleed_accum = float(tick.get("dot_accum", 0.0))
	_m17_outgoing_mult = float(tick.get("outgoing_damage_mult", 1.0))
	_m17_move_mult = float(tick.get("move_speed_mult", 1.0))
	SSNEM17EnemyTactics.update_status_badge(self, _m6_statuses, -172.0)
	var dot_dmg: int = int(tick.get("dot_damage", 0))
	if dot_dmg > 0 and state != State.DEAD:
		take_damage(dot_dmg, Vector2.ZERO)
