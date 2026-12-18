class_name SSNEClassAbilityCatalog
extends RefCounted
## Seven Seals — Extensible Race & Class Ability Architecture (5 Starter Abilities per Class)
## - Clean data-driven definitions for Races (نژادها) and Classes (کلاس‌ها)
## - Active Starter Class: "warrior" (سلحشور) with Slots 1..3 fully playable and Slots 4..5 pre-architected

const DEFAULT_RACE_ID: String = "parsi"
const DEFAULT_CLASS_ID: String = "warrior"

const RACES: Dictionary = {
	"parsi": {
		"id": "parsi",
		"name_fa": "پارسی",
		"trait_fa": "اراده پارس",
		"desc_fa": "جنگاوران دشت پارس با انضباط شاهی و ۵٪ قدرت حمله فیزیکی بیشتر.",
		"atk_mult": 1.05,
		"hp_mult": 1.00,
		"crit_bonus": 0.02,
	},
	"madi": {
		"id": "madi",
		"name_fa": "مادی",
		"trait_fa": "چابکی ماد",
		"desc_fa": "سوارکاران و کمانداران چابک کوهستان با سرعت و شانس ضربه بحرانی بالاتر.",
		"atk_mult": 1.02,
		"hp_mult": 0.98,
		"crit_bonus": 0.05,
	},
	"zagrosi": {
		"id": "zagrosi",
		"name_fa": "زاگرسی",
		"trait_fa": "استقامت زاگرس",
		"desc_fa": "کوهستانیان مقاوم با ۸٪ جان بیشینه بیشتر در نبردهای نزدیک.",
		"atk_mult": 1.00,
		"hp_mult": 1.08,
		"crit_bonus": 0.00,
	},
	"elami": {
		"id": "elami",
		"name_fa": "عیلامی",
		"trait_fa": "خرد کهن",
		"desc_fa": "نگهبانان دانش باستانی با بازیابی سریع‌تر منابع نبرد و جادو.",
		"atk_mult": 1.00,
		"hp_mult": 1.00,
		"crit_bonus": 0.03,
	},
}

const CLASSES: Dictionary = {
	"warrior": {
		"id": "warrior",
		"name_fa": "سلحشور",
		"role_fa": "جنگجوی خط مقدم (فیزیکی)",
		"resource_fa": "نفس",
		"resource_mode": "energy",
		"resource_color": Color(0.20, 0.84, 0.92, 1.0),
		"avatar_path": "res://assets/icons/avatars/avatar_warrior_parsi.png",
		"has_fire_seal": false,
		"abilities": [
			{
				"slot": 1,
				"id": "warrior_wrath_flurry",
				"name_fa": "یورش خشمگین",
				"short_fa": "یورش خشمگین",
				"icon_emoji": "🔥",
				"icon_path": "res://assets/icons/abilities/warrior_wrath_flurry.png",
				"unlocked": true,
				"level_req": 1,
				"cost": 25,
				"rage_gain": 0.0,
				"cooldown": 6.0,
				"hits_min": 3,
				"hits_max": 5,
				"hit_interval": 0.16,
				"dmg_mult": 0.62,
				"rage_aura_sec": 3.2,
				"range_max": 4.8,
				"accent_color": Color(1.0, 0.36, 0.14, 0.98),
				"war_cries_fa": ["هیاهو!", "خشم سلحشور!", "به پیش!", "فرو بریز!"],
				"bullets_fa": [
					"⚔ ۳ تا ۵ ضربه فیزیکی پیاپی با سلاح مجهز",
					"🗣 فریاد نبرد + ورود به هاله خشم (۳.۲ ثانیه)",
					"💨 مصرف ۲۵ نفس • زمان بازیابی: ۶ ثانیه",
				],
				"desc_fa": "سلحشور با فریاد جنگی وارد حالت خشمگین و شعله‌ور می‌شود و ۳ تا ۵ ضربه سریع فیزیکی با سلاح خود روی دشمن فرود می‌آورد.",
			},
			{
				"slot": 2,
				"id": "warrior_thunder_charge",
				"name_fa": "یورش رعدآسا",
				"short_fa": "یورش رعدآسا",
				"icon_emoji": "⚡",
				"icon_path": "res://assets/icons/abilities/warrior_thunder_charge.png",
				"unlocked": true,
				"level_req": 1,
				"cost": 20,
				"rage_gain": 0.0,
				"cooldown": 8.5,
				"dash_speed": 26.0,
				"dmg_mult": 1.10,
				"stun_sec": 3.0,
				"range_min": 1.8,
				"range_max": 18.5,
				"accent_color": Color(0.98, 0.78, 0.24, 0.98),
				"bullets_fa": [
					"⚡ جهش پرسرعت به سمت هدف دور (تا ۱۸.۵ متر)",
					"💫 ۳ ثانیه سرگیجه (Stun) کامل روی دشمن",
					"💨 مصرف ۲۰ نفس • زمان بازیابی: ۸.۵ ثانیه",
				],
				"desc_fa": "مخصوص دشمنان دوربرد (کماندار و جادوگر)؛ با سرعت برق به سمت هدف انتخاب‌شده یورش می‌برد و در برخورد او را ۳ ثانیه گیج و بی‌حرکت می‌کند.",
			},
			{
				"slot": 3,
				"id": "warrior_faravahar_covenant",
				"name_fa": "پیمان فروهر",
				"short_fa": "پیمان فروهر",
				"icon_emoji": "✦",
				"icon_path": "res://assets/icons/abilities/warrior_faravahar_covenant.png",
				"unlocked": true,
				"level_req": 1,
				"cost": 20,
				"rage_gain": 0.0,
				"cooldown": 30.0,
				"ward_sec": 10.0,
				"heal_pct": 0.40,
				"resist_pct": 0.70,
				"resist_types": ["physical", "fire", "frost", "shadow", "nature"],
				"accent_color": Color(1.0, 0.84, 0.34, 0.98),
				"bullets_fa": [
					"✦ فراخوانی نماد زرین فروهر بالای سر سلحشور و گرفتن حلقه پیمان",
					"💚 درمان ۴۰٪ سلامتی در ۱۰ ثانیه",
					"🛡 ۷۰٪ مقاومت در برابر آسیب فیزیکی، آتش، سرمایی، سایه و طبیعت (۱۰ ثانیه)",
					"💨 مصرف ۲۰ نفس • زمان بازیابی: ۳۰ ثانیه",
				],
				"desc_fa": "سلحشور دستش را بالا می‌برد و حلقه زرین پیمان فروهر را از نماد نورانی بالای سر می‌گیرد. تا ۱۰ ثانیه ۴۰٪ از سلامت خود را بازیابی می‌کند و ۷۰٪ مقاومت در برابر آسیب فیزیکی، آتش، سرمایی، سایه و طبیعت دارد.",
			},
			{
				"slot": 4,
				"id": "warrior_seven_lines",
				"name_fa": "هفت‌خط نام‌ها",
				"short_fa": "هفت‌خط نام‌ها",
				"icon_emoji": "✦",
				"icon_path": "res://assets/icons/abilities/warrior_seven_lines.png",
				"unlocked": true,
				"level_req": 1,
				"cost": 25,
				"rage_gain": 0.0,
				"cooldown": 14.0,
				"line_sec": 6.0,
				"line_extend_sec": 1.0,
				"line_max_sec": 12.0,
				"marks_required": 7,
				"stun_sec": 2.0,
				"dmg_mult": 1.5,
				"ring_radius": 5.6,
				"accent_color": Color(1.0, 0.80, 0.30, 0.98),
				"bullets_fa": [
					"✦ کوبیدن سلاح بر زمین و گشودن حلقه هفت‌خط نام‌ها (۶ ثانیه)",
					"✦ هر ضربه سلاح یک خط زرین روی دشمن می‌نشاند",
					"💫 با کامل شدن هفت خط: ۲ ثانیه سرگیجه و موج آسیب ۱.۵ برابری",
					"🛡 هر آسیب دشمن ۱ ثانیه به پایداری حلقه اضافه می‌کند",
					"💨 مصرف ۲۵ نفس • زمان بازیابی: ۱۴ ثانیه",
				],
				"desc_fa": "سلحشور سلاحش را بر زمین می‌کوبد و حلقه هفت‌خط نام‌ها را روی خاک رسم می‌کند. تا ۶ ثانیه هر ضربه سلاح یک خط زرین بر دشمن می‌گذارد؛ با هفت خط، دشمن ۲ ثانیه میخ می‌شود و موج نام‌ها ۱.۵ برابر آسیب وارد می‌کند. هر آسیب رسیده به سلحشور یک ثانیه به پایداری حلقه می‌افزاید.",
			},
			{
				"slot": 5,
				"id": "warrior_execute",
				"name_fa": "ضربه نهایی",
				"short_fa": "ضربه نهایی",
				"icon_emoji": "💀",
				"icon_path": "res://assets/icons/abilities/warrior_execute.png",
				"unlocked": true,
				"level_req": 1,
				"cost": 30,
				"rage_gain": 0.0,
				"cooldown": 12.0,
				"range_max": 3.8,
				"dmg_mult": 2.0,
				"wounded_threshold": 0.35,
				"execute_dmg_mult": 4.2,
				"kill_reset_cooldown": true,
				"kill_refund_pct": 0.5,
				"accent_color": Color(0.92, 0.24, 0.30, 0.98),
				"bullets_fa": [
					"💀 ضربه سنگین با سلاح بر دشمن نزدیک (۲ برابر آسیب سلاح)",
					"🩸 اگر جان دشمن ۳۵٪ یا کمتر باشد: آسیب ۴.۲ برابری (اجرای نهایی)",
					"♻ کشتن دشمن با این ضربه: مهارت فوراً آماده می‌شود و ۵۰٪ نفس برمی‌گردد",
					"💨 مصرف ۳۰ نفس • زمان بازیابی: ۱۲ ثانیه",
				],
				"desc_fa": "سلحشور سلاحش را با دو دست بالای سر می‌برد و ضربه‌ای سنگین بر دشمن نزدیک فرود می‌آورد. آسیب عادی ۲ برابر آسیب سلاح است؛ اگر جان دشمن ۳۵٪ یا کمتر باشد، ضربه ۴.۲ برابر می‌شود و می‌تواند او را یک‌ضربه از پا دربیاورد. اگر این ضربه دشمن را بکشد، مهارت بی‌درنگ آماده می‌شود و نیمی از نفس مصرف‌شده برمی‌گردد.",
			},
		],
	},
	"archer": {
		"id": "archer",
		"name_fa": "کماندار",
		"role_fa": "تیرانداز دوربرد",
		"resource_fa": "انرژی",
		"abilities": [],
	},
	"mage": {
		"id": "mage",
		"name_fa": "مغِ آتش",
		"role_fa": "جادوگر عناصر",
		"resource_fa": "آذر",
		"abilities": [],
	},
	"rogue": {
		"id": "rogue",
		"name_fa": "عیار",
		"role_fa": "مبارز چابک و پنهان‌کار",
		"resource_fa": "انرژی",
		"abilities": [],
	},
}


static func get_race(race_id: String = DEFAULT_RACE_ID) -> Dictionary:
	if RACES.has(race_id):
		return RACES[race_id] as Dictionary
	return RACES[DEFAULT_RACE_ID] as Dictionary


static func get_class_def(class_id: String = DEFAULT_CLASS_ID) -> Dictionary:
	if CLASSES.has(class_id):
		return CLASSES[class_id] as Dictionary
	return CLASSES[DEFAULT_CLASS_ID] as Dictionary


static func get_class_abilities(class_id: String = DEFAULT_CLASS_ID) -> Array:
	var cdef: Dictionary = get_class_def(class_id)
	return (cdef.get("abilities", []) as Array).duplicate(true)


static func get_ability_by_slot(class_id: String, slot_1based: int) -> Dictionary:
	var abs_arr: Array = get_class_abilities(class_id)
	for ab_var in abs_arr:
		var ab: Dictionary = ab_var as Dictionary
		if int(ab.get("slot", 0)) == slot_1based:
			return ab
	return {}
