class_name SSNEWesternVanguardAI
extends CharacterBody2D
## Macedonian-era Western Vanguard & Book I Finale Boss AI (Milestone 4 — Chapters 7 & 8).
## Visually and tactically distinct from Achaemenid Persian units (AST-B1-098):
## - Normal mode (ENY-MAC-VANGUARD): Phalanx sarissa long-reach thrust & disciplined bronze shield stance.
## - Boss mode (ENY-BOSS-002, Western Siege Commander): Multi-phase encounter with ground telegraph ring (AST-B1-376).

signal defeated(enemy_id: String, world_pos: Vector2)

enum State { PATROL, ADVANCE, TELEGRAPH, ATTACK, HURT, DEAD }

@export var enemy_id: String = "ENY-MAC-VANGUARD"
@export var is_boss: bool = false
@export var max_hp: int = 135
@export var move_speed: float = 122.0
@export var aggro_radius: float = 360.0
@export var attack_radius: float = 98.0
@export var attack_damage: int = 22
@export var attack_cooldown: float = 1.45

var current_hp: int = 135
var state: State = State.PATROL
var _home_pos: Vector2 = Vector2.ZERO
var _patrol_target: Vector2 = Vector2.ZERO
var _target_player: Node2D = null
var _attack_timer: float = 0.0
var _hurt_timer: float = 0.0
var _telegraph_timer: float = 0.0
var _telegraph_pos: Vector2 = Vector2.ZERO
var _telegraph_sprite: Sprite2D = null
var _walk_phase: float = 0.0
var _phase_two: bool = false

var _sprite: Sprite2D
var _hp_fill: ColorRect
var _telegraph_tex: Texture2D


var _m6_statuses: Dictionary = {}
var _m6_bleed_accum: float = 0.0
var _m17_outgoing_mult: float = 1.0
var _m17_move_mult: float = 1.0
var _m17_winding_up: bool = false
var _m17_boss_stun_cd: float = 0.0

func _ready() -> void:
	add_to_group("enemies")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_telegraph_tex = load("res://assets/vfx/vfx_boss_telegraph_ast_b1_376.png")
	if is_boss:
		enemy_id = "ENY-BOSS-002"
		max_hp = 340
		move_speed = 134.0
		aggro_radius = 480.0
		attack_radius = 112.0
		attack_damage = 26
		attack_cooldown = 1.55
	else:
		enemy_id = "ENY-MAC-VANGUARD"
		max_hp = 135
		move_speed = 122.0
		aggro_radius = 350.0
		attack_radius = 96.0
		attack_damage = 20
		attack_cooldown = 1.40
	current_hp = max_hp
	_home_pos = global_position
	_pick_patrol_point()
	_build_visuals()


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = load("res://assets/enemies/eny_western_vanguard_ast_b1_098.png")
	_sprite.scale = Vector2(0.88, 0.88) if is_boss else Vector2(0.68, 0.68)
	_sprite.offset = Vector2(0, -64)
	if is_boss:
		_sprite.modulate = Color(1.0, 0.92, 0.86, 1.0)
	add_child(_sprite)

	var bar_w := 88.0 if is_boss else 56.0
	var bg := ColorRect.new()
	bg.color = Color(0.14, 0.07, 0.07, 0.88)
	bg.position = Vector2(-bar_w * 0.5, -112 if is_boss else -94)
	bg.size = Vector2(bar_w, 9 if is_boss else 7)
	add_child(bg)

	_hp_fill = ColorRect.new()
	_hp_fill.color = Color(0.95, 0.24, 0.18, 1.0) if is_boss else Color(0.86, 0.44, 0.20, 1.0)
	_hp_fill.position = Vector2(-bar_w * 0.5 + 1.0, (-111 if is_boss else -93))
	_hp_fill.size = Vector2(bar_w - 2.0, 7 if is_boss else 5)
	add_child(_hp_fill)

	var lbl := Label.new()
	lbl.text = "سردار محاصره غرب (باس)" if is_boss else "پیشقراول فالانژ غرب"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 13 if is_boss else 12)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.50, 1.0) if is_boss else Color(0.96, 0.86, 0.78, 1.0))
	lbl.position = Vector2(-78, -134 if is_boss else -114)
	lbl.size = Vector2(156, 20)
	add_child(lbl)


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

	if state == State.TELEGRAPH:
		_telegraph_timer -= delta
		velocity = Vector2.ZERO
		if _telegraph_sprite != null and is_instance_valid(_telegraph_sprite):
			var pulse := 1.0 + sin(_telegraph_timer * 18.0) * 0.08
			_telegraph_sprite.scale = Vector2(pulse, pulse)
		if _telegraph_timer <= 0.0:
			_execute_boss_slam()
		return

	if state == State.HURT:
		_hurt_timer -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 880.0 * delta)
		if _m6_statuses.has("SLOW"):
			velocity *= 0.58
		move_and_slide()
		if _hurt_timer <= 0.0:
			_sprite.modulate = Color(1.0, 0.88, 0.78, 1.0) if is_boss else Color.WHITE
			state = State.ADVANCE
		return

	_find_player()
	var dist := INF
	if _target_player != null and is_instance_valid(_target_player):
		dist = global_position.distance_to(_target_player.global_position)

	if is_boss and not _phase_two and current_hp <= int(max_hp * 0.5):
		_phase_two = true
		move_speed = 152.0
		attack_cooldown = 1.25

	if dist <= attack_radius:
		state = State.ATTACK
		velocity = Vector2.ZERO
		if _attack_timer <= 0.0:
			if is_boss and randf() < (0.58 if _phase_two else 0.42):
				_begin_boss_telegraph()
			else:
				_perform_sarissa_thrust()
	elif dist <= aggro_radius:
		state = State.ADVANCE
		var dir := (_target_player.global_position - global_position).normalized()
		velocity = dir * move_speed
		_sprite.flip_h = velocity.x > 0.0
	else:
		state = State.PATROL
		var to_pt := _patrol_target - global_position
		if to_pt.length() < 18.0:
			_pick_patrol_point()
		else:
			velocity = to_pt.normalized() * (move_speed * 0.5)
			_sprite.flip_h = velocity.x > 0.0

	velocity *= _m17_move_mult
	move_and_slide()
	if velocity.length() > 10.0:
		_walk_phase += delta * 9.5
		_sprite.position.y = -absf(sin(_walk_phase)) * 3.2
	else:
		_sprite.position.y = 0.0


func _begin_boss_telegraph() -> void:
	if _target_player == null or not is_instance_valid(_target_player):
		return
	state = State.TELEGRAPH
	_telegraph_timer = 0.78 if not _phase_two else 0.62
	_telegraph_pos = _target_player.global_position
	_telegraph_sprite = Sprite2D.new()
	_telegraph_sprite.texture = _telegraph_tex
	_telegraph_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_telegraph_sprite.global_position = _telegraph_pos
	_telegraph_sprite.z_index = -1
	get_parent().add_child(_telegraph_sprite)


func _execute_boss_slam() -> void:
	if _telegraph_sprite != null and is_instance_valid(_telegraph_sprite):
		_telegraph_sprite.queue_free()
	_telegraph_sprite = null
	_attack_timer = attack_cooldown
	state = State.ADVANCE
	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact")
	if _target_player != null and is_instance_valid(_target_player):
		if _target_player.global_position.distance_to(_telegraph_pos) <= 92.0:
			if _target_player.has_method("take_damage"):
				_target_player.call("take_damage", attack_damage + 8)


func _perform_sarissa_thrust() -> void:
	if _m17_winding_up or state == State.DEAD:
		return
	_m17_winding_up = true
	_attack_timer = attack_cooldown
	_sprite.modulate = Color(1.0, 0.74, 0.34, 1.0)
	SSNEM17EnemyTactics.spawn_telegraph_ring(self, global_position, 102.0, 0.38, is_boss)
	await get_tree().create_timer(0.38).timeout
	_m17_winding_up = false
	if not is_instance_valid(self) or state == State.DEAD or _m6_statuses.has("STUN") or state == State.HURT:
		return
	if _target_player != null and is_instance_valid(_target_player) and global_position.distance_to(_target_player.global_position) <= attack_radius + 22.0:
		if _target_player.has_method("take_damage"):
			var final_dmg: int = maxi(1, int(roundf(float(attack_damage) * _m17_outgoing_mult)))
			_target_player.call("take_damage", final_dmg)
	if is_instance_valid(self) and state != State.DEAD:
		_sprite.modulate = Color(1.0, 0.92, 0.86, 1.0) if is_boss else Color.WHITE

func take_damage(amount: int, knockback_dir: Vector2) -> void:
	if state == State.DEAD:
		return
	if _m6_statuses.has("ARMOR_BREAK"):
		amount = int(roundf(float(amount) * 1.30))
	var dmg := maxi(1, int(roundf(float(amount) * (0.85 if is_boss else 1.0))))
	current_hp = maxi(0, current_hp - dmg)
	var bar_w := 86.0 if is_boss else 54.0
	_hp_fill.size.x = bar_w * (float(current_hp) / float(max_hp))
	_sprite.modulate = Color(1.0, 0.42, 0.42, 1.0)
	velocity = knockback_dir * (110.0 if is_boss else 190.0)
	if current_hp <= 0:
		_die()
	elif state != State.TELEGRAPH:
		state = State.HURT
		_hurt_timer = 0.16


func _die() -> void:
	state = State.DEAD
	if _telegraph_sprite != null and is_instance_valid(_telegraph_sprite):
		_telegraph_sprite.queue_free()
	SSNEPlayerState.add_xp(140 if is_boss else 42)
	SSNEPlayerState.add_siglos(65 if is_boss else 18)
	SSNEQuestSystem.notify_enemy_defeated(enemy_id)
	defeated.emit(enemy_id, global_position)
	queue_free()


func _find_player() -> void:
	if _target_player != null and is_instance_valid(_target_player):
		return
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_target_player = players[0] as Node2D


func _pick_patrol_point() -> void:
	var ang := randf() * TAU
	var rad := randf_range(35.0, 110.0)
	_patrol_target = _home_pos + Vector2(cos(ang), sin(ang)) * rad

# --- M6 TACTICAL STATUS EFFECTS (BLEED / SLOW / ARMOR_BREAK / STAGGERED) ---

func apply_status_effect(status_id: String, duration: float) -> void:
	if state == State.DEAD:
		return
	var res: Dictionary = SSNEM17EnemyTactics.apply_unified_status(_m6_statuses, status_id, duration, is_boss, _m17_boss_stun_cd)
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
	SSNEM17EnemyTactics.update_status_badge(self, _m6_statuses, -152.0)
	var dot_dmg: int = int(tick.get("dot_damage", 0))
	if dot_dmg > 0 and state != State.DEAD:
		take_damage(dot_dmg, Vector2.ZERO)
