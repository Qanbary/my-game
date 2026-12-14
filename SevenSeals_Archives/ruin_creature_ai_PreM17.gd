class_name SSNERuinCreatureAI
extends CharacterBody2D
## Ruin Enemy AI for ENY-FIC-003 (Ruin Creature Alpha — fast melee rusher, AST-B1-044)
## and ENY-FIC-004 (Ruin Creature Beta — ranged ash-bolt skirmisher, AST-B1-045).

signal defeated(enemy_id: String, world_pos: Vector2)

enum State { PATROL, CHASE, ATTACK, HURT, DEAD }

@export var enemy_id: String = "ENY-FIC-003"
@export var is_ranged: bool = false
@export var max_hp: int = 85
@export var move_speed: float = 152.0
@export var aggro_radius: float = 310.0
@export var attack_radius: float = 64.0
@export var attack_damage: int = 15
@export var attack_cooldown: float = 1.2

var current_hp: int = 85
var state: State = State.PATROL
var _home_pos: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _target_player: Node2D = null
var _attack_timer: float = 0.0
var _hurt_timer: float = 0.0
var _walk_phase: float = 0.0

var _sprite: Sprite2D
var _hp_fill: ColorRect


var _m6_statuses: Dictionary = {}
var _m6_bleed_accum: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if is_ranged:
		enemy_id = "ENY-FIC-004"
		max_hp = 72
		move_speed = 112.0
		attack_radius = 240.0
		attack_damage = 14
		attack_cooldown = 1.65
	current_hp = max_hp
	_home_pos = global_position
	_pick_patrol_point()
	_build_visuals()


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var path := "res://assets/enemies/eny_ruin_beta_ast_b1_045.png" if is_ranged else "res://assets/enemies/eny_ruin_alpha_ast_b1_044.png"
	_sprite.texture = load(path)
	_sprite.scale = Vector2(0.66, 0.66)
	_sprite.offset = Vector2(0, -56)
	add_child(_sprite)

	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.08, 0.12, 0.85)
	bg.position = Vector2(-26, -86)
	bg.size = Vector2(52, 7)
	add_child(bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.92, 0.42, 0.22, 1.0) if is_ranged else Color(0.86, 0.24, 0.20, 1.0)
	_hp_fill.position = Vector2(-25, -85)
	_hp_fill.size = Vector2(50, 5)
	add_child(_hp_fill)

	var lbl := Label.new()
	lbl.text = "خاکسترافکن ویرانه" if is_ranged else "جهنده ویرانه"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.position = Vector2(-54, -106)
	lbl.size = Vector2(108, 18)
	add_child(lbl)


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	_tick_m6_statuses(delta)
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
			state = State.CHASE
		return

	_find_player()
	var dist := INF
	if _target_player != null and is_instance_valid(_target_player):
		dist = global_position.distance_to(_target_player.global_position)

	if dist <= attack_radius:
		state = State.ATTACK
		if is_ranged and dist < 110.0:
			var away := (global_position - _target_player.global_position).normalized()
			velocity = away * (move_speed * 0.7)
		else:
			velocity = Vector2.ZERO
		if _attack_timer <= 0.0:
			_perform_attack()
	elif dist <= aggro_radius:
		state = State.CHASE
		var dir := (_target_player.global_position - global_position).normalized()
		velocity = dir * move_speed
		_sprite.flip_h = dir.x < 0.0
	else:
		state = State.PATROL
		var to_pt := _patrol_target - global_position
		if to_pt.length() < 16.0:
			_pick_patrol_point()
		else:
			velocity = to_pt.normalized() * (move_speed * 0.5)
			_sprite.flip_h = velocity.x < 0.0

	move_and_slide()
	if velocity.length() > 8.0:
		_walk_phase += delta * 10.0
		_sprite.position.y = -absf(sin(_walk_phase)) * 3.5
	else:
		_sprite.position.y = 0.0


func take_damage(amount: int, knockback_dir: Vector2) -> void:
	if state == State.DEAD:
		return
	if _m6_statuses.has("ARMOR_BREAK"):
		amount = int(roundf(float(amount) * 1.30))
	current_hp = maxi(0, current_hp - amount)
	_hp_fill.size.x = 50.0 * (float(current_hp) / float(max_hp))
	_sprite.modulate = Color(1.0, 0.45, 0.45, 1.0)
	velocity = knockback_dir * 210.0
	if current_hp <= 0:
		_die()
	else:
		state = State.HURT
		_hurt_timer = 0.20


func _perform_attack() -> void:
	_attack_timer = attack_cooldown
	_sprite.modulate = Color(1.0, 0.72, 0.35, 1.0)
	if is_ranged and _target_player != null:
		_fire_ash_bolt((_target_player.global_position - global_position).normalized())
	elif _target_player != null and _target_player.has_method("take_damage"):
		_target_player.call("take_damage", attack_damage)
	await get_tree().create_timer(0.16).timeout
	if is_instance_valid(self) and state != State.DEAD:
		_sprite.modulate = Color.WHITE


func _fire_ash_bolt(dir: Vector2) -> void:
	var bolt := Area2D.new()
	bolt.global_position = global_position + Vector2(0, -24) + dir * 20.0
	bolt.collision_layer = 0
	bolt.collision_mask = 2

	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0
	col.shape = c
	bolt.add_child(col)

	var orb := ColorRect.new()
	orb.size = Vector2(12, 12)
	orb.position = Vector2(-6, -6)
	orb.color = Color(0.96, 0.48, 0.18, 1.0)
	bolt.add_child(orb)

	get_parent().add_child(bolt)
	bolt.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.call("take_damage", attack_damage)
			if is_instance_valid(bolt):
				bolt.queue_free()
	)
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "global_position", bolt.global_position + dir * 320.0, 0.75)
	tw.tween_callback(func() -> void:
		if is_instance_valid(bolt):
			bolt.queue_free()
	)


func _die() -> void:
	state = State.DEAD
	SSNEPlayerState.add_xp(45)
	SSNEPlayerState.add_siglos(16)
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
	_patrol_target = _home_pos + Vector2(randf_range(-85.0, 85.0), randf_range(-65.0, 65.0))

# --- M6 TACTICAL STATUS EFFECTS (BLEED / SLOW / ARMOR_BREAK / STAGGERED) ---

func apply_status_effect(status_id: String, duration: float) -> void:
	_m6_statuses[status_id] = maxf(float(_m6_statuses.get(status_id, 0.0)), duration)
	if status_id == "STAGGERED" and state != State.DEAD:
		state = State.HURT
		_hurt_timer = maxf(_hurt_timer, duration * 0.75)
		if _sprite != null:
			_sprite.modulate = Color(1.0, 0.92, 0.42, 1.0)
	elif status_id == "ARMOR_BREAK" and _sprite != null:
		_sprite.modulate = Color(1.0, 0.62, 0.48, 1.0)


func _tick_m6_statuses(delta: float) -> void:
	if _m6_statuses.is_empty() or state == State.DEAD:
		return
	var done: Array[String] = []
	for sid in _m6_statuses.keys():
		_m6_statuses[sid] = float(_m6_statuses[sid]) - delta
		if float(_m6_statuses[sid]) <= 0.0:
			done.append(str(sid))
	if _m6_statuses.has("BLEED"):
		_m6_bleed_accum += delta
		if _m6_bleed_accum >= 1.2:
			_m6_bleed_accum = 0.0
			take_damage(6, Vector2.ZERO)
	for sid in done:
		_m6_statuses.erase(sid)
