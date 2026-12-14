class_name SSNEVirtualJoystick
extends Control
## Smartphone-first 8-direction virtual joystick (Phase 02).
## Completely decoupled from PlayerController; emits snapped 8-direction movement and strength.

signal direction_changed(raw_dir: Vector2, snapped_8dir: Vector2, strength: float)

@export var max_radius: float = 78.0
@export var deadzone: float = 0.18
@export var knob_radius: float = 30.0

var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var _raw_dir: Vector2 = Vector2.ZERO
var _snapped_dir: Vector2 = Vector2.ZERO
var _strength: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed and _touch_index == -1:
			_touch_index = te.index
			_update_from_local_pos(te.position)
			accept_event()
		elif not te.pressed and te.index == _touch_index:
			_reset_stick()
			accept_event()
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == _touch_index:
			_update_from_local_pos(de.position)
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and _touch_index == -1:
				_touch_index = 999
				_update_from_local_pos(mb.position)
				accept_event()
			elif not mb.pressed and _touch_index == 999:
				_reset_stick()
				accept_event()
	elif event is InputEventMouseMotion:
		if _touch_index == 999:
			_update_from_local_pos((event as InputEventMouseMotion).position)
			accept_event()


func reset() -> void:
	_reset_stick()


func _update_from_local_pos(local_pos: Vector2) -> void:
	var center := size * 0.5
	var delta := local_pos - center
	var dist := delta.length()
	var clamped_dist := minf(dist, max_radius)
	var norm_strength := clamped_dist / max_radius

	if norm_strength < deadzone:
		_knob_offset = delta
		_raw_dir = Vector2.ZERO
		_snapped_dir = Vector2.ZERO
		_strength = 0.0
	else:
		var dir := delta.normalized()
		_knob_offset = dir * clamped_dist
		_raw_dir = dir
		_snapped_dir = _snap_to_8_directions(dir)
		_strength = clampf((norm_strength - deadzone) / (1.0 - deadzone), 0.0, 1.0)

	direction_changed.emit(_raw_dir, _snapped_dir, _strength)
	queue_redraw()


func _reset_stick() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	_raw_dir = Vector2.ZERO
	_snapped_dir = Vector2.ZERO
	_strength = 0.0
	direction_changed.emit(Vector2.ZERO, Vector2.ZERO, 0.0)
	queue_redraw()


static func _snap_to_8_directions(vec: Vector2) -> Vector2:
	if vec.length_squared() < 0.0001:
		return Vector2.ZERO
	var angle := vec.angle()
	var step := PI / 4.0
	var snapped_angle := roundf(angle / step) * step
	return Vector2(cos(snapped_angle), sin(snapped_angle)).normalized()


func _draw() -> void:
	var center := size * 0.5
	# Outer base ring
	draw_circle(center, max_radius, Color(0.10, 0.09, 0.08, 0.55))
	draw_arc(center, max_radius, 0.0, TAU, 32, Color(0.84, 0.67, 0.36, 0.80), 3.0)

	# 8-direction tick marks
	for i in range(8):
		var a := float(i) * (PI / 4.0)
		var p1 := center + Vector2(cos(a), sin(a)) * (max_radius - 10.0)
		var p2 := center + Vector2(cos(a), sin(a)) * (max_radius - 2.0)
		draw_line(p1, p2, Color(0.92, 0.78, 0.50, 0.55), 2.0)

	# Active snapped direction indicator
	if _strength > 0.0:
		var tip := center + _snapped_dir * (max_radius * 0.85)
		draw_line(center, tip, Color(0.95, 0.78, 0.35, 0.45), 4.0)

	# Movable thumb knob
	var knob_pos := center + _knob_offset
	var knob_col := Color(0.88, 0.68, 0.32, 0.92) if _touch_index != -1 else Color(0.76, 0.60, 0.34, 0.78)
	draw_circle(knob_pos, knob_radius, knob_col)
	draw_arc(knob_pos, knob_radius, 0.0, TAU, 24, Color(0.98, 0.90, 0.70, 0.95), 2.5)
