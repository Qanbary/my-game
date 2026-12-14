class_name SSNEFrontierRaiderAI
extends CharacterBody2D
## Coordinated Frontier Enemy AI for Chapter 6 (LOC-FRT-REDPASS):
## - ENY-FIC-002 (Unmarked Rider, AST-B1-043): Fast flanking skirmisher with short-bow arrows, Dust Gust VFX & pack alert.
## - ENY-FIC-005 (Frontier Hostile, AST-B1-047): Heavy spear-and-buckler vanguard with shield-brace damage reduction.

signal defeated(enemy_id: String, world_pos: Vector2)

enum State { PATROL, ALERT_ADVANCE, FLANK_OR_CHASE, ATTACK, HURT, DEAD }

@export var enemy_id: String = "ENY-FIC-005"
@export var is_rider: bool = false
@export var max_hp: int = 115
@export var move_speed: float = 132.0
@export var aggro_radius: float = 340.0
@export var attack_radius: float = 72.0
@export var attack_damage: int = 18
@export var attack_cooldown: float = 1.3

var current_hp: int = 115
var state: State = State.PATROL
var _home_pos: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _target_player: Node2D = null
var _attack_timer: float = 0.0
var _hurt_timer: float = 0.0
var _walk_phase: float = 0.0
var _alerted: bool = false
var _brace_active: bool = false

var _sprite: Sprite2D
var _hp_fill: ColorRect
var _dust_tex: Texture2D


var _m6_statuses: Dictionary = {}
var _m6_bleed_accum: float = 0.0
var _m17_outgoing_mult: float = 1.0
var _m17_move_mult: float = 1.0
var _m17_winding_up: bool = false
var _m17_boss_stun_cd: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("frontier_pack")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_dust_tex = load("res://assets/vfx/vfx_dust_gust_ast_b1_374.png")
	if is_rider:
		enemy_id = "ENY-FIC-002"
		max_hp = 92
		move_speed = 188.0
		aggro_radius = 400.0
		attack_radius = 230.0
		attack_damage = 16
		attack_cooldown = 1.45
	else:
		enemy_id = "ENY-FIC-005"
		max_hp = 128
		move_speed = 126.0
		aggro_radius = 320.0
		attack_radius = 74.0
		attack_damage = 21
		attack_cooldown = 1.35
	current_hp = max_hp
	_home_pos = global_position
	_pick_patrol_point()
	_build_visuals()


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex_path := "res://assets/enemies/eny_unmarked_rider_ast_b1_043.png" if is_rider else "res://assets/enemies/eny_frontier_hostile_ast_b1_047.png"
	_sprite.texture = load(tex_path)
	_sprite.scale = Vector2(0.68, 0.68) if is_rider else Vector2(0.66, 0.66)
	_sprite.offset = Vector2(0, -60)
	add_child(_sprite)

	var bg := ColorRect.new()
	bg.color = Color(0.14, 0.08, 0.08, 0.85)
	bg.position = Vector2(-28, -94)
	bg.size = Vector2(56, 7)
	add_child(bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.95, 0.56, 0.20, 1.0) if is_rider else Color(0.86, 0.20, 0.18, 1.0)
	_hp_fill.position = Vector2(-27, -93)
	_hp_fill.size = Vector2(54, 5)
	add_child(_hp_fill)

	var lbl := Label.new()
	lbl.text = "سوار بی‌نشان" if is_rider else "مهاجم مرزی"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.position = Vector2(-52, -114)
	lbl.size = Vector2(104, 18)
	add_child(lbl)


func receive_pack_alert(player_node: Node2D) -> void:
	if state == State.DEAD:
		return
	_alerted = true
	_target_player = player_node
	if state == State.PATROL:
		state = State.ALERT_ADVANCE


func _alert_nearby_pack() -> void:
	if _alerted:
		return
	_alerted = true
	if is_rider:
		_spawn_dust_fx(global_position)
	for ally in get_tree().get_nodes_in_group("frontier_pack"):
		if ally != self and is_instance_valid(ally) and ally.has_method("receive_pack_alert"):
			if global_position.distance_to((ally as Node2D).global_position) <= 440.0:
				ally.call("receive_pack_alert", _target_player)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_tick_m6_statuses(delta)
	if _m17_boss_stun_cd > 0.0:
		_m17_boss_stun_cd = maxf(0.0, _m17_boss_stun_cd - delta)
	if _m6_statuses.has("STUN") or _m17_winding_up:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	if _attack_timer > 0.0:
		_attack_timer -= delta
	if state == State.HURT:
		_hurt_timer -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 900.0 * delta)
		if _m6_statuses.has("SLOW"):
			velocity *= 0.58
		move_and_slide()
		if _hurt_timer <= 0.0:
			_sprite.modulate = Color.WHITE
			state = State.FLANK_OR_CHASE
		return

	_find_player()
	var dist := INF
	if _target_player != null and is_instance_valid(_target_player):
		dist = global_position.distance_to(_target_player.global_position)

	var effective_aggro := aggro_radius * (1.8 if _alerted else 1.0)
	if dist <= attack_radius:
		state = State.ATTACK
		if is_rider and dist < 115.0:
			# Mounted skirmisher strafes and kites
			var away := (global_position - _target_player.global_position).normalized()
			var perp := Vector2(-away.y, away.x)
			velocity = (away * 0.6 + perp * 0.7).normalized() * (move_speed * 0.75)
		else:
			velocity = Vector2.ZERO
		if _attack_timer <= 0.0:
			_perform_attack()
	elif dist <= effective_aggro:
		_alert_nearby_pack()
		state = State.FLANK_OR_CHASE
		var dir := (_target_player.global_position - global_position).normalized()
		if is_rider:
			var flank := Vector2(-dir.y, dir.x) * 0.35
			velocity = (dir + flank).normalized() * move_speed
		else:
			_brace_active = dist < 160.0 and _attack_timer > 0.4
			velocity = dir * (move_speed * (0.78 if _brace_active else 1.0))
		_sprite.flip_h = velocity.x < 0.0
	else:
		state = State.PATROL
		_brace_active = false
		var to_pt := _patrol_target - global_position
		if to_pt.length() < 18.0:
			_pick_patrol_point()
		else:
			velocity = to_pt.normalized() * (move_speed * 0.52)
			_sprite.flip_h = velocity.x < 0.0

	velocity *= _m17_move_mult
	move_and_slide()
	if velocity.length() > 10.0:
		_walk_phase += delta * (12.0 if is_rider else 9.0)
		_sprite.position.y = -absf(sin(_walk_phase)) * (4.5 if is_rider else 3.0)
	else:
		_sprite.position.y = 0.0


func take_damage(amount: int, knockback_dir: Vector2) -> void:
	if state == State.DEAD:
		return
	if _m6_statuses.has("ARMOR_BREAK"):
		amount = int(roundf(float(amount) * 1.30))
	var final_dmg := int(roundf(float(amount) * 0.65)) if (_brace_active and not is_rider) else amount
	current_hp = maxi(0, current_hp - maxi(1, final_dmg))
	_hp_fill.size.x = 54.0 * (float(current_hp) / float(max_hp))
	_sprite.modulate = Color(1.0, 0.45, 0.45, 1.0)
	velocity = knockback_dir * (160.0 if _brace_active else 220.0)
	_alert_nearby_pack()
	if current_hp <= 0:
		_die()
	else:
		state = State.HURT
		_hurt_timer = 0.18


func _perform_attack() -> void:
	if _m17_winding_up or state == State.DEAD:
		return
	_m17_winding_up = true
	_attack_timer = attack_cooldown
	_sprite.modulate = Color(1.0, 0.78, 0.34, 1.0)
	if not is_rider:
		SSNEM17EnemyTactics.spawn_telegraph_ring(self, global_position, 76.0, 0.34, false)
	await get_tree().create_timer(0.34 if not is_rider else 0.22).timeout
	_m17_winding_up = false
	if not is_instance_valid(self) or state == State.DEAD or _m6_statuses.has("STUN") or state == State.HURT:
		return
	if is_rider and _target_player != null and is_instance_valid(_target_player):
		_fire_raider_arrow((_target_player.global_position - global_position).normalized())
	elif _target_player != null and is_instance_valid(_target_player) and global_position.distance_to(_target_player.global_position) <= attack_radius + 20.0:
		if _target_player.has_method("take_damage"):
			var final_dmg: int = maxi(1, int(roundf(float(attack_damage) * _m17_outgoing_mult)))
			_target_player.call("take_damage", final_dmg)
	if is_instance_valid(self) and state != State.DEAD:
		_sprite.modulate = Color.WHITE

func _fire_raider_arrow(dir: Vector2) -> void:
	var arrow := Area2D.new()
	arrow.global_position = global_position + Vector2(0, -28) + dir * 22.0
	arrow.collision_layer = 0
	arrow.collision_mask = 2

	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0
	col.shape = c
	arrow.add_child(col)

	var shaft := ColorRect.new()
	shaft.size = Vector2(18, 5)
	shaft.position = Vector2(-9, -2.5)
	shaft.rotation = dir.angle()
	shaft.color = Color(0.95, 0.78, 0.38, 1.0)
	arrow.add_child(shaft)

	get_parent().add_child(arrow)
	arrow.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.call("take_damage", attack_damage)
			if is_instance_valid(arrow):
				arrow.queue_free()
	)
	var tw := arrow.create_tween()
	tw.tween_property(arrow, "global_position", arrow.global_position + dir * 340.0, 0.65)
	tw.tween_callback(func() -> void:
		if is_instance_valid(arrow):
			arrow.queue_free()
	)


func _spawn_dust_fx(pos: Vector2) -> void:
	if _dust_tex == null:
		return
	var fx := Sprite2D.new()
	fx.texture = _dust_tex
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = pos + Vector2(0, -14)
	fx.scale = Vector2(0.45, 0.45)
	get_parent().add_child(fx)
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(1.25, 1.25), 0.35)
	tw.tween_property(fx, "modulate:a", 0.0, 0.38)
	tw.set_parallel(false)
	tw.tween_callback(fx.queue_free)


func _die() -> void:
	state = State.DEAD
	_spawn_dust_fx(global_position)
	SSNEPlayerState.add_xp(55 if is_rider else 60)
	SSNEPlayerState.add_siglos(22)
	SSNEQuestSystem.notify_enemy_defeated(enemy_id)
	defeated.emit(enemy_id, global_position)
	queue_free()


func _find_player() -> void:
	if _target_player != null and is_instance_valid(_target_player):
		return
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_target_player = players[0] as Node2D


func _pick_patrol_point() -> void:
	_patrol_target = _home_pos + Vector2(randf_range(-100.0, 100.0), randf_range(-75.0, 75.0))

# --- M6 TACTICAL STATUS EFFECTS (BLEED / SLOW / ARMOR_BREAK / STAGGERED) ---

func apply_status_effect(status_id: String, duration: float) -> void:
	if state == State.DEAD:
		return
	var res: Dictionary = SSNEM17EnemyTactics.apply_unified_status(_m6_statuses, status_id, duration, false, _m17_boss_stun_cd)
	_m17_boss_stun_cd = float(res.get("boss_stun_cd", _m17_boss_stun_cd))
	if not bool(res.get("applied", false)):
		return
	var applied_dur: float = float(res.get("duration", duration))
	if status_id == "STAGGERED" or status_id == "STUN":
		_hurt_timer = maxf(_hurt_timer, minf(applied_dur, 1.0))
		state = State.HURT
	if _sprite != null:
		_sprite.modulate = SSNEM17EnemyTactics.get_status_tint(_m6_statuses)


func _tick_m6_statuses(delta: float) -> void:
	var tick: Dictionary = SSNEM17EnemyTactics.tick_unified_statuses(_m6_statuses, _m6_bleed_accum, delta)
	_m6_bleed_accum = float(tick.get("dot_accum", 0.0))
	_m17_outgoing_mult = float(tick.get("outgoing_damage_mult", 1.0))
	_m17_move_mult = float(tick.get("move_speed_mult", 1.0))
	SSNEM17EnemyTactics.update_status_badge(self, _m6_statuses, -132.0)
	var dot_dmg: int = int(tick.get("dot_damage", 0))
	if dot_dmg > 0 and state != State.DEAD:
		take_damage(dot_dmg, Vector2.ZERO)
