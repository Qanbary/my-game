extends RefCounted
## ==============================================================================
## SEVEN SEALS — SCHOLARLY ANCIENT IRANIAN CALENDAR & PHENOLOGY ENGINE
## ==============================================================================
## Grounded in Encyclopaedia Iranica, Bundahishn, Sī-rōzag, and Behistun/Persepolis
## records:
##   1. 365-Day Solar Year: 12 Months x 30 Days (360) + 5 Epagomenal Gatha Days
##      (پنجه / اندرگاه / پنج روز گاهان) = 365 Days.
##   2. Dual Month Nomenclature: Younger Avestan / Sasanian Imperial names paired
##      with Old Persian Achaemenid names (Behistun & Persepolis Fortification Tablets).
##   3. Complete 30 Sī-rōzag Day Names (نام‌های سی‌گانه روزهای ماه) + 5 Gatha Names.
##   4. All 6 Official Gāhānbār Seasonal Feasts (شش گاهنبار) + Major Name-Day Feasts
##      (نوروز، تیرگان، مهرگان، سده، سپندارمذگان و جشن‌های هم‌نامی روز و ماه).
##   5. Official 5 Watches of the Day (پنج گاه شبانه‌روز: هاون، رپیتوین/هاون دوم،
##      ازیرن، ایویسروتریم، اوشهین) honoring the Bundahishn 7-month Summer (Hāma)
##      vs. 5-month Winter (Zayana) shift.
## ==============================================================================

const DAYS_PER_YEAR: int = 365

const MONTHS: Array = [
	{"idx": 1,  "name_fa": "فروردین",      "achaemenid_fa": "آدوکنَیش",   "days": 30, "season": "spring", "season_fa": "بهار",    "icon": "🌸"},
	{"idx": 2,  "name_fa": "اردیبهشت",     "achaemenid_fa": "ثورَواهَر",  "days": 30, "season": "spring", "season_fa": "بهار",    "icon": "🌸"},
	{"idx": 3,  "name_fa": "خرداد",        "achaemenid_fa": "ثایگرَچیش",  "days": 30, "season": "spring", "season_fa": "بهار",    "icon": "🌿"},
	{"idx": 4,  "name_fa": "تیر",          "achaemenid_fa": "گرمَپَده",   "days": 30, "season": "summer", "season_fa": "تابستان", "icon": "☀"},
	{"idx": 5,  "name_fa": "امرداد",       "achaemenid_fa": "درنَباجی",   "days": 30, "season": "summer", "season_fa": "تابستان", "icon": "☀"},
	{"idx": 6,  "name_fa": "شهریور",       "achaemenid_fa": "کارَپَثیه",  "days": 30, "season": "summer", "season_fa": "تابستان", "icon": "🌾"},
	{"idx": 7,  "name_fa": "مهر",          "achaemenid_fa": "باگَیادیش",  "days": 30, "season": "autumn", "season_fa": "پاییز",   "icon": "🍂"},
	{"idx": 8,  "name_fa": "آبان",         "achaemenid_fa": "ورکَزَنه",   "days": 30, "season": "autumn", "season_fa": "پاییز",   "icon": "🍂"},
	{"idx": 9,  "name_fa": "آذر",          "achaemenid_fa": "آثریادیه",   "days": 30, "season": "autumn", "season_fa": "پاییز",   "icon": "🔥"},
	{"idx": 10, "name_fa": "دی",           "achaemenid_fa": "آنامَکه",    "days": 30, "season": "winter", "season_fa": "زمستان",  "icon": "❄"},
	{"idx": 11, "name_fa": "بهمن",         "achaemenid_fa": "ثوَیووا",    "days": 30, "season": "winter", "season_fa": "زمستان",  "icon": "❄"},
	{"idx": 12, "name_fa": "اسفند",        "achaemenid_fa": "ویَخنه",     "days": 30, "season": "winter", "season_fa": "زمستان",  "icon": "❄"},
	{"idx": 13, "name_fa": "پنجه (گاهان)", "achaemenid_fa": "اندرگاه",    "days": 5,  "season": "winter", "season_fa": "زمستان",  "icon": "✨"},
]

# Complete 30 Sī-rōzag Day Names (1..30) from Avestan/Sasanian canonical order
const SIROZAG_DAY_NAMES_FA: Array = [
	"هرمز (اورمزد)", "بهمن", "اردیبهشت", "شهریور", "سپندارمذ",
	"خرداد", "امرداد", "دی‌به‌آذر", "آذر", "آبان",
	"خور (خورشید)", "ماه", "تیر", "گوش", "دی‌به‌مهر",
	"مهر", "سروش", "رشن", "فروردین", "ورهرام (بهرام)",
	"رام", "باد", "دی‌به‌دین", "دین", "ارد",
	"اشتاد", "آسمان", "زامیاد", "مهراسپند", "انیران",
]

# 5 Epagomenal Gatha Days (Days 361..365)
const GATHA_DAY_NAMES_FA: Array = [
	"اهونود (اهونَوَیتی)", "اشتود (اوشتَوَیتی)", "سپنتمد (سپنتَمَینیو)",
	"وهوخشتر (وهُوخشتَره)", "وهیشتوشت (وهیشتوایشتی)",
]

# 6 Official Gāhānbār Seasonal Feasts (Encyclopaedia Iranica)
const GAHANBARS: Array = [
	{"start": 41,  "end": 45,  "name_fa": "گاهنبار میدیوزرم",    "meaning_fa": "میانه بهار • آفرینش آسمان"},
	{"start": 101, "end": 105, "name_fa": "گاهنبار میدیوشم",     "meaning_fa": "میانه تابستان • آفرینش آب"},
	{"start": 176, "end": 180, "name_fa": "گاهنبار پیتیشهم",     "meaning_fa": "برداشت غله • آفرینش زمین"},
	{"start": 206, "end": 210, "name_fa": "گاهنبار ایاثرم",      "meaning_fa": "بازگشت گله • آفرینش گیاهان"},
	{"start": 281, "end": 285, "name_fa": "گاهنبار میدیارم",     "meaning_fa": "میانه زمستان • آفرینش جانوران"},
	{"start": 361, "end": 365, "name_fa": "گاهنبار همسپتمدم",    "meaning_fa": "پنج روز پنجه • آفرینش انسان"},
]

# Major Named Festivals (day_of_year -> title)
const NAMED_FESTIVALS_FA: Dictionary = {
	1:   "جشن نوروز (آغاز سال نو)",
	19:  "جشن فروردینگان",
	33:  "جشن اردیبهشتگان",
	66:  "جشن خردادگان",
	103: "جشن تیرگان",
	127: "جشن امردادگان",
	154: "جشن شهریورگان",
	196: "جشن مهرگان (باگَیادیش)",
	220: "جشن آبانگان",
	249: "جشن آذرگان",
	271: "جشن خرم‌روز (دیگان)",
	310: "جشن سده (بزرگداشت آتش)",
	335: "جشن سپندارمذگان",
}

var year_num: int = 1
var day_of_year: int = 196  # Default: 16 Mehr (Mehr-ruz of Mehr-mah = Mehregan / Bagayadish)


func advance_days(delta_days: int = 1) -> void:
	day_of_year += delta_days
	while day_of_year > DAYS_PER_YEAR:
		day_of_year -= DAYS_PER_YEAR
		year_num += 1
	while day_of_year < 1:
		day_of_year += DAYS_PER_YEAR
		year_num = maxi(1, year_num - 1)


func set_season(season_id: String) -> void:
	match season_id:
		"spring": day_of_year = 43   # 13 Ordibehesht (Maidyozarem — Peak Spring)
		"summer": day_of_year = 127  # 7 Amordad (Amordadegan — Peak Summer)
		"autumn": day_of_year = 196  # 16 Mehr (Mehregan — Peak Autumn)
		"winter": day_of_year = 310  # 10 Bahman (Sadeh — Peak Winter)
		_:        day_of_year = 43


func jump_to_next_season() -> String:
	var cur: String = get_season_id()
	match cur:
		"spring": set_season("summer")
		"summer": set_season("autumn")
		"autumn": set_season("winter")
		_:        set_season("spring")
	return get_season_id()


func get_season_id() -> String:
	if day_of_year <= 90:
		return "spring"
	if day_of_year <= 180:
		return "summer"
	if day_of_year <= 270:
		return "autumn"
	return "winter"


func get_season_progress() -> float:
	if day_of_year <= 90:
		return clampf(float(day_of_year - 1) / 89.0, 0.0, 1.0)
	if day_of_year <= 180:
		return clampf(float(day_of_year - 91) / 89.0, 0.0, 1.0)
	if day_of_year <= 270:
		return clampf(float(day_of_year - 181) / 89.0, 0.0, 1.0)
	return clampf(float(day_of_year - 271) / 94.0, 0.0, 1.0)


func is_great_winter_half() -> bool:
	# Bundahishn 7-month Summer (Farvardin..Mehr = days 1..210) vs 5-month Winter (Aban..Panjeh = days 211..365)
	return day_of_year >= 211


func get_watch_of_day_fa(phase_key: String) -> String:
	# Maps the 4 game time phases to authentic Bundahishn Gāhs (watches of the day)
	var winter_half: bool = is_great_winter_half()
	match phase_key:
		"dawn":      return "گاه هاون (بامداد)"
		"midday":    return "گاه هاون دوم (نیمروز زمستانی)" if winter_half else "گاه رپیتوین (نیمروز)"
		"afternoon": return "گاه ازیرن (عصرگاه)"
		"night":     return "گاه ایویسروتریم (شبانگاه)"
		_:           return "گاه هاون"


func get_active_festival_fa() -> String:
	if NAMED_FESTIVALS_FA.has(day_of_year):
		return str(NAMED_FESTIVALS_FA[day_of_year])
	for g_var in GAHANBARS:
		var g: Dictionary = g_var as Dictionary
		if day_of_year >= int(g["start"]) and day_of_year <= int(g["end"]):
			return "%s (%s)" % [str(g["name_fa"]), str(g["meaning_fa"])]
	return ""


func get_date_info() -> Dictionary:
	var rem: int = clampi(day_of_year, 1, DAYS_PER_YEAR)
	for m_var in MONTHS:
		var m: Dictionary = m_var as Dictionary
		var dlen: int = int(m["days"])
		if rem <= dlen:
			var m_idx: int = int(m["idx"])
			var day_name: String = GATHA_DAY_NAMES_FA[clampi(rem - 1, 0, 4)] if m_idx == 13 else SIROZAG_DAY_NAMES_FA[clampi(rem - 1, 0, 29)]
			return {
				"year": year_num,
				"day_of_year": day_of_year,
				"day_of_month": rem,
				"day_name_fa": day_name,
				"month_idx": m_idx,
				"month_fa": str(m["name_fa"]),
				"achaemenid_fa": str(m["achaemenid_fa"]),
				"season": str(m["season"]),
				"season_fa": str(m["season_fa"]),
				"icon": str(m["icon"]),
				"festival_fa": get_active_festival_fa(),
			}
		rem -= dlen
	return {
		"year": year_num, "day_of_year": 1, "day_of_month": 1, "day_name_fa": SIROZAG_DAY_NAMES_FA[0],
		"month_idx": 1, "month_fa": "فروردین", "achaemenid_fa": "آدوکنَیش",
		"season": "spring", "season_fa": "بهار", "icon": "🌸", "festival_fa": "جشن نوروز (آغاز سال نو)",
	}


func get_formatted_date_fa() -> String:
	var d: Dictionary = get_date_info()
	var base: String = "%s روز %s (%d %s / %s) • %s" % [
		str(d["icon"]),
		str(d["day_name_fa"]),
		int(d["day_of_month"]),
		str(d["month_fa"]),
		str(d["achaemenid_fa"]),
		str(d["season_fa"]),
	]
	var fest: String = str(d["festival_fa"])
	if not fest.is_empty():
		return base + " — ✨ " + fest
	return base


func get_compact_button_label_fa() -> String:
	var d: Dictionary = get_date_info()
	return "%s %d %s (%s) • %s ↻" % [
		str(d["icon"]),
		int(d["day_of_month"]),
		str(d["month_fa"]),
		str(d["achaemenid_fa"]),
		str(d["season_fa"]),
	]
