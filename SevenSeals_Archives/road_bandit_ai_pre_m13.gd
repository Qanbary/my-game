class_name SSNERoadBanditAI
extends CharacterBody2D
## Real Enemy AI State Machine for ENY-FIC-001 (Road Bandit) with real pixel-art PNG sprite (AST-B1-042).

signal defeated(enemy_id: String, world_pos: Vector2)

enum State { IDLE, PATROL, CHASE, ATTACK, HURT, DEAD }

@export var enemy_id: String = "ENY-FIC-001"
@export var max_hp: int = 60
@export var move_speed: float = 128.0
@export var aggro_radius: float = 250.0
@export var attack_radius: float = 58.0
@export var attack_damage: int = 12
@export var attack_cooldown: float = 1.25

var current_hp: int = 60
var state: State = State.PATROL
var _home_pos: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _target_player: Node2D = null
var _attack_timer: float = 0.0
var _hurt_timer: float = 0.0
var _walk_phase: float = 0.0

var _sprite: Sprite2D
var _hp_bg: ColorRect
var _hp_fill: ColorRect
var _name_label: Label


var _m6_statuses: Dictionary = {}
var _m6_bleed_accum: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	current_hp = max_hp
	_home_pos = global_position
	_pick_patrol_point()
	_build_visuals()


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex: Texture2D = load("res://assets/enemies/eny_road_bandit_ast_b1_042.png")
	if tex != null:
		_sprite.texture = tex
	_sprite.scale = Vector2(0.62, 0.62)
	_sprite.offset = Vector2(0, -56)
	add_child(_sprite)

	_hp_bg = ColorRect.new()
	_hp_bg.color = Color(0.12, 0.08, 0.08, 0.85)
	_hp_bg.position = Vector2(-24, -84)
	_hp_bg.size = Vector2(48, 7)
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.84, 0.22, 0.18, 1.0)
	_hp_fill.position = Vector2(-23, -83)
	_hp_fill.size = Vector2(46, 5)
	add_child(_hp_fill)

	_name_label = Label.new()
	_name_label.text = "راهزن جاده"
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_font_size_override("font_size", 12)
	_name_label.position = Vector2(-44, -104)
	_name_label.size = Vector2(88, 18)
	add_child(_name_label)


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
	var dist_to_player := INF
	if _target_player != null and is_instance_valid(_target_player):
		dist_to_player = global_position.distance_to(_target_player.global_position)

	if dist_to_player <= attack_radius:
		state = State.ATTACK
		velocity = Vector2.ZERO
		if _attack_timer <= 0.0:
			_perform_attack()
	elif dist_to_player <= aggro_radius:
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
			velocity = to_pt.normalized() * (move_speed * 0.55)
			_sprite.flip_h = velocity.x < 0.0

	move_and_slide()
	if velocity.length() > 8.0:
		_walk_phase += delta * 9.0
		_sprite.position.y = -absf(sin(_walk_phase)) * 3.0
	else:
		_sprite.position.y = 0.0


func take_damage(amount: int, knockback_dir: Vector2) -> void:
	if state == State.DEAD:
		return
	if _m6_statuses.has("ARMOR_BREAK"):
		amount = int(roundf(float(amount) * 1.30))
	current_hp = maxi(0, current_hp - amount)
	_hp_fill.size.x = 46.0 * (float(current_hp) / float(max_hp))
	_sprite.modulate = Color(1.0, 0.45, 0.45, 1.0)
	velocity = knockback_dir * 220.0
	if current_hp <= 0:
		_die()
	else:
		state = State.HURT
		_hurt_timer = 0.22


func _perform_attack() -> void:
	_attack_timer = attack_cooldown
	_sprite.modulate = Color(1.0, 0.85, 0.45, 1.0)
	if _target_player != null and _target_player.has_method("take_damage"):
		_target_player.call("take_damage", attack_damage)
	await get_tree().create_timer(0.15).timeout
	if is_instance_valid(self) and state != State.DEAD:
		_sprite.modulate = Color.WHITE


func _die() -> void:
	state = State.DEAD
	SSNEPlayerState.add_xp(35)
	SSNEPlayerState.add_siglos(12)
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
	var offset := Vector2(randf_range(-90.0, 90.0), randf_range(-70.0, 70.0))
	_patrol_target = _home_pos + offset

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
