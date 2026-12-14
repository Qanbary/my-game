class_name SSNEEquipmentInteractionController
extends RefCounted
## Seven Seals — Phase 04: Transactional Modular Dressing, Undressing & Equipment Interaction Controller
## - Authoritative inventory ownership & atomic transaction lifecycle:
##   verify ownership -> reserve item -> play family-specific dressing animation ->
##   handle animation events (on_grab_item / on_attach_item / on_adjust_fit / on_detach_item / on_store_item) ->
##   commit state & emit save-safe signal OR rollback cleanly on interruption
## - Enforces temporary item states:
##   IN_INVENTORY / IN_HAND / BEING_EQUIPPED / EQUIPPED / BEING_REMOVED / BEING_STORED / CARRIED / HIDDEN
## - Supports multi-part outfit queues (Full Dressing / Full Undressing) with atomic per-item commits

signal interaction_started(tx_info: Dictionary)
signal interaction_event_fired(event_name: String, tx_info: Dictionary)
signal transaction_committed(tx_info: Dictionary)
signal transaction_rolled_back(reason: String, tx_info: Dictionary)
signal queue_completed(is_equip: bool)

const INTERACTION_MATRIX_PATH: String = "res://data/book1/character_modular/equipment_interaction_matrix.json"

var _matrix: Dictionary = {}
var _families: Dictionary = {}
var _pilot_items: Dictionary = {}
var _legacy_items: Dictionary = {}

var _fsm = null
var _composer: Node3D = null

# Authoritative ownership store for standalone preview or bound player inventory
# Keys: item_id -> temporary state string
var _item_states: Dictionary = {}
var _inventory_bag: Array[String] = []
var _equipped_slots: Dictionary = {}  # slot_id -> item_id
var _reserved_items: Dictionary = {}  # item_id -> true

# Active in-flight transaction & atomic rollback snapshot
var _active_tx: Dictionary = {}
var _tx_snapshot: Dictionary = {}
var _last_event_name: String = "NONE"
var _last_tx_result: String = "IDLE"

# Multi-part outfit queue (processed atomically one item at a time)
var _tx_queue: Array[Dictionary] = []
var _queue_mode_equip: bool = true
var _combat_locked: bool = false


func _init() -> void:
	_load_matrix()


func _load_matrix() -> void:
	if FileAccess.file_exists(INTERACTION_MATRIX_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INTERACTION_MATRIX_PATH))
		if parsed is Dictionary:
			_matrix = parsed as Dictionary
			_families = _matrix.get("families", {}) as Dictionary
			_pilot_items = _matrix.get("pilot_items", {}) as Dictionary
			_legacy_items = _matrix.get("legacy_items", {}) as Dictionary


func bind_systems(fsm_ref, composer_ref: Node3D) -> void:
	_fsm = fsm_ref
	_composer = composer_ref


func set_combat_locked(locked: bool) -> void:
	_combat_locked = locked
	if locked and has_active_transaction():
		interrupt_and_rollback("combat_engaged")


func has_active_transaction() -> bool:
	return not _active_tx.is_empty()


func get_item_profile(item_id: String) -> Dictionary:
	if _pilot_items.has(item_id):
		return (_pilot_items[item_id] as Dictionary).duplicate(true)
	if _legacy_items.has(item_id):
		return (_legacy_items[item_id] as Dictionary).duplicate(true)
	return {}


func get_full_dressing_order() -> Array:
	return _matrix.get("full_dressing_order", []) as Array


func get_full_undressing_order() -> Array:
	return _matrix.get("full_undressing_order", []) as Array


func seed_ownership_state(bag_ids: Array, equipped_map: Dictionary) -> void:
	# Initialize authoritative ownership mirror without creating duplicate items
	_inventory_bag.clear()
	_equipped_slots.clear()
	_reserved_items.clear()
	_item_states.clear()

	for slot_id in equipped_map.keys():
		var iid: String = str(equipped_map[slot_id])
		if iid.is_empty():
			continue
		_equipped_slots[str(slot_id)] = iid
		var prof: Dictionary = get_item_profile(iid)
		_item_states[iid] = str(prof.get("target_visual_state", "EQUIPPED"))

	for b_v in bag_ids:
		var iid: String = str(b_v)
		if iid.is_empty():
			continue
		if _equipped_slots.values().has(iid):
			continue  # Invariant: never simultaneously in inventory and equipped
		if not _inventory_bag.has(iid):
			_inventory_bag.append(iid)
			_item_states[iid] = "IN_INVENTORY"


func get_item_temp_state(item_id: String) -> String:
	return str(_item_states.get(item_id, "IN_INVENTORY"))


func get_inventory_bag() -> Array[String]:
	return _inventory_bag.duplicate()


func get_equipped_slots() -> Dictionary:
	return _equipped_slots.duplicate()


func _capture_snapshot() -> Dictionary:
	return {
		"inventory_bag": _inventory_bag.duplicate(),
		"equipped_slots": _equipped_slots.duplicate(true),
		"item_states": _item_states.duplicate(true),
		"composer_slots": _composer.get_active_slots_snapshot() if (_composer != null and _composer.has_method("get_active_slots_snapshot")) else {},
	}


func begin_equip_transaction(item_id: String, tint_col: Color = Color(1, 1, 1, 1)) -> bool:
	if _combat_locked or has_active_transaction() or _fsm == null or _composer == null:
		return false
	if _reserved_items.has(item_id):
		return false
	# 1. Verify ownership in inventory
	if not _inventory_bag.has(item_id):
		return false
	var prof: Dictionary = get_item_profile(item_id)
	if prof.is_empty():
		return false
	var slot_id: String = str(prof.get("slot", ""))
	var fam_name: String = str(prof.get("family", "dress_upper"))
	var fam: Dictionary = _families.get(fam_name, {}) as Dictionary
	if slot_id.is_empty() or fam.is_empty():
		return false

	# 2. Capture atomic rollback snapshot & reserve item
	_tx_snapshot = _capture_snapshot()
	_reserved_items[item_id] = true
	_inventory_bag.erase(item_id)
	_item_states[item_id] = "BEING_EQUIPPED"

	var prev_equipped_id: String = str(_equipped_slots.get(slot_id, ""))
	_active_tx = {
		"type": "EQUIP",
		"item_id": item_id,
		"slot_id": slot_id,
		"prev_item_id": prev_equipped_id,
		"family": fam_name,
		"prop_col": int(prof.get("prop_col", 0)),
		"target_visual_state": str(prof.get("target_visual_state", "EQUIPPED")),
		"tint": tint_col,
		"committed": false,
	}

	# 3. Start family-specific FSM sequence
	var ok: bool = _fsm.start_dressing_interaction(
		true,
		int(fam.get("col_offset", 0)),
		float(prof.get("speed_scale", 1.0)),
		fam.get("equip_phases", {}) as Dictionary
	)
	if not ok:
		_restore_snapshot("fsm_rejected_equip")
		return false

	_last_tx_result = "EQUIPPING: " + item_id
	interaction_started.emit(_active_tx.duplicate(true))
	_process_fsm_events()
	return true


func begin_unequip_transaction(slot_id: String) -> bool:
	if _combat_locked or has_active_transaction() or _fsm == null or _composer == null:
		return false
	if not _equipped_slots.has(slot_id):
		return false
	var item_id: String = str(_equipped_slots[slot_id])
	if item_id.is_empty() or _reserved_items.has(item_id):
		return false

	var prof: Dictionary = get_item_profile(item_id)
	if prof.is_empty():
		return false
	var fam_name: String = str(prof.get("family", "dress_upper"))
	var fam: Dictionary = _families.get(fam_name, {}) as Dictionary
	if fam.is_empty():
		return false

	# 1. Capture atomic rollback snapshot & reserve item
	_tx_snapshot = _capture_snapshot()
	_reserved_items[item_id] = true
	_item_states[item_id] = "BEING_REMOVED"

	_active_tx = {
		"type": "UNEQUIP",
		"item_id": item_id,
		"slot_id": slot_id,
		"family": fam_name,
		"prop_col": int(prof.get("prop_col", 0)),
		"tint": Color(1, 1, 1, 1),
		"committed": false,
	}

	# 2. Start family-specific FSM unequip sequence
	var ok: bool = _fsm.start_dressing_interaction(
		false,
		int(fam.get("col_offset", 0)),
		float(prof.get("speed_scale", 1.0)),
		fam.get("unequip_phases", {}) as Dictionary
	)
	if not ok:
		_restore_snapshot("fsm_rejected_unequip")
		return false

	_last_tx_result = "REMOVING: " + item_id
	interaction_started.emit(_active_tx.duplicate(true))
	_process_fsm_events()
	return true


func begin_full_dressing_sequence() -> bool:
	if _combat_locked:
		return false
	_tx_queue.clear()
	_queue_mode_equip = true
	for iid_v in get_full_dressing_order():
		var iid: String = str(iid_v)
		if _inventory_bag.has(iid):
			_tx_queue.append({"type": "EQUIP", "item_id": iid})
	if _tx_queue.is_empty():
		return false
	if not has_active_transaction():
		return _pump_next_queued_tx()
	return true


func begin_full_undressing_sequence() -> bool:
	if _combat_locked:
		return false
	_tx_queue.clear()
	_queue_mode_equip = false
	for iid_v in get_full_undressing_order():
		var iid: String = str(iid_v)
		var prof: Dictionary = get_item_profile(iid)
		var sid: String = str(prof.get("slot", ""))
		if not sid.is_empty() and str(_equipped_slots.get(sid, "")) == iid:
			_tx_queue.append({"type": "UNEQUIP", "slot_id": sid})
	if _tx_queue.is_empty():
		return false
	if not has_active_transaction():
		return _pump_next_queued_tx()
	return true


func interrupt_and_rollback(reason: String = "interrupted") -> void:
	_tx_queue.clear()
	if not has_active_transaction():
		return
	if _fsm != null and _fsm.is_in_interaction():
		_fsm.cancel_interaction()
	_restore_snapshot(reason)


func tick() -> void:
	_process_fsm_events()
	if not has_active_transaction() and not _tx_queue.is_empty():
		if _fsm != null and not _fsm.is_in_interaction():
			_pump_next_queued_tx()


func _pump_next_queued_tx() -> bool:
	while not _tx_queue.is_empty():
		var nxt: Dictionary = _tx_queue.pop_front() as Dictionary
		if str(nxt.get("type", "")) == "EQUIP":
			if begin_equip_transaction(str(nxt.get("item_id", ""))):
				return true
		elif str(nxt.get("type", "")) == "UNEQUIP":
			if begin_unequip_transaction(str(nxt.get("slot_id", ""))):
				return true
	queue_completed.emit(_queue_mode_equip)
	return false


func _process_fsm_events() -> void:
	if _fsm == null:
		return
	var events: Array[String] = _fsm.consume_pending_events()
	for ev in events:
		_handle_animation_event(ev)


func _handle_animation_event(event_name: String) -> void:
	_last_event_name = event_name
	if not has_active_transaction():
		return

	var tx_type: String = str(_active_tx.get("type", ""))
	var item_id: String = str(_active_tx.get("item_id", ""))
	var slot_id: String = str(_active_tx.get("slot_id", ""))
	var prop_col: int = int(_active_tx.get("prop_col", 0))
	var tint_col: Color = _active_tx.get("tint", Color(1, 1, 1, 1)) as Color

	interaction_event_fired.emit(event_name, _active_tx.duplicate(true))

	match event_name:
		"on_grab_item":
			# Item physically appears in character's hands
			_item_states[item_id] = "IN_HAND"
			if _composer != null:
				_composer.show_held_interaction_prop(prop_col, "hand_r", tint_col)

		"on_attach_item":
			# Item leaves hands and physically attaches to the modular body slot
			if _composer != null:
				_composer.hide_held_interaction_prop()
				var target_st: String = str(_active_tx.get("target_visual_state", "EQUIPPED"))
				_composer.equip_item(item_id, target_st, tint_col)
			_item_states[item_id] = str(_active_tx.get("target_visual_state", "EQUIPPED"))

		"on_adjust_fit":
			# Secondary settle/fasten moment (safe hook for cloth/leather/metal SFX)
			pass

		"on_detach_item":
			# Item detaches from modular body slot and enters character's hands
			if _composer != null:
				_composer.unequip_slot(slot_id)
				_composer.show_held_interaction_prop(prop_col, "hand_r", tint_col)
			_item_states[item_id] = "IN_HAND"

		"on_store_item":
			# Item leaves character's hands and moves into inventory storage
			if _composer != null:
				_composer.hide_held_interaction_prop()
			_item_states[item_id] = "BEING_STORED"

		"on_transaction_commit":
			_commit_active_transaction(tx_type, item_id, slot_id)

		"on_transaction_rollback":
			_restore_snapshot("fsm_interrupted")


func _commit_active_transaction(tx_type: String, item_id: String, slot_id: String) -> void:
	if tx_type == "EQUIP":
		var prev_id: String = str(_active_tx.get("prev_item_id", ""))
		if not prev_id.is_empty() and prev_id != item_id:
			if not _inventory_bag.has(prev_id):
				_inventory_bag.append(prev_id)
			_item_states[prev_id] = "IN_INVENTORY"
		_equipped_slots[slot_id] = item_id
		_item_states[item_id] = str(_active_tx.get("target_visual_state", "EQUIPPED"))
	elif tx_type == "UNEQUIP":
		_equipped_slots.erase(slot_id)
		if not _inventory_bag.has(item_id):
			_inventory_bag.append(item_id)
		_item_states[item_id] = "IN_INVENTORY"

	if _composer != null:
		_composer.hide_held_interaction_prop()
	_reserved_items.erase(item_id)
	_active_tx["committed"] = true
	var committed_copy: Dictionary = _active_tx.duplicate(true)
	_active_tx.clear()
	_tx_snapshot.clear()
	_last_tx_result = "COMMITTED (%s: %s)" % [tx_type, item_id]
	transaction_committed.emit(committed_copy)


func _restore_snapshot(reason: String) -> void:
	var failed_copy: Dictionary = _active_tx.duplicate(true)
	if not _tx_snapshot.is_empty():
		_inventory_bag.clear()
		for b_v in (_tx_snapshot.get("inventory_bag", []) as Array):
			_inventory_bag.append(str(b_v))
		_equipped_slots = (_tx_snapshot.get("equipped_slots", {}) as Dictionary).duplicate(true)
		_item_states = (_tx_snapshot.get("item_states", {}) as Dictionary).duplicate(true)
		if _composer != null and _composer.has_method("restore_active_slots_snapshot"):
			_composer.restore_active_slots_snapshot(_tx_snapshot.get("composer_slots", {}) as Dictionary)
	if _composer != null:
		_composer.hide_held_interaction_prop()
	_reserved_items.clear()
	_active_tx.clear()
	_tx_snapshot.clear()
	_last_event_name = "on_transaction_rollback"
	_last_tx_result = "ROLLED_BACK (%s)" % reason
	transaction_rolled_back.emit(reason, failed_copy)


func get_debug_report() -> Dictionary:
	return {
		"has_active_tx": has_active_transaction(),
		"active_tx": _active_tx.duplicate(true),
		"queue_remaining": _tx_queue.size(),
		"bag_count": _inventory_bag.size(),
		"equipped_count": _equipped_slots.size(),
		"reserved_count": _reserved_items.size(),
		"last_event": _last_event_name,
		"last_result": _last_tx_result,
		"combat_locked": _combat_locked,
		"families_loaded": _families.size(),
		"pilot_items_loaded": _pilot_items.size(),
		"legacy_items_loaded": _legacy_items.size(),
	}
