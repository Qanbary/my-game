extends Node
## Persistent Player Progression, Attributes, Specializations, Abilities, 4-Slot Equipment + Durability,
## Professions, Status Effects, Faction Reputation & Versioned Save/Load with v1/v2 -> v3 Migration (M1–M6).

signal stats_changed()
signal inventory_changed()
signal equipment_changed()
signal progression_changed()
signal status_changed(status_id: String, active: bool)
signal reputation_changed(faction_id: String, new_value: int)
signal save_completed(ok: bool, path: String)

const SAVE_PATH: String = "user://ssne_save_v1.json"
const SAVE_BACKUP_PATH: String = "user://ssne_save_v1.bak.json"
const SAVE_PRE_M6_BACKUP: String = "user://ssne_save_pre_m6_migration.json"
const SAVE_VERSION: int = 6
const M14_DATA_PATH: String = "res://data/book1/m14_rpg_master_data.json"
const DEFAULT_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"

const SPECIALIZATIONS := {
	"SPEC-VANGUARD": {
		"name_fa": "پیشقراول مرزی",
		"min_level": 2,
		"desc_fa": "+۱۸٪ ضربه نزدیک و سپر، +۲۵٪ برهم‌زدن تعادل دشمن | تعادل: -۱۰٪ ضربه دوربرد",
	},
	"SPEC-SCOUT": {
		"name_fa": "دیده‌بان راه شاهی",
		"min_level": 2,
		"desc_fa": "+۲۰٪ ضربه دوربرد، -۲۵٪ هزینه جاخالی، +۱۵٪ برداشت منابع | تعادل: -۱۰٪ حداکثر سلامت",
	},
	"SPEC-SCHOLAR": {
		"name_fa": "سنگ‌خوان آرشیو",
		"min_level": 2,
		"desc_fa": "+۲۵٪ قدرت مهارت‌ها، +۱۵٪ اعتبار جناحی و سود ساخت/تجارت | تعادل: -۱۰٪ ضربه نزدیک",
	},
}

const ABILITIES := {
	"ABL-DUST-STEP": {
		"id": "ABL-DUST-STEP",
		"name_fa": "گام غبار",
		"category": "combat",
		"min_level": 1,
		"stamina": 22.0,
		"cooldown": 2.2,
		"icon": "res://assets/ui/ico_skill_dust_step_ast_b1_099.png",
		"desc_fa": "جهش سریع و ضربه نزدیک موجی (در دسترس از ابتدا).",
	},
	"ABL-SHIELD-BRACE": {
		"id": "ABL-SHIELD-BRACE",
		"name_fa": "سپر استوار",
		"category": "combat",
		"min_level": 1,
		"stamina": 18.0,
		"cooldown": 5.5,
		"icon": "res://assets/ui/ico_skill_shield_brace_ast_b1_100.png",
		"desc_fa": "۳ ثانیه کاهش ۶۰٪ آسیب دریافتی و برهم‌زدن تعادل مهاجم.",
	},
	"ABL-SUNDER-STRIKE": {
		"id": "ABL-SUNDER-STRIKE",
		"name_fa": "ضربه شکافنده",
		"category": "combat",
		"min_level": 2,
		"stamina": 26.0,
		"cooldown": 4.5,
		"icon": "res://assets/ui/ico_skill_sunder_ast_b1_101.png",
		"desc_fa": "ضربه سنگین شکستن زره (ARMOR_BREAK به مدت ۶ ثانیه) و تلوتلو.",
	},
	"ABL-CRIPPLE-SHOT": {
		"id": "ABL-CRIPPLE-SHOT",
		"name_fa": "پرتاب کُندکننده",
		"category": "combat",
		"min_level": 2,
		"stamina": 20.0,
		"cooldown": 4.0,
		"icon": "res://assets/ui/ico_skill_cripple_shot_ast_b1_102.png",
		"desc_fa": "سنگ فلاخن دقیق با اثر کُندشدگی (SLOW) و خونریزی (BLEED).",
	},
	"ABL-STONE-FOCUS": {
		"id": "ABL-STONE-FOCUS",
		"name_fa": "تمرکز سنگ‌خوان",
		"category": "explore",
		"min_level": 1,
		"stamina": 20.0,
		"cooldown": 6.0,
		"icon": "res://assets/ui/ico_skill_stone_focus_ast_b1_103.png",
		"desc_fa": "بازیابی سلامت متناسب با بصیرت و پاک‌سازی خونریزی.",
	},
	"ABL-FORAGER-EYE": {
		"id": "ABL-FORAGER-EYE",
		"name_fa": "چشم کاروان",
		"category": "explore",
		"min_level": 2,
		"stamina": 16.0,
		"cooldown": 10.0,
		"icon": "res://assets/ui/ico_skill_forager_eye_ast_b1_104.png",
		"desc_fa": "تقویت برداشت مواد منطقه‌ای (+۱ منبع اضافه برای ۲۰ ثانیه).",
	},
	"ABL-FIELD-MEND": {
		"id": "ABL-FIELD-MEND",
		"name_fa": "مرمت میدانی",
		"category": "explore",
		"min_level": 2,
		"stamina": 24.0,
		"cooldown": 12.0,
		"icon": "res://assets/ui/ico_skill_field_mend_ast_b1_105.png",
		"desc_fa": "بازگرداندن ۲۵ واحد دوام تجهیزات پوشیده در میدان نبرد.",
	},
	"ABL-DIPLOMAT-SEAL": {
		"id": "ABL-DIPLOMAT-SEAL",
		"name_fa": "نشان هم‌پیمانی",
		"category": "explore",
		"min_level": 3,
		"stamina": 18.0,
		"cooldown": 15.0,
		"icon": "res://assets/ui/ico_skill_diplomat_seal_ast_b1_106.png",
		"desc_fa": "حالت الهام (INSPIRED) به مدت ۳۰ ثانیه: ۱۰٪ تخفیف تجارت و +۱۰٪ دفاع.",
	},
}

var player_name: String = "مسافر پارس"
var level: int = 1
var xp: int = 0
var xp_to_next: int = 100
var base_max_hp: int = 100
var max_hp: int = 100
var hp: int = 100
var max_stamina: float = 100.0
var stamina: float = 100.0
var siglos: int = 25

# M6 Progression
var attribute_points: int = 2
var skill_points: int = 1
var attributes: Dictionary = {
	"might": 5,
	"agility": 5,
	"endurance": 5,
	"insight": 5,
}
var specialization: String = ""
var unlocked_abilities: Array[String] = ["ABL-DUST-STEP", "ABL-STONE-FOCUS"]
var active_combat_ability: String = "ABL-DUST-STEP"
var active_explore_ability: String = "ABL-STONE-FOCUS"

# M6 Professions: { prof_id: { "rank": 1, "xp": 0 } }
var professions: Dictionary = {
	"PROF-SMITH": {"rank": 1, "xp": 0},
	"PROF-HERBAL": {"rank": 1, "xp": 0},
	"PROF-SCRIBE": {"rank": 1, "xp": 0},
}

# Canonical & economy inventory
var inventory: Dictionary = {}

# 4 Equipment slots (weapon, armor, shield, accessory)
var equipped: Dictionary = {
	"weapon": "",
	"armor": "",
	"shield": "",
	"accessory": "",
}

# Per-item durability { item_id: int }
var item_durability: Dictionary = {}

# Active player status timers { "BLEED": sec, "SLOW": sec, "GUARD": sec, "FORAGER": sec, "INSPIRED": sec }
var status_timers: Dictionary = {}
var _bleed_tick: float = 0.0

# Canonical Book I faction standings (-100 to +100)
var faction_rep: Dictionary = {
	"FACTION-ROYAL": 0,
	"FACTION-LOCAL": 10,
	"FACTION-TRADE": 5,
	"FACTION-ARCHIVE": 15,
	"FACTION-VEIL": 0,
	"FACTION-NOMAD": 0,
	"FACTION-PLAYER": 0,
}

var current_scene_path: String = DEFAULT_SCENE
var last_player_pos: Vector2 = Vector2(960, 860)
var last_migration_note: String = ""

# M14 RPG Gameplay, Character Development & Seven Seals State
var character_origin: String = "ORG-CARAVAN"
var max_focus: float = 100.0
var focus: float = 100.0
var item_improvements: Dictionary = {}
var unlocked_seals: Array[String] = ["SEAL-MEMORY"]
var active_seal_id: String = "SEAL-MEMORY"
var active_build_preset: String = "BUILD-SEAL-TACTICIAN"
var ability_ranks: Dictionary = {"ABL-DUST-STEP": 1, "ABL-STONE-FOCUS": 1}
var in_combat: bool = false
var _m14_data_cache: Dictionary = {}
var _poison_tick: float = 0.0
var _burn_tick: float = 0.0


func _process(delta: float) -> void:
	if status_timers.is_empty():
		return
	var expired: Array[String] = []
	for sid in status_timers.keys():
		status_timers[sid] = float(status_timers[sid]) - delta
		if float(status_timers[sid]) <= 0.0:
			expired.append(str(sid))
	if status_timers.has("BLEED"):
		_bleed_tick += delta
		if _bleed_tick >= 1.5:
			_bleed_tick = 0.0
			hp = maxi(1, hp - 4)
			stats_changed.emit()
	if status_timers.has("POISON"):
		_poison_tick += delta
		if _poison_tick >= 2.0:
			_poison_tick = 0.0
			hp = maxi(1, hp - 3)
			stats_changed.emit()
	if status_timers.has("BURN"):
		_burn_tick += delta
		if _burn_tick >= 1.2:
			_burn_tick = 0.0
			hp = maxi(1, hp - 5)
			stats_changed.emit()
	for sid in expired:
		status_timers.erase(sid)
		status_changed.emit(sid, false)


func reset_new_game() -> void:
	level = 1
	xp = 0
	xp_to_next = 100
	base_max_hp = 100
	attribute_points = 2
	skill_points = 1
	attributes = {"might": 5, "agility": 5, "endurance": 5, "insight": 5}
	specialization = ""
	unlocked_abilities = ["ABL-DUST-STEP", "ABL-STONE-FOCUS"]
	active_combat_ability = "ABL-DUST-STEP"
	active_explore_ability = "ABL-STONE-FOCUS"
	professions = {
		"PROF-SMITH": {"rank": 1, "xp": 0},
		"PROF-HERBAL": {"rank": 1, "xp": 0},
		"PROF-SCRIBE": {"rank": 1, "xp": 0},
	}
	equipped = {"weapon": "", "armor": "", "shield": "", "accessory": ""}
	item_durability = {}
	status_timers = {}
	item_improvements = {}
	unlocked_seals = ["SEAL-MEMORY"]
	active_seal_id = "SEAL-MEMORY"
	active_build_preset = "BUILD-SEAL-TACTICIAN"
	ability_ranks = {"ABL-DUST-STEP": 1, "ABL-STONE-FOCUS": 1}
	in_combat = false
	_recompute_derived_stats(true)
	stamina = max_stamina
	focus = max_focus
	siglos = 25
	inventory = {
		"CON-DATE-BREAD": 2,
		"MAT-LINEN-CLOTH": 2,
		"MAT-MOUNTAIN-HERB": 2,
	}
	faction_rep = {
		"FACTION-ROYAL": 0,
		"FACTION-LOCAL": 10,
		"FACTION-TRADE": 5,
		"FACTION-ARCHIVE": 15,
		"FACTION-VEIL": 0,
		"FACTION-NOMAD": 0,
		"FACTION-PLAYER": 0,
	}
	current_scene_path = DEFAULT_SCENE
	last_player_pos = Vector2(960, 860)
	if get_tree() != null and get_tree().root.has_node("SSNEWorldSim"):
		get_tree().root.get_node("SSNEWorldSim").call("reset_world")
	stats_changed.emit()
	inventory_changed.emit()
	equipment_changed.emit()
	progression_changed.emit()


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func set_region_transition(scene_path: String, spawn_pos: Vector2) -> void:
	current_scene_path = scene_path
	last_player_pos = spawn_pos
	if get_tree() != null and get_tree().root.has_node("SSNEWorldSim"):
		get_tree().root.get_node("SSNEWorldSim").call("advance_time_phase", 1)


# --- M6 ATTRIBUTES, SPECIALIZATIONS & ABILITIES ---

func allocate_attribute(attr_key: String) -> bool:
	if attribute_points <= 0 or not attributes.has(attr_key):
		return false
	attributes[attr_key] = int(attributes[attr_key]) + 1
	attribute_points -= 1
	_recompute_derived_stats(false)
	stats_changed.emit()
	progression_changed.emit()
	return true


func choose_specialization(spec_id: String) -> bool:
	if specialization != "" or not SPECIALIZATIONS.has(spec_id):
		return false
	var req_lvl := int(SPECIALIZATIONS[spec_id].get("min_level", 2))
	if level < req_lvl:
		return false
	specialization = spec_id
	_recompute_derived_stats(false)
	stats_changed.emit()
	progression_changed.emit()
	return true


func unlock_ability(ability_id: String) -> bool:
	if not ABILITIES.has(ability_id):
		return false
	if unlocked_abilities.has(ability_id):
		return false
	if skill_points <= 0:
		return false
	if level < int(ABILITIES[ability_id].get("min_level", 1)):
		return false
	skill_points -= 1
	unlocked_abilities.append(ability_id)
	equip_ability(ability_id)
	progression_changed.emit()
	return true


func equip_ability(ability_id: String) -> bool:
	if not unlocked_abilities.has(ability_id) or not ABILITIES.has(ability_id):
		return false
	if str(ABILITIES[ability_id].get("category", "combat")) == "combat":
		active_combat_ability = ability_id
	else:
		active_explore_ability = ability_id
	progression_changed.emit()
	return true


func get_profession_rank(prof_id: String) -> int:
	return int((professions.get(prof_id, {"rank": 1}) as Dictionary).get("rank", 1))


func add_profession_xp(prof_id: String, amount: int) -> void:
	if not professions.has(prof_id) or amount <= 0:
		return
	var p: Dictionary = professions[prof_id]
	p["xp"] = int(p.get("xp", 0)) + amount
	var rank := int(p.get("rank", 1))
	while rank < 5 and int(p["xp"]) >= rank * 60:
		p["xp"] = int(p["xp"]) - (rank * 60)
		rank += 1
		p["rank"] = rank
		SSNEDiagnostics.log_info("Professions", "%s ranked up to %d" % [prof_id, rank])
	professions[prof_id] = p
	progression_changed.emit()


func apply_status(status_id: String, duration: float) -> void:
	status_timers[status_id] = maxf(float(status_timers.get(status_id, 0.0)), duration)
	status_changed.emit(status_id, true)


func clear_status(status_id: String) -> void:
	if status_timers.has(status_id):
		status_timers.erase(status_id)
		status_changed.emit(status_id, false)


func is_status_active(status_id: String) -> bool:
	return float(status_timers.get(status_id, 0.0)) > 0.0


# --- INVENTORY, EQUIPMENT & DURABILITY ---

func add_item(item_id: String, count: int = 1) -> void:
	if count <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	var info := SSNEMerchantCatalog.get_item(item_id)
	if info.has("max_durability") and not item_durability.has(item_id):
		item_durability[item_id] = int(info["max_durability"])
	SSNEDiagnostics.log_info("Inventory", "Added %dx %s" % [count, item_id])
	inventory_changed.emit()


func remove_item(item_id: String, count: int = 1) -> bool:
	if count <= 0:
		return false
	var cur := int(inventory.get(item_id, 0))
	if cur < count:
		return false
	var rem := cur - count
	if rem <= 0:
		inventory.erase(item_id)
		for slot in ["weapon", "armor", "shield", "accessory"]:
			if str(equipped.get(slot, "")) == item_id:
				equipped[slot] = ""
				_recompute_derived_stats(false)
				equipment_changed.emit()
	else:
		inventory[item_id] = rem
	inventory_changed.emit()
	return true


func has_item(item_id: String) -> bool:
	return int(inventory.get(item_id, 0)) > 0


func equip_item(item_id: String) -> bool:
	if not has_item(item_id):
		return false
	var info := SSNEMerchantCatalog.get_item(item_id)
	var slot := str(info.get("slot", ""))
	if slot not in ["weapon", "armor", "shield", "accessory"]:
		return false
	equipped[slot] = item_id
	if info.has("max_durability") and not item_durability.has(item_id):
		item_durability[item_id] = int(info["max_durability"])
	_recompute_derived_stats(false)
	equipment_changed.emit()
	stats_changed.emit()
	SSNEDiagnostics.log_info("Equipment", "Equipped %s in %s slot" % [item_id, slot])
	return true


func unequip_slot(slot: String) -> void:
	if equipped.has(slot) and str(equipped[slot]) != "":
		equipped[slot] = ""
		_recompute_derived_stats(false)
		equipment_changed.emit()
		stats_changed.emit()


func get_item_durability(item_id: String) -> int:
	var info := SSNEMerchantCatalog.get_item(item_id)
	var max_d := int(info.get("max_durability", 100))
	return clampi(int(item_durability.get(item_id, max_d)), 0, max_d)


func get_item_max_durability(item_id: String) -> int:
	return int(SSNEMerchantCatalog.get_item(item_id).get("max_durability", 100))


func wear_equipped_slot(slot: String, amount: int = 1) -> void:
	var item_id := str(equipped.get(slot, ""))
	if item_id == "":
		return
	# Endurance + Smith Kit slow durability wear
	var skip_chance: float = float(int(attributes.get("endurance", 5)) - 5) * 0.04
	if str(equipped.get("accessory", "")) == "EQP-ACC-SMITH-KIT":
		skip_chance += 0.25
	if randf() < clampf(skip_chance, 0.0, 0.65):
		return
	var cur := get_item_durability(item_id)
	item_durability[item_id] = maxi(0, cur - maxi(1, amount))


func repair_all_equipped(amount: int) -> int:
	var restored_total := 0
	for slot in ["weapon", "armor", "shield", "accessory"]:
		var item_id := str(equipped.get(slot, ""))
		if item_id == "":
			continue
		var max_d := get_item_max_durability(item_id)
		var cur := get_item_durability(item_id)
		if cur < max_d:
			var next_d := mini(max_d, cur + amount)
			restored_total += (next_d - cur)
			item_durability[item_id] = next_d
	if restored_total > 0:
		equipment_changed.emit()
	return restored_total


func use_consumable(item_id: String) -> int:
	var info := SSNEMerchantCatalog.get_item(item_id)
	if str(info.get("slot", "")) != "consumable":
		return 0
	if not remove_item(item_id, 1):
		return 0
	if info.has("repair_amount"):
		var rep := repair_all_equipped(int(info["repair_amount"]))
		return rep
	var amt := int(info.get("heal_amount", 35))
	if bool(info.get("cleanses_bleed", false)):
		clear_status("BLEED")
	heal(amt)
	return amt


# --- COMBAT & DERIVED STAT FORMULAS (BALANCED, NO STAT INFLATION) ---

func get_equipped_weapon_style() -> String:
	var w_id := str(equipped.get("weapon", ""))
	if w_id == "":
		return "akinakes"
	return str(SSNEMerchantCatalog.get_item(w_id).get("weapon_style", "akinakes"))


func get_total_defense() -> int:
	var def: int = int(roundf(float(int(attributes.get("endurance", 5)) - 5) * 0.8))
	for slot in ["weapon", "armor", "shield", "accessory"]:
		var id_s := str(equipped.get(slot, ""))
		if id_s != "":
			var info := SSNEMerchantCatalog.get_item(id_s)
			var imp_b := get_item_improvement_bonus(id_s, slot)
			var val := float(info.get("defense_bonus", 0)) + float(imp_b.get("armor_defense_bonus", 0))
			if get_item_durability(id_s) < 25:
				val *= 0.72
			def += int(roundf(val))
	if is_status_active("INSPIRED"):
		def += 4
	return maxi(0, def)


func get_effective_melee_damage(base_damage: int = 24) -> int:
	var bonus := (level - 1) * 3
	for slot in ["weapon", "armor", "shield", "accessory"]:
		var id_s := str(equipped.get(slot, ""))
		if id_s != "":
			var imp_w := get_item_improvement_bonus(id_s, slot)
			var b := float(SSNEMerchantCatalog.get_item(id_s).get("melee_bonus", 0)) + float(imp_w.get("weapon_bonus", 0))
			if slot == "weapon" and get_item_durability(id_s) < 25:
				b *= 0.75
			bonus += int(roundf(b))
	var mult: float = 1.0 + float(int(attributes.get("might", 5)) - 5) * 0.025
	if specialization == "SPEC-VANGUARD":
		mult *= 1.18
	elif specialization == "SPEC-SCHOLAR":
		mult *= 0.90
	return maxi(8, int(roundf(float(base_damage + bonus) * mult)))


func get_effective_ranged_damage(base_damage: int = 18) -> int:
	var bonus := (level - 1) * 2
	for slot in ["weapon", "armor", "shield", "accessory"]:
		var id_s := str(equipped.get(slot, ""))
		if id_s != "":
			var imp_r := get_item_improvement_bonus(id_s, slot)
			bonus += int(SSNEMerchantCatalog.get_item(id_s).get("ranged_bonus", 0)) + (int(imp_r.get("weapon_bonus", 0)) if slot == "weapon" else 0)
	var mult: float = 1.0 + float(int(attributes.get("agility", 5)) - 5) * 0.025
	if specialization == "SPEC-SCOUT":
		mult *= 1.20
	elif specialization == "SPEC-VANGUARD":
		mult *= 0.90
	return maxi(6, int(roundf(float(base_damage + bonus) * mult)))


func get_ability_potency_mult() -> float:
	var m: float = 1.0 + float(int(attributes.get("insight", 5)) - 5) * 0.03
	if specialization == "SPEC-SCHOLAR":
		m *= 1.25
	if str(equipped.get("accessory", "")) == "EQP-ACC-ARCHIVE-SIGNET":
		m *= 1.15
	return m


func get_dodge_stamina_cost(base_cost: float = 16.0) -> float:
	var mult: float = maxf(0.55, 1.0 - float(int(attributes.get("agility", 5)) - 5) * 0.04)
	if specialization == "SPEC-SCOUT":
		mult *= 0.75
	return maxf(8.0, base_cost * mult)


func _recompute_derived_stats(full_heal: bool) -> void:
	var gear_hp := 0
	for slot in ["weapon", "armor", "shield", "accessory"]:
		var id_s := str(equipped.get(slot, ""))
		if id_s != "":
			gear_hp += int(SSNEMerchantCatalog.get_item(id_s).get("hp_bonus", 0))
	var end_bonus := (int(attributes.get("endurance", 5)) - 5) * 10
	var raw_max := float(base_max_hp + gear_hp + end_bonus)
	if specialization == "SPEC-SCOUT":
		raw_max *= 0.90
	max_hp = maxi(70, int(roundf(raw_max)))
	max_stamina = 100.0 + float(level - 1) * 8.0 + float(int(attributes.get("endurance", 5)) - 5) * 6.0
	max_focus = 100.0 + float(level - 1) * 6.0 + float(int(attributes.get("insight", 5)) - 5) * 5.0
	if full_heal:
		hp = max_hp
		focus = max_focus
	else:
		hp = mini(hp, max_hp)
	stamina = minf(stamina, max_stamina)
	focus = minf(focus, max_focus)


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	xp += amount
	var leveled := false
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = int(roundf(float(xp_to_next) * 1.45))
		base_max_hp += 14
		attribute_points += 2
		skill_points += 1
		_recompute_derived_stats(true)
		stamina = max_stamina
		leveled = true
		SSNEDiagnostics.log_info("Progression", "Level Up! Level %d (+2 Attr, +1 Skill)" % level)
	stats_changed.emit()
	if leveled:
		progression_changed.emit()


func add_siglos(amount: int) -> void:
	siglos = maxi(0, siglos + amount)
	stats_changed.emit()


func change_reputation(faction_id: String, delta: int) -> void:
	var cur := int(faction_rep.get(faction_id, 0))
	var updated := clampi(cur + delta, -100, 100)
	faction_rep[faction_id] = updated
	reputation_changed.emit(faction_id, updated)
	SSNEDiagnostics.log_info("Factions", "%s reputation %+d -> %d" % [faction_id, delta, updated])


func apply_damage(amount: int) -> bool:
	var eff := float(maxi(0, amount))
	var def := get_total_defense()
	var dmg_red := clampf(float(def) / (float(def) + 38.0), 0.0, 0.48)
	eff *= (1.0 - dmg_red)
	if is_status_active("GUARD"):
		var guard_red := 0.60 if str(equipped.get("shield", "")) != "" else 0.40
		if specialization == "SPEC-VANGUARD":
			guard_red = minf(0.75, guard_red + 0.12)
		eff *= (1.0 - guard_red)
		wear_equipped_slot("shield", 2)
	else:
		wear_equipped_slot("armor", 1)
	var final_dmg := maxi(1, int(roundf(eff))) if amount > 0 else 0
	hp = maxi(0, hp - final_dmg)
	stats_changed.emit()
	return hp <= 0


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + maxi(0, amount))
	stats_changed.emit()


func consume_stamina(cost: float) -> bool:
	if stamina < cost:
		return false
	stamina = maxf(0.0, stamina - cost)
	stats_changed.emit()
	return true


func regenerate_stamina(delta: float, rate: float = 22.0) -> void:
	if stamina < max_stamina:
		stamina = minf(max_stamina, stamina + rate * delta)
		stats_changed.emit()


# --- SAVE / LOAD WITH SAFE v1/v2 -> v3 MIGRATION ---

func save_game(player_pos: Vector2, scene_path: String = "") -> bool:
	last_player_pos = player_pos
	if scene_path != "":
		current_scene_path = scene_path
	if FileAccess.file_exists(SAVE_PATH):
		var old_txt := FileAccess.get_file_as_string(SAVE_PATH)
		var bak := FileAccess.open(SAVE_BACKUP_PATH, FileAccess.WRITE)
		if bak != null:
			bak.store_string(old_txt)
			bak.close()

	var world_sim_data := {}
	if get_tree() != null and get_tree().root.has_node("SSNEWorldSim"):
		world_sim_data = get_tree().root.get_node("SSNEWorldSim").call("serialize_state")

	var payload := {
		"save_version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"player_name": player_name,
		"level": level,
		"xp": xp,
		"xp_to_next": xp_to_next,
		"base_max_hp": base_max_hp,
		"max_hp": max_hp,
		"hp": hp,
		"max_stamina": max_stamina,
		"stamina": stamina,
		"siglos": siglos,
		"attribute_points": attribute_points,
		"skill_points": skill_points,
		"attributes": attributes,
		"specialization": specialization,
		"unlocked_abilities": unlocked_abilities,
		"active_combat_ability": active_combat_ability,
		"active_explore_ability": active_explore_ability,
		"professions": professions,
		"inventory": inventory,
		"equipped": equipped,
		"item_durability": item_durability,
		"character_origin": character_origin,
		"max_focus": max_focus,
		"focus": focus,
		"item_improvements": item_improvements,
		"unlocked_seals": unlocked_seals,
		"active_seal_id": active_seal_id,
		"active_build_preset": active_build_preset,
		"ability_ranks": ability_ranks,
		"faction_rep": faction_rep,
		"current_scene_path": current_scene_path,
		"player_pos": {"x": last_player_pos.x, "y": last_player_pos.y},
		"quests": SSNEQuestSystem.serialize_state() if SSNEQuestSystem != null else {},
		"world_sim": world_sim_data,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		SSNEDiagnostics.log_error("Save", "Failed to open %s for writing" % SAVE_PATH)
		save_completed.emit(false, SAVE_PATH)
		return false
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	SSNEDiagnostics.log_info("Save", "Saved game (v%d) in %s" % [SAVE_VERSION, current_scene_path])
	save_completed.emit(true, SAVE_PATH)
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var raw := FileAccess.get_file_as_string(SAVE_PATH)
	var parsed: Variant = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		SSNEDiagnostics.log_error("Save", "Corrupted save file at %s" % SAVE_PATH)
		return false
	var data: Dictionary = parsed
	var src_ver := int(data.get("save_version", 1))
	if src_ver < SAVE_VERSION:
		# Safe pre-migration backup before upgrading v1/v2 -> v3
		var mig_bak := FileAccess.open(SAVE_PRE_M6_BACKUP, FileAccess.WRITE)
		if mig_bak != null:
			mig_bak.store_string(raw)
			mig_bak.close()
		data = _migrate_save_dict(data, src_ver)
		last_migration_note = "ذخیره نسخه %d با موفقیت و بدون حذف پیشرفت به نسخه %d ارتقا یافت." % [src_ver, SAVE_VERSION]
		SSNEDiagnostics.log_info("Save", "Migrated save v%d -> v%d safely" % [src_ver, SAVE_VERSION])
	else:
		last_migration_note = ""

	player_name = str(data.get("player_name", "مسافر پارس"))
	level = maxi(1, int(data.get("level", 1)))
	xp = maxi(0, int(data.get("xp", 0)))
	xp_to_next = maxi(50, int(data.get("xp_to_next", 100)))
	base_max_hp = maxi(80, int(data.get("base_max_hp", int(data.get("max_hp", 100)))))
	attribute_points = maxi(0, int(data.get("attribute_points", 2)))
	skill_points = maxi(0, int(data.get("skill_points", 1)))
	var loaded_attrs: Dictionary = data.get("attributes", {})
	attributes = {
		"might": int(loaded_attrs.get("might", 5)),
		"agility": int(loaded_attrs.get("agility", 5)),
		"endurance": int(loaded_attrs.get("endurance", 5)),
		"insight": int(loaded_attrs.get("insight", 5)),
	}
	specialization = str(data.get("specialization", ""))
	unlocked_abilities.clear()
	for ab in data.get("unlocked_abilities", ["ABL-DUST-STEP", "ABL-STONE-FOCUS"]):
		unlocked_abilities.append(str(ab))
	if not unlocked_abilities.has("ABL-DUST-STEP"):
		unlocked_abilities.append("ABL-DUST-STEP")
	if not unlocked_abilities.has("ABL-STONE-FOCUS"):
		unlocked_abilities.append("ABL-STONE-FOCUS")
	active_combat_ability = str(data.get("active_combat_ability", "ABL-DUST-STEP"))
	active_explore_ability = str(data.get("active_explore_ability", "ABL-STONE-FOCUS"))
	var loaded_prof: Dictionary = data.get("professions", {})
	for pk in ["PROF-SMITH", "PROF-HERBAL", "PROF-SCRIBE"]:
		if loaded_prof.has(pk) and typeof(loaded_prof[pk]) == TYPE_DICTIONARY:
			professions[pk] = loaded_prof[pk]
		else:
			professions[pk] = {"rank": 1, "xp": 0}

	var eq_in: Dictionary = data.get("equipped", {})
	equipped = {
		"weapon": str(eq_in.get("weapon", "")),
		"armor": str(eq_in.get("armor", "")),
		"shield": str(eq_in.get("shield", "")),
		"accessory": str(eq_in.get("accessory", "")),
	}
	item_durability = data.get("item_durability", {})
	character_origin = str(data.get("character_origin", "ORG-CARAVAN"))
	item_improvements = data.get("item_improvements", {})
	unlocked_seals.clear()
	for sl in data.get("unlocked_seals", ["SEAL-MEMORY"]):
		unlocked_seals.append(str(sl))
	if not unlocked_seals.has("SEAL-MEMORY"):
		unlocked_seals.append("SEAL-MEMORY")
	active_seal_id = str(data.get("active_seal_id", "SEAL-MEMORY"))
	active_build_preset = str(data.get("active_build_preset", "BUILD-SEAL-TACTICIAN"))
	ability_ranks = data.get("ability_ranks", {"ABL-DUST-STEP": 1, "ABL-STONE-FOCUS": 1})
	status_timers = {}
	_recompute_derived_stats(false)
	hp = clampi(int(data.get("hp", max_hp)), 1, max_hp)
	stamina = clampf(float(data.get("stamina", max_stamina)), 0.0, max_stamina)
	focus = clampf(float(data.get("focus", max_focus)), 0.0, max_focus)
	siglos = maxi(0, int(data.get("siglos", 25)))
	inventory = data.get("inventory", {})
	faction_rep = data.get("faction_rep", faction_rep)
	current_scene_path = str(data.get("current_scene_path", DEFAULT_SCENE))
	var ppos: Dictionary = data.get("player_pos", {"x": 960.0, "y": 860.0})
	last_player_pos = Vector2(float(ppos.get("x", 960.0)), float(ppos.get("y", 860.0)))
	if SSNEQuestSystem != null and data.has("quests"):
		SSNEQuestSystem.deserialize_state(data["quests"])
	if get_tree() != null and get_tree().root.has_node("SSNEWorldSim"):
		var wsim := get_tree().root.get_node("SSNEWorldSim")
		if data.has("world_sim"):
			wsim.call("deserialize_state", data["world_sim"])
		wsim.call("sync_states_from_quests")
	stats_changed.emit()
	inventory_changed.emit()
	equipment_changed.emit()
	progression_changed.emit()
	SSNEDiagnostics.log_info("Save", "Loaded save v%d (Level %d, Scene %s)" % [SAVE_VERSION, level, current_scene_path])
	return true


func _migrate_save_dict(old_data: Dictionary, from_ver: int) -> Dictionary:
	var migrated := old_data.duplicate(true)
	var lvl := maxi(1, int(migrated.get("level", 1)))
	if from_ver < 3:
		migrated["attribute_points"] = int(migrated.get("attribute_points", lvl * 2))
		migrated["skill_points"] = int(migrated.get("skill_points", lvl))
		if not migrated.has("attributes"):
			migrated["attributes"] = {"might": 5, "agility": 5, "endurance": 5, "insight": 5}
		if not migrated.has("specialization"):
			migrated["specialization"] = ""
		if not migrated.has("unlocked_abilities"):
			migrated["unlocked_abilities"] = ["ABL-DUST-STEP", "ABL-STONE-FOCUS"]
		if not migrated.has("professions"):
			migrated["professions"] = {
				"PROF-SMITH": {"rank": 1, "xp": 0},
				"PROF-HERBAL": {"rank": 1, "xp": 0},
				"PROF-SCRIBE": {"rank": 1, "xp": 0},
			}
		var eq: Dictionary = migrated.get("equipped", {})
		if not eq.has("shield"):
			eq["shield"] = ""
		if not eq.has("accessory"):
			eq["accessory"] = ""
		migrated["equipped"] = eq
		if not migrated.has("item_durability"):
			migrated["item_durability"] = {}
		if not migrated.has("world_sim"):
			migrated["world_sim"] = {}
	if from_ver < 4:
		var ws: Dictionary = migrated.get("world_sim", {})
		if not ws.has("m13_schema_version"):
			ws["m13_schema_version"] = "1.0.0"
		if not ws.has("snapshot_version"):
			ws["snapshot_version"] = 1
		migrated["world_sim"] = ws
	if from_ver < 5:
		if not migrated.has("character_origin"):
			migrated["character_origin"] = "ORG-CARAVAN"
		if not migrated.has("item_improvements"):
			migrated["item_improvements"] = {}
		if not migrated.has("unlocked_seals"):
			migrated["unlocked_seals"] = ["SEAL-MEMORY"]
		if not migrated.has("active_seal_id"):
			migrated["active_seal_id"] = "SEAL-MEMORY"
		if not migrated.has("active_build_preset"):
			migrated["active_build_preset"] = "BUILD-SEAL-TACTICIAN"
		if not migrated.has("ability_ranks"):
			migrated["ability_ranks"] = {"ABL-DUST-STEP": 1, "ABL-STONE-FOCUS": 1}
		if not migrated.has("focus"):
			migrated["focus"] = 100.0
	if from_ver < 6:
		var qs: Dictionary = migrated.get("quests", {})
		if not qs.has("m15_decisions"):
			qs["m15_decisions"] = {}
		if not qs.has("m15_relationships"):
			qs["m15_relationships"] = {}
		if not qs.has("m15_narrative_events"):
			qs["m15_narrative_events"] = []
		if not qs.has("m15_delayed_consequences"):
			qs["m15_delayed_consequences"] = {}
		if not qs.has("m15_codex_unlocked"):
			qs["m15_codex_unlocked"] = ["CDX-M15-ROYAL-ROAD-FACT", "CDX-M15-NAMELESS-MYSTERY"]
		if not qs.has("m15_env_discoveries"):
			qs["m15_env_discoveries"] = {}
		if not qs.has("m15_failed_quests"):
			qs["m15_failed_quests"] = {}
		migrated["quests"] = qs
	migrated["save_version"] = SAVE_VERSION
	return migrated


# ==============================================================================
# M14 — CENTRAL DERIVED STATS, FOCUS, RESPEC, IMPROVEMENTS, BUILDS & SEVEN SEALS
# ==============================================================================

func get_m14_master_data() -> Dictionary:
	if not _m14_data_cache.is_empty():
		return _m14_data_cache
	if FileAccess.file_exists(M14_DATA_PATH):
		var raw := FileAccess.get_file_as_string(M14_DATA_PATH)
		var parsed: Variant = JSON.parse_string(raw)
		if typeof(parsed) == TYPE_DICTIONARY:
			_m14_data_cache = parsed as Dictionary
	return _m14_data_cache


func get_item_improvement_level(item_id: String) -> int:
	return clampi(int(item_improvements.get(item_id, 0)), 0, 3)


func set_item_improvement_level(item_id: String, tier: int) -> void:
	item_improvements[item_id] = clampi(tier, 0, 3)
	_recompute_derived_stats(false)
	equipment_changed.emit()
	stats_changed.emit()


func get_item_improvement_bonus(item_id: String, slot: String) -> Dictionary:
	var tier := get_item_improvement_level(item_id)
	if tier <= 0:
		return {"weapon_bonus": 0, "armor_defense_bonus": 0, "durability_bonus": 0}
	var w_map := [0, 4, 8, 13]
	var a_map := [0, 3, 6, 10]
	var d_map := [0, 15, 30, 50]
	return {
		"weapon_bonus": w_map[tier] if slot == "weapon" else 0,
		"armor_defense_bonus": a_map[tier] if (slot == "armor" or slot == "shield") else 0,
		"durability_bonus": d_map[tier],
	}


func consume_focus(cost: float) -> bool:
	if focus < cost:
		return false
	focus = maxf(0.0, focus - cost)
	stats_changed.emit()
	return true


func restore_focus(amount: float) -> void:
	if amount <= 0.0:
		return
	focus = minf(max_focus, focus + amount)
	stats_changed.emit()


func regenerate_focus(delta: float) -> void:
	if focus >= max_focus:
		return
	var rate := 4.5 + float(int(attributes.get("insight", 5)) - 5) * 0.35
	focus = minf(max_focus, focus + maxf(2.0, rate) * delta)


func get_ability_rank(ability_id: String) -> int:
	return clampi(int(ability_ranks.get(ability_id, 1)), 1, 3)


func upgrade_ability_rank(ability_id: String) -> Dictionary:
	if not unlocked_abilities.has(ability_id):
		return {"ok": false, "reason_fa": "ابتدا این مهارت را آزاد کنید."}
	var cur := get_ability_rank(ability_id)
	if cur >= 3:
		return {"ok": false, "reason_fa": "این مهارت به بیشینه رتبه (۳) رسیده است."}
	if skill_points <= 0:
		return {"ok": false, "reason_fa": "امتیاز مهارت کافی نیست."}
	skill_points -= 1
	ability_ranks[ability_id] = cur + 1
	progression_changed.emit()
	return {"ok": true, "rank": cur + 1, "reason_fa": "رتبه مهارت به %d ارتقا یافت." % (cur + 1)}


func get_parry_window_sec() -> float:
	var w := 0.32 + float(int(attributes.get("agility", 5)) - 5) * 0.006
	if is_status_active("OATH_WARD"):
		w += 0.10
	return clampf(w, 0.24, 0.45)


func compute_derived_stats_breakdown() -> Dictionary:
	var gear_hp := 0
	var gear_def := 0
	var imp_def := 0
	var gear_melee := 0
	var imp_melee := 0
	var gear_ranged := 0
	for slot in ["weapon", "armor", "shield", "accessory"]:
		var id_s := str(equipped.get(slot, ""))
		if id_s != "":
			var info := SSNEMerchantCatalog.get_item(id_s)
			var imp := get_item_improvement_bonus(id_s, slot)
			gear_hp += int(info.get("hp_bonus", 0))
			gear_def += int(info.get("defense_bonus", 0))
			imp_def += int(imp.get("armor_defense_bonus", 0))
			gear_melee += int(info.get("melee_bonus", 0))
			imp_melee += int(imp.get("weapon_bonus", 0))
			gear_ranged += int(info.get("ranged_bonus", 0))
	var end_hp := (int(attributes.get("endurance", 5)) - 5) * 10
	var end_def := int(roundf(float(int(attributes.get("endurance", 5)) - 5) * 0.8))
	var temp_def := 4 if is_status_active("INSPIRED") else 0
	var total_def := get_total_defense()
	var dmg_red := clampf(float(total_def) / (float(total_def) + 38.0), 0.0, 0.52)
	var crit_raw := 0.08 + float(int(attributes.get("agility", 5)) - 5) * 0.015 + (0.25 if is_status_active("MEMORY_ECHO") else 0.0)
	var crit_final := clampf(crit_raw, 0.05, 0.45)
	return {
		"max_hp": {"base": base_max_hp, "attributes": end_hp, "equipment": gear_hp, "final": max_hp},
		"max_stamina": {"base": 100.0 + float(level - 1) * 8.0, "attributes": float(int(attributes.get("endurance", 5)) - 5) * 6.0, "final": max_stamina},
		"max_focus": {"base": 100.0 + float(level - 1) * 6.0, "attributes": float(int(attributes.get("insight", 5)) - 5) * 5.0, "final": max_focus},
		"defense": {"attributes": end_def, "equipment": gear_def, "improvement": imp_def, "temporary": temp_def, "final": total_def},
		"damage_reduction_pct": int(roundf(dmg_red * 100.0)),
		"melee_damage": {"base": 24 + (level - 1) * 3, "equipment": gear_melee, "improvement": imp_melee, "final": get_effective_melee_damage(24)},
		"ranged_damage": {"base": 18 + (level - 1) * 2, "equipment": gear_ranged, "final": get_effective_ranged_damage(18)},
		"crit_chance_pct": int(roundf(crit_final * 100.0)),
		"ability_potency_pct": int(roundf(get_ability_potency_mult() * 100.0)),
		"dodge_stamina_cost": snappedf(get_dodge_stamina_cost(16.0), 0.1),
		"parry_window_sec": snappedf(get_parry_window_sec(), 0.02),
	}


func get_respec_cost_siglos() -> int:
	return 25 + level * 10


func respec_character() -> Dictionary:
	if in_combat:
		return {"ok": false, "reason_fa": "بازآرایی شخصیت در میانه نبرد مجاز نیست."}
	var cost := get_respec_cost_siglos()
	if siglos < cost:
		return {"ok": false, "reason_fa": "نیازمند %d سیگلوس برای بازآرایی شخصیت." % cost}
	var refunded_attr := 0
	for k in ["might", "agility", "endurance", "insight"]:
		var cur := int(attributes.get(k, 5))
		if cur > 5:
			refunded_attr += (cur - 5)
			attributes[k] = 5
	var refunded_skill := 0
	var keep_ab: Array[String] = []
	for ab in unlocked_abilities:
		if ab == "ABL-DUST-STEP" or ab == "ABL-STONE-FOCUS":
			keep_ab.append(ab)
		else:
			refunded_skill += 1
	for ab_id in ability_ranks.keys():
		var rk := int(ability_ranks[ab_id])
		if rk > 1:
			refunded_skill += (rk - 1)
	ability_ranks = {"ABL-DUST-STEP": 1, "ABL-STONE-FOCUS": 1}
	unlocked_abilities = keep_ab
	active_combat_ability = "ABL-DUST-STEP"
	active_explore_ability = "ABL-STONE-FOCUS"
	specialization = ""
	attribute_points += refunded_attr
	skill_points += refunded_skill
	siglos -= cost
	_recompute_derived_stats(false)
	stats_changed.emit()
	progression_changed.emit()
	return {
		"ok": true,
		"cost_siglos": cost,
		"refunded_attr": refunded_attr,
		"refunded_skill": refunded_skill,
		"reason_fa": "شخصیت بازآرایی شد (+%d صفت، +%d مهارت)." % [refunded_attr, refunded_skill],
	}


func get_seal_info(seal_id: String) -> Dictionary:
	var data := get_m14_master_data()
	for s_v in data.get("seven_seals", []):
		if typeof(s_v) == TYPE_DICTIONARY and str((s_v as Dictionary).get("id", "")) == seal_id:
			return s_v as Dictionary
	return {}


func unlock_seal(seal_id: String) -> Dictionary:
	var info := get_seal_info(seal_id)
	if info.is_empty():
		return {"ok": false, "reason_fa": "مُهر درخواستی یافت نشد."}
	if unlocked_seals.has(seal_id):
		return {"ok": false, "reason_fa": "این مُهر پیش‌تر بیدار شده است."}
	var min_lvl := int(info.get("min_level", 1))
	if level < min_lvl:
		return {"ok": false, "reason_fa": "نیازمند سطح %d برای بیدارسازی این مُهر." % min_lvl}
	if skill_points <= 0:
		return {"ok": false, "reason_fa": "نیازمند ۱ امتیاز مهارت برای بیدارسازی مُهر."}
	skill_points -= 1
	unlocked_seals.append(seal_id)
	active_seal_id = seal_id
	progression_changed.emit()
	return {"ok": true, "seal_id": seal_id, "reason_fa": "%s بیدار و فعال شد." % str(info.get("name_fa", seal_id))}


func equip_seal(seal_id: String) -> bool:
	if not unlocked_seals.has(seal_id):
		return false
	active_seal_id = seal_id
	progression_changed.emit()
	return true


func apply_build_preset(preset_id: String) -> Dictionary:
	if in_combat:
		return {"ok": false, "reason_fa": "تغییر الگوی نبرد هنگام درگیری مجاز نیست."}
	var data := get_m14_master_data()
	var found: Dictionary = {}
	for bp_v in data.get("build_presets", []):
		if typeof(bp_v) == TYPE_DICTIONARY and str((bp_v as Dictionary).get("id", "")) == preset_id:
			found = bp_v as Dictionary
			break
	if found.is_empty():
		return {"ok": false, "reason_fa": "الگوی درخواستی یافت نشد."}
	var c_ab := str(found.get("combat_ability", ""))
	if unlocked_abilities.has(c_ab):
		active_combat_ability = c_ab
	var e_ab := str(found.get("explore_ability", ""))
	if unlocked_abilities.has(e_ab):
		active_explore_ability = e_ab
	var sl := str(found.get("recommended_seal", ""))
	if unlocked_seals.has(sl):
		active_seal_id = sl
	active_build_preset = preset_id
	progression_changed.emit()
	return {"ok": true, "reason_fa": "الگوی «%s» اعمال شد." % str(found.get("name_fa", preset_id))}
