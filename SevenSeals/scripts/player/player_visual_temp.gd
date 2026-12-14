class_name SSNEPlayerVisualTemp
extends Node2D
## M11 High-Craft 128px 2.5D Hero Visual Rig (Art Bible 04_PIXEL_ART_128PX_ART_BIBLE.md).
## Renders the cohesive 128px Achaemenid traveler-warrior with grounded contact shadow,
## fluid procedural breathing/stride/lunge motion, golden sword slash arcs, shield aura,
## dodge afterimages, and footstep dust puffs.

const HERO_SPRITE_PATH: String = "res://assets/characters/player_traveler_b1.png"

var _shadow: Polygon2D
var _body: Sprite2D
var _facing_pip: Polygon2D
var _slash_arc: Polygon2D
var _guard_ring: Polygon2D

var _current_anim: String = "idle"
var _action_lock_timer: float = 0.0
var _anim_time: float = 0.0
var _slash_timer: float = 0.0
var _facing: Vector2 = Vector2.DOWN
var _step_sfx_timer: float = 0.0
var _dust_timer: float = 0.0
var surface_is_stone: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_rig()


func _build_rig() -> void:
	# Soft grounded 2.5D elliptical contact shadow at foot-point (03_CAMERA_MOVEMENT_AND_WORLD_SCALE.md)
	_shadow = Polygon2D.new()
	var s_pts := PackedVector2Array()
	for i in range(18):
		var a: float = (float(i) / 18.0) * TAU
		s_pts.append(Vector2(cos(a) * 24.0, sin(a) * 10.0))
	_shadow.polygon = s_pts
	_shadow.color = Color(0.04, 0.03, 0.02, 0.44)
	_shadow.position = Vector2(0, 4)
	_shadow.z_index = -1
	add_child(_shadow)

	# Subtle golden directional chevron indicator on ground
	_facing_pip = Polygon2D.new()
	_facing_pip.polygon = PackedVector2Array([Vector2(0, -4), Vector2(7, 0), Vector2(0, 4)])
	_facing_pip.color = Color(0.98, 0.84, 0.36, 0.78)
	_facing_pip.position = Vector2(0, 18)
	add_child(_facing_pip)

	# Hero 128px sprite (bottom-anchored at foot-point!)
	_body = Sprite2D.new()
	_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(HERO_SPRITE_PATH):
		_body.texture = load(HERO_SPRITE_PATH)
	_body.centered = true
	_body.scale = Vector2(0.82, 0.82)
	_body.offset = Vector2(0, -56)
	add_child(_body)

	# Curved golden-bronze melee slash arc VFX
	_slash_arc = Polygon2D.new()
	_slash_arc.polygon = PackedVector2Array([
		Vector2(14, -34), Vector2(44, -22), Vector2(56, 0),
		Vector2(44, 22), Vector2(14, 34), Vector2(34, 14),
		Vector2(40, 0), Vector2(34, -14)
	])
	_slash_arc.color = Color(1.0, 0.88, 0.42, 0.90)
	_slash_arc.position = Vector2(0, -34)
	_slash_arc.visible = false
	_slash_arc.z_index = 4
	add_child(_slash_arc)

	# Lapis-gold shield guard aura ring
	_guard_ring = Polygon2D.new()
	var g_pts := PackedVector2Array()
	for j in range(20):
		var ga: float = (float(j) / 20.0) * TAU
		g_pts.append(Vector2(cos(ga) * 34.0, sin(ga) * 26.0))
	_guard_ring.polygon = g_pts
	_guard_ring.color = Color(0.38, 0.78, 1.0, 0.28)
	_guard_ring.position = Vector2(0, -32)
	_guard_ring.visible = false
	add_child(_guard_ring)


func set_facing(dir: Vector2) -> void:
	if dir.length_squared() < 0.01:
		return
	_facing = dir.normalized()
	if _body != null and absf(_facing.x) > 0.12:
		_body.flip_h = _facing.x < 0.0
	if _facing_pip != null:
		_facing_pip.position = _facing * 24.0 + Vector2(0, 4.0)
		_facing_pip.rotation = _facing.angle()


func play_action(anim_name: String, duration: float = 0.32) -> void:
	_current_anim = anim_name
	_action_lock_timer = duration
	if anim_name in ["attack_1", "attack_2", "heavy_attack"]:
		_slash_timer = 0.16 if anim_name != "heavy_attack" else 0.24
		if _slash_arc != null:
			_slash_arc.visible = true
			_slash_arc.rotation = _facing.angle()
			_slash_arc.scale = Vector2(1.28, 1.28) if anim_name == "heavy_attack" else Vector2(1.0, 1.0)
			_slash_arc.color = Color(1.0, 0.64, 0.22, 0.94) if anim_name == "heavy_attack" else Color(1.0, 0.90, 0.48, 0.90)
	elif anim_name == "dodge":
		_spawn_afterimage()


func flash_color(col: Color, duration: float = 0.16) -> void:
	if _body == null:
		return
	_body.modulate = col
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self) and _body != null:
		_body.modulate = Color.WHITE


func update_motion(delta: float, speed_ratio: float) -> void:
	if _body == null:
		return
	_anim_time += delta

	if _slash_timer > 0.0:
		_slash_timer = maxf(0.0, _slash_timer - delta)
		if _slash_arc != null:
			_slash_arc.color.a = clampf(_slash_timer / 0.18, 0.0, 1.0) * 0.92
			_slash_arc.visible = _slash_timer > 0.0

	if _guard_ring != null:
		var guarding: bool = SSNEPlayerState.is_status_active("GUARD")
		_guard_ring.visible = guarding
		if guarding:
			var gp: float = 1.0 + sin(_anim_time * 8.0) * 0.06
			_guard_ring.scale = Vector2(gp, gp)

	if _action_lock_timer > 0.0:
		_action_lock_timer = maxf(0.0, _action_lock_timer - delta)
	else:
		if speed_ratio > 0.72:
			_current_anim = "run"
		elif speed_ratio > 0.06:
			_current_anim = "walk"
		else:
			_current_anim = "idle"

	# Procedural 2.5D squash/stretch, breathing & stride animation
	var base_scale: Vector2 = Vector2(0.82, 0.82)
	var bob_y: float = 0.0
	var tilt: float = 0.0
	var lunge: Vector2 = Vector2.ZERO

	if _current_anim == "idle":
		var breath: float = sin(_anim_time * 3.0) * 0.018
		_body.scale = Vector2(base_scale.x * (1.0 - breath * 0.5), base_scale.y * (1.0 + breath))
	elif _current_anim == "walk" or _current_anim == "run":
		var freq: float = 12.5 if _current_anim == "run" else 9.0
		var amp: float = 5.5 if _current_anim == "run" else 3.5
		bob_y = -absf(sin(_anim_time * freq)) * amp
		tilt = sin(_anim_time * freq) * (0.055 if _current_anim == "run" else 0.035)
		_body.scale = base_scale
		_dust_timer -= delta
		if _dust_timer <= 0.0:
			_dust_timer = 0.22 if _current_anim == "run" else 0.34
			_spawn_dust_puff()
	elif _current_anim in ["attack_1", "attack_2", "heavy_attack"]:
		lunge = _facing * (12.0 if _current_anim == "heavy_attack" else 8.0)
		_body.scale = Vector2(base_scale.x * 1.06, base_scale.y * 0.96)
	elif _current_anim == "dodge":
		lunge = _facing * 6.0
		tilt = 0.18 * (1.0 if not _body.flip_h else -1.0)
		_body.scale = Vector2(base_scale.x * 1.12, base_scale.y * 0.88)
	else:
		_body.scale = base_scale

	_body.position = Vector2(lunge.x, bob_y + lunge.y)
	_body.rotation = tilt

	# Subtle shadow scale breathing with jump/bob height
	if _shadow != null:
		var sh_s: float = clampf(1.0 + bob_y * 0.025, 0.78, 1.0)
		_shadow.scale = Vector2(sh_s, sh_s)

	# Footstep audio
	if (_current_anim == "walk" or _current_anim == "run") and speed_ratio > 0.12:
		_step_sfx_timer -= delta
		if _step_sfx_timer <= 0.0:
			_step_sfx_timer = 0.28 if _current_anim == "run" else 0.38
			if SSNEAudio != null:
				SSNEAudio.play_sfx("footstep_stone" if surface_is_stone else "footstep_sand", -7.0)
	else:
		_step_sfx_timer = 0.05


func _spawn_dust_puff() -> void:
	var p_parent: Node = get_parent().get_parent() if get_parent() != null else null
	if p_parent == null:
		return
	var puff := Polygon2D.new()
	puff.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(0, -4), Vector2(5, 0), Vector2(0, 4)])
	puff.color = Color(0.86, 0.76, 0.58, 0.45)
	puff.global_position = global_position + Vector2(randf_range(-8.0, 8.0), 4.0)
	puff.z_index = -1
	p_parent.add_child(puff)
	var tw := puff.create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "scale", Vector2(1.9, 1.9), 0.32)
	tw.tween_property(puff, "modulate:a", 0.0, 0.32)
	tw.chain().tween_callback(puff.queue_free)


func _spawn_afterimage() -> void:
	var p_parent: Node = get_parent().get_parent() if get_parent() != null else null
	if p_parent == null or _body == null or _body.texture == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = _body.texture
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.flip_h = _body.flip_h
	ghost.scale = _body.scale
	ghost.offset = _body.offset
	ghost.global_position = global_position
	ghost.modulate = Color(0.45, 0.80, 1.0, 0.58)
	p_parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.26)
	tw.tween_callback(ghost.queue_free)
