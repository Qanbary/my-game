class_name SSNEOrthoCamera2D
extends Camera2D
## Official Orthographic 3/4 2D Camera Controller (DEC-P1-05, Phase 02).
## Smooth target follow with configurable world boundaries and gentle look-ahead.

@export var target_path: NodePath
@export var follow_smoothing_speed: float = 6.5
@export var camera_zoom: Vector2 = Vector2(1.08, 1.08)
@export var look_ahead_distance: float = 28.0
@export var look_ahead_smoothing: float = 5.0

var _target: Node2D = null
var _current_look_ahead: Vector2 = Vector2.ZERO


func _ready() -> void:
	zoom = camera_zoom
	position_smoothing_enabled = true
	position_smoothing_speed = follow_smoothing_speed
	make_current()
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node2D
		if _target != null:
			global_position = _target.global_position


func set_target(target_node: Node2D) -> void:
	_target = target_node
	if _target != null:
		global_position = _target.global_position


func set_world_bounds(bounds: Rect2) -> void:
	limit_left = int(bounds.position.x)
	limit_top = int(bounds.position.y)
	limit_right = int(bounds.end.x)
	limit_bottom = int(bounds.end.y)
	limit_smoothed = true


func _physics_process(delta: float) -> void:
	if _target == null or not is_instance_valid(_target):
		return
	var desired_ahead := Vector2.ZERO
	if _target is CharacterBody2D:
		var vel := (_target as CharacterBody2D).velocity
		if vel.length_squared() > 25.0:
			desired_ahead = vel.normalized() * look_ahead_distance
	_current_look_ahead = _current_look_ahead.lerp(desired_ahead, clampf(delta * look_ahead_smoothing, 0.0, 1.0))
	global_position = _target.global_position + _current_look_ahead
