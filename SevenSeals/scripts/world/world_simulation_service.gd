extends Node
## M13 — Living World Intelligence & Simulation Core (Autoload SSNEWorldSim).
## Extends the existing M6–M12 World Simulation Service without duplicating services:
## - Layer A (Authoritative World State): World clock, 7 settlements, regional conditions,
##   production chains, caravans, multi-dimensional reputation, NPC memories, faction influence,
##   dynamic world events (Scenarios A–E), and persistent World Chronicle.
## - Layer B (LOD-Scheduled Simulation): Multi-frequency LOD 0/1/2/3 ticks (never every frame for remote regions).
## - Layer E (Persistence & Online/Offline Parity): Full save/load (SAVE_VERSION 4), bounded offline catch-up,
##   idempotent transaction/event ledger, and server-authoritative snapshot reconciliation.

signal world_state_changed(region_key: String, new_state: String)
signal time_phase_changed(phase_index: int, phase_name_fa: String)
signal discovery_unlocked(discovery_id: String)
signal m13_event_updated(event_id: String, new_state: String)
signal m13_caravan_updated(caravan_id: String, new_state: String)
signal m13_chronicle_added(entry: Dictionary)

const M13_DATA_PATH: String = "res://data/book1/m13_living_world_data.json"

const REGION_STATES_FA := {
	"SECURE": "امن و پایدار",
	"THREATENED": "تحت تهدید",
	"DISRUPTED": "مختل / زیر یورش",
	"RECOVERING": "در حال بازسازی",
}

const REGION_NAMES_FA := {
	"persis": "آبادی پارس",
	"royal_road": "ایستگاه راه شاهی",
	"nameless_ruin": "ویرانه بی‌نام",
	"royal_court": "دیوان اداری پارس",
	"red_pass": "گذرگاه سرخ",
	"west_watchpost": "دیده‌بانی غرب",
	"crown_in_dust": "پارسه (۳۳۰ ق.م)",
}

const TIME_PHASES_FA := ["بامداد", "نیمروز", "غروب", "شب"]

# Regional material supply/demand & base price multipliers (preserved from M6 + enriched by M13 storage)
const REGION_ECONOMY_PROFILE := {
	"persis": {
		"abundant": ["MAT-CLAY-TABLET", "MAT-LINEN-CLOTH", "CON-DATE-BREAD"],
		"scarce": ["MAT-IRON-ORE", "CON-FRONTIER-SALVE"],
		"base_mult": 1.00,
	},
	"royal_road": {
		"abundant": ["MAT-LEATHER-STRAP", "MAT-POMEGRANATE-OIL", "CON-HERB-INFUSION"],
		"scarce": ["MAT-ASH-RESIN", "MAT-IRON-ORE"],
		"base_mult": 0.96,
	},
	"nameless_ruin": {
		"abundant": ["MAT-ASH-RESIN", "MAT-BRONZE-INGOT"],
		"scarce": ["CON-DATE-BREAD", "CON-HERB-INFUSION"],
		"base_mult": 1.15,
	},
	"royal_court": {
		"abundant": ["MAT-CLAY-TABLET", "MAT-BRONZE-INGOT", "MAT-LINEN-CLOTH"],
		"scarce": ["MAT-MOUNTAIN-HERB", "MAT-ASH-RESIN"],
		"base_mult": 1.06,
	},
	"red_pass": {
		"abundant": ["MAT-IRON-ORE", "MAT-MOUNTAIN-HERB"],
		"scarce": ["CON-DATE-BREAD", "CON-FRONTIER-SALVE", "MAT-LINEN-CLOTH"],
		"base_mult": 1.12,
	},
	"west_watchpost": {
		"abundant": ["MAT-LEATHER-STRAP", "MAT-IRON-ORE"],
		"scarce": ["CON-HERB-INFUSION", "MAT-POMEGRANATE-OIL"],
		"base_mult": 1.14,
	},
	"crown_in_dust": {
		"abundant": ["MAT-ASH-RESIN", "MAT-BRONZE-INGOT"],
		"scarce": ["CON-DATE-BREAD", "CON-FRONTIER-SALVE", "CON-REPAIR-KIT"],
		"base_mult": 1.25,
	},
}

const NPC_ROUTINES := {
	"persis": [
		{"name_fa": "آذربد (سنگ‌خوان)", "day": "بررسی لوح‌ها کنار حیاط", "night": "نگهداری نسخه خطی در خانه"},
		{"name_fa": "کشاورز قنات", "day": "لایروبی کانال آب و آبیاری", "night": "استراحت کنار آب‌انبار"},
		{"name_fa": "پیشهٔ کارگاه پارس", "day": "تراش برنز و بافت کتان", "night": "بستن کرکره کارگاه"},
	],
	"royal_road": [
		{"name_fa": "بازرگان کاروانسرا", "day": "مبادله کالا و وزن‌کشی سیگلوس", "night": "بررسی انبار زیر نور مشعل"},
		{"name_fa": "نگهبان کاروان", "day": "اسکورت دروازه غربی", "night": "گشت شبانه پیرامون کاروانسرا"},
	],
	"royal_court": [
		{"name_fa": "کاتب دیوان پارس", "day": "ثبت مهرها و بازبینی اسناد", "night": "قفل‌گذاری خزانه لوح‌های گلی"},
	],
	"red_pass": [
		{"name_fa": "فرمانده دژ گذرگاه سرخ", "day": "هماهنگی برج‌های دیده‌بانی", "night": "بازرسی مشعل‌های هشدار دره"},
		{"name_fa": "دیده‌بان کوچ‌رو", "day": "رصد گردنه و جاده کاروان", "night": "گزارش تحرک سواران بی‌نشان"},
	],
	"west_watchpost": [
		{"name_fa": "بازرگان کاروان غرب", "day": "جمع‌آوری گزارش‌های جاده سارد", "night": "تعمیر ارابه برای حرکت سپیده‌دم"},
		{"name_fa": "سرگردان", "day": "نظاره افق غربی", "night": "رصد نشانه‌های خاموش مُهر نخست"},
	],
	"crown_in_dust": [
		{"name_fa": "زن سپیدپوش", "day": "هدایت بازماندگان در صفه پارسه", "night": "نگهبانی آستان محراب مُهر نخست"},
	],
}

# --- Core M6–M12 State (Preserved 100%) ---
var day_count: int = 1
var phase_index: int = 1  # 0=بامداد, 1=نیمروز, 2=غروب, 3=شب
var _sim_clock: float = 0.0
var region_states: Dictionary = {}
var discoveries: Dictionary = {}
var puzzles_solved: Dictionary = {}
var claimed_rewards: Dictionary = {}
var gathered_nodes: Dictionary = {}
var regional_stock_bought: Dictionary = {}

# --- M13 Living World State (Layer A) ---
var m13_data: Dictionary = {}
var sim_paused: bool = false
var time_scale: float = 1.0
var snapshot_version: int = 1
var last_saved_unix: int = 0
var active_region_key: String = "persis"

var _lod1_accum: float = 0.0
var _lod2_accum: float = 0.0
var _lod3_accum: float = 0.0

var settlements: Dictionary = {}          # region_key -> {condition, security, trade, storage, population, prod_progress}
var caravans: Dictionary = {}             # caravan_id -> {origin, destination, state, progress, escort, cargo, faction, ...}
var regional_reputation: Dictionary = {}  # region_key -> int (-100..100)
var npc_memories: Dictionary = {}         # npc_id -> Array[Dictionary] (bounded)
var faction_influence: Dictionary = {}    # faction_id -> Dictionary(region_key -> int)
var dynamic_events: Dictionary = {}       # event_id -> {state, region, scenario_code, title_fa, cause_fa, ...}
var world_chronicle: Array = []           # Array[Dictionary] (PLAYER_HISTORY vs HISTORICAL_CANON)
var idempotency_ledger: Dictionary = {}   # key -> unix_time (prevents duplicate rewards/transactions)


func _ready() -> void:
	_load_m13_data()
	reset_world()


func _load_m13_data() -> void:
	if not FileAccess.file_exists(M13_DATA_PATH):
		m13_data = {}
		return
	var f: FileAccess = FileAccess.open(M13_DATA_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		m13_data = parsed as Dictionary


func _process(delta: float) -> void:
	if sim_paused:
		return
	var dt: float = delta * clampf(time_scale, 0.25, 4.0)

	# World Clock (1 phase every 95s of active play)
	var phase_dur: float = float((m13_data.get("simulation_clock", {}) as Dictionary).get("phase_duration_sec", 95.0))
	_sim_clock += dt
	if _sim_clock >= phase_dur:
		_sim_clock = 0.0
		advance_time_phase(1)

	# Multi-LOD Simulation Scheduler (Android-friendly: never updates remote regions every frame)
	var lod_cfg: Dictionary = (m13_data.get("simulation_clock", {}) as Dictionary).get("lod_intervals_sec", {})
	var lod1_iv: float = float(lod_cfg.get("lod1_nearby_region", 4.0))
	var lod2_iv: float = float(lod_cfg.get("lod2_remote_regions", 15.0))
	var lod3_iv: float = float(lod_cfg.get("lod3_long_term_world", 45.0))

	_lod1_accum += dt
	if _lod1_accum >= lod1_iv:
		_lod1_accum = 0.0
		_tick_lod1_nearby()

	_lod2_accum += dt
	if _lod2_accum >= lod2_iv:
		_lod2_accum = 0.0
		_tick_lod2_remote()

	_lod3_accum += dt
	if _lod3_accum >= lod3_iv:
		_lod3_accum = 0.0
		_tick_lod3_long_term()


func reset_world() -> void:
	day_count = 1
	phase_index = 1
	_sim_clock = 0.0
	_lod1_accum = 0.0
	_lod2_accum = 0.0
	_lod3_accum = 0.0
	snapshot_version = 1
	last_saved_unix = int(Time.get_unix_time_from_system())

	region_states = {
		"persis": "THREATENED",
		"royal_road": "THREATENED",
		"nameless_ruin": "DISRUPTED",
		"royal_court": "SECURE",
		"red_pass": "DISRUPTED",
		"west_watchpost": "THREATENED",
		"crown_in_dust": "DISRUPTED",
	}
	discoveries = {}
	puzzles_solved = {}
	claimed_rewards = {}
	gathered_nodes = {}
	regional_stock_bought = {}
	idempotency_ledger = {}

	_init_m13_state_from_data()


func _init_m13_state_from_data() -> void:
	settlements = {}
	var src_stl: Dictionary = m13_data.get("settlements", {})
	for rk in src_stl.keys():
		var s: Dictionary = src_stl[rk]
		settlements[rk] = {
			"id": str(s.get("id", "STL-" + str(rk))),
			"name_fa": str(s.get("name_fa", REGION_NAMES_FA.get(rk, rk))),
			"population": int(s.get("population", 50)),
			"condition": str(s.get("initial_condition", "STABLE")),
			"security": int(s.get("initial_security", 50)),
			"trade": int(s.get("initial_trade", 50)),
			"storage": (s.get("storage", {}) as Dictionary).duplicate(true),
			"prod_progress": 0,
		}

	caravans = {}
	for c_v in m13_data.get("caravans", []):
		if typeof(c_v) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = c_v
		var cid: String = str(c.get("id", ""))
		caravans[cid] = {
			"id": cid,
			"name_fa": str(c.get("name_fa", cid)),
			"origin": str(c.get("origin", "persis")),
			"destination": str(c.get("destination", "royal_road")),
			"route": (c.get("route", []) as Array).duplicate(true),
			"faction": str(c.get("faction", "FACTION-TRADE")),
			"escort_strength": int(c.get("escort_strength", 50)),
			"state": str(c.get("initial_state", "PREPARING")),
			"progress": 0.25 if str(c.get("initial_state", "")) == "TRAVELING" else 0.0,
			"cargo": (c.get("cargo", {}) as Dictionary).duplicate(true),
			"associated_event": str(c.get("associated_event", "")),
		}

	regional_reputation = {}
	for rk in REGION_NAMES_FA.keys():
		regional_reputation[rk] = 5 if rk == "persis" else 0

	npc_memories = {}
	faction_influence = {}
	var fstrats: Dictionary = m13_data.get("faction_strategies", {})
	for fid in fstrats.keys():
		faction_influence[fid] = ((fstrats[fid] as Dictionary).get("initial_influence", {}) as Dictionary).duplicate(true)

	dynamic_events = {}
	for sc_v in m13_data.get("integrated_scenarios", []):
		if typeof(sc_v) != TYPE_DICTIONARY:
			continue
		var sc: Dictionary = sc_v
		var eid: String = str(sc.get("event_id", ""))
		var code: String = str(sc.get("scenario_code", ""))
		# Scenarios A–D start ACTIVE based on regional conditions; Scenario E starts GENERATED until chained or triggered
		var init_state: String = "GENERATED" if code == "E" else "ACTIVE"
		dynamic_events[eid] = {
			"event_id": eid,
			"scenario_code": code,
			"category": str(sc.get("category", "ECONOMIC")),
			"region": str(sc.get("region", "persis")),
			"title_fa": str(sc.get("title_fa", eid)),
			"cause_fa": str(sc.get("cause_fa", "")),
			"action_label_fa": str(sc.get("action_label_fa", "مشارکت در رویداد")),
			"state": init_state,
			"started_day": day_count,
			"resolved_day": 0,
		}

	world_chronicle = []
	for anchor_v in m13_data.get("historical_canon_anchors", []):
		if typeof(anchor_v) == TYPE_DICTIONARY:
			world_chronicle.append((anchor_v as Dictionary).duplicate(true))


func advance_time_phase(steps: int = 1) -> void:
	var bounded_steps: int = clampi(steps, 1, 12)
	for _i in range(bounded_steps):
		phase_index = (phase_index + 1) % 4
		if phase_index == 0:
			day_count += 1
			gathered_nodes.clear()
			regional_stock_bought.clear()
		_advance_production_chains_phase()
		_advance_caravans_phase()
	time_phase_changed.emit(phase_index, get_phase_name_fa())


func _tick_lod1_nearby() -> void:
	# Evaluate local settlement condition & security linkage for active_region_key
	if settlements.has(active_region_key):
		_recompute_settlement_condition(active_region_key)


func _tick_lod2_remote() -> void:
	# Lightweight aggregated caravan progress for remote routes
	for cid in caravans.keys():
		var c: Dictionary = caravans[cid]
		if str(c.get("state", "")) == "TRAVELING":
			var prog: float = float(c.get("progress", 0.0)) + 0.14
			if prog >= 1.0:
				_complete_caravan_arrival(cid)
			else:
				c["progress"] = prog


func _tick_lod3_long_term() -> void:
	# Recompute all 7 settlements and check Scenario E reputation trigger
	for rk in settlements.keys():
		_recompute_settlement_condition(rk)
	var rep_evt: Dictionary = dynamic_events.get("EVT-M13-REP-01", {})
	if not rep_evt.is_empty() and str(rep_evt.get("state", "")) == "GENERATED":
		var persis_rep: int = int(regional_reputation.get("persis", 0))
		var road_rep: int = int(regional_reputation.get("royal_road", 0))
		if persis_rep >= 15 or road_rep >= 15:
			rep_evt["state"] = "ACTIVE"
			m13_event_updated.emit("EVT-M13-REP-01", "ACTIVE")


func _advance_production_chains_phase() -> void:
	var cond_defs: Dictionary = m13_data.get("settlement_conditions", {})
	for pc_v in m13_data.get("production_chains", []):
		if typeof(pc_v) != TYPE_DICTIONARY:
			continue
		var pc: Dictionary = pc_v
		var rk: String = str(pc.get("region", ""))
		if not settlements.has(rk):
			continue
		var stl: Dictionary = settlements[rk]
		var cond: String = str(stl.get("condition", "STABLE"))
		var pmult: float = float((cond_defs.get(cond, {}) as Dictionary).get("prod_mult", 1.0))
		if pmult < 0.50:
			continue  # Disrupted/Damaged workshops pause production until recovered
		var storage: Dictionary = stl.get("storage", {})
		var inputs: Dictionary = pc.get("inputs", {})
		var can_produce: bool = true
		for inp_id in inputs.keys():
			if int(storage.get(inp_id, 0)) < int(inputs[inp_id]):
				can_produce = false
				break
		if not can_produce:
			continue
		for inp_id in inputs.keys():
			storage[inp_id] = maxi(0, int(storage.get(inp_id, 0)) - int(inputs[inp_id]))
		var out_d: Dictionary = pc.get("output", {})
		var out_id: String = str(out_d.get("item_id", ""))
		var out_qty: int = int(out_d.get("qty", 1))
		if not out_id.is_empty():
			storage[out_id] = clampi(int(storage.get(out_id, 0)) + out_qty, 0, 30)


func _advance_caravans_phase() -> void:
	for cid in caravans.keys():
		var c: Dictionary = caravans[cid]
		var st: String = str(c.get("state", "PREPARING"))
		var dest: String = str(c.get("destination", "royal_road"))
		var dest_sec: int = int((settlements.get(dest, {}) as Dictionary).get("security", 50))
		if st == "PREPARING":
			c["state"] = "TRAVELING" if dest_sec >= 40 else "WAITING"
			c["progress"] = 0.0
		elif st == "WAITING" and dest_sec >= 45:
			c["state"] = "TRAVELING"
			c["progress"] = 0.1
			m13_caravan_updated.emit(cid, "TRAVELING")
		elif st == "TRAVELING":
			if dest_sec < 30 and int(c.get("escort_strength", 50)) < 65:
				c["state"] = "DELAYED"
				m13_caravan_updated.emit(cid, "DELAYED")
			else:
				var prog: float = float(c.get("progress", 0.0)) + 0.35
				if prog >= 1.0:
					_complete_caravan_arrival(cid)
				else:
					c["progress"] = prog
		elif st == "ARRIVED":
			# Swap origin and destination for return trip
			var old_o: String = str(c.get("origin", "persis"))
			c["origin"] = dest
			c["destination"] = old_o
			c["state"] = "RETURNING"
			c["progress"] = 0.25
		elif st == "RETURNING":
			c["state"] = "PREPARING"
			c["progress"] = 0.0


func _complete_caravan_arrival(caravan_id: String) -> void:
	if not caravans.has(caravan_id):
		return
	var c: Dictionary = caravans[caravan_id]
	var dest: String = str(c.get("destination", ""))
	c["state"] = "ARRIVED"
	c["progress"] = 1.0
	if settlements.has(dest):
		var stl: Dictionary = settlements[dest]
		var storage: Dictionary = stl.get("storage", {})
		var cargo: Dictionary = c.get("cargo", {})
		for item_id in cargo.keys():
			storage[item_id] = clampi(int(storage.get(item_id, 0)) + int(cargo[item_id]), 0, 30)
		stl["trade"] = clampi(int(stl.get("trade", 50)) + 6, 0, 100)
	m13_caravan_updated.emit(caravan_id, "ARRIVED")


func _recompute_settlement_condition(region_key: String) -> void:
	if not settlements.has(region_key):
		return
	var stl: Dictionary = settlements[region_key]
	var sec: int = int(stl.get("security", 50))
	var trd: int = int(stl.get("trade", 50))
	var storage: Dictionary = stl.get("storage", {})
	var total_stock: int = 0
	for v in storage.values():
		total_stock += int(v)

	var new_cond: String = "STABLE"
	if region_key == "crown_in_dust":
		new_cond = "DAMAGED" if sec < 40 else "RECOVERING"
	elif sec < 32:
		new_cond = "DISRUPTED"
	elif sec < 52:
		new_cond = "THREATENED"
	elif total_stock < 8:
		new_cond = "SHORTAGE"
	elif sec >= 72 and trd >= 72:
		new_cond = "GROWING"
	else:
		new_cond = "STABLE"
	stl["condition"] = new_cond


# --- Multi-Dimensional Reputation & NPC Memory ---
func get_reputation_tier(score: int) -> Dictionary:
	for t_v in m13_data.get("reputation_tiers", []):
		if typeof(t_v) == TYPE_DICTIONARY:
			var t: Dictionary = t_v
			if score >= int(t.get("min", -100)) and score <= int(t.get("max", 100)):
				return t
	return {"id": "UNKNOWN", "label_fa": "ناشناخته", "price_mod": 1.0, "access": "STANDARD"}


func change_regional_reputation(region_key: String, delta: int) -> int:
	var cur: int = int(regional_reputation.get(region_key, 0))
	var nxt: int = clampi(cur + delta, -100, 100)
	regional_reputation[region_key] = nxt
	return nxt


func record_npc_memory(npc_id: String, summary_fa: String, importance: int = 2) -> void:
	if npc_id.is_empty():
		return
	var arr: Array = npc_memories.get(npc_id, [])
	arr.append({
		"day": day_count,
		"phase": get_phase_name_fa(),
		"importance": clampi(importance, 1, 5),
		"summary_fa": summary_fa,
	})
	var max_mem: int = int(((m13_data.get("simulation_clock", {}) as Dictionary).get("android_budgets", {}) as Dictionary).get("max_npc_memories_per_npc", 12))
	while arr.size() > max_mem:
		arr.pop_front()
	npc_memories[npc_id] = arr


func get_npc_memories(npc_id: String) -> Array:
	return npc_memories.get(npc_id, [])


# --- World Chronicle (PLAYER_HISTORY vs HISTORICAL_CANON) ---
func add_chronicle_entry(entry_id: String, region_key: String, title_fa: String, summary_fa: String, importance: int = 3) -> void:
	for existing in world_chronicle:
		if typeof(existing) == TYPE_DICTIONARY and str(existing.get("id", "")) == entry_id:
			return
	var entry: Dictionary = {
		"id": entry_id,
		"world_time_fa": "روز %d — %s" % [day_count, get_phase_name_fa()],
		"region": region_key,
		"title_fa": title_fa,
		"summary_fa": summary_fa,
		"importance": importance,
		"origin": "PLAYER_HISTORY",
	}
	world_chronicle.append(entry)
	var max_c: int = int(((m13_data.get("simulation_clock", {}) as Dictionary).get("android_budgets", {}) as Dictionary).get("max_chronicle_entries", 60))
	while world_chronicle.size() > max_c:
		# Never evict HISTORICAL_CANON anchors
		var evicted: bool = false
		for i in range(world_chronicle.size()):
			if str((world_chronicle[i] as Dictionary).get("origin", "")) != "HISTORICAL_CANON":
				world_chronicle.remove_at(i)
				evicted = true
				break
		if not evicted:
			break
	m13_chronicle_added.emit(entry)


# --- Integrated Gameplay Scenarios A–E (Idempotent Resolution) ---
func resolve_world_scenario(event_id: String, idempotency_key: String = "") -> Dictionary:
	var ikey: String = idempotency_key if not idempotency_key.is_empty() else ("M13-SCENARIO-" + event_id)
	if idempotency_ledger.has(ikey):
		return {"ok": false, "already_resolved": true, "message_fa": "این رویداد پیش‌تر ثبت و تکمیل شده است."}
	if not dynamic_events.has(event_id):
		return {"ok": false, "already_resolved": false, "message_fa": "رویداد یافت نشد."}

	var ev: Dictionary = dynamic_events[event_id]
	if str(ev.get("state", "")) == "RESOLVED":
		return {"ok": false, "already_resolved": true, "message_fa": "این رویداد پیش‌تر حل شده است."}

	# Find scenario spec from m13_data
	var spec: Dictionary = {}
	for sc_v in m13_data.get("integrated_scenarios", []):
		if typeof(sc_v) == TYPE_DICTIONARY and str((sc_v as Dictionary).get("event_id", "")) == event_id:
			spec = sc_v as Dictionary
			break
	if spec.is_empty():
		return {"ok": false, "already_resolved": false, "message_fa": "مشخصات رویداد در داده‌ها یافت نشد."}

	var cons: Dictionary = spec.get("consequences_on_resolve", {})
	var rk: String = str(spec.get("region", "persis"))

	# Apply idempotency lock FIRST
	idempotency_ledger[ikey] = int(Time.get_unix_time_from_system())
	ev["state"] = "RESOLVED"
	ev["resolved_day"] = day_count
	snapshot_version += 1

	# 1. Settlement condition, security, trade & storage consequences
	if settlements.has(rk):
		var stl: Dictionary = settlements[rk]
		stl["security"] = clampi(int(stl.get("security", 50)) + int(cons.get("security_delta", 0)), 0, 100)
		stl["trade"] = clampi(int(stl.get("trade", 50)) + int(cons.get("trade_delta", 0)), 0, 100)
		var new_cond: String = str(cons.get("settlement_condition", ""))
		if not new_cond.is_empty():
			stl["condition"] = new_cond
		var storage: Dictionary = stl.get("storage", {})
		var add_map: Dictionary = cons.get("storage_add", {})
		for item_id in add_map.keys():
			storage[item_id] = clampi(int(storage.get(item_id, 0)) + int(add_map[item_id]), 0, 30)
		if int(stl.get("security", 50)) >= 68:
			set_region_state(rk, "SECURE")
		else:
			set_region_state(rk, "RECOVERING")

	# 2. Caravan consequence
	var cid: String = str(cons.get("caravan_id", ""))
	var cst: String = str(cons.get("caravan_state", ""))
	if not cid.is_empty() and caravans.has(cid) and not cst.is_empty():
		caravans[cid]["state"] = cst
		if cst == "ARRIVED":
			_complete_caravan_arrival(cid)
		else:
			m13_caravan_updated.emit(cid, cst)

	# 3. Multi-dimensional reputation, faction & player rewards
	var reg_rep_d: int = int(cons.get("region_rep_delta", 10))
	change_regional_reputation(rk, reg_rep_d)
	var fid: String = str(cons.get("faction_id", ""))
	var fdelta: int = int(cons.get("faction_delta", 0))
	if not fid.is_empty() and fdelta != 0 and SSNEPlayerState != null:
		SSNEPlayerState.change_reputation(fid, fdelta)
		if faction_influence.has(fid):
			var fimap: Dictionary = faction_influence[fid]
			fimap[rk] = clampi(int(fimap.get(rk, 30)) + 8, 0, 100)

	var xp: int = int(cons.get("reward_xp", 0))
	var sig: int = int(cons.get("reward_siglos", 0))
	if SSNEPlayerState != null:
		if xp > 0:
			SSNEPlayerState.add_xp(xp)
		if sig > 0:
			SSNEPlayerState.add_siglos(sig)

	# 4. Record NPC memories in this region
	for npc_v in m13_data.get("npc_profiles", []):
		if typeof(npc_v) == TYPE_DICTIONARY and str((npc_v as Dictionary).get("region", "")) == rk:
			record_npc_memory(str((npc_v as Dictionary).get("npc_id", "")), str(spec.get("title_fa", "")) + " با کمک مسافر حل شد.", 4)

	# 5. Record World Chronicle entry
	add_chronicle_entry("CHR-" + event_id, rk, str(spec.get("title_fa", "")), str(spec.get("chronicle_fa", "")), 4)

	# 6. Event chain activation
	var chain_next: String = str(cons.get("chain_next_event", ""))
	if not chain_next.is_empty() and dynamic_events.has(chain_next):
		if str((dynamic_events[chain_next] as Dictionary).get("state", "")) == "GENERATED":
			dynamic_events[chain_next]["state"] = "ACTIVE"
			m13_event_updated.emit(chain_next, "ACTIVE")

	if SSNEAudio != null and SSNEAudio.has_method("play_sfx"):
		SSNEAudio.play_sfx("quest_complete")

	m13_event_updated.emit(event_id, "RESOLVED")
	return {
		"ok": true,
		"already_resolved": false,
		"xp": xp,
		"siglos": sig,
		"chronicle_fa": str(spec.get("chronicle_fa", "")),
	}


# --- Existing M6–M12 API (100% Preserved & Enriched by M13) ---
func get_phase_name_fa() -> String:
	return TIME_PHASES_FA[clampi(phase_index, 0, 3)]


func get_world_date_fa() -> String:
	return "روز %d — %s" % [day_count, get_phase_name_fa()]


func is_night_or_dusk() -> bool:
	return phase_index >= 2


func get_ambient_tint() -> Color:
	match phase_index:
		0:
			return Color(1.0, 0.96, 0.90, 1.0)
		1:
			return Color(1.0, 1.0, 1.0, 1.0)
		2:
			return Color(0.98, 0.86, 0.74, 1.0)
		_:
			return Color(0.74, 0.80, 0.94, 1.0)


func sync_states_from_quests() -> void:
	if SSNEQuestSystem == null:
		return
	var qs: Dictionary = SSNEQuestSystem.quest_states
	var obj: Dictionary = SSNEQuestSystem.objectives
	if qs.get("QST-B1-002") == "COMPLETED":
		set_region_state("persis", "SECURE")
	if qs.get("QST-B1-003") == "COMPLETED":
		set_region_state("royal_road", "RECOVERING" if qs.get("QST-B1-006") != "COMPLETED" else "SECURE")
	if qs.get("QST-B1-004") == "COMPLETED":
		set_region_state("nameless_ruin", "RECOVERING")
	if str(obj.get("red_pass_event_state", "")) == "SECURED":
		set_region_state("red_pass", "RECOVERING" if qs.get("SQ-B1-04") != "COMPLETED" else "SECURE")
	if qs.get("QST-B1-007") == "COMPLETED":
		set_region_state("west_watchpost", "RECOVERING")
	if qs.get("QST-B1-008") == "COMPLETED":
		set_region_state("crown_in_dust", "RECOVERING")


func set_region_state(region_key: String, new_state: String) -> void:
	if not REGION_STATES_FA.has(new_state):
		return
	if str(region_states.get(region_key, "")) == new_state:
		return
	region_states[region_key] = new_state
	world_state_changed.emit(region_key, new_state)


func get_region_state(region_key: String) -> String:
	sync_states_from_quests()
	return str(region_states.get(region_key, "SECURE"))


func get_region_state_fa(region_key: String) -> String:
	return str(REGION_STATES_FA.get(get_region_state(region_key), "پایدار"))


func get_region_price_multiplier(region_key: String, item_id: String) -> float:
	var profile: Dictionary = REGION_ECONOMY_PROFILE.get(region_key, {"abundant": [], "scarce": [], "base_mult": 1.0})
	var mult := float(profile.get("base_mult", 1.0))
	var state := get_region_state(region_key)
	match state:
		"DISRUPTED":
			mult *= 1.24
		"THREATENED":
			mult *= 1.10
		"RECOVERING":
			mult *= 1.03
		"SECURE":
			mult *= 0.94
	if (profile.get("abundant", []) as Array).has(item_id):
		mult *= 0.84
	elif (profile.get("scarce", []) as Array).has(item_id):
		mult *= 1.22

	# M13 Dynamic Supply/Demand + Settlement Condition + Regional Reputation modifier (strictly bounded)
	if settlements.has(region_key):
		var stl: Dictionary = settlements[region_key]
		var storage: Dictionary = stl.get("storage", {})
		if storage.has(item_id):
			var qty: int = int(storage.get(item_id, 0))
			if qty <= 2:
				mult *= 1.14
			elif qty >= 12:
				mult *= 0.90
		var cond: String = str(stl.get("condition", "STABLE"))
		var cond_mod: float = float(((m13_data.get("settlement_conditions", {}) as Dictionary).get(cond, {}) as Dictionary).get("price_mod", 1.0))
		mult *= cond_mod

	var rrep: int = int(regional_reputation.get(region_key, 0))
	var tier: Dictionary = get_reputation_tier(rrep)
	mult *= float(tier.get("price_mod", 1.0))

	return clampf(mult, 0.72, 1.55)


func can_buy_regional_quota(region_key: String, item_id: String, limit: int = 6) -> bool:
	var key := "%s::%s" % [region_key, item_id]
	return int(regional_stock_bought.get(key, 0)) < limit


func record_regional_purchase(region_key: String, item_id: String) -> void:
	var key := "%s::%s" % [region_key, item_id]
	regional_stock_bought[key] = int(regional_stock_bought.get(key, 0)) + 1
	# Also deduct from M13 settlement storage when tracked
	if settlements.has(region_key):
		var storage: Dictionary = (settlements[region_key] as Dictionary).get("storage", {})
		if storage.has(item_id):
			storage[item_id] = maxi(0, int(storage.get(item_id, 0)) - 1)


func claim_unique_reward(reward_key: String) -> bool:
	if claimed_rewards.get(reward_key, false):
		return false
	claimed_rewards[reward_key] = true
	return true


func is_reward_claimed(reward_key: String) -> bool:
	return bool(claimed_rewards.get(reward_key, false))


func can_gather_node(node_key: String) -> bool:
	return not bool(gathered_nodes.get(node_key, false))


func mark_node_gathered(node_key: String) -> void:
	gathered_nodes[node_key] = true


func unlock_discovery(discovery_id: String, title_fa: String, xp_reward: int = 35) -> bool:
	if discoveries.has(discovery_id):
		return false
	discoveries[discovery_id] = {
		"title_fa": title_fa,
		"day": day_count,
	}
	if SSNEPlayerState != null and xp_reward > 0:
		SSNEPlayerState.add_xp(xp_reward)
	add_chronicle_entry("DISC-" + discovery_id, active_region_key, title_fa, "کشف محیطی در سفر ثبت شد.", 2)
	discovery_unlocked.emit(discovery_id)
	return true


func mark_puzzle_solved(puzzle_id: String) -> bool:
	if puzzles_solved.get(puzzle_id, false):
		return false
	puzzles_solved[puzzle_id] = true
	return true


func is_puzzle_solved(puzzle_id: String) -> bool:
	return bool(puzzles_solved.get(puzzle_id, false))


func get_npc_routines_text_fa(region_key: String) -> PackedStringArray:
	var out := PackedStringArray()
	var list: Array = NPC_ROUTINES.get(region_key, [])
	var slot := "night" if is_night_or_dusk() else "day"
	for entry in list:
		out.append("• %s: %s" % [str(entry["name_fa"]), str(entry[slot])])
	return out


func format_world_status_report_fa() -> PackedStringArray:
	sync_states_from_quests()
	var out := PackedStringArray()
	out.append("زمان جهان: %s | کشفیات: %d | معماها: %d | رویدادهای تاریخچه: %d" % [
		get_world_date_fa(), discoveries.size(), puzzles_solved.size(), world_chronicle.size()
	])
	for rk in REGION_NAMES_FA.keys():
		var stl: Dictionary = settlements.get(rk, {})
		var sec: int = int(stl.get("security", 50))
		var trd: int = int(stl.get("trade", 50))
		var cond: String = str(stl.get("condition", "STABLE"))
		var cond_fa: String = str(((m13_data.get("settlement_conditions", {}) as Dictionary).get(cond, {}) as Dictionary).get("label_fa", cond))
		out.append("• %s: %s (وضعیت آبادی: %s | امنیت %d | تجارت %d)" % [
			str(REGION_NAMES_FA[rk]), get_region_state_fa(rk), cond_fa, sec, trd
		])
	return out


# --- Online Authoritative Snapshot Merge (Layer E) ---
func apply_server_snapshot(snapshot: Dictionary) -> bool:
	if snapshot.is_empty():
		return false
	var srv_ver: int = int(snapshot.get("snapshot_version", 0))
	if srv_ver < snapshot_version:
		return false  # Never regress newer authoritative state
	snapshot_version = srv_ver
	if snapshot.has("day_count"):
		day_count = maxi(1, int(snapshot["day_count"]))
	if snapshot.has("phase_index"):
		phase_index = clampi(int(snapshot["phase_index"]), 0, 3)
	if snapshot.has("settlements") and typeof(snapshot["settlements"]) == TYPE_DICTIONARY:
		for rk in (snapshot["settlements"] as Dictionary).keys():
			settlements[rk] = (snapshot["settlements"][rk] as Dictionary).duplicate(true)
	if snapshot.has("caravans") and typeof(snapshot["caravans"]) == TYPE_DICTIONARY:
		for cid in (snapshot["caravans"] as Dictionary).keys():
			caravans[cid] = (snapshot["caravans"][cid] as Dictionary).duplicate(true)
	if snapshot.has("chronicle") and typeof(snapshot["chronicle"]) == TYPE_ARRAY:
		for entry_v in (snapshot["chronicle"] as Array):
			if typeof(entry_v) == TYPE_DICTIONARY:
				var e: Dictionary = entry_v
				add_chronicle_entry(str(e.get("id", "")), str(e.get("region", "persis")), str(e.get("title_fa", "")), str(e.get("summary_fa", "")), int(e.get("importance", 3)))
	return true


func export_offline_sync_payload() -> Dictionary:
	var resolved_ids: Array[String] = []
	for eid in dynamic_events.keys():
		if str((dynamic_events[eid] as Dictionary).get("state", "")) == "RESOLVED":
			resolved_ids.append(str(eid))
	return {
		"snapshot_version": snapshot_version,
		"day_count": day_count,
		"phase_index": phase_index,
		"resolved_scenarios": resolved_ids,
		"idempotency_keys": idempotency_ledger.keys(),
	}


# --- Full Save/Load Persistence (SAVE_VERSION 4 Compatible) ---
func serialize_state() -> Dictionary:
	return {
		"m13_schema_version": "1.0.0",
		"day_count": day_count,
		"phase_index": phase_index,
		"snapshot_version": snapshot_version,
		"last_saved_unix": int(Time.get_unix_time_from_system()),
		"region_states": region_states.duplicate(true),
		"discoveries": discoveries.duplicate(true),
		"puzzles_solved": puzzles_solved.duplicate(true),
		"claimed_rewards": claimed_rewards.duplicate(true),
		"gathered_nodes": gathered_nodes.duplicate(true),
		"regional_stock_bought": regional_stock_bought.duplicate(true),
		"settlements": settlements.duplicate(true),
		"caravans": caravans.duplicate(true),
		"regional_reputation": regional_reputation.duplicate(true),
		"npc_memories": npc_memories.duplicate(true),
		"faction_influence": faction_influence.duplicate(true),
		"dynamic_events": dynamic_events.duplicate(true),
		"world_chronicle": world_chronicle.duplicate(true),
		"idempotency_ledger": idempotency_ledger.duplicate(true),
	}


func deserialize_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	day_count = maxi(1, int(data.get("day_count", 1)))
	phase_index = clampi(int(data.get("phase_index", 1)), 0, 3)
	snapshot_version = maxi(1, int(data.get("snapshot_version", 1)))
	last_saved_unix = int(data.get("last_saved_unix", int(Time.get_unix_time_from_system())))

	if data.has("region_states") and typeof(data["region_states"]) == TYPE_DICTIONARY:
		for k in data["region_states"].keys():
			region_states[k] = data["region_states"][k]
	if data.has("discoveries") and typeof(data["discoveries"]) == TYPE_DICTIONARY:
		discoveries = data["discoveries"].duplicate(true)
	if data.has("puzzles_solved") and typeof(data["puzzles_solved"]) == TYPE_DICTIONARY:
		puzzles_solved = data["puzzles_solved"].duplicate(true)
	if data.has("claimed_rewards") and typeof(data["claimed_rewards"]) == TYPE_DICTIONARY:
		claimed_rewards = data["claimed_rewards"].duplicate(true)
	if data.has("gathered_nodes") and typeof(data["gathered_nodes"]) == TYPE_DICTIONARY:
		gathered_nodes = data["gathered_nodes"].duplicate(true)
	if data.has("regional_stock_bought") and typeof(data["regional_stock_bought"]) == TYPE_DICTIONARY:
		regional_stock_bought = data["regional_stock_bought"].duplicate(true)

	# M13 Living World fields (safe fallback for v1–v3 saves)
	if data.has("settlements") and typeof(data["settlements"]) == TYPE_DICTIONARY and not (data["settlements"] as Dictionary).is_empty():
		settlements = data["settlements"].duplicate(true)
	if data.has("caravans") and typeof(data["caravans"]) == TYPE_DICTIONARY and not (data["caravans"] as Dictionary).is_empty():
		caravans = data["caravans"].duplicate(true)
	if data.has("regional_reputation") and typeof(data["regional_reputation"]) == TYPE_DICTIONARY:
		for rk in (data["regional_reputation"] as Dictionary).keys():
			regional_reputation[rk] = int(data["regional_reputation"][rk])
	if data.has("npc_memories") and typeof(data["npc_memories"]) == TYPE_DICTIONARY:
		npc_memories = data["npc_memories"].duplicate(true)
	if data.has("faction_influence") and typeof(data["faction_influence"]) == TYPE_DICTIONARY:
		faction_influence = data["faction_influence"].duplicate(true)
	if data.has("dynamic_events") and typeof(data["dynamic_events"]) == TYPE_DICTIONARY and not (data["dynamic_events"] as Dictionary).is_empty():
		dynamic_events = data["dynamic_events"].duplicate(true)
	if data.has("world_chronicle") and typeof(data["world_chronicle"]) == TYPE_ARRAY and not (data["world_chronicle"] as Array).is_empty():
		world_chronicle = data["world_chronicle"].duplicate(true)
	if data.has("idempotency_ledger") and typeof(data["idempotency_ledger"]) == TYPE_DICTIONARY:
		idempotency_ledger = data["idempotency_ledger"].duplicate(true)

	# Bounded Offline Elapsed-Time Catch-up (anti-exploit: capped at max_offline_catchup_days * 4 phases)
	var now_u: int = int(Time.get_unix_time_from_system())
	var elapsed_sec: int = maxi(0, now_u - last_saved_unix)
	if elapsed_sec >= 1800:  # At least 30 real minutes elapsed
		var max_days: int = int((m13_data.get("simulation_clock", {}) as Dictionary).get("max_offline_catchup_days", 3))
		var catchup_phases: int = clampi(int(elapsed_sec / 1800), 1, max_days * 4)
		advance_time_phase(catchup_phases)
