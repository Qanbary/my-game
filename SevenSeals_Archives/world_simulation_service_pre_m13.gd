extends Node
## Lightweight Offline Regional & NPC World Simulation Service (M6 — Autoload SSNEWorldSim).
## Manages 7-region live states (SECURE / THREATENED / DISRUPTED / RECOVERING),
## Day/Dusk/Night cycle, NPC routines, regional trade scarcity, gathering nodes & anti-exploit ledger.
## Note: Single-player offline simulation only — no multiplayer/MMO server claims.

signal world_state_changed(region_key: String, new_state: String)
signal time_phase_changed(phase_index: int, phase_name_fa: String)
signal discovery_unlocked(discovery_id: String)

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

# Regional material supply/demand & base price multipliers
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

var day_count: int = 1
var phase_index: int = 1  # 0=بامداد, 1=نیمروز, 2=غروب, 3=شب
var _sim_clock: float = 0.0
var region_states: Dictionary = {}
var discoveries: Dictionary = {}
var puzzles_solved: Dictionary = {}
var claimed_rewards: Dictionary = {}
var gathered_nodes: Dictionary = {}
var regional_stock_bought: Dictionary = {}


func _ready() -> void:
	reset_world()


func _process(delta: float) -> void:
	# Very lightweight offline time cycle (1 phase every 95 seconds of active play)
	_sim_clock += delta
	if _sim_clock >= 95.0:
		_sim_clock = 0.0
		advance_time_phase(1)


func reset_world() -> void:
	day_count = 1
	phase_index = 1
	_sim_clock = 0.0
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


func advance_time_phase(steps: int = 1) -> void:
	for _i in range(maxi(1, steps)):
		phase_index = (phase_index + 1) % 4
		if phase_index == 0:
			day_count += 1
			# Refresh daily gathering nodes & merchant stock quotas on new dawn
			gathered_nodes.clear()
			regional_stock_bought.clear()
	time_phase_changed.emit(phase_index, get_phase_name_fa())


func get_phase_name_fa() -> String:
	return TIME_PHASES_FA[clampi(phase_index, 0, 3)]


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
	return clampf(mult, 0.72, 1.55)


func can_buy_regional_quota(region_key: String, item_id: String, limit: int = 6) -> bool:
	var key := "%s::%s" % [region_key, item_id]
	return int(regional_stock_bought.get(key, 0)) < limit


func record_regional_purchase(region_key: String, item_id: String) -> void:
	var key := "%s::%s" % [region_key, item_id]
	regional_stock_bought[key] = int(regional_stock_bought.get(key, 0)) + 1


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
	out.append("زمان جهان (آفلاین): روز %d — %s | کشفیات: %d | معماهای حل‌شده: %d" % [
		day_count, get_phase_name_fa(), discoveries.size(), puzzles_solved.size()
	])
	for rk in REGION_NAMES_FA.keys():
		out.append("• %s: %s" % [str(REGION_NAMES_FA[rk]), get_region_state_fa(rk)])
	return out


func serialize_state() -> Dictionary:
	return {
		"day_count": day_count,
		"phase_index": phase_index,
		"region_states": region_states.duplicate(true),
		"discoveries": discoveries.duplicate(true),
		"puzzles_solved": puzzles_solved.duplicate(true),
		"claimed_rewards": claimed_rewards.duplicate(true),
		"gathered_nodes": gathered_nodes.duplicate(true),
		"regional_stock_bought": regional_stock_bought.duplicate(true),
	}


func deserialize_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	day_count = maxi(1, int(data.get("day_count", 1)))
	phase_index = clampi(int(data.get("phase_index", 1)), 0, 3)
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
