extends Node
## Canonical Book I Quest, Chapter, Faction Consequence & World Event Engine (M1 + M2 + M3).
## Drives playable QST-B1-001 through QST-B1-006 across 5 connected regions:
## LOC-SET-START, LOC-RTE-ROYAL, LOC-DNG-RUIN01, LOC-REG-PERSIS (Royal Court), LOC-FRT-REDPASS.

signal quest_updated(quest_id: String, new_state: String)
signal world_event_updated(event_id: String, status: String)
signal narrative_event_recorded(event: Dictionary)
signal relationship_changed(chr_id: String, rel: Dictionary)

const NARRATIVE_PATH: String = "res://data/book1/book1_chapters_narrative.json"
const M15_DATA_PATH: String = "res://data/book1/m15_narrative_master_data.json"

var narrative_data: Dictionary = {}
var quest_states: Dictionary = {}
var objectives: Dictionary = {}
var _m15_cache: Dictionary = {}
var m15_decisions: Dictionary = {}
var m15_relationships: Dictionary = {}
var m15_narrative_events: Array = []
var m15_delayed_consequences: Dictionary = {}
var m15_codex_unlocked: Array[String] = ["CDX-M15-ROYAL-ROAD-FACT", "CDX-M15-NAMELESS-MYSTERY"]
var m15_env_discoveries: Dictionary = {}
var m15_failed_quests: Dictionary = {}


func initialize_narrative() -> void:
	if FileAccess.file_exists(NARRATIVE_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(NARRATIVE_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			narrative_data = parsed
	reset_quests()


func reset_quests() -> void:
	quest_states = {
		"QST-B1-001": "ACTIVE",
		"QST-B1-002": "AVAILABLE",
		"QST-B1-003": "AVAILABLE",
		"QST-B1-004": "AVAILABLE",
		"QST-B1-005": "AVAILABLE",
		"QST-B1-006": "AVAILABLE",
		"QST-B1-007": "AVAILABLE",
		"QST-B1-008": "AVAILABLE",
		"SQ-B1-01": "AVAILABLE",
		"SQ-B1-02": "AVAILABLE",
		"SQ-B1-03": "AVAILABLE",
		"SQ-B1-04": "AVAILABLE",
		"M15-MAIN-C1": "ACTIVE",
		"M15-CHAR-AZARBOD": "AVAILABLE",
		"M15-CHAR-MEHRAYIN": "AVAILABLE",
		"M15-REG-PERSIS-LEDGER": "AVAILABLE",
		"M15-REG-ROYAL-CARAVAN": "AVAILABLE",
		"M15-REG-RUIN-ECHO": "AVAILABLE",
	}
	objectives = {
		"q1_talked_azarbod": false,
		"q1_inspected_stone": false,
		"q1_talked_mehrayin": false,
		"q2_inspected_qanat": false,
		"q2_bandits_defeated": 0,
		"q2_bandits_target": 2,
		"q3_talked_threeshadow": false,
		"q3_found_coded_msg": false,
		"q3_road_bandits_defeated": 0,
		"q3_road_bandits_target": 2,
		"q3_choice": "",
		"q4_entered_ruin": false,
		"q4_inspected_altar": false,
		"q4_ruin_creatures_defeated": 0,
		"q4_ruin_creatures_target": 3,
		"q4_boss_defeated": false,
		# M3 — Chapter 5: King and Shadow (QST-B1-005)
		"q5_talked_scribe": false,
		"q5_found_forged_doc": false,
		"q5_checked_sealed_ledger": false,
		"q5_choice": "",
		"side_caravan_manifest_checked": false,
		# M3 — Chapter 6: Blood at the Frontier (QST-B1-006 + Persistent Red Pass World Event)
		"q6_talked_commander": false,
		"q6_beacons_lit": 0,
		"q6_beacons_target": 2,
		"q6_beacon_west_lit": false,
		"q6_beacon_east_lit": false,
		"q6_supplies_secured": false,
		"q6_frontier_hostiles_defeated": 0,
		"q6_frontier_hostiles_target": 5,
		"red_pass_event_state": "UNDER_RAID",
		# M4 — Chapter 7: The Man from the West (QST-B1-007)
		"q7_talked_west_merchant": false,
		"q7_checked_west_intel": false,
		"q7_vanguard_defeated": 0,
		"q7_vanguard_target": 2,
		"q7_strategy_choice": "",
		# M4 — Chapter 8: A Crown in the Dust (QST-B1-008 + 330 BCE Persepolis World Event)
		"q8_talked_white_clad": false,
		"q8_archive_saved": false,
		"q8_civilians_evacuated": false,
		"q8_finale_boss_defeated": false,
		"q8_second_seal_awakened": false,
		"persepolis_event_stage": "PREPARATION",
		# M6 Side-Quest Chains & Environmental Puzzles
		"sq1_sluice_repaired": false,
		"sq2_cache_found": false,
		"sq3_ruin_glyph_read": false,
		"sq3_court_seal_aligned": false,
		"sq4_garrison_resupplied": false,
	}
	_reset_m15_state()
	quest_updated.emit("QST-B1-001", "ACTIVE")


func get_chapters() -> Array:
	return narrative_data.get("chapters", [])


func get_dialogue(chr_id: String) -> Dictionary:
	var dlgs: Dictionary = narrative_data.get("dialogues", {})
	return dlgs.get(chr_id, {})


# --- CHAPTER 1: LOC-SET-START ---

func on_talk_azarbod() -> Dictionary:
	var dlg := get_dialogue("CHR-FIC-001")
	objectives["q1_talked_azarbod"] = true
	if quest_states.get("QST-B1-001") == "ACTIVE" and objectives.get("q1_inspected_stone", false) and objectives.get("q1_talked_mehrayin", false):
		quest_states["QST-B1-001"] = "COMPLETED"
		quest_states["QST-B1-002"] = "ACTIVE"
		SSNEPlayerState.add_item("ITM-FIC-002", 1)
		SSNEPlayerState.add_xp(65)
		SSNEPlayerState.add_siglos(20)
		SSNEPlayerState.change_reputation("FACTION-ARCHIVE", 15)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("quest_complete")
		quest_updated.emit("QST-B1-001", "COMPLETED")
		quest_updated.emit("QST-B1-002", "ACTIVE")
		return {
			"speaker": dlg.get("speaker_fa", "آذربد"),
			"text": dlg.get("complete_q1_fa", ""),
			"reward_note": "مأموریت QST-B1-001 تکمیل شد! +۶۵ XP | +۲۰ سکه | دفتر سرنخ‌ها (ITM-FIC-002)"
		}
	quest_updated.emit("QST-B1-001", quest_states.get("QST-B1-001", "ACTIVE"))
	return {
		"speaker": dlg.get("speaker_fa", "آذربد"),
		"text": dlg.get("intro_fa", ""),
		"reward_note": "هدف فعلی: بررسی سنگ سیاه (ITM-FIC-001) و گفت‌وگو با مهرآیین (CHR-FIC-002)"
	}


func on_inspect_black_stone() -> Dictionary:
	objectives["q1_inspected_stone"] = true
	if not SSNEPlayerState.has_item("ITM-FIC-001"):
		SSNEPlayerState.add_item("ITM-FIC-001", 1)
		SSNEPlayerState.add_xp(25)
	quest_updated.emit("QST-B1-001", quest_states.get("QST-B1-001", "ACTIVE"))
	return {
		"speaker": "سنگ سیاه (ITM-FIC-001)",
		"text": "هفت خط راست و فرسوده روی بازالت تیره حک شده است [FICTION]. نه سلاح است و نه جادوی درخشان؛ یادگار نامی است که از خاطرها پاک شده. اکنون با مهرآیین و آذربد گفت‌وگو کنید.",
		"reward_note": "تکه سنگ سیاه (ITM-FIC-001) به کیف اضافه شد (+۲۵ XP)"
	}


func on_talk_mehrayin() -> Dictionary:
	var dlg := get_dialogue("CHR-FIC-002")
	objectives["q1_talked_mehrayin"] = true
	SSNEPlayerState.change_reputation("FACTION-VEIL", 5)
	quest_updated.emit("QST-B1-001", quest_states.get("QST-B1-001", "ACTIVE"))
	return {
		"speaker": dlg.get("speaker_fa", "مهرآیین"),
		"text": dlg.get("intro_fa", ""),
		"reward_note": "سرنخ مهرآیین ثبت شد — نزد آذربد برگردید."
	}


func on_inspect_qanat() -> Dictionary:
	objectives["q2_inspected_qanat"] = true
	if quest_states.get("QST-B1-002") == "AVAILABLE":
		quest_states["QST-B1-002"] = "ACTIVE"
	_check_q2_completion()
	quest_updated.emit("QST-B1-002", quest_states.get("QST-B1-002", "ACTIVE"))
	return {
		"speaker": "کانال قنات پارس (QST-B1-002)",
		"text": "جریان آب قنات توسط سنگ‌چین راهزنان کم شده است. راهزنان جاده (ENY-FIC-001) در شرق آبادی کمین کرده‌اند.",
		"reward_note": "هدف پیمان آب: شکست ۲ راهزن جاده در شرق آبادی (%d/%d)" % [
			int(objectives.get("q2_bandits_defeated", 0)),
			int(objectives.get("q2_bandits_target", 2))
		]
	}


# --- CHAPTER 3: LOC-RTE-ROYAL (QST-B1-003) ---

func on_talk_threeshadow() -> Dictionary:
	var dlg := get_dialogue("CHR-FIC-003")
	objectives["q3_talked_threeshadow"] = true
	if quest_states.get("QST-B1-003") == "AVAILABLE" or quest_states.get("QST-B1-003") == "LOCKED":
		quest_states["QST-B1-003"] = "ACTIVE"
		quest_updated.emit("QST-B1-003", "ACTIVE")

	if quest_states.get("QST-B1-003") == "ACTIVE" and objectives.get("q3_found_coded_msg", false):
		return {
			"speaker": dlg.get("speaker_fa", "مرد سه‌سایه (CHR-FIC-003)"),
			"text": dlg.get("choice_fa", ""),
			"reward_note": "انتخاب سرنوشت پیام رمزگذاری‌شده (ITM-FIC-004): تحویل به پیک شاهی یا سپردن به مرد سه‌سایه",
			"choices": [
				{"id": "q3_royal", "label": "تحویل به پیک راه شاهی (+۲۰ شاهی / +۴۵ سکه)"},
				{"id": "q3_veil", "label": "سپردن به مرد سه‌سایه (+۲۰ پرده‌داران / +۱۰۰ XP)"}
			]
		}

	if quest_states.get("QST-B1-003") == "COMPLETED":
		return {
			"speaker": dlg.get("speaker_fa", "مرد سه‌سایه (CHR-FIC-003)"),
			"text": dlg.get("post_q3_fa", ""),
			"reward_note": "مسیر شمالی به ویرانه بی‌نام و مسیر شرقی به دیوان اداری پارس باز است."
		}

	return {
		"speaker": dlg.get("speaker_fa", "مرد سه‌سایه (CHR-FIC-003)"),
		"text": dlg.get("intro_fa", ""),
		"reward_note": "هدف QST-B1-003: بررسی کاروان غارت‌شده و یافتن پیام رمزگذاری‌شده (ITM-FIC-004)"
	}


func on_inspect_ambushed_caravan() -> Dictionary:
	if quest_states.get("QST-B1-003") != "COMPLETED":
		quest_states["QST-B1-003"] = "ACTIVE"
	objectives["q3_found_coded_msg"] = true
	if not SSNEPlayerState.has_item("ITM-FIC-004"):
		SSNEPlayerState.add_item("ITM-FIC-004", 1)
		SSNEPlayerState.add_xp(35)
	quest_updated.emit("QST-B1-003", quest_states.get("QST-B1-003", "ACTIVE"))
	var dlg := get_dialogue("CARAVAN_CLUE")
	return {
		"speaker": dlg.get("speaker_fa", "کاروان کمین‌خورده (ITM-FIC-004)"),
		"text": dlg.get("text_fa", ""),
		"reward_note": "پیام رمزگذاری‌شده (ITM-FIC-004) به کیف اضافه شد (+۳۵ XP). نزد مرد سه‌سایه برگردید."
	}


func resolve_q3_choice(choice_id: String) -> Dictionary:
	if quest_states.get("QST-B1-003") == "COMPLETED":
		return {}
	objectives["q3_choice"] = choice_id
	quest_states["QST-B1-003"] = "COMPLETED"
	if quest_states.get("QST-B1-004") == "LOCKED":
		quest_states["QST-B1-004"] = "ACTIVE"
	if SSNEAudio != null:
		SSNEAudio.play_sfx("quest_complete")

	var note := ""
	if choice_id == "q3_royal":
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ROYAL", 20)
		SSNEPlayerState.add_siglos(45)
		SSNEPlayerState.add_xp(75)
		note = "مأموریت QST-B1-003 تکمیل شد (مسیر شاهی)! +۴۵ سکه | +۷۵ XP | اعتبار شاهی افزایش یافت."
	else:
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-VEIL", 20)
		SSNEPlayerState.add_siglos(20)
		SSNEPlayerState.add_xp(100)
		note = "مأموریت QST-B1-003 تکمیل شد (مسیر سایه‌ها)! +۱۰۰ XP | اعتبار پرده‌داران و بایگانی افزایش یافت."

	quest_updated.emit("QST-B1-003", "COMPLETED")
	quest_updated.emit("QST-B1-004", quest_states.get("QST-B1-004", "ACTIVE"))
	return {
		"speaker": "مرد سه‌سایه (CHR-FIC-003)",
		"text": "انتخابت ثبت شد [FICTION]. حال هم دروازه شمالی به ویرانه بی‌نام (LOC-DNG-RUIN01) و هم راه شرقی به دیوان اداری پارس (LOC-REG-PERSIS) پیش روی توست.",
		"reward_note": note
	}


# --- CHAPTER 4: LOC-DNG-RUIN01 (QST-B1-004) ---

func on_enter_nameless_ruin() -> void:
	objectives["q4_entered_ruin"] = true
	if quest_states.get("QST-B1-004") == "LOCKED" or quest_states.get("QST-B1-004") == "AVAILABLE":
		quest_states["QST-B1-004"] = "ACTIVE"
	quest_updated.emit("QST-B1-004", quest_states.get("QST-B1-004", "ACTIVE"))


func on_inspect_ruin_altar() -> Dictionary:
	objectives["q4_inspected_altar"] = true
	if quest_states.get("QST-B1-004") != "COMPLETED":
		quest_states["QST-B1-004"] = "ACTIVE"
	if not SSNEPlayerState.has_item("ITM-FIC-003"):
		SSNEPlayerState.add_item("ITM-FIC-003", 1)
		SSNEPlayerState.add_xp(45)
	_check_q4_completion()
	quest_updated.emit("QST-B1-004", quest_states.get("QST-B1-004", "ACTIVE"))
	var dlg := get_dialogue("RUIN_ALTAR")
	return {
		"speaker": dlg.get("speaker_fa", "محراب کتیبه پاک‌شده (ITM-FIC-003)"),
		"text": dlg.get("text_fa", ""),
		"reward_note": "رونوشت نقش (ITM-FIC-003) ثبت شد (+۴۵ XP). اکنون با نگهبان بی‌چهره (ENY-BOSS-001) روبه‌رو شوید."
	}


# --- CHAPTER 5: LOC-REG-PERSIS ROYAL COURT (QST-B1-005 — The Letter Never Written) ---

func on_talk_court_scribe() -> Dictionary:
	var dlg := get_dialogue("CHR-FIC-009")
	objectives["q5_talked_scribe"] = true
	if quest_states.get("QST-B1-005") == "AVAILABLE" or quest_states.get("QST-B1-005") == "LOCKED":
		quest_states["QST-B1-005"] = "ACTIVE"
		quest_updated.emit("QST-B1-005", "ACTIVE")

	if quest_states.get("QST-B1-005") == "ACTIVE" and objectives.get("q5_found_forged_doc", false):
		return {
			"speaker": dlg.get("speaker_fa", "کاتب دیوان پارس (CHR-FIC-009)"),
			"text": dlg.get("choice_fa", ""),
			"reward_note": "تصمیم سیاسی درباره سند جعلی (ITM-FIC-005) — پیامد مستقیم بر جناح‌های شاهی، محلی و بایگانی",
			"choices": [
				{"id": "q5_royal", "label": "افشای جعل برای دیوان شاهی (+۲۵ شاهی / -۹ محلی / +۷۰ سکه)"},
				{"id": "q5_local", "label": "هشدار محرمانه به خاندان‌های محلی (+۲۵ محلی / +۶ کوچ‌رو / +۵۰ سکه)"},
				{"id": "q5_archive", "label": "مهر و ضبط بی‌سروصدا در بایگانی (+۲۵ بایگانی / +۶ پرده‌داران / +۱۲۰ XP)"}
			]
		}

	if quest_states.get("QST-B1-005") == "COMPLETED":
		return {
			"speaker": dlg.get("speaker_fa", "کاتب دیوان پارس (CHR-FIC-009)"),
			"text": dlg.get("post_q5_fa", ""),
			"reward_note": "گزارش مرز آماده است — از دروازه شرقی دیوان به گذرگاه سرخ (LOC-FRT-REDPASS) بروید."
		}

	return {
		"speaker": dlg.get("speaker_fa", "کاتب دیوان پارس (CHR-FIC-009)"),
		"text": dlg.get("intro_fa", ""),
		"reward_note": "هدف QST-B1-005: بررسی میز بایگانی شمالی برای یافتن سند جعلی (ITM-FIC-005)"
	}


func on_inspect_forged_document() -> Dictionary:
	if quest_states.get("QST-B1-005") != "COMPLETED":
		quest_states["QST-B1-005"] = "ACTIVE"
	objectives["q5_found_forged_doc"] = true
	if not SSNEPlayerState.has_item("ITM-FIC-005"):
		SSNEPlayerState.add_item("ITM-FIC-005", 1)
		SSNEPlayerState.add_xp(50)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp")
	quest_updated.emit("QST-B1-005", quest_states.get("QST-B1-005", "ACTIVE"))
	var dlg := get_dialogue("FORGED_DOC_DESK")
	return {
		"speaker": dlg.get("speaker_fa", "میز اسناد دیوان (ITM-FIC-005)"),
		"text": dlg.get("text_fa", ""),
		"reward_note": "سند جعلی (ITM-FIC-005) به کیف اضافه شد (+۵۰ XP). برای تصمیم‌گیری نزد کاتب دیوان برگردید."
	}


func on_inspect_caravan_manifest() -> Dictionary:
	if not objectives.get("side_caravan_manifest_checked", false):
		objectives["side_caravan_manifest_checked"] = true
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-TRADE", 12)
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-NOMAD", 10)
		SSNEPlayerState.add_xp(40)
		SSNEPlayerState.add_siglos(30)
	var dlg := get_dialogue("CARAVAN_MANIFEST")
	return {
		"speaker": dlg.get("speaker_fa", "دفتر تدارکات کاروان مرزی"),
		"text": dlg.get("text_fa", ""),
		"reward_note": "مأموریت فرعی تدارکات: +۱۲ بازرگانان | +۱۰ کوچ‌روها | +۳۰ سکه | اطلاعات شناسایی گذرگاه سرخ ثبت شد."
	}


func resolve_q5_choice(choice_id: String) -> Dictionary:
	if quest_states.get("QST-B1-005") == "COMPLETED":
		return {}
	objectives["q5_choice"] = choice_id
	quest_states["QST-B1-005"] = "COMPLETED"
	if quest_states.get("QST-B1-006") != "COMPLETED":
		quest_states["QST-B1-006"] = "ACTIVE"
	if SSNEAudio != null:
		SSNEAudio.play_sfx("quest_complete")

	var shifts: Array[String] = []
	if choice_id == "q5_royal":
		shifts = SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ROYAL", 25)
		SSNEPlayerState.add_siglos(70)
		SSNEPlayerState.add_xp(95)
	elif choice_id == "q5_local":
		shifts = SSNEFactionSimulation.apply_diplomatic_shift("FACTION-LOCAL", 25)
		SSNEPlayerState.add_siglos(50)
		SSNEPlayerState.add_xp(105)
	else:
		shifts = SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ARCHIVE", 25)
		SSNEPlayerState.add_siglos(35)
		SSNEPlayerState.add_xp(120)

	quest_updated.emit("QST-B1-005", "COMPLETED")
	quest_updated.emit("QST-B1-006", quest_states.get("QST-B1-006", "ACTIVE"))
	return {
		"speaker": "کاتب دیوان پارس (CHR-FIC-009)",
		"text": "تصمیم تو در تاریخچه دیوان ثبت شد [FICTION]. اما سند جعلی تنها بخشی از ماجراست: پیک‌های مرزی گزارش داده‌اند که سواران بی‌نشان به گذرگاه سرخ (LOC-FRT-REDPASS) یورش برده‌اند.",
		"reward_note": "QST-B1-005 تکمیل شد! تغییرات جناحی: %s" % " | ".join(shifts)
	}


# --- CHAPTER 6: LOC-FRT-REDPASS (QST-B1-006 + Persistent World Event) ---

func on_talk_frontier_commander() -> Dictionary:
	var dlg := get_dialogue("CHR-FIC-011")
	objectives["q6_talked_commander"] = true
	if quest_states.get("QST-B1-006") != "COMPLETED":
		quest_states["QST-B1-006"] = "ACTIVE"
		quest_updated.emit("QST-B1-006", "ACTIVE")

	if quest_states.get("QST-B1-006") == "COMPLETED":
		return {
			"speaker": dlg.get("speaker_fa", "فرمانده دژ گذرگاه سرخ (CHR-FIC-011)"),
			"text": dlg.get("post_q6_fa", ""),
			"reward_note": "رویداد جهانی گذرگاه سرخ: پایدار و امن (SECURED) — راه تدارکات کاروان‌ها باز شد."
		}

	var intel_bonus := ""
	if SSNEFactionSimulation.has_nomad_scout_intel():
		intel_bonus = " [پشتیبانی دیده‌بانان کوچ‌رو فعال است: جایگاه سواران بی‌نشان مشخص شد]"

	return {
		"speaker": dlg.get("speaker_fa", "فرمانده دژ گذرگاه سرخ (CHR-FIC-011)"),
		"text": str(dlg.get("intro_fa", "")) + intel_bonus,
		"reward_note": "اهداف دفاع مرزی: روشن کردن ۲ مشعل هشدار (%d/2) | ایمن‌سازی انبار تدارکات | شکست مهاجمان (%d/%d)" % [
			int(objectives.get("q6_beacons_lit", 0)),
			int(objectives.get("q6_frontier_hostiles_defeated", 0)),
			int(objectives.get("q6_frontier_hostiles_target", 5))
		]
	}


func on_ignite_beacon(beacon_key: String) -> Dictionary:
	var flag := "q6_beacon_west_lit" if beacon_key == "beacon_west" else "q6_beacon_east_lit"
	if not objectives.get(flag, false):
		objectives[flag] = true
		objectives["q6_beacons_lit"] = int(objectives.get("q6_beacons_lit", 0)) + 1
		SSNEPlayerState.add_xp(45)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("beacon_ignite")
		_check_q6_completion()
		quest_updated.emit("QST-B1-006", quest_states.get("QST-B1-006", "ACTIVE"))
		world_event_updated.emit("RED_PASS_DEFENSE", str(objectives.get("red_pass_event_state", "UNDER_RAID")))
	return {
		"speaker": "مشعل هشدار گذرگاه سرخ",
		"text": "شعلهٔ مشعل برنزی در باد دره سرخ زبانه می‌کشد [FICTION]. دیده‌بانان جاده شاهی پیام خطر را دریافت کردند.",
		"reward_note": "مشعل‌های روشن‌شده: %d/2 (+۴۵ XP)" % int(objectives.get("q6_beacons_lit", 0))
	}


func on_secure_frontier_supplies() -> Dictionary:
	if not objectives.get("q6_supplies_secured", false):
		objectives["q6_supplies_secured"] = true
		SSNEPlayerState.add_item("CON-FRONTIER-SALVE", 1)
		SSNEPlayerState.add_xp(40)
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-TRADE", 10)
		_check_q6_completion()
		quest_updated.emit("QST-B1-006", quest_states.get("QST-B1-006", "ACTIVE"))
	return {
		"speaker": "انبار تدارکات گذرگاه سرخ",
		"text": "صندوق‌های غله، آب و مرهم رزمی دژبانان از خطر غارت خارج شدند [FICTION]. یک مرهم رزمی برای نبرد برداشتی.",
		"reward_note": "تدارکات ایمن شد! +۱ مرهم رزمی (CON-FRONTIER-SALVE) | +۱۰ بازرگانان | +۴۰ XP"
	}


func notify_enemy_defeated(enemy_id: String) -> void:
	if enemy_id == "ENY-FIC-001":
		objectives["q2_bandits_defeated"] = int(objectives.get("q2_bandits_defeated", 0)) + 1
		objectives["q3_road_bandits_defeated"] = int(objectives.get("q3_road_bandits_defeated", 0)) + 1
		if quest_states.get("QST-B1-002") == "AVAILABLE":
			quest_states["QST-B1-002"] = "ACTIVE"
		_check_q2_completion()
		quest_updated.emit("QST-B1-002", quest_states.get("QST-B1-002", "ACTIVE"))
	elif enemy_id == "ENY-FIC-003" or enemy_id == "ENY-FIC-004":
		objectives["q4_ruin_creatures_defeated"] = int(objectives.get("q4_ruin_creatures_defeated", 0)) + 1
		SSNEPlayerState.add_item("LOOT-ASH-SHARD", 1)
		quest_updated.emit("QST-B1-004", quest_states.get("QST-B1-004", "ACTIVE"))
	elif enemy_id == "ENY-BOSS-001":
		objectives["q4_boss_defeated"] = true
		_check_q4_completion()
		quest_updated.emit("QST-B1-004", quest_states.get("QST-B1-004", "ACTIVE"))
	elif enemy_id == "ENY-FIC-002" or enemy_id == "ENY-FIC-005":
		objectives["q6_frontier_hostiles_defeated"] = int(objectives.get("q6_frontier_hostiles_defeated", 0)) + 1
		SSNEPlayerState.add_item("LOOT-RAIDER-INSIGNIA", 1)
		if quest_states.get("QST-B1-006") != "COMPLETED":
			quest_states["QST-B1-006"] = "ACTIVE"
		_check_q6_completion()
		quest_updated.emit("QST-B1-006", quest_states.get("QST-B1-006", "ACTIVE"))
	elif enemy_id == "ENY-MAC-VANGUARD":
		objectives["q7_vanguard_defeated"] = int(objectives.get("q7_vanguard_defeated", 0)) + 1
		if quest_states.get("QST-B1-007") != "COMPLETED":
			quest_states["QST-B1-007"] = "ACTIVE"
		quest_updated.emit("QST-B1-007", quest_states.get("QST-B1-007", "ACTIVE"))
	elif enemy_id == "ENY-BOSS-002":
		objectives["q8_finale_boss_defeated"] = true
		objectives["persepolis_event_stage"] = "SEAL_SHRINE"
		if quest_states.get("QST-B1-008") != "COMPLETED":
			quest_states["QST-B1-008"] = "ACTIVE"
		quest_updated.emit("QST-B1-008", quest_states.get("QST-B1-008", "ACTIVE"))
		world_event_updated.emit("PERSEPOLIS_330_FALL", "SEAL_SHRINE")


func _check_q2_completion() -> void:
	if quest_states.get("QST-B1-002") == "ACTIVE":
		if int(objectives.get("q2_bandits_defeated", 0)) >= int(objectives.get("q2_bandits_target", 2)):
			quest_states["QST-B1-002"] = "COMPLETED"
			SSNEPlayerState.add_xp(80)
			SSNEPlayerState.add_siglos(35)
			SSNEPlayerState.change_reputation("FACTION-LOCAL", 20)
			SSNEPlayerState.change_reputation("FACTION-TRADE", 10)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("quest_complete")


func _check_q4_completion() -> void:
	if quest_states.get("QST-B1-004") == "ACTIVE":
		if objectives.get("q4_boss_defeated", false):
			quest_states["QST-B1-004"] = "COMPLETED"
			SSNEPlayerState.add_xp(180)
			SSNEPlayerState.add_siglos(85)
			SSNEPlayerState.change_reputation("FACTION-ARCHIVE", 25)
			SSNEPlayerState.change_reputation("FACTION-VEIL", 15)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("quest_complete")


func _check_q6_completion() -> void:
	if quest_states.get("QST-B1-006") == "COMPLETED":
		return
	var beacons_ok := int(objectives.get("q6_beacons_lit", 0)) >= int(objectives.get("q6_beacons_target", 2))
	var enemies_ok := int(objectives.get("q6_frontier_hostiles_defeated", 0)) >= int(objectives.get("q6_frontier_hostiles_target", 5))
	if beacons_ok and enemies_ok:
		quest_states["QST-B1-006"] = "COMPLETED"
		objectives["red_pass_event_state"] = "SECURED"
		SSNEPlayerState.add_xp(240)
		SSNEPlayerState.add_siglos(120)
		SSNEPlayerState.change_reputation("FACTION-ROYAL", 15)
		SSNEPlayerState.change_reputation("FACTION-LOCAL", 15)
		SSNEPlayerState.change_reputation("FACTION-NOMAD", 20)
		SSNEPlayerState.change_reputation("FACTION-PLAYER", 25)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("quest_complete")
		world_event_updated.emit("RED_PASS_DEFENSE", "SECURED")
		SSNEDiagnostics.log_info("WorldEvent", "QST-B1-006 & Red Pass Frontier Defense Event SECURED!")



# --- CHAPTER 7: LOC-FRT-WESTWATCH (QST-B1-007 — The Man from the West) ---

func on_talk_west_merchant() -> Dictionary:
	var dlg := get_dialogue("CHR-FIC-012")
	objectives["q7_talked_west_merchant"] = true
	if quest_states.get("QST-B1-007") != "COMPLETED":
		quest_states["QST-B1-007"] = "ACTIVE"
		quest_updated.emit("QST-B1-007", "ACTIVE")
	if quest_states.get("QST-B1-007") == "COMPLETED":
		return {
			"speaker": dlg.get("speaker_fa", "بازرگان کاروان غرب (CHR-FIC-012)"),
			"text": dlg.get("post_q7_fa", ""),
			"reward_note": "دروازه شرقی به پارسه (فصل ۸: تاجی در خاک — ۳۳۰ ق.م) باز است."
		}
	return {
		"speaker": dlg.get("speaker_fa", "بازرگان کاروان غرب (CHR-FIC-012)"),
		"text": dlg.get("intro_fa", ""),
		"reward_note": "هدف QST-B1-007: بررسی گزارش‌های غرب، دفع ۲ پیشقراول مقدونی (%d/2) و تصمیم‌گیری نزد سرگردان" % int(objectives.get("q7_vanguard_defeated", 0))
	}


func on_inspect_west_intel() -> Dictionary:
	objectives["q7_checked_west_intel"] = true
	if quest_states.get("QST-B1-007") != "COMPLETED":
		quest_states["QST-B1-007"] = "ACTIVE"
	SSNEPlayerState.add_xp(50)
	quest_updated.emit("QST-B1-007", quest_states.get("QST-B1-007", "ACTIVE"))
	var dlg := get_dialogue("WEST_INTELLIGENCE_DESK")
	return {
		"speaker": dlg.get("speaker_fa", "گزارش‌های اطلاعاتی غرب (۳۳۴–۳۳۱ ق.م)"),
		"text": dlg.get("text_fa", ""),
		"reward_note": "اطلاعات تاریخی گرانیکوس، ایسوس و گوگمل ثبت شد (+۵۰ XP). نزد سرگردان (CHR-MEM-001) بروید."
	}


func on_talk_wanderer() -> Dictionary:
	var dlg := get_dialogue("CHR-MEM-001")
	if quest_states.get("QST-B1-007") == "COMPLETED":
		return {
			"speaker": dlg.get("speaker_fa", "سرگردان (CHR-MEM-001)"),
			"text": dlg.get("post_q7_fa", ""),
			"reward_note": "مسیر پایانی کتاب اول در پارسه (۳۳۰ ق.م) از دروازه شرقی در دسترس است."
		}
	if objectives.get("q7_checked_west_intel", false) and int(objectives.get("q7_vanguard_defeated", 0)) >= 2:
		return {
			"speaker": dlg.get("speaker_fa", "سرگردان (CHR-MEM-001)"),
			"text": dlg.get("choice_fa", ""),
			"reward_note": "تصمیم راهبردی فصل ۷ — تأثیر مستقیم بر آمادگی دفاع و نجات در فصل ۸",
			"choices": [
				{"id": "q7_warn_civilians", "label": "هشدار زودهنگام به آبادی‌ها و آرشیو پارس (+۲۰ محلی / +۲۰ بایگانی)"},
				{"id": "q7_rally_garrison", "label": "هماهنگی دفاعی با پادگان شاهی و دیده‌بانان (+۲۰ شاهی / +۲۰ کوچ‌رو)"},
				{"id": "q7_shadow_trail", "label": "ردیابی پنهان نشانه مُهر نخست با پرده‌داران (+۲۵ پرده‌داران / +۱۳۰ XP)"}
			]
		}
	return {
		"speaker": dlg.get("speaker_fa", "سرگردان (CHR-MEM-001)"),
		"text": dlg.get("intro_fa", ""),
		"reward_note": "ابتدا گزارش‌های اطلاعاتی غرب را بخوانید و ۲ پیشقراول مقدونی را شکست دهید (%d/2)." % int(objectives.get("q7_vanguard_defeated", 0))
	}


func resolve_q7_choice(choice_id: String) -> Dictionary:
	if quest_states.get("QST-B1-007") == "COMPLETED":
		return {}
	objectives["q7_strategy_choice"] = choice_id
	quest_states["QST-B1-007"] = "COMPLETED"
	if quest_states.get("QST-B1-008") != "COMPLETED":
		quest_states["QST-B1-008"] = "ACTIVE"
	if SSNEAudio != null:
		SSNEAudio.play_sfx("quest_complete")
	var note := ""
	if choice_id == "q7_warn_civilians":
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-LOCAL", 20)
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ARCHIVE", 20)
		SSNEPlayerState.add_xp(100)
		note = "QST-B1-007 تکمیل شد! هشدار زودهنگام ارسال شد (+۲۰ محلی | +۲۰ بایگانی | +۱۰۰ XP)."
	elif choice_id == "q7_rally_garrison":
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ROYAL", 20)
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-NOMAD", 20)
		SSNEPlayerState.add_xp(110)
		note = "QST-B1-007 تکمیل شد! پادگان و دیده‌بانان آماده شدند (+۲۰ شاهی | +۲۰ کوچ‌رو | +۱۱۰ XP)."
	else:
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-VEIL", 25)
		SSNEPlayerState.add_xp(130)
		note = "QST-B1-007 تکمیل شد! رد مُهر نخست تا پارسه دنبال شد (+۲۵ پرده‌داران | +۱۳۰ XP)."
	quest_updated.emit("QST-B1-007", "COMPLETED")
	quest_updated.emit("QST-B1-008", quest_states.get("QST-B1-008", "ACTIVE"))
	return {
		"speaker": "سرگردان (CHR-MEM-001)",
		"text": "اکنون راه شرقی به پارسه (تخت‌جمشید، ۳۳۰ ق.م) گشوده است [FACT]. هرچه در فصل‌های پیشین ساخته‌ای، در شب پایان کتاب اول آزموده خواهد شد.",
		"reward_note": note
	}


# --- CHAPTER 8: LOC-FIN-ARCHIVE PERSEPOLIS 330 BCE FINALE (QST-B1-008) ---

func on_talk_white_clad() -> Dictionary:
	var dlg := get_dialogue("CHR-FIC-004")
	objectives["q8_talked_white_clad"] = true
	if quest_states.get("QST-B1-008") != "COMPLETED":
		quest_states["QST-B1-008"] = "ACTIVE"
		quest_updated.emit("QST-B1-008", "ACTIVE")
	if quest_states.get("QST-B1-008") == "COMPLETED":
		return {
			"speaker": dlg.get("speaker_fa", "زن سپیدپوش (CHR-FIC-004)"),
			"text": dlg.get("post_q8_fa", ""),
			"reward_note": "پایان کتاب اول ثبت شد — برای مرور سرنوشت نهایی به محراب مُهر نخست یا دفترچه مراجعه کنید."
		}
	return {
		"speaker": dlg.get("speaker_fa", "زن سپیدپوش (CHR-FIC-004)"),
		"text": dlg.get("intro_fa", ""),
		"reward_note": "مرحله ۱: نجات آرشیو (آذربد) و/یا تخلیه خانواده‌ها (مهرآیین) | مرحله ۲: شکست سردار محاصره | مرحله ۳: محراب مُهر نخست"
	}


func on_save_finale_archive() -> Dictionary:
	if not objectives.get("q8_archive_saved", false):
		objectives["q8_archive_saved"] = true
		SSNEPlayerState.add_item("ITM-FIC-006", 1)
		SSNEPlayerState.add_xp(120)
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ARCHIVE", 25)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp")
		if str(objectives.get("persepolis_event_stage", "PREPARATION")) == "PREPARATION":
			objectives["persepolis_event_stage"] = "DEFENSE"
		quest_updated.emit("QST-B1-008", quest_states.get("QST-B1-008", "ACTIVE"))
		world_event_updated.emit("PERSEPOLIS_330_FALL", str(objectives.get("persepolis_event_stage", "DEFENSE")))
	var dlg := get_dialogue("FINALE_ARCHIVE_DESK")
	return {
		"speaker": dlg.get("speaker_fa", "پناهگاه آرشیو پارسه — آذربد"),
		"text": dlg.get("text_fa", ""),
		"reward_note": "آخرین نسخه آرشیو (ITM-FIC-006) نجات یافت! (+۱۲۰ XP | +۲۵ بایگانی)"
	}


func on_evacuate_civilians() -> Dictionary:
	if not objectives.get("q8_civilians_evacuated", false):
		objectives["q8_civilians_evacuated"] = true
		SSNEPlayerState.add_xp(120)
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-LOCAL", 25)
		SSNEFactionSimulation.apply_diplomatic_shift("FACTION-PLAYER", 20)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("evacuation_bell")
		if str(objectives.get("persepolis_event_stage", "PREPARATION")) == "PREPARATION":
			objectives["persepolis_event_stage"] = "DEFENSE"
		quest_updated.emit("QST-B1-008", quest_states.get("QST-B1-008", "ACTIVE"))
		world_event_updated.emit("PERSEPOLIS_330_FALL", str(objectives.get("persepolis_event_stage", "DEFENSE")))
	var dlg := get_dialogue("FINALE_EVACUATION_GATE")
	return {
		"speaker": dlg.get("speaker_fa", "دروازه تخلیه جنوبی — مهرآیین"),
		"text": dlg.get("text_fa", ""),
		"reward_note": "کاروان خانواده‌های پارس به سلامت تخلیه شد! (+۱۲۰ XP | +۲۵ محلی)"
	}


func on_activate_first_seal_shrine() -> Dictionary:
	if not objectives.get("q8_finale_boss_defeated", false):
		return {
			"speaker": "محراب مُهر نخست (قفل در نبرد)",
			"text": "سردار محاصره غرب (ENY-BOSS-002) هنوز در صحن بالایی ایستاده است [FICTION]. ابتدا صف مهاجمان و سردار را بشکنید تا راه محراب باز شود.",
			"reward_note": "هدف فعلی: شکست سردار محاصره غرب در بخش شرقی صفه پارسه"
		}
	if quest_states.get("QST-B1-008") != "COMPLETED":
		objectives["q8_second_seal_awakened"] = true
		objectives["persepolis_event_stage"] = "BOOK1_COMPLETE"
		quest_states["QST-B1-008"] = "COMPLETED"
		SSNEPlayerState.add_xp(350)
		SSNEPlayerState.add_siglos(200)
		SSNEPlayerState.change_reputation("FACTION-PLAYER", 30)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("second_seal_awaken")
		quest_updated.emit("QST-B1-008", "COMPLETED")
		world_event_updated.emit("PERSEPOLIS_330_FALL", "BOOK1_COMPLETE")
	var dlg := get_dialogue("FIRST_SEAL_SHRINE")
	return {
		"speaker": dlg.get("speaker_fa", "محراب مُهر نخست — حافظه خاک"),
		"text": dlg.get("text_fa", ""),
		"reward_note": "کتاب اول (مُهر نخست) به پایان رسید! +۳۵۰ XP | +۲۰۰ سکه | تپش مُهر دوم بیدار شد.",
		"open_epilogue": true
	}


func build_book1_epilogue_fa() -> String:
	var lines := PackedStringArray()
	lines.append("═══ فرجام کتاب اول: تاجی در خاک (۳۳۰ ق.م) ═══")
	lines.append("• لنگر تاریخی ثابت [FACT]: سقوط شاهنشاهی هخامنشی و آتش‌سوزی کاخ‌های پارسه در سال ۳۳۰ ق.م رخ داد و تاریخ بازنویسی نشد.")
	lines.append("")
	lines.append("• پیامدهای تصمیم‌های شما در پارس [FICTION]:")
	lines.append("  - آرشیو و لوح‌های میخی (آذربد): %s" % ("نجات یافت و نسخه آخر (ITM-FIC-006) حفظ شد" if bool(objectives.get("q8_archive_saved", false)) else "در آتش ناپدید شد"))
	lines.append("  - تخلیه خانواده‌های آبادی (مهرآیین): %s" % ("کاروان خانواده‌ها به سلامت به کوهستان رسید" if bool(objectives.get("q8_civilians_evacuated", false)) else "تخلیه نیمه‌تمام ماند"))
	lines.append("  - رویداد گذرگاه سرخ (فصل ۶): %s" % ("امن و پایدار (SECURED)" if str(objectives.get("red_pass_event_state", "")) == "SECURED" else "ناپایدار"))
	lines.append("  - مسیر سیاسی دیوان پارس (فصل ۵): %s" % str(objectives.get("q5_choice", "ثبت‌نشده")))
	lines.append("  - راهبرد غرب (فصل ۷): %s" % str(objectives.get("q7_strategy_choice", "ثبت‌نشده")))
	lines.append("")
	lines.append("• سرنوشت همراهان:")
	lines.append("  - آذربد (CHR-FIC-001): نگاهبان لوح‌های بازمانده و حافظهٔ آبادی‌ها شد.")
	lines.append("  - مهرآیین (CHR-FIC-002): پیشگوییِ بیدار شدن مُهر دوم را در دفترچه ثبت کرد.")
	lines.append("  - مرد سه‌سایه (CHR-FIC-003): در دودِ پارسه ناپدید شد؛ ردپایش به سوی شرق و کتاب دوم می‌رود.")
	lines.append("  - بی‌نام (NAMELESS-001): هویت و انگیزهٔ واقعی‌اش همچنان در پردهٔ راز باقی ماند.")
	lines.append("")
	lines.append("• وضعیت ۷ جناح در پایان کتاب اول:")
	for fline in SSNEFactionSimulation.format_factions_report_fa():
		lines.append("  " + fline)
	lines.append("")
	lines.append("✦ مُهر نخست آرام گرفت — اما تپش دوردست «مُهر دوم: آتش» آغازگر کتاب دوم خواهد بود. ✦")
	return "\n".join(lines)


func get_active_objective_text_fa() -> String:
	if quest_states.get("QST-B1-008") == "COMPLETED":
		return "کتاب اول (فصل‌های ۱ تا ۸) تکمیل شد! مُهر نخست حفظ شد و تپش مُهر دوم بیدار گشت."
	if quest_states.get("QST-B1-008") == "ACTIVE":
		if not objectives.get("q8_finale_boss_defeated", false):
			return "فصل ۸ (تاجی در خاک — ۳۳۰ ق.م): آرشیو/تخلیه را انجام دهید و سردار محاصره غرب را شکست دهید."
		return "فصل ۸: به محراب مُهر نخست در شمال صحن پارسه بروید."
	if quest_states.get("QST-B1-007") == "ACTIVE":
		return "فصل ۷ (مردی از غرب): گزارش‌های غرب را بررسی کنید، ۲ پیشقراول را شکست دهید (%d/2) و با سرگردان گفت‌وگو کنید." % int(objectives.get("q7_vanguard_defeated", 0))
	if quest_states.get("QST-B1-006") == "ACTIVE":
		return "مأموریت ۶ (گذرگاه سرخ): مشعل‌ها %d/2 | مهاجمان %d/%d | وضعیت: %s" % [
			int(objectives.get("q6_beacons_lit", 0)),
			int(objectives.get("q6_frontier_hostiles_defeated", 0)),
			int(objectives.get("q6_frontier_hostiles_target", 5)),
			"امن شد" if str(objectives.get("red_pass_event_state", "")) == "SECURED" else "زیر یورش"
		]
	if quest_states.get("QST-B1-005") == "ACTIVE":
		if not objectives.get("q5_found_forged_doc", false):
			return "مأموریت ۵ (نامه‌ای که هرگز نوشته نشد): سند جعلی را در میز بایگانی دیوان پارس بیابید."
		return "مأموریت ۵: نزد کاتب دیوان (CHR-FIC-009) برگردید و سرنوشت سند جعلی را تعیین کنید."
	if quest_states.get("QST-B1-004") == "ACTIVE":
		if not objectives.get("q4_inspected_altar", false):
			return "مأموریت ۴ (خاکسترهای بی‌نام): محراب کتیبه پاک‌شده در ویرانه بی‌نام را بررسی کنید."
		if not objectives.get("q4_boss_defeated", false):
			return "مأموریت ۴ (خاکسترهای بی‌نام): نگهبان بی‌چهره (ENY-BOSS-001) را شکست دهید."
	if quest_states.get("QST-B1-003") == "ACTIVE":
		if not objectives.get("q3_found_coded_msg", false):
			return "مأموریت ۳ (سه سایه در جاده): کاروان کمین‌خورده در شرق راه شاهی را بررسی کنید."
		return "مأموریت ۳: نزد مرد سه‌سایه (CHR-FIC-003) در ایستگاه راه شاهی برگردید."
	if quest_states.get("QST-B1-001") == "ACTIVE":
		if not objectives.get("q1_inspected_stone", false):
			return "مأموریت ۱: سنگ سیاه شمال حیاط آبادی را بررسی کنید."
		if not objectives.get("q1_talked_mehrayin", false):
			return "مأموریت ۱: با مهرآیین (کنار درخت سرو) گفت‌وگو کنید."
		return "مأموریت ۱: نزد آذربد (سنگ‌خوان) برگردید."
	if quest_states.get("QST-B1-002") == "ACTIVE":
		return "مأموریت ۲ (پیمان آب): راهزنان شرق آبادی را شکست دهید (%d/%d)." % [
			int(objectives.get("q2_bandits_defeated", 0)),
			int(objectives.get("q2_bandits_target", 2))
		]
	if quest_states.get("QST-B1-006") == "COMPLETED":
		return "فصل‌های ۱ تا ۶ کتاب اول تکمیل شدند! گذرگاه سرخ امن است (آماده فصل ۷: مردی از غرب)."
	return "از شرق ایستگاه راه شاهی به دیوان اداری پارس (فصل ۵) و گذرگاه سرخ (فصل ۶) سفر کنید."


func serialize_state() -> Dictionary:
	return {
		"quest_states": quest_states.duplicate(true),
		"objectives": objectives.duplicate(true),
		"m15_decisions": m15_decisions.duplicate(true),
		"m15_relationships": m15_relationships.duplicate(true),
		"m15_narrative_events": m15_narrative_events.duplicate(true),
		"m15_delayed_consequences": m15_delayed_consequences.duplicate(true),
		"m15_codex_unlocked": m15_codex_unlocked.duplicate(),
		"m15_env_discoveries": m15_env_discoveries.duplicate(true),
		"m15_failed_quests": m15_failed_quests.duplicate(true),
	}


func deserialize_state(data: Dictionary) -> void:
	if data.has("quest_states"):
		for k in data["quest_states"].keys():
			quest_states[k] = data["quest_states"][k]
	if data.has("objectives"):
		for k in data["objectives"].keys():
			objectives[k] = data["objectives"][k]
	if data.has("m15_decisions"):
		m15_decisions = (data["m15_decisions"] as Dictionary).duplicate(true)
	if data.has("m15_relationships"):
		m15_relationships = (data["m15_relationships"] as Dictionary).duplicate(true)
	if data.has("m15_narrative_events"):
		m15_narrative_events = (data["m15_narrative_events"] as Array).duplicate(true)
	if data.has("m15_delayed_consequences"):
		m15_delayed_consequences = (data["m15_delayed_consequences"] as Dictionary).duplicate(true)
	if data.has("m15_codex_unlocked"):
		m15_codex_unlocked.clear()
		for cid in data["m15_codex_unlocked"]:
			m15_codex_unlocked.append(str(cid))
	if data.has("m15_env_discoveries"):
		m15_env_discoveries = (data["m15_env_discoveries"] as Dictionary).duplicate(true)
	if data.has("m15_failed_quests"):
		m15_failed_quests = (data["m15_failed_quests"] as Dictionary).duplicate(true)
	quest_updated.emit("QST-B1-001", quest_states.get("QST-B1-001", "ACTIVE"))


# --- M6 INTERCONNECTED SIDE-QUEST CHAINS & ENVIRONMENTAL PUZZLES (SQ-B1-01..04) ---

func trigger_side_quest_step(sq_id: String) -> Dictionary:
	var wsim: Node = get_tree().root.get_node_or_null("SSNEWorldSim") if get_tree() != null else null
	if sq_id == "SQ-B1-01":
		if quest_states.get("SQ-B1-01") == "COMPLETED":
			return {"speaker": "دریچه قنات پارس (SQ-B1-01)", "text": "آبراهه با گل و کتان مرمت شده و جریان آب در باغ‌های پارس پایدار است.", "reward_note": "مأموریت فرعی تکمیل‌شده"}
		quest_states["SQ-B1-01"] = "ACTIVE"
		if SSNEPlayerState.has_item("MAT-CLAY-TABLET") and SSNEPlayerState.has_item("MAT-LINEN-CLOTH"):
			SSNEPlayerState.remove_item("MAT-CLAY-TABLET", 1)
			SSNEPlayerState.remove_item("MAT-LINEN-CLOTH", 1)
			objectives["sq1_sluice_repaired"] = true
			quest_states["SQ-B1-01"] = "COMPLETED"
			if wsim == null or wsim.call("claim_unique_reward", "SQ-B1-01"):
				SSNEPlayerState.add_xp(75)
				SSNEPlayerState.add_siglos(30)
				SSNEPlayerState.add_item("MAT-MOUNTAIN-HERB", 2)
				SSNEFactionSimulation.apply_diplomatic_shift("FACTION-LOCAL", 15)
				if wsim != null:
					wsim.call("mark_puzzle_solved", "PUZ-PERSIS-QANAT")
					wsim.call("set_region_state", "persis", "SECURE")
			if SSNEAudio != null:
				SSNEAudio.play_sfx("quest_complete")
			quest_updated.emit("SQ-B1-01", "COMPLETED")
			return {
				"speaker": "دریچه قنات پارس (SQ-B1-01)",
				"text": "با ۱ لوح گِلی و ۱ پارچه کتان، نشتی دریچه قنات را بستی [FICTION]. آب زلال دوباره به زمین‌های آبادی رسید و کشاورزان تو را می‌شناسند.",
				"reward_note": "SQ-B1-01 تکمیل شد! +۷۵ XP | +۳۰ سکه | +۲ گیاه کوهی | +۱۵ خاندان‌های محلی"
			}
		return {
			"speaker": "دریچه قنات پارس (SQ-B1-01)",
			"text": "دریچه فرعی قنات ترک برداشته است. برای مرمت آن به ۱ «لوح گِلی خام» و ۱ «پارچه کتان» نیاز داری (قابل برداشت در همین منطقه یا خرید از کارگاه).",
			"reward_note": "هدف فرعی: گردآوری ۱ لوح گِلی + ۱ پارچه کتان و بازگشت به دریچه قنات"
		}

	if sq_id == "SQ-B1-02":
		if quest_states.get("SQ-B1-02") == "COMPLETED":
			return {"speaker": "انبار پنهان کاروان (SQ-B1-02)", "text": "دفترچه مسیر کاروان تحویل شد و راه بازرگانی ایستگاه امن‌تر شده است.", "reward_note": "مأموریت فرعی تکمیل‌شده"}
		quest_states["SQ-B1-02"] = "ACTIVE"
		objectives["sq2_cache_found"] = true
		quest_states["SQ-B1-02"] = "COMPLETED"
		if wsim == null or wsim.call("claim_unique_reward", "SQ-B1-02"):
			SSNEPlayerState.add_xp(85)
			SSNEPlayerState.add_siglos(40)
			SSNEPlayerState.add_item("MAT-POMEGRANATE-OIL", 2)
			SSNEPlayerState.add_item("MAT-LEATHER-STRAP", 2)
			SSNEFactionSimulation.apply_diplomatic_shift("FACTION-TRADE", 18)
			if wsim != null:
				wsim.call("unlock_discovery", "DISC-ROYAL-CACHE", "انبار پنهان کاروان راه شاهی", 30)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("quest_complete")
		quest_updated.emit("SQ-B1-02", "COMPLETED")
		return {
			"speaker": "انبار پنهان کاروان (SQ-B1-02)",
			"text": "در پشت صخره‌های جاده شاهی، صندوقچه مهروموم‌شده کاروان گمشده را یافتی [FICTION]. بازرگانان به پاس امانت‌داری، نرخ بهتری به تو می‌دهند.",
			"reward_note": "SQ-B1-02 تکمیل شد! +۸۵ XP | +۴۰ سکه | +۱۸ بازرگانان | مواد کاروانی"
		}

	if sq_id == "SQ-B1-03-RUIN":
		objectives["sq3_ruin_glyph_read"] = true
		if quest_states.get("SQ-B1-03") != "COMPLETED":
			quest_states["SQ-B1-03"] = "ACTIVE"
		if wsim != null:
			wsim.call("unlock_discovery", "DISC-RUIN-GLYPH", "نشان سه‌خطی ویرانه بی‌نام", 35)
		return {
			"speaker": "سنگ‌نگاره رمزی ویرانه (SQ-B1-03)",
			"text": "ترتیب سه نشانه کهن را یادداشت کردی: «خاک ← آب ← سکوت» [FICTION]. این ترتیب قفل مهر شکسته آرشیو در دیوان پارس را می‌گشاید.",
			"reward_note": "بخش ۱ معمای SQ-B1-03 ثبت شد — در دیوان اداری پارس قفل آرشیو را هم‌تراز کنید."
		}

	if sq_id == "SQ-B1-03-COURT":
		if quest_states.get("SQ-B1-03") == "COMPLETED":
			return {"speaker": "قفل سه‌گانه آرشیو پارس (SQ-B1-03)", "text": "مُهر آرشیو با ترتیب «خاک ← آب ← سکوت» گشوده شده است.", "reward_note": "معما حل‌شده"}
		quest_states["SQ-B1-03"] = "ACTIVE"
		if bool(objectives.get("sq3_ruin_glyph_read", false)) or int(SSNEPlayerState.attributes.get("insight", 5)) >= 7:
			objectives["sq3_court_seal_aligned"] = true
			quest_states["SQ-B1-03"] = "COMPLETED"
			if wsim == null or wsim.call("claim_unique_reward", "SQ-B1-03"):
				SSNEPlayerState.add_xp(120)
				SSNEPlayerState.add_item("EQP-ACC-ARCHIVE-SIGNET", 1)
				SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ARCHIVE", 20)
				SSNEFactionSimulation.apply_diplomatic_shift("FACTION-VEIL", 10)
				if wsim != null:
					wsim.call("mark_puzzle_solved", "PUZ-ARCHIVE-GLYPHS")
			if SSNEAudio != null:
				SSNEAudio.play_sfx("quest_complete")
			quest_updated.emit("SQ-B1-03", "COMPLETED")
			return {
				"speaker": "قفل سه‌گانه آرشیو پارس (SQ-B1-03)",
				"text": "سه لوح سنگی در جای خود نشستند و خزانه کوچک آرشیو باز شد [FICTION]. نگین یکتای «مُهر آرشیو پارس» را یافتی.",
				"reward_note": "SQ-B1-03 تکمیل شد! +۱۲۰ XP | نگین یکتای آرشیو (EQP-ACC-ARCHIVE-SIGNET) | +۲۰ بایگانی"
			}
		return {
			"speaker": "قفل سه‌گانه آرشیو پارس (SQ-B1-03)",
			"text": "سه نشان میخی باید به ترتیب درست چیده شوند. یا سنگ‌نگاره رمزی را در «ویرانه بی‌نام» بخوان، یا بصیرت خود را به ۷ برسان.",
			"reward_note": "نیازمند سرنخ ویرانه بی‌نام یا بصیرت ≥ ۷"
		}

	if sq_id == "SQ-B1-04":
		if quest_states.get("SQ-B1-04") == "COMPLETED":
			return {"speaker": "تدارکات آتش‌بُر گذرگاه (SQ-B1-04)", "text": "دژبانان به کیت مرمت و مرهم مجهز شده‌اند و گذرگاه در وضعیت پایدار است.", "reward_note": "مأموریت فرعی تکمیل‌شده"}
		quest_states["SQ-B1-04"] = "ACTIVE"
		if SSNEPlayerState.has_item("CON-REPAIR-KIT") and SSNEPlayerState.has_item("CON-HERB-INFUSION"):
			SSNEPlayerState.remove_item("CON-REPAIR-KIT", 1)
			SSNEPlayerState.remove_item("CON-HERB-INFUSION", 1)
			objectives["sq4_garrison_resupplied"] = true
			quest_states["SQ-B1-04"] = "COMPLETED"
			if wsim == null or wsim.call("claim_unique_reward", "SQ-B1-04"):
				SSNEPlayerState.add_xp(135)
				SSNEPlayerState.add_siglos(65)
				SSNEFactionSimulation.apply_diplomatic_shift("FACTION-NOMAD", 18)
				SSNEFactionSimulation.apply_diplomatic_shift("FACTION-ROYAL", 15)
				if wsim != null:
					wsim.call("set_region_state", "red_pass", "SECURE")
			if SSNEAudio != null:
				SSNEAudio.play_sfx("quest_complete")
			quest_updated.emit("SQ-B1-04", "COMPLETED")
			return {
				"speaker": "تدارکات آتش‌بُر گذرگاه (SQ-B1-04)",
				"text": "کیت مرمت و دم‌نوش دارویی را به پادگان تحویل دادی [FICTION]. دژبانان سپرها را تعمیر کردند و مسیر کاروان گذرگاه سرخ امن شد.",
				"reward_note": "SQ-B1-04 تکمیل شد! +۱۳۵ XP | +۶۵ سکه | +۱۸ کوچ‌روها | +۱۵ شاهی | گذرگاه امن شد"
			}
		return {
			"speaker": "تدارکات آتش‌بُر گذرگاه (SQ-B1-04)",
			"text": "پادگان مرزی به ۱ «کیت مرمت برنز و چرم» و ۱ «دم‌نوش آویشن و انار» نیاز دارد (از پنل ساخت‌وساز بساز یا از بازرگان بخر).",
			"reward_note": "هدف فرعی: تحویل ۱ کیت مرمت + ۱ دم‌نوش گیاهی به پادگان گذرگاه سرخ"
		}

	return {}


func format_side_quests_report_fa() -> PackedStringArray:
	var names := {
		"SQ-B1-01": "آبراهه گمشده پارس (پارس — مرمت قنات)",
		"SQ-B1-02": "کاروان بی‌نشانه (راه شاهی — انبار پنهان)",
		"SQ-B1-03": "مُهرهای شکسته آرشیو (ویرانه ← دیوان — معما)",
		"SQ-B1-04": "آتش‌بُرهای گذرگاه (گذرگاه سرخ — تدارکات ساخت)",
	}
	var out := PackedStringArray()
	for sq in ["SQ-B1-01", "SQ-B1-02", "SQ-B1-03", "SQ-B1-04"]:
		var st := str(quest_states.get(sq, "AVAILABLE"))
		var st_fa := "تکمیل" if st == "COMPLETED" else ("فعال" if st == "ACTIVE" else "در دسترس")
		out.append("• %s [%s]" % [str(names[sq]), st_fa])
	return out


# ==============================================================================
# M15 — NARRATIVE INTELLIGENCE, CHARACTER PSYCHOLOGY, BRANCHING & CONSEQUENCES
# ==============================================================================

func get_m15_data() -> Dictionary:
	if not _m15_cache.is_empty():
		return _m15_cache
	if FileAccess.file_exists(M15_DATA_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(M15_DATA_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			_m15_cache = parsed as Dictionary
	return _m15_cache


func _reset_m15_state() -> void:
	m15_decisions = {}
	m15_narrative_events = []
	m15_delayed_consequences = {}
	m15_codex_unlocked = ["CDX-M15-ROYAL-ROAD-FACT", "CDX-M15-NAMELESS-MYSTERY"]
	m15_env_discoveries = {}
	m15_failed_quests = {}
	m15_relationships = {}
	var ci: Dictionary = get_m15_data().get("character_intelligence", {})
	for cid in ci.keys():
		var prof: Dictionary = ci[cid]
		m15_relationships[str(cid)] = (prof.get("initial_relationships", {"trust": 10, "respect": 10, "suspicion": 0, "fear": 0, "obligation": 0}) as Dictionary).duplicate(true)


func get_character_relationship(chr_id: String) -> Dictionary:
	if not m15_relationships.has(chr_id):
		var ci: Dictionary = get_m15_data().get("character_intelligence", {})
		if ci.has(chr_id):
			m15_relationships[chr_id] = (ci[chr_id].get("initial_relationships", {}) as Dictionary).duplicate(true)
		else:
			m15_relationships[chr_id] = {"trust": 0, "respect": 0, "suspicion": 0, "fear": 0, "obligation": 0}
	return m15_relationships[chr_id]


func adjust_character_relationship(chr_id: String, deltas: Dictionary) -> Dictionary:
	var rel: Dictionary = get_character_relationship(chr_id)
	for axis in deltas.keys():
		var cur := int(rel.get(axis, 0))
		rel[axis] = clampi(cur + int(deltas[axis]), -100, 100)
	m15_relationships[chr_id] = rel
	relationship_changed.emit(chr_id, rel)
	return rel


func evaluate_condition(cond: Dictionary) -> bool:
	if cond.has("quest_completed") and str(quest_states.get(str(cond["quest_completed"]), "")) != "COMPLETED":
		return false
	if cond.has("quest_failed") and str(quest_states.get(str(cond["quest_failed"]), "")) != "FAILED":
		return false
	if cond.has("decision_equals"):
		var pair: Dictionary = cond["decision_equals"]
		if str(m15_decisions.get(str(pair.get("decision_id", "")), "")) != str(pair.get("choice_id", "")):
			return false
	if cond.has("min_trust"):
		var mt: Dictionary = cond["min_trust"]
		var rel := get_character_relationship(str(mt.get("chr_id", "")))
		if int(rel.get("trust", 0)) < int(mt.get("value", 0)):
			return false
	if cond.has("has_seal") and str(cond["has_seal"]) != "":
		if not SSNEPlayerState.unlocked_seals.has(str(cond["has_seal"])):
			return false
	if cond.has("min_focus") and SSNEPlayerState.focus < float(cond["min_focus"]):
		return false
	return true


func record_narrative_event(event_id: String, event_type: String, quest_id: String, target: String, region: String, summary_fa: String) -> Dictionary:
	var ev := {
		"event_id": event_id,
		"event_type": event_type,
		"quest_id": quest_id,
		"actor": "PLAYER",
		"target": target,
		"region": region,
		"timestamp": Time.get_datetime_string_from_system(),
		"summary_fa": summary_fa,
	}
	m15_narrative_events.append(ev)
	if m15_narrative_events.size() > 80:
		m15_narrative_events.pop_front()
	narrative_event_recorded.emit(ev)
	return ev


func unlock_codex_entry(codex_id: String) -> void:
	if codex_id != "" and not m15_codex_unlocked.has(codex_id):
		m15_codex_unlocked.append(codex_id)


func apply_dialogue_choice(dialogue_id: String, choice_id: String) -> Dictionary:
	var dlgs: Dictionary = get_m15_data().get("branching_dialogues", {})
	if not dlgs.has(dialogue_id):
		return {"ok": false, "reason_fa": "گفت‌وگوی درخواستی یافت نشد."}
	var dlg: Dictionary = dlgs[dialogue_id]
	var dec_id := str(dlg.get("decision_id", dialogue_id))
	if m15_decisions.has(dec_id):
		return {"ok": false, "already_decided": true, "choice_id": str(m15_decisions[dec_id]), "reason_fa": "این تصمیم سرنوشت‌ساز پیش‌تر ثبت شده و برگشت‌ناپذیر است."}
	var chosen: Dictionary = {}
	for c_v in dlg.get("choices", []):
		if typeof(c_v) == TYPE_DICTIONARY and str((c_v as Dictionary).get("id", "")) == choice_id:
			chosen = c_v as Dictionary
			break
	if chosen.is_empty():
		return {"ok": false, "reason_fa": "گزینه انتخاب‌شده نامعتبر است."}

	var req_seal := str(chosen.get("requires_seal", ""))
	var req_focus := float(chosen.get("requires_focus", 0.0))
	if req_seal != "" and not SSNEPlayerState.unlocked_seals.has(req_seal):
		return {"ok": false, "reason_fa": "برای این انتخاب باید %s بیدار شده باشد." % req_seal}
	if req_focus > 0.0 and not SSNEPlayerState.consume_focus(req_focus):
		return {"ok": false, "reason_fa": "تمرکز کافی نیست (نیاز: %d)." % int(req_focus)}

	m15_decisions[dec_id] = choice_id
	var qid := str(dlg.get("quest_id", "M15-MAIN-C1"))
	quest_states[qid] = "COMPLETED"
	quest_states["M15-CHAR-AZARBOD"] = "ACTIVE"
	quest_states["M15-CHAR-MEHRAYIN"] = "ACTIVE"

	# 1. Multidimensional Character Relationships
	var rels: Dictionary = chosen.get("rel_changes", {})
	for cid in rels.keys():
		adjust_character_relationship(str(cid), rels[cid])

	# 2. Faction Reputation
	var facs: Dictionary = chosen.get("faction_changes", {})
	for fid in facs.keys():
		SSNEPlayerState.change_reputation(str(fid), int(facs[fid]))

	# 3. M13 Living World Regional Consequence
	var wsim: Node = get_tree().root.get_node_or_null("SSNEWorldSim") if get_tree() != null else null
	var m13_eff: Dictionary = chosen.get("m13_region_effect", {})
	if wsim != null and not m13_eff.is_empty():
		var rk := str(m13_eff.get("region_key", "persis"))
		var sec_d := int(m13_eff.get("security_delta", 0))
		if sec_d >= 8:
			wsim.call("set_region_state", rk, "SECURE")

	# 4. Queue Delayed Consequence
	var del_id := str(chosen.get("delayed_consequence", ""))
	if del_id != "":
		var del_summaries := {
			"DELAYED-COURT-AUDIT-PERSIS": "پیامد تأخیری: بازرسان دیوان پارس به دنبال ثبت لوح تراشیده‌شده به آبادی رسیدند و نرخ تجارت تغییر کرد.",
			"DELAYED-LOCAL-SHELTER-ALLY": "پیامد تأخیری: خاندان‌های محلی پارس به پاس حفظ خانواده دبیر، مسیر امن و تخفیف محلی گشودند.",
			"DELAYED-SEAL-ECHO-NAMELESS": "پیامد تأخیری: پژواک مُهر حافظه در سنگ‌های پارس ثبت شد و کنجکاوی مرد سه‌سایه را برانگیخت.",
		}
		m15_delayed_consequences[del_id] = {
			"status": "PENDING",
			"trigger_region": "persis",
			"summary_fa": str(del_summaries.get(del_id, "پیامد تأخیری تصمیم شما در جهان پدیدار شد.")),
		}

	# 5. Codex, Rewards & Structured Narrative Event
	unlock_codex_entry(str(chosen.get("codex_entry_id", "")))
	var xp_r := int(chosen.get("reward_xp", 80))
	var sig_r := int(chosen.get("reward_siglos", 20))
	SSNEPlayerState.add_xp(xp_r)
	SSNEPlayerState.add_siglos(sig_r)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("quest_complete")
	record_narrative_event(
		"NEV-%s-%s" % [dec_id, choice_id],
		"MAJOR_DECISION",
		qid,
		dec_id,
		"persis",
		str(chosen.get("response_fa", ""))
	)
	quest_updated.emit(qid, "COMPLETED")
	return {
		"ok": true,
		"decision_id": dec_id,
		"choice_id": choice_id,
		"response_fa": str(chosen.get("response_fa", "")),
		"reward_note": "+%d XP | +%d سیگلوس | پیامد فوری و تأخیری ثبت شد" % [xp_r, sig_r],
	}


func trigger_delayed_consequences_for_region(region_key: String) -> Array:
	var triggered: Array = []
	for did in m15_delayed_consequences.keys():
		var d: Dictionary = m15_delayed_consequences[did]
		if str(d.get("status", "")) == "PENDING" and str(d.get("trigger_region", "")) == region_key:
			d["status"] = "TRIGGERED"
			m15_delayed_consequences[did] = d
			record_narrative_event("NEV-DELAYED-" + str(did), "DELAYED_CONSEQUENCE", "M15-MAIN-C1", str(did), region_key, str(d.get("summary_fa", "")))
			triggered.append(d)
	return triggered


func fail_quest_with_recovery(quest_id: String, reason_fa: String, recovery_path_fa: String) -> Dictionary:
	quest_states[quest_id] = "FAILED"
	m15_failed_quests[quest_id] = {"reason_fa": reason_fa, "recovery_path_fa": recovery_path_fa}
	record_narrative_event("NEV-FAIL-" + quest_id, "MEANINGFUL_FAILURE", quest_id, quest_id, "persis", reason_fa)
	quest_updated.emit(quest_id, "FAILED")
	return {"ok": true, "quest_id": quest_id, "status": "FAILED", "reason_fa": reason_fa, "recovery_path_fa": recovery_path_fa}


func complete_m15_activity(activity_id: String, outcome: String = "SUCCESS") -> Dictionary:
	if str(quest_states.get(activity_id, "")) == "COMPLETED":
		return {"ok": false, "reason_fa": "این خط داستانی پیش‌تر تکمیل شده است."}
	if outcome == "FAIL":
		return fail_quest_with_recovery(
			activity_id,
			"میانجی‌گری به بن‌بست رسید و طرفین با بی‌اعتمادی پراکنده شدند.",
			"مسیر جایگزین فعال شد: با افزایش اعتبار محلی یا گفت‌وگو با مرد سه‌سایه می‌توان مسیر دوم را گشود."
		)
	quest_states[activity_id] = "COMPLETED"
	var xp_r := 65
	var sig_r := 25
	var note := ""
	match activity_id:
		"M15-CHAR-AZARBOD":
			adjust_character_relationship("CHR-FIC-001", {"trust": 18, "respect": 15})
			SSNEPlayerState.change_reputation("FACTION-ARCHIVE", 14)
			note = "خط داستانی آذربد تکمیل شد: لوح‌های کارگاه بدون تخریب معیشت سفالگران اصلاح شد."
		"M15-CHAR-MEHRAYIN":
			adjust_character_relationship("CHR-FIC-002", {"trust": 18, "respect": 16, "obligation": 10})
			SSNEPlayerState.change_reputation("FACTION-LOCAL", 16)
			note = "خط داستانی مهرآیین تکمیل شد: سهمیه کاروان شاهی و ذخیره زمستانی آبادی با توافق متعادل شد."
		"M15-REG-PERSIS-LEDGER":
			SSNEPlayerState.change_reputation("FACTION-ARCHIVE", 10)
			note = "مهر جعلی در فهرست غله پارس شناسایی شد بدون آنکه درگیری مسلحانه‌ای رخ دهد."
		"M15-REG-ROYAL-CARAVAN":
			SSNEPlayerState.change_reputation("FACTION-TRADE", 14)
			note = "رد چرخ ارابه کاروان ردیابی و اختلاف باربر و نگهبان شاهراه با صلح حل شد."
		"M15-REG-RUIN-ECHO":
			unlock_codex_entry("CDX-M15-NAMELESS-MYSTERY")
			note = "سه کتیبه متناقض ویرانه بی‌نام با برچسب [CONTRADICTORY] در دفترچه دانش ثبت شد."
		_:
			note = "فعالیت روایی منطقه‌ای تکمیل شد."
	SSNEPlayerState.add_xp(xp_r)
	SSNEPlayerState.add_siglos(sig_r)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("quest_complete")
	record_narrative_event("NEV-ACT-" + activity_id, "ACTIVITY_COMPLETED", activity_id, activity_id, "persis", note)
	quest_updated.emit(activity_id, "COMPLETED")
	return {"ok": true, "activity_id": activity_id, "note_fa": note, "reward_note": "+%d XP | +%d سیگلوس" % [xp_r, sig_r]}


func discover_m15_environmental_clue(env_id: String) -> Dictionary:
	var list: Array = get_m15_data().get("environmental_discoveries", [])
	var found: Dictionary = {}
	for e_v in list:
		if typeof(e_v) == TYPE_DICTIONARY and str((e_v as Dictionary).get("id", "")) == env_id:
			found = e_v as Dictionary
			break
	if found.is_empty():
		return {"ok": false, "reason_fa": "نشانه محیطی یافت نشد."}
	var first_time := not bool(m15_env_discoveries.get(env_id, false))
	m15_env_discoveries[env_id] = true
	if first_time:
		SSNEPlayerState.add_xp(30)
		record_narrative_event("NEV-ENV-" + env_id, "ENV_DISCOVERY", "M15-MAIN-C1", env_id, str(found.get("region_key", "persis")), str(found.get("title_fa", "")))
	return {
		"ok": true,
		"first_time": first_time,
		"title_fa": str(found.get("title_fa", env_id)),
		"reliability": str(found.get("reliability", "INCOMPLETE")),
		"desc_fa": str(found.get("desc_fa", "")),
	}

