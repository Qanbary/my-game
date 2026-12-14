class_name SSNEDirectionResolver
extends RefCounted
## Seven Seals — Phase 01: Locked 16-Direction Camera-Relative Orientation System
## Matches PHASE_00_DIRECTION_AND_ANIMATION_MATRIX.json (0:S .. 15:SSE, 22.5 deg clockwise steps).
## Features +/-4 deg hysteresis, smooth intermediate-sector stepping, and strict handedness mirroring rules.

enum Dir16 {
	S = 0,
	SSW = 1,
	SW = 2,
	WSW = 3,
	W = 4,
	WNW = 5,
	NW = 6,
	NNW = 7,
	N = 8,
	NNE = 9,
	NE = 10,
	ENE = 11,
	E = 12,
	ESE = 13,
	SE = 14,
	SSE = 15,
}

const DIR_CODES: Array[String] = [
	"S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW",
	"N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE",
]

const SECTOR_DEG: float = 22.5
const HYSTERESIS_DEG: float = 4.0
const STEP_INTERVAL_SEC: float = 0.045

# Strictly prohibited from horizontal mirroring (breaks right-handed weapon / left-arm shield anatomy)
const MIRROR_PROHIBITED_LAYERS: Dictionary = {
	"main_hand_weapon": true,
	"off_hand_shield": true,
	"hip_sheath_l": true,
	"hip_pouch_r": true,
	"quiver_back": true,
	"bow_l": true,
	"weapon_held": true,
	"shield_held": true,
}

var current_dir: int = Dir16.S
var target_dir: int = Dir16.S
var _step_timer: float = 0.0


static func dir_to_code(dir_idx: int) -> String:
	return DIR_CODES[posmod(dir_idx, 16)]


static func dir_to_angle_deg(dir_idx: int) -> float:
	return float(posmod(dir_idx, 16)) * SECTOR_DEG


static func code_to_dir(code: String) -> int:
	var idx: int = DIR_CODES.find(code)
	return idx if idx >= 0 else Dir16.S


static func is_mirroring_allowed(layer_id: String) -> bool:
	return not MIRROR_PROHIBITED_LAYERS.has(layer_id)


static func screen_dir_to_angle_deg(screen_dir: Vector2) -> float:
	## Screen-space mapping: +Y (screen down toward camera) = 0 deg (S), -X (screen left) = 90 deg (W),
	## -Y (screen up away from camera) = 180 deg (N), +X (screen right) = 270 deg (E).
	if screen_dir.length() < 0.01:
		return 0.0
	var rad: float = atan2(-screen_dir.x, screen_dir.y)
	var deg: float = rad_to_deg(rad)
	if deg < 0.0:
		deg += 360.0
	return fmod(deg, 360.0)


static func world_dir_to_screen_2d(world_dir: Vector3, camera_yaw_deg: float = 35.264) -> Vector2:
	var yaw_rad: float = deg_to_rad(camera_yaw_deg)
	var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var forward := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	var flat := Vector3(world_dir.x, 0.0, world_dir.z)
	if flat.length() < 0.001:
		return Vector2(0.0, 1.0)
	var n: Vector3 = flat.normalized()
	return Vector2(n.dot(right), n.dot(forward)).normalized()


func _angular_diff_deg(a: float, b: float) -> float:
	var d: float = fmod(a - b + 540.0, 360.0) - 180.0
	return d


func update_from_screen_dir(screen_dir: Vector2, delta: float, snap_immediate: bool = false) -> int:
	if screen_dir.length() < 0.08:
		return current_dir

	var angle_deg: float = screen_dir_to_angle_deg(screen_dir)
	var cur_center_deg: float = dir_to_angle_deg(target_dir)
	var diff_from_cur: float = absf(_angular_diff_deg(angle_deg, cur_center_deg))

	# Hysteresis deadband prevents jitter along 22.5-degree sector borders
	if diff_from_cur > (SECTOR_DEG * 0.5 + HYSTERESIS_DEG):
		target_dir = posmod(int(round(angle_deg / SECTOR_DEG)), 16)

	if snap_immediate or current_dir == target_dir:
		current_dir = target_dir
		_step_timer = 0.0
		return current_dir

	# Smooth intermediate-sector stepping when turning > 45 deg (2 sectors) during locomotion
	var delta_steps: int = posmod(target_dir - current_dir + 8, 16) - 8
	if abs(delta_steps) <= 2:
		current_dir = target_dir
		_step_timer = 0.0
	else:
		_step_timer += delta
		if _step_timer >= STEP_INTERVAL_SEC:
			_step_timer = 0.0
			current_dir = posmod(current_dir + (1 if delta_steps > 0 else -1), 16)

	return current_dir
