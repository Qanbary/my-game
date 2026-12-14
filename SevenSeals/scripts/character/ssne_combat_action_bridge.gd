class_name SSNECombatActionBridge
extends RefCounted
## Seven Seals — Phase 05: Modular Weapon Handling, Combat, Defense, Bow, Seven Seals & Tool Action Bridge
## - Connects SSNEAnimationStateMachine + SSNEModularEquipmentComposer to authoritative M14 combat mechanics
## - Guarantees:
##   * Weapon draw/sheath & shield draw/return swap visual states at exact animation events (zero duplication)
##   * Single melee hit window per attack swing & single projectile spawn per bow release
##   * Distinct Seven Seals invocation identities (memory, oath, fire, blood, wisdom, shadow, fate)
##   * Gameplay-authoritative validation gate (never plays Seal release if rejected by cooldown/cost)

signal combat_event_fired(event_name: String, payload: Dictionary)
signal melee_hit_window_opened(attack_kind: String)
signal projectile_released(aim_dir_16: int)
signal parry_window_opened()
signal seal_effect_released(seal_key: String)
signal tool_action_contact(tool_kind: String)

const EVENTS_REG_PATH: String = "res://data/book1/character_modular/combat_animation_events.json"

const SEAL_FAMILY_COL: Dictionary = {
	"seal_channel_a": 8,
	"seal_channel_b": 12,
	"seal_channel_c": 16,
}

var _reg: Dictionary = {}
var _seals_db: Dictionary = {}
var _fsm = null
var _composer: Node3D = null

var active_seal_key: String = "fire"
var active_attack_kind: String = "LIGHT_ATTACK"
var active_tool_kind: String = "pickup_use"
var last_event_name: String = "NONE"

# Determinism guards preventing repeated hits or duplicate projectiles from one action
var _swing_hit_emitted: bool = false
var _projectile_emitted: bool = false
var _seal_release_emitted: bool = false


func _init() -> void:
	if FileAccess.file_exists(EVENTS_REG_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(EVENTS_REG_PATH))
		if parsed is Dictionary:
			_reg = parsed as Dictionary
			_seals_db = _reg.get("seven_seals", {}) as Dictionary


func bind_systems(fsm_ref, composer_ref: Node3D) -> void:
	_fsm = fsm_ref
	_composer = composer_ref


func get_seal_keys() -> Array:
	return ["memory", "oath", "fire", "blood", "wisdom", "shadow", "fate"]


func get_seal_display_name(seal_key: String) -> String:
	var rec: Dictionary = _seals_db.get(seal_key, {}) as Dictionary
	return str(rec.get("name_fa", seal_key))


func trigger_weapon_draw() -> bool:
	if _fsm == null:
		return false
	if _composer != null:
		_composer.hide_combat_overlay()
	return _fsm.request_state("WEAPON_DRAW", true)


func trigger_weapon_sheath() -> bool:
	if _fsm == null:
		return false
	if _composer != null:
		_composer.hide_combat_overlay()
	return _fsm.request_state("WEAPON_SHEATH", true)


func trigger_shield_draw() -> bool:
	if _fsm == null:
		return false
	return _fsm.request_state("SHIELD_DRAW", true)


func trigger_shield_return() -> bool:
	if _fsm == null:
		return false
	return _fsm.request_state("SHIELD_RETURN", true)


func trigger_melee_attack(attack_state: String = "LIGHT_ATTACK") -> bool:
	if _fsm == null:
		return false
	if not (attack_state in ["LIGHT_ATTACK", "HEAVY_ATTACK", "THRUST_ATTACK"]):
		attack_state = "LIGHT_ATTACK"
	active_attack_kind = attack_state
	_swing_hit_emitted = false
	if _composer != null:
		_composer.set_weapon_drawn(true)
	return _fsm.request_state(attack_state, true)


func trigger_block() -> bool:
	if _fsm == null:
		return false
	if _composer != null:
		_composer.set_shield_drawn(true)
	return _fsm.request_state("BLOCK", true)


func trigger_parry() -> bool:
	if _fsm == null:
		return false
	return _fsm.request_state("PARRY", true)


func resolve_parry_result(succeeded: bool) -> bool:
	if _fsm == null:
		return false
	return _fsm.request_state("PARRY_SUCCESS" if succeeded else "PARRY_FAILURE", true)


func trigger_guard_break() -> bool:
	if _fsm == null:
		return false
	return _fsm.request_state("GUARD_BREAK", true)


func trigger_bow_sequence() -> bool:
	if _fsm == null:
		return false
	_projectile_emitted = false
	return _fsm.request_state("BOW_DRAW", true)


func trigger_seal_ability(seal_key: String, gameplay_permitted: bool = true) -> bool:
	# Never imply an ability succeeded when gameplay rejects it (cooldown/resource/unlock check)
	if not gameplay_permitted or _fsm == null:
		last_event_name = "SEAL_REJECTED_BY_GAMEPLAY"
		return false
	var sk: String = seal_key if _seals_db.has(seal_key) else "fire"
	active_seal_key = sk
	_seal_release_emitted = false
	var rec: Dictionary = _seals_db.get(sk, {}) as Dictionary
	var fam: String = str(rec.get("family", "seal_channel_a"))
	var col_off: int = int(SEAL_FAMILY_COL.get(fam, 8))
	var dur_scale: float = float(rec.get("duration_scale", 1.0))
	return _fsm.start_seal_cast(col_off, dur_scale)


func trigger_tool_action(interact_mode: bool = false) -> bool:
	if _fsm == null:
		return false
	active_tool_kind = "interact" if interact_mode else "pickup_use"
	if _composer != null:
		_composer.show_combat_overlay(10, "hand_r")
	return _fsm.start_tool_action(24 if interact_mode else 20, 1.0)


func tick(facing_dir_16: int = 0) -> void:
	if _fsm == null:
		return
	var events: Array[String] = _fsm.consume_pending_events()
	for ev in events:
		_handle_event(ev, facing_dir_16)


func _handle_event(ev: String, facing_dir_16: int) -> void:
	last_event_name = ev
	var payload: Dictionary = {
		"dir_16": facing_dir_16,
		"attack": active_attack_kind,
		"seal": active_seal_key,
		"tool": active_tool_kind,
	}
	combat_event_fired.emit(ev, payload)

	match ev:
		"on_weapon_draw_grip":
			if _composer != null:
				_composer.set_weapon_drawn(true)
		"on_weapon_sheath_store":
			if _composer != null:
				_composer.set_weapon_drawn(false)
		"on_shield_draw_grip":
			if _composer != null:
				_composer.set_shield_drawn(true)
		"on_shield_return_back":
			if _composer != null:
				_composer.set_shield_drawn(false)
		"on_attack_startup":
			_swing_hit_emitted = false
		"on_attack_active":
			if not _swing_hit_emitted:
				_swing_hit_emitted = true
				if _composer != null:
					_composer.show_combat_overlay(11, "hand_r")
				melee_hit_window_opened.emit(active_attack_kind)
		"on_attack_recovery":
			if _composer != null:
				_composer.hide_combat_overlay()
		"on_parry_window_open":
			parry_window_opened.emit()
		"on_bow_nock":
			_projectile_emitted = false
			if _composer != null:
				_composer.show_combat_overlay(1, "hand_l")
		"on_projectile_release":
			if not _projectile_emitted:
				_projectile_emitted = true
				if _composer != null:
					_composer.show_combat_overlay(2, "hand_l")
				projectile_released.emit(facing_dir_16)
		"on_seal_prepare":
			_seal_release_emitted = false
		"on_seal_activate":
			var rec: Dictionary = _seals_db.get(active_seal_key, {}) as Dictionary
			if _composer != null:
				_composer.show_combat_overlay(int(rec.get("prop_col", 5)), "chest")
		"on_seal_release":
			if not _seal_release_emitted:
				_seal_release_emitted = true
				seal_effect_released.emit(active_seal_key)
		"on_tool_use":
			tool_action_contact.emit(active_tool_kind)
		"on_recovery_complete":
			if _composer != null:
				_composer.hide_combat_overlay()


func get_debug_report() -> Dictionary:
	return {
		"active_seal": active_seal_key,
		"active_attack": active_attack_kind,
		"active_tool": active_tool_kind,
		"last_event": last_event_name,
		"seals_registered": _seals_db.size(),
		"swing_hit_emitted": _swing_hit_emitted,
		"projectile_emitted": _projectile_emitted,
	}
