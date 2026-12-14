class_name SSNEAnimationStateMachine
extends RefCounted
## Seven Seals — Phase 03: Deterministic 12-State 16-Direction Movement Animation State Machine
## - Driven by data/book1/character_modular/animation_production_matrix.json
## - Enforces state priorities, valid transitions, interruption rules, velocity mapping, and fallbacks
## - Zero per-frame allocations; outputs exact (anim_source, frame_col, hframes) for Sprite3D rendering

const MATRIX_PATH: String = "res://data/book1/character_modular/animation_production_matrix.json"

const STATE_IDLE: String = "IDLE"
const STATE_WALK: String = "WALK"
const STATE_RUN: String = "RUN"
const STATE_SPRINT: String = "SPRINT"
const STATE_START_MOVING: String = "START_MOVING"
const STATE_STOPPING: String = "STOPPING"
const STATE_DIRECTION_CHANGE: String = "DIRECTION_CHANGE"
const STATE_DODGE: String = "DODGE"
const STATE_ROLL: String = "ROLL"
const STATE_BACKSTEP: String = "BACKSTEP"
const STATE_HIT_REACTION: String = "HIT_REACTION"
const STATE_RECOVERY: String = "RECOVERY"

const ALL_STATES: Array[String] = [
	STATE_IDLE, STATE_WALK, STATE_RUN, STATE_SPRINT,
	STATE_START_MOVING, STATE_STOPPING, STATE_DIRECTION_CHANGE,
	STATE_DODGE, STATE_ROLL, STATE_BACKSTEP,
	STATE_HIT_REACTION, STATE_RECOVERY,
]

var _states: Dictionary = {}
var current_state: String = STATE_IDLE
var previous_state: String = STATE_IDLE
var _step_idx: int = 0
var _step_timer: float = 0.0
var _last_completed_state: String = ""
var _last_dir_idx: int = 0


func _init() -> void:
	_load_matrix()


func _load_matrix() -> void:
	if FileAccess.file_exists(MATRIX_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MATRIX_PATH))
		if parsed is Dictionary:
			_states = (parsed as Dictionary).get("states", {}) as Dictionary
	if _states.is_empty():
		# Safe minimal fallback if JSON missing
		_states[STATE_IDLE] = {
			"priority": 10, "loop": true, "anim_source": "idle", "hframes": 4,
			"col_offset": 0, "frame_count": 4, "frame_durations": [0.22, 0.22, 0.22, 0.22],
			"interruptible_by": ALL_STATES, "next_state_on_complete": STATE_IDLE,
		}


func get_state_def(state_name: String) -> Dictionary:
	return _states.get(state_name, _states.get(STATE_IDLE, {})) as Dictionary


func can_transition_to(target_state: String, force: bool = false) -> bool:
	if not _states.has(target_state):
		return false
	if force:
		return true
	if target_state == current_state:
		return false
	var cur_def: Dictionary = get_state_def(current_state)
	var allowed: Array = cur_def.get("interruptible_by", []) as Array
	if allowed.has(target_state):
		return true
	var cur_prio: int = int(cur_def.get("priority", 0))
	var tgt_prio: int = int(get_state_def(target_state).get("priority", 0))
	return tgt_prio > cur_prio


func request_state(target_state: String, force: bool = false) -> bool:
	if not can_transition_to(target_state, force):
		return false
	previous_state = current_state
	current_state = target_state
	_step_idx = 0
	_step_timer = 0.0
	return true


func trigger_action(action_state: String) -> bool:
	# Explicit entry for one-shot actions (DODGE, ROLL, BACKSTEP, HIT_REACTION, RECOVERY)
	return request_state(action_state, action_state == STATE_HIT_REACTION)


func update_from_physics(
	delta: float,
	horiz_speed: float,
	dir_idx: int,
	is_sprinting: bool = false,
	is_dodging: bool = false,
	is_hurt: bool = false
) -> Dictionary:
	# 1. High-priority action overrides from authoritative player physics state
	if is_hurt and current_state != STATE_HIT_REACTION:
		request_state(STATE_HIT_REACTION, true)
	elif is_dodging and current_state != STATE_DODGE and current_state != STATE_ROLL:
		request_state(STATE_DODGE, false)
	else:
		# 2. Velocity-driven locomotion state selection (never overwrites locked high-priority actions)
		var dir_delta: int = abs(posmod(dir_idx - _last_dir_idx + 8, 16) - 8)
		if horiz_speed > 0.35:
			var desired_loco: String = STATE_WALK
			if is_sprinting or horiz_speed >= 8.2:
				desired_loco = STATE_SPRINT
			elif horiz_speed >= 4.4:
				desired_loco = STATE_RUN

			if current_state == STATE_IDLE or current_state == STATE_STOPPING:
				request_state(STATE_START_MOVING, false)
			elif dir_delta >= 3 and current_state in [STATE_WALK, STATE_RUN, STATE_SPRINT]:
				request_state(STATE_DIRECTION_CHANGE, false)
			elif current_state in [STATE_WALK, STATE_RUN, STATE_SPRINT, STATE_RECOVERY] and current_state != desired_loco:
				request_state(desired_loco, false)
		else:
			if current_state in [STATE_WALK, STATE_RUN, STATE_SPRINT, STATE_START_MOVING, STATE_DIRECTION_CHANGE]:
				request_state(STATE_STOPPING, false)

	_last_dir_idx = posmod(dir_idx, 16)
	return step_clock(delta, horiz_speed)


func step_clock(delta: float, speed_hint: float = 0.0) -> Dictionary:
	_last_completed_state = ""
	var def: Dictionary = get_state_def(current_state)
	var durs: Array = def.get("frame_durations", [0.16]) as Array
	var seq_len: int = durs.size()
	if seq_len <= 0:
		seq_len = 1

	var cur_dur: float = float(durs[clampi(_step_idx, 0, seq_len - 1)])
	# Subtle velocity-matched cadence scaling for walk/run/sprint (prevents foot sliding)
	if current_state == STATE_WALK and speed_hint > 0.5:
		cur_dur = cur_dur / clampf(speed_hint / 3.8, 0.72, 1.25)
	elif current_state == STATE_RUN and speed_hint > 1.0:
		cur_dur = cur_dur / clampf(speed_hint / 7.2, 0.78, 1.25)

	_step_timer += delta
	if _step_timer >= cur_dur:
		_step_timer -= cur_dur
		if _step_idx + 1 < seq_len:
			_step_idx += 1
		else:
			if bool(def.get("loop", true)):
				_step_idx = 0
			else:
				_last_completed_state = current_state
				var next_st: String = str(def.get("next_state_on_complete", STATE_IDLE))
				if next_st == STATE_WALK and speed_hint >= 4.4:
					next_st = STATE_RUN
				elif next_st == STATE_RUN and speed_hint < 0.35:
					next_st = STATE_STOPPING
				request_state(next_st, true)

	return get_current_pose_spec()


func get_current_pose_spec() -> Dictionary:
	var def: Dictionary = get_state_def(current_state)
	var col_off: int = int(def.get("col_offset", 0))
	var local_frame: int = _step_idx
	if def.has("frame_sequence"):
		var seq: Array = def["frame_sequence"] as Array
		if not seq.is_empty():
			local_frame = int(seq[clampi(_step_idx, 0, seq.size() - 1)])
	return {
		"state": current_state,
		"anim_source": str(def.get("anim_source", "idle")),
		"hframes": int(def.get("hframes", 4)),
		"frame_col": col_off + local_frame,
		"local_frame": local_frame,
		"completed_state": _last_completed_state,
	}


func get_debug_info() -> Dictionary:
	var spec: Dictionary = get_current_pose_spec()
	return {
		"state": current_state,
		"previous_state": previous_state,
		"anim_source": spec["anim_source"],
		"frame_col": spec["frame_col"],
		"hframes": spec["hframes"],
		"registered_states": _states.size(),
	}
