extends Node
## Lightweight scene transition service with smooth fade overlay (Phase 01).

const FADE_DURATION_SEC: float = 0.22

var current_scene_path: String = ""
var _is_transitioning: bool = false
var _overlay_layer: CanvasLayer
var _fade_rect: ColorRect


func _ready() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 100
	add_child(_overlay_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.05, 0.04, 0.03, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_layer.add_child(_fade_rect)


func change_scene(scene_path: String) -> void:
	if _is_transitioning:
		SSNEDiagnostics.log_warning("SceneFlow", "Transition already in progress; ignoring request to %s" % scene_path)
		return
	if not ResourceLoader.exists(scene_path):
		SSNEDiagnostics.log_error("SceneFlow", "Target scene does not exist: %s" % scene_path)
		return

	_is_transitioning = true
	SSNEEventBus.scene_change_requested.emit(scene_path)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	var fade_in := create_tween()
	fade_in.tween_property(_fade_rect, "color:a", 1.0, FADE_DURATION_SEC)
	await fade_in.finished

	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		SSNEDiagnostics.log_error("SceneFlow", "Failed to load scene %s (err=%d)" % [scene_path, err])
		_fade_rect.color.a = 0.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_is_transitioning = false
		return

	current_scene_path = scene_path
	SSNEDiagnostics.log_info("SceneFlow", "Switched scene to %s" % scene_path)
	SSNEEventBus.scene_changed.emit(scene_path)

	var fade_out := create_tween()
	fade_out.tween_property(_fade_rect, "color:a", 0.0, FADE_DURATION_SEC)
	await fade_out.finished

	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false
