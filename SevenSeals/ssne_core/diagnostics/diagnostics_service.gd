extends Node
## Central error reporting and runtime diagnostics logger for SSNE (Phase 01).
## Mirrors messages to Godot Output and keeps a bounded ring buffer for the in-game panel.

const MAX_LOG_ENTRIES: int = 120

var _entries: Array[Dictionary] = []
var error_count: int = 0
var warning_count: int = 0


func log_info(source: String, message: String) -> void:
	_record("INFO", source, message)
	print("[SSNE][INFO][%s] %s" % [source, message])


func log_warning(source: String, message: String) -> void:
	warning_count += 1
	_record("WARN", source, message)
	push_warning("[SSNE][WARN][%s] %s" % [source, message])


func log_error(source: String, message: String) -> void:
	error_count += 1
	_record("ERROR", source, message)
	push_error("[SSNE][ERROR][%s] %s" % [source, message])


func get_entries() -> Array[Dictionary]:
	return _entries.duplicate(true)


func clear_logs() -> void:
	_entries.clear()
	error_count = 0
	warning_count = 0


func get_runtime_snapshot() -> Dictionary:
	var engine_info := Engine.get_version_info()
	var version_str := "%s.%s.%s-%s" % [
		str(engine_info.get("major", 4)),
		str(engine_info.get("minor", 7)),
		str(engine_info.get("patch", 2)),
		str(engine_info.get("status", "stable"))
	]
	var mem_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
	var peak_mb := float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0)
	return {
		"godot_version": version_str,
		"renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"os": OS.get_name(),
		"fps": Engine.get_frames_per_second(),
		"static_mem_mb": snappedf(mem_mb, 0.1),
		"peak_mem_mb": snappedf(peak_mb, 0.1),
		"errors": error_count,
		"warnings": warning_count,
	}


func _record(level: String, source: String, message: String) -> void:
	var entry := {
		"time": Time.get_time_string_from_system(),
		"level": level,
		"source": source,
		"message": message,
	}
	_entries.append(entry)
	if _entries.size() > MAX_LOG_ENTRIES:
		_entries.pop_front()
	if SSNEEventBus != null:
		SSNEEventBus.diagnostic_logged.emit(entry)
