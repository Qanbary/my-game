class_name SSNEM9EliteEnemyAI
extends CharacterBody2D
## M9/M17 Distinct Wildlife, Elite & Multi-Phase Boss AI (Godot 4.7.2 strict GDScript).
## Supports 5 real behavioral archetypes with unified M17 6-status effects & boss stun resistance:
## - pack_stalker (Zagros Wolf): circles, howls, fast lunge with telegraph
## - venom_ambusher (Desert Scorpion): venom strike inflicting POISON + SLOW, ranged-vulnerable (1.35x)
## - elite_captain (Road Captain): 2-phase spear captain with 50% HP enrage burst
## - stone_sentinel (Ruin Sentinel): armored monolith, heavy slam + Phase 2 shockwave
## - iron_champion (Western Iron Vanguard): shielded advance (broken by ARMOR_BREAK) + Phase 2 window

var enemy_id: String = "ENY-M9-WOLF"
var display_name_fa: String = "گرگ کوهستان زاگرس"
var archetype: String = "pack_stalker"
var sprite_path: String = ""
var max_hp: int = 80
var hp: int = 80
var base_damage: int = 12
var move_speed: float = 100.0
var reward_xp: int = 40
var reward_siglos: int = 18
var reward_loot: String = "MAT-LEATHER-STRAP"

var _phase: int = 1
var _attack_cd: float = 0.0
var _telegraph_timer: float = 0.0
var _stagger_timer: float = 0.0
var _hurt_flash: float = 0.0
var _howled: bool = false
var _home_pos: Vector2 = Vector2.ZERO
var _dead: bool = false

# M17 unified 6-status & boss resistance state
var _m17_statuses: Dictionary = {}
var _m17_dot_accum: float = 0.0
var _m17_boss_stun_cd: float = 0.0
var _m17_outgoing_mult: float = 1.0
var _m17_move_mult: float = 1.0

var _sprite: Sprite2D
var _hp_bar: ProgressBar
var _name_lbl: Label
var _telegraph_ring: Polygon2D


func configure(cfg: Dictionary) -> void:
	enemy_id = str(cfg.get("id", "ENY-M9-WOLF"))
	display_name_fa = str(cfg.get("name_fa", "دشمن"))
	archetype = str(cfg.get("archetype", "pack_stalker"))
	sprite_path = str(cfg.get("sprite", ""))
	max_hp = int(cfg.get("max_hp", 80))
	hp = max_hp
	base_damage = int(cfg.get("damage", 12))
	move_speed = float(cfg.get("speed", 100.0))
	reward_xp = int(cfg.get("xp", 40))
	reward_siglos = int(cfg.get("siglos", 18))
	reward_loot = str(cfg.get("loot", "MAT-LEATHER-STRAP"))


func _is_elite_boss() -> bool:
	return archetype in ["elite_captain", "stone_sentinel", "iron_champion"]


func _ready() -> void:
	_home_pos = global_position
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1

	var col := CollisionShape2D.new()
	var cs := CircleShape2D.new()
	cs.radius = 28.0 if archetype in ["stone_sentinel", "iron_champion"] else 22.0
	col.shape = cs
	add_child(col)

	_telegraph_ring = Polygon2D.new()
	var pts := PackedVector2Array()
	var rad: float = 64.0 if _is_elite_boss() else 46.0
	for i in range(20):
		var ang: float = (float(i) / 20.0) * TAU
		pts.append(Vector2(cos(ang) * rad, sin(ang) * rad * 0.72))
	_telegraph_ring.polygon = pts
	_telegraph_ring.color = Color(0.95, 0.25, 0.20, 0.34)
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sprite_path != "" and ResourceLoader.exists(sprite_path):
		_sprite.texture = load(sprite_path)
	_sprite.scale = Vector2(0.88, 0.88) if archetype in ["stone_sentinel", "iron_champion"] else Vector2(0.75, 0.75)
	add_child(_sprite)

	_name_lbl = Label.new()
	_name_lbl.text = display_name_fa
	_name_lbl.add_theme_font_size_override("font_size", 13)
	_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.50, 1.0))
	_name_lbl.position = Vector2(-84, -74)
	_name_lbl.size = Vector2(168, 20)
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name_lbl)

	_hp_bar = ProgressBar.new()
	_hp_bar.min_value = 0
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_bar.show_percentage = false
	_hp_bar.position = Vector2(-42, -54)
	_hp_bar.size = Vector2(84, 8)
	add_child(_hp_bar)


func apply_status_effect(status_id: String, duration: float) -> void:
	if _dead:
		return
	var res: Dictionary = SSNEM17EnemyTactics.apply_unified_status(_m17_statuses, status_id, duration, _is_elite_boss(), _m17_boss_stun_cd)
	_m17_boss_stun_cd = float(res.get("boss_stun_cd", _m17_boss_stun_cd))
	if not bool(res.get("applied", false)):
		return
	var applied_dur: float = float(res.get("duration", duration))
	if status_id == "STAGGERED" or status_id == "STUN":
		_stagger_timer = maxf(_stagger_timer, minf(applied_dur, 1.15))
		_telegraph_timer = 0.0
		if _telegraph_ring != null:
			_telegraph_ring.visible = false
	if _sprite != null:
		_sprite.modulate = SSNEM17EnemyTactics.get_status_tint(_m17_statuses)
	SSNEM17EnemyTactics.update_status_badge(self, _m17_statuses, -94.0)


func _tick_m17_statuses(delta: float) -> void:
	if _m17_boss_stun_cd > 0.0:
		_m17_boss_stun_cd = maxf(0.0, _m17_boss_stun_cd - delta)
	var tick: Dictionary = SSNEM17EnemyTactics.tick_unified_statuses(_m17_statuses, _m17_dot_accum, delta)
	_m17_dot_accum = float(tick.get("dot_accum", 0.0))
	_m17_outgoing_mult = float(tick.get("outgoing_damage_mult", 1.0))
	_m17_move_mult = float(tick.get("move_speed_mult", 1.0))
	var dot_dmg: int = int(tick.get("dot_damage", 0))
	SSNEM17EnemyTactics.update_status_badge(self, _m17_statuses, -94.0)
	if dot_dmg > 0 and not _dead:
		take_damage(dot_dmg, Vector2.ZERO, false)


func _physics_process(delta: float) -> void:
	if _dead:
		return

	_tick_m17_statuses(delta)

	if _hurt_flash > 0.0:
		_hurt_flash -= delta
		if _sprite != null:
			_sprite.modulate = Color(1.0, 0.55, 0.55, 1.0) if _hurt_flash > 0.0 else _base_tint()

	if _stagger_timer > 0.0 or _m17_statuses.has("STUN"):
		_stagger_timer = maxf(0.0, _stagger_timer - delta)
		velocity = velocity.move_toward(Vector2.ZERO, 420.0 * delta)
		move_and_slide()
		return

	if _attack_cd > 0.0:
		_attack_cd -= delta

	var target: Node2D = _find_player()
	if target == null:
		return

	var to_player: Vector2 = target.global_position - global_position
	var dist: float = to_player.length()

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		_telegraph_ring.visible = true
		velocity = Vector2.ZERO
		if _telegraph_timer <= 0.0:
			_telegraph_ring.visible = false
			_execute_strike(target, dist)
		move_and_slide()
		return

	if dist > 420.0:
		var back: Vector2 = _home_pos - global_position
		velocity = back.normalized() * (move_speed * 0.6 * _m17_move_mult) if back.length() > 16.0 else Vector2.ZERO
		move_and_slide()
		return

	if not _howled and archetype == "pack_stalker":
		_howled = true
		SSNEAudio.play_sfx("wolf_howl")

	var engage_dist: float = 68.0 if archetype in ["stone_sentinel", "iron_champion"] else 54.0
	if dist <= engage_dist and _attack_cd <= 0.0:
		_telegraph_timer = 0.52 if _phase == 1 else 0.38
		_telegraph_ring.visible = true
		velocity = Vector2.ZERO
	else:
		var spd: float = move_speed * (1.22 if _phase == 2 else 1.0) * _m17_move_mult
		velocity = to_player.normalized() * spd
		if _sprite != null:
			_sprite.flip_h = velocity.x < 0.0
	move_and_slide()


func _execute_strike(target: Node2D, dist: float) -> void:
	var reach: float = 82.0 if _is_elite_boss() else 62.0
	if dist <= reach and target.has_method("take_damage"):
		var raw_dmg: float = float(base_damage) * (1.25 if _phase == 2 else 1.0) * _m17_outgoing_mult
		var dmg: int = maxi(1, int(roundf(raw_dmg)))
		target.call("take_damage", dmg)
		if archetype == "venom_ambusher":
			SSNEPlayerState.apply_status("SLOW", 2.8)
			SSNEPlayerState.apply_status("POISON", 4.5)
	SSNEAudio.play_sfx("hit_impact")
	_attack_cd = 1.35 if _phase == 1 else 0.95


func take_damage(amount: int, knockback: Vector2 = Vector2.ZERO, is_ranged: bool = false) -> void:
	if _dead:
		return
	var final_dmg: int = amount
	if _m17_statuses.has("ARMOR_BREAK"):
		final_dmg = int(roundf(float(final_dmg) * 1.30))
	# Meaningful vulnerabilities per archetype
	if archetype == "venom_ambusher" and is_ranged:
		final_dmg = int(roundf(float(final_dmg) * 1.35))
	elif archetype == "iron_champion" and _phase == 1 and not is_ranged and not _m17_statuses.has("ARMOR_BREAK"):
		final_dmg = maxi(3, int(roundf(float(final_dmg) * 0.65)))
	elif archetype == "stone_sentinel" and not is_ranged:
		final_dmg = int(roundf(float(final_dmg) * 1.15))

	hp = maxi(0, hp - final_dmg)
	_hp_bar.value = hp
	_hurt_flash = 0.16
	velocity = knockback * 120.0
	if ResourceLoader.exists("res://scripts/world/m11_visual_polish.gd"):
		var m11_fx: GDScript = load("res://scripts/world/m11_visual_polish.gd") as GDScript
		if m11_fx != null:
			m11_fx.call("spawn_damage_number", self, global_position, "-" + str(final_dmg), Color(1.0, 0.92, 0.42, 1.0), final_dmg >= 22)
			m11_fx.call("spawn_hit_sparks", self, global_position, Color(1.0, 0.80, 0.30, 1.0))

	# Multi-phase boss/elite transition at 50% HP
	if _phase == 1 and hp > 0 and hp <= int(float(max_hp) * 0.5) and _is_elite_boss():
		_phase = 2
		_stagger_timer = 0.35
		_name_lbl.text = display_name_fa + " [فاز ۲]"
		_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.32, 1.0))
		SSNEAudio.play_sfx("boss_phase_shift")
		if _sprite != null:
			_sprite.modulate = _base_tint()

	if hp <= 0:
		_on_defeated()


func _on_defeated() -> void:
	_dead = true
	SSNEPlayerState.add_xp(reward_xp)
	SSNEPlayerState.add_siglos(reward_siglos)
	SSNEPlayerState.add_item(reward_loot, 1)
	SSNEAudio.play_sfx("quest_complete")
	queue_free()


func _base_tint() -> Color:
	if not _m17_statuses.is_empty():
		return SSNEM17EnemyTactics.get_status_tint(_m17_statuses)
	return Color(1.0, 0.86, 0.70, 1.0) if _phase == 2 else Color(1.0, 1.0, 1.0, 1.0)


func _find_player() -> Node2D:
	var players: Array = get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0] is Node2D:
		return players[0] as Node2D
	return null
