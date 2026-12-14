class_name SSNEItemCatalog
extends RefCounted
## Seven Seals — Phase 8: Centralized Achaemenid Equipment & Weapon Identity Catalog
## Contains all 23 equippable items (5 weapon archetypes + armor, shield, headgear, cloak),
## each with a dedicated 64x64 pixel-art icon, visual paper-doll tint/layer, combat stats,
## rarity tier, and authentic Persian historical identity/lore.

const ICON_DIR: String = "res://assets/icons/items/"

const RARITY_COLORS: Dictionary = {
	"معمولی": Color(0.84, 0.82, 0.78, 1.0),
	"نامعمول": Color(0.24, 0.88, 0.32, 1.0),
	"نادر": Color(0.32, 0.66, 1.0, 1.0),
	"حماسی": Color(0.76, 0.40, 1.0, 1.0),
	"افسانه‌ای": Color(1.0, 0.62, 0.14, 1.0),
	"مأموریت": Color(1.0, 0.84, 0.22, 1.0),
}

const CATEGORY_LABELS_FA: Dictionary = {
	"equipment": "تجهیزات",
	"bag": "کیف اضافه",
	"food": "غذا و اکسیر",
	"material": "متریال",
	"quest": "آیتم مأموریت",
}

const SLOT_LABELS_FA: Dictionary = {
	"head": "کلاهخود",
	"shoulders": "دوشپوش",
	"necklace": "گردنبند",
	"accessory": "شنل / ردا",
	"armor": "جوشن",
	"armband": "بازوبند",
	"earring_1": "گوشواره ۱",
	"earring_2": "گوشواره ۲",
	"earring": "گوشواره",
	"bracers": "ساعدبند",
	"gloves": "دستکش",
	"belt": "فتراک",
	"trousers": "شلوار",
	"boots": "پاپوش",
	"weapon": "سلاح",
	"shield": "سپر",
	"bag": "کیف اضافه",
	"food": "غذا و اکسیر",
	"material": "متریال",
	"quest": "مأموریت",
}

const ALL_EQUIP_SLOTS: Array = [
	"head", "shoulders", "necklace", "accessory", "armor", "armband",
	"earring_1", "earring_2", "bracers", "gloves", "belt", "trousers",
	"boots", "weapon", "shield",
]

const WEAPON_TYPE_LABELS_FA: Dictionary = {
	"sword": "شمشیر",
	"greatsword": "شمشیر دو‌دستی",
	"spear": "نیزه",
	"hammer": "پتک جنگی",
	"axe": "تبر نبرد",
	"dagger": "خنجر",
	"": "دست خالی",
}

const WEAPON_MOVE_NAMES_FA: Dictionary = {
	"sword": ["برش مورب هخامنشی", "چرخِ معکوس پولادین", "یورشِ نفوذی آکیناکس"],
	"greatsword": ["شکافت مورب دو‌دستی", "چرخِ سنگینِ پهلوانی", "فرودِ آذرخشِ شاهی"],
	"spear": ["سیخونک سریع نیزه", "چرخِ جاروب‌کننده چوب‌نیزه", "فروکوبش از بالای سر"],
	"hammer": ["کوبش جمجمه‌شکن", "ضربه بالارونده گرز", "کوبش افقی سنگین"],
	"axe": ["شکافت عمودی تبر", "قوسِ گسترده ساگاریس", "برشِ قلابی برگشتی"],
	"dagger": ["برشِ دوتایی صاعقه", "خنجرِ پنهان از پایین", "یورش چرخشی سریع"],
	"": ["مشت مستقیم", "هوک سریع", "ضربه سنگین دست خالی"],
}

const ITEMS: Dictionary = {
	# ================= WEAPONS: SWORD (شمشیر) =================
	"bronze_akinakes": {
		"id": "bronze_akinakes",
		"code": "WPN-SWD-01",
		"name_fa": "آکیناکس برنزی پارس",
		"rarity": "معمولی",
		"slot": "weapon",
		"weapon_type": "sword",
		"icon": ICON_DIR + "item_sword_bronze.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"dmg": 8,
		"def": 0,
		"speed_mult": 1.08,
		"reach": 3.85,
		"crit_bonus": 0.06,
		"block_chance": 0.08,
		"lore_fa": "شمشیر کوتاه و خوش‌دست سربازان پارسی؛ متعادل برای برش‌های سریع و دفع ضربه.",
	},
	"steel_shamshir": {
		"id": "steel_shamshir",
		"code": "WPN-SWD-02",
		"name_fa": "شمشیر پولادین راه شاهی",
		"rarity": "نادر",
		"slot": "weapon",
		"weapon_type": "sword",
		"icon": ICON_DIR + "item_sword_steel.png",
		"tint": Color(0.86, 0.94, 1.15, 1.0),
		"dmg": 14,
		"def": 1,
		"speed_mult": 1.12,
		"reach": 4.0,
		"crit_bonus": 0.10,
		"block_chance": 0.12,
		"lore_fa": "آبدیده‌شده در کوره‌های پاسارگاد با تعادل دقیق برای پاری و ضربات پیاپی.",
	},
	"fire_seal_blade": {
		"id": "fire_seal_blade",
		"code": "WPN-SWD-03",
		"name_fa": "تیغه آتشین مُهر کهن",
		"rarity": "افسانه‌ای",
		"slot": "weapon",
		"weapon_type": "sword",
		"icon": ICON_DIR + "item_sword_fire.png",
		"tint": Color(1.38, 0.92, 0.52, 1.0),
		"dmg": 22,
		"def": 2,
		"speed_mult": 1.15,
		"reach": 4.2,
		"crit_bonus": 0.16,
		"block_chance": 0.14,
		"lore_fa": "تیغه‌ای منقش به خط اول مُهر آتش؛ هنگام چرخش شراره‌های زرین بر جای می‌گذارد.",
	},

	# ================= WEAPONS: TWO-HANDED GREATSWORD (شمشیر دو‌دستی) =================
	"royal_persian_greatsword": {
		"id": "royal_persian_greatsword",
		"code": "WPN-2HS-01",
		"name_fa": "شمشیر دو‌دستی پهلوان پارس",
		"rarity": "حماسی",
		"slot": "weapon",
		"weapon_type": "greatsword",
		"two_handed": true,
		"icon": ICON_DIR + "item_greatsword_royal.png",
		"tint": Color(1.18, 1.04, 0.78, 1.0),
		"dmg": 26,
		"def": 3,
		"speed_mult": 0.84,
		"reach": 4.85,
		"crit_bonus": 0.16,
		"block_chance": 0.16,
		"lore_fa": "شمشیر بلند و سنگین دو‌دستی با غلاف پشتی و شیار زرین خورشیدی؛ به هر دو دست نیاز دارد و همراه آن نمی‌توان سپر برداشت.",
	},

	# ================= WEAPONS: SPEAR (نیزه) =================
	"bronze_spear": {
		"id": "bronze_spear",
		"code": "WPN-SPR-01",
		"name_fa": "نیزه برنزی آرشتی",
		"rarity": "معمولی",
		"slot": "weapon",
		"weapon_type": "spear",
		"icon": ICON_DIR + "item_spear_bronze.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"dmg": 10,
		"def": 1,
		"speed_mult": 1.02,
		"reach": 4.95,
		"crit_bonus": 0.08,
		"block_chance": 0.10,
		"lore_fa": "نیزه بلند هخامنشی با ته‌قبضه سیب‌شکل؛ برد بالا برای دور نگه داشتن دشمنان.",
	},
	"immortal_spear": {
		"id": "immortal_spear",
		"code": "WPN-SPR-02",
		"name_fa": "نیزه زرین گارد جاویدان",
		"rarity": "حماسی",
		"slot": "weapon",
		"weapon_type": "spear",
		"icon": ICON_DIR + "item_spear_immortal.png",
		"tint": Color(1.16, 1.08, 0.84, 1.0),
		"dmg": 17,
		"def": 2,
		"speed_mult": 1.08,
		"reach": 5.25,
		"crit_bonus": 0.14,
		"block_chance": 0.14,
		"lore_fa": "سلاح افتخاری گارد جاویدان با منگوله سرخ و نوک پولادین زرهی‌شکن.",
	},

	# ================= WEAPONS: HAMMER (پتک) =================
	"iron_war_hammer": {
		"id": "iron_war_hammer",
		"code": "WPN-HMR-01",
		"name_fa": "پتک آهنین دژبان",
		"rarity": "نادر",
		"slot": "weapon",
		"weapon_type": "hammer",
		"icon": ICON_DIR + "item_hammer_iron.png",
		"tint": Color(0.92, 0.96, 1.06, 1.0),
		"dmg": 18,
		"def": 2,
		"speed_mult": 0.76,
		"reach": 3.80,
		"crit_bonus": 0.12,
		"block_chance": 0.06,
		"lore_fa": "پتک سنگین کوبنده با ضربات کُند اما خردکننده که دشمنان را به عقب پرتاب می‌کند.",
	},
	"royal_gorz_hammer": {
		"id": "royal_gorz_hammer",
		"code": "WPN-HMR-02",
		"name_fa": "گرز-پتک زرین کاویانی",
		"rarity": "افسانه‌ای",
		"slot": "weapon",
		"weapon_type": "hammer",
		"icon": ICON_DIR + "item_hammer_gorz.png",
		"tint": Color(1.26, 1.06, 0.62, 1.0),
		"dmg": 25,
		"def": 3,
		"speed_mult": 0.80,
		"reach": 4.05,
		"crit_bonus": 0.18,
		"block_chance": 0.08,
		"lore_fa": "گرز-پتک تشریفاتی و جنگی سرداران پارس؛ هر ضربه زمین را به لرزه درمی‌آورد.",
	},

	# ================= WEAPONS: AXE (تبر) =================
	"sagaris_axe": {
		"id": "sagaris_axe",
		"code": "WPN-AXE-01",
		"name_fa": "تبر ساگاریس مرزی",
		"rarity": "نادر",
		"slot": "weapon",
		"weapon_type": "axe",
		"icon": ICON_DIR + "item_axe_sagaris.png",
		"tint": Color(0.95, 0.98, 1.04, 1.0),
		"dmg": 15,
		"def": 0,
		"speed_mult": 0.90,
		"reach": 4.05,
		"crit_bonus": 0.15,
		"block_chance": 0.06,
		"lore_fa": "تبر جنگی هلالی با منقار زرهی‌شکن؛ طراحی‌شده برای شکافتن سپر و جوشن دشمن.",
	},
	"crimson_sagaris": {
		"id": "crimson_sagaris",
		"code": "WPN-AXE-02",
		"name_fa": "تبر سرخ گذرگاه خونین",
		"rarity": "حماسی",
		"slot": "weapon",
		"weapon_type": "axe",
		"icon": ICON_DIR + "item_axe_crimson.png",
		"tint": Color(1.36, 0.72, 0.62, 1.0),
		"dmg": 20,
		"def": 0,
		"speed_mult": 0.94,
		"reach": 4.20,
		"crit_bonus": 0.20,
		"block_chance": 0.08,
		"lore_fa": "تبر سنگین و خونین جنگجویان گذرگاه سرخ با شانس ضربه بحرانی بسیار بالا.",
	},

	# ================= WEAPONS: DAGGER (خنجر) =================
	"persian_khanjar": {
		"id": "persian_khanjar",
		"code": "WPN-DGR-01",
		"name_fa": "خنجر خمیده پارسی",
		"rarity": "نادر",
		"slot": "weapon",
		"weapon_type": "dagger",
		"icon": ICON_DIR + "item_dagger_khanjar.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"dmg": 11,
		"def": 0,
		"speed_mult": 1.38,
		"reach": 3.15,
		"crit_bonus": 0.24,
		"block_chance": 0.12,
		"lore_fa": "خنجر سبک و برق‌آسا با سرعت حمله فوق‌العاده و ضربات غافلگیرکننده پیاپی.",
	},
	"shadow_khanjar": {
		"id": "shadow_khanjar",
		"code": "WPN-DGR-02",
		"name_fa": "خنجر سایه‌رو فراموشی",
		"rarity": "حماسی",
		"slot": "weapon",
		"weapon_type": "dagger",
		"icon": ICON_DIR + "item_dagger_shadow.png",
		"tint": Color(1.06, 0.86, 1.36, 1.0),
		"dmg": 16,
		"def": 1,
		"speed_mult": 1.46,
		"reach": 3.30,
		"crit_bonus": 0.32,
		"block_chance": 0.15,
		"lore_fa": "تیغه‌ای آغشته به غبار ویرانه‌های بی‌نام؛ بی‌صدا، تند و مرگبار در نبرد نزدیک.",
	},

	# ================= ARMOR (زره) =================
	"bronze_lamellar": {
		"id": "bronze_lamellar",
		"code": "ARM-CHS-01",
		"name_fa": "زره برنزی پارس",
		"rarity": "معمولی",
		"slot": "armor",
		"weapon_type": "",
		"icon": ICON_DIR + "item_armor_bronze.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"dmg": 0,
		"def": 6,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.0,
		"block_chance": 0.04,
		"lore_fa": "زره پولکی برنزی با شانه‌بند و کمربند چرمی؛ محافظت مطمئن بدون کاهش چابکی.",
	},
	"iron_frontier": {
		"id": "iron_frontier",
		"code": "ARM-CHS-02",
		"name_fa": "جوشن پولادین مرزی",
		"rarity": "نادر",
		"slot": "armor",
		"weapon_type": "",
		"icon": ICON_DIR + "item_armor_iron.png",
		"tint": Color(0.76, 0.84, 0.96, 1.0),
		"dmg": 0,
		"def": 11,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.0,
		"block_chance": 0.06,
		"lore_fa": "جوشن پولادین دژهای غربی با جذب بالای ضربات سنگین و تیرهای دشمن.",
	},
	"immortal_gold": {
		"id": "immortal_gold",
		"code": "ARM-CHS-03",
		"name_fa": "زره زرین گارد جاویدان",
		"rarity": "افسانه‌ای",
		"slot": "armor",
		"weapon_type": "",
		"icon": ICON_DIR + "item_armor_gold.png",
		"tint": Color(1.30, 1.08, 0.62, 1.0),
		"dmg": 3,
		"def": 16,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.03,
		"block_chance": 0.10,
		"lore_fa": "پولک‌های زرکوب گارد شاهی؛ اوج هنر زره‌سازی تخت جمشید.",
	},

	# ================= SHIELD (سپر) =================
	"spara_lapis": {
		"id": "spara_lapis",
		"code": "SHD-OFF-01",
		"name_fa": "سپر لاجوردی اسپارا",
		"rarity": "معمولی",
		"slot": "shield",
		"weapon_type": "",
		"icon": ICON_DIR + "item_shield_lapis.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"dmg": 0,
		"def": 6,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.0,
		"block_chance": 0.26,
		"lore_fa": "سپر گرد پارسی با قاب برنزی و نقش خورشید؛ شانس بالای دفع ضربات دشمن.",
	},
	"spara_crimson": {
		"id": "spara_crimson",
		"code": "SHD-OFF-02",
		"name_fa": "سپر سرخ گارد جاویدان",
		"rarity": "نادر",
		"slot": "shield",
		"weapon_type": "",
		"icon": ICON_DIR + "item_shield_crimson.png",
		"tint": Color(1.35, 0.62, 0.56, 1.0),
		"dmg": 1,
		"def": 9,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.0,
		"block_chance": 0.34,
		"lore_fa": "سپر تقویت‌شده گارد نبرد با قاب چوبی چندلایه و لبه آهنین.",
	},
	"spara_gold": {
		"id": "spara_gold",
		"code": "SHD-OFF-03",
		"name_fa": "سپر خورشیدی زرین",
		"rarity": "افسانه‌ای",
		"slot": "shield",
		"weapon_type": "",
		"icon": ICON_DIR + "item_shield_gold.png",
		"tint": Color(1.32, 1.12, 0.58, 1.0),
		"dmg": 2,
		"def": 13,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.02,
		"block_chance": 0.42,
		"lore_fa": "سپر درخشان مهر خورشید؛ ضربات سهمگین را با جرقه‌ای زرین دفع می‌کند.",
	},

	# ================= HEADGEAR (سرپوش) =================
	"headband_lapis": {
		"id": "headband_lapis",
		"code": "HED-TOP-01",
		"name_fa": "سربند لاجوردی پارس",
		"rarity": "معمولی",
		"slot": "head",
		"weapon_type": "",
		"icon": ICON_DIR + "item_head_lapis.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"dmg": 0,
		"def": 2,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.02,
		"block_chance": 0.0,
		"lore_fa": "سربند بافته‌شده با نخ لاجوردی و نوارهای بادخورده برای تمرکز در نبرد.",
	},
	"headband_crimson": {
		"id": "headband_crimson",
		"code": "HED-TOP-02",
		"name_fa": "سربند سرخ مرزی",
		"rarity": "نادر",
		"slot": "head",
		"weapon_type": "",
		"icon": ICON_DIR + "item_head_crimson.png",
		"tint": Color(1.42, 0.58, 0.52, 1.0),
		"dmg": 2,
		"def": 4,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.05,
		"block_chance": 0.0,
		"lore_fa": "نشان دلیران گذرگاه سرخ؛ دقت ضربات حیاتی را افزایش می‌دهد.",
	},
	"crown_bronze": {
		"id": "crown_bronze",
		"code": "HED-TOP-03",
		"name_fa": "تاج‌بند برنزی شاهی",
		"rarity": "افسانه‌ای",
		"slot": "head",
		"weapon_type": "",
		"icon": ICON_DIR + "item_head_crown.png",
		"tint": Color(1.35, 1.10, 0.58, 1.0),
		"dmg": 4,
		"def": 6,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.08,
		"block_chance": 0.02,
		"lore_fa": "تاج‌بند مرصع فرماندهان دربار شوش با یاقوت سرخ در پیشانی.",
	},

	# ================= ACCESSORY / CLOAK (شنل) =================
	"cloak_lapis": {
		"id": "cloak_lapis",
		"code": "CLK-BCK-01",
		"name_fa": "شنل لاجوردی پارس",
		"rarity": "معمولی",
		"slot": "accessory",
		"weapon_type": "",
		"icon": ICON_DIR + "item_cloak_lapis.png",
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"dmg": 0,
		"def": 2,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.0,
		"block_chance": 0.02,
		"lore_fa": "شنل پشمی لاجوردی با حاشیه طلایی؛ سبک و مقاوم در برابر بادهای بیابان.",
	},
	"cloak_crimson": {
		"id": "cloak_crimson",
		"code": "CLK-BCK-02",
		"name_fa": "شنل سرخ گارد جاویدان",
		"rarity": "نادر",
		"slot": "accessory",
		"weapon_type": "",
		"icon": ICON_DIR + "item_cloak_crimson.png",
		"tint": Color(1.52, 0.52, 0.48, 1.0),
		"dmg": 2,
		"def": 4,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.03,
		"block_chance": 0.03,
		"lore_fa": "شنل ارغوانی جنگجویان برگزیده؛ هیبت و دفاع دارنده را بالا می‌برد.",
	},
	"cloak_desert": {
		"id": "cloak_desert",
		"code": "CLK-BCK-03",
		"name_fa": "شنل شن‌رنگ دیده‌بان",
		"rarity": "نادر",
		"slot": "accessory",
		"weapon_type": "",
		"icon": ICON_DIR + "item_cloak_desert.png",
		"tint": Color(1.24, 1.06, 0.78, 1.0),
		"dmg": 1,
		"def": 3,
		"speed_mult": 1.0,
		"reach": 0.0,
		"crit_bonus": 0.04,
		"block_chance": 0.04,
		"lore_fa": "شنل استتار دیده‌بانان راه شاهی؛ چابکی و شانس گریز را تقویت می‌کند.",
	},
	# ── FOOD & CONSUMABLES (غذا و اکسیر) ──
	"food_sangak": {
		"name_fa": "نان سنگک تنوری",
		"category": "food",
		"slot": "food",
		"rarity": "معمولی",
		"icon": ICON_DIR + "item_food_sangak.png",
		"stackable": true,
		"max_stack": 20,
		"default_qty": 5,
		"heal_hp": 35,
		"restore_res": 10,
		"lore_fa": "نان گرم گندم چنار؛ ۳۵ جان و ۱۰ خشم/انرژی بازمی‌گرداند.",
	},
	"food_kebab": {
		"name_fa": "کباب بره هخامنشی",
		"category": "food",
		"slot": "food",
		"rarity": "نامعمول",
		"icon": ICON_DIR + "item_food_kebab.png",
		"stackable": true,
		"max_stack": 20,
		"default_qty": 3,
		"heal_hp": 70,
		"restore_res": 20,
		"lore_fa": "گوشت بره کباب‌شده با زعفران پارس؛ ۷۰ جان و ۲۰ خشم/انرژی می‌بخشد.",
	},
	"potion_elixir": {
		"name_fa": "اکسیر انار و عسل",
		"category": "food",
		"slot": "food",
		"rarity": "نامعمول",
		"icon": ICON_DIR + "item_potion_elixir.png",
		"stackable": true,
		"max_stack": 20,
		"default_qty": 4,
		"heal_hp": 50,
		"restore_res": 35,
		"lore_fa": "شربت شفابخش حکیمان چنار؛ ۵۰ جان و ۳۵ خشم/انرژی را فوراً پر می‌کند.",
	},
	# ── CRAFTING MATERIALS (متریال) ──
	"mat_iron_ore": {
		"name_fa": "سنگ آهن زاگرس",
		"category": "material",
		"slot": "material",
		"rarity": "معمولی",
		"icon": ICON_DIR + "item_mat_iron_ore.png",
		"stackable": true,
		"max_stack": 20,
		"default_qty": 8,
		"lore_fa": "سنگ معدن خام کوهستان زاگرس؛ برای ساخت و ارتقای تیغه‌ها در آهنگری چنار.",
	},
	"mat_leather": {
		"name_fa": "چرم دباغی‌شده پارس",
		"category": "material",
		"slot": "material",
		"rarity": "معمولی",
		"icon": ICON_DIR + "item_mat_leather.png",
		"stackable": true,
		"max_stack": 20,
		"default_qty": 4,
		"lore_fa": "چرم مقاوم و نرم برای دوخت زره سبک، غلاف شمشیر و تسمه سپر.",
	},
	"mat_chenar_wood": {
		"name_fa": "چوب چنار کهن",
		"category": "material",
		"slot": "material",
		"rarity": "نامعمول",
		"icon": ICON_DIR + "item_mat_chenar_wood.png",
		"stackable": true,
		"max_stack": 20,
		"default_qty": 3,
		"lore_fa": "الوار مستحکم درختان کهن چنار؛ مناسب دسته نیزه، تبر و قاب سپر اسپارا.",
	},
	# ── QUEST ITEMS (آیتم‌های مأموریت) ──
	"quest_seal_shard": {
		"name_fa": "تکه مُهر شکسته چنار",
		"category": "quest",
		"slot": "quest",
		"rarity": "مأموریت",
		"icon": ICON_DIR + "item_quest_seal_shard.png",
		"stackable": false,
		"max_stack": 1,
		"default_qty": 1,
		"quest_item": true,
		"lore_fa": "قطعه‌ای از نخستین مُهر سنگی روستای چنار با خطوط میخی درخشان. (آیتم مأموریت)",
	},
	"quest_royal_scroll": {
		"name_fa": "طومار فرماندار پارس",
		"category": "quest",
		"slot": "quest",
		"rarity": "مأموریت",
		"icon": ICON_DIR + "item_quest_royal_scroll.png",
		"stackable": false,
		"max_stack": 1,
		"default_qty": 1,
		"quest_item": true,
		"lore_fa": "فرمان مُهر و موم‌شده درباره راهزنان جاده شاهی؛ باید به ریش‌سفید چنار تحویل شود.",
	},
	# ── EXPANDABLE BAGS (کیف‌های قابل نصب در ۳ جایگاه توسعه کوله) ──
	"bag_leather_pouch": {
		"id": "bag_leather_pouch",
		"code": "BAG-01",
		"name_fa": "خورجین چرمی زاگرس",
		"category": "bag",
		"slot": "bag",
		"rarity": "معمولی",
		"icon": ICON_DIR + "item_bag_leather_pouch.png",
		"bag_bonus_slots": 4,
		"lore_fa": "خورجین چرمی دست‌دوز کوهپایه زاگرس؛ با نصب در جایگاه کیف، ۴ فضای خالی اضافه می‌کند.",
	},
	"bag_caravan_satchel": {
		"id": "bag_caravan_satchel",
		"code": "BAG-02",
		"name_fa": "کوله کاروان راه شاهی",
		"category": "bag",
		"slot": "bag",
		"rarity": "نادر",
		"icon": ICON_DIR + "item_bag_caravan_satchel.png",
		"bag_bonus_slots": 8,
		"lore_fa": "کوله بافته‌شده با نقوش پارس و بند برنزی؛ با نصب در جایگاه کیف، ۸ فضای خالی اضافه می‌کند.",
	},
	"bag_royal_chest": {
		"id": "bag_royal_chest",
		"code": "BAG-03",
		"name_fa": "توشه‌دان زرین هخامنشی",
		"category": "bag",
		"slot": "bag",
		"rarity": "حماسی",
		"icon": ICON_DIR + "item_bag_royal_chest.png",
		"bag_bonus_slots": 12,
		"lore_fa": "توشه‌دان جادار و لاجوردی‌دوزی‌شده پیک‌های شاهی؛ ۱۲ اسلات اضافه به ظرفیت کوله می‌افزاید.",
	},
	# ── 10 EXTENDED ARMOR & ACCESSORY SLOTS (۱۵ اسلات کامل تجهیزات) ──
	"shoulders_bronze": {
		"id": "shoulders_bronze",
		"code": "EQP-SHD-01",
		"name_fa": "دوشپوش برنزی پارس",
		"category": "equipment",
		"slot": "shoulders",
		"rarity": "نامعمول",
		"icon": ICON_DIR + "item_shoulders_bronze.png",
		"dmg": 1,
		"def": 4,
		"hp_bonus": 15,
		"lore_fa": "صفحات هلالی برنزی با نگین فیروزه‌ای برای محافظت از شانه‌ها در نبرد تن‌به‌تن.",
	},
	"necklace_lapis": {
		"id": "necklace_lapis",
		"code": "EQP-NCK-01",
		"name_fa": "گردنبند لاجوردی چنار",
		"category": "equipment",
		"slot": "necklace",
		"rarity": "نادر",
		"icon": ICON_DIR + "item_necklace_lapis.png",
		"dmg": 3,
		"def": 1,
		"crit_bonus": 0.03,
		"lore_fa": "آویز لاجورد بدخشان در قاب زرین؛ تمرکز و دقت ضربات بحرانی را افزایش می‌دهد.",
	},
	"armband_gold": {
		"id": "armband_gold",
		"code": "EQP-ARM-01",
		"name_fa": "بازوبند زرین سلحشور",
		"category": "equipment",
		"slot": "armband",
		"rarity": "نادر",
		"icon": ICON_DIR + "item_armband_gold.png",
		"dmg": 4,
		"def": 2,
		"lore_fa": "بازوبند نمادین پهلوانان پارس با نگین عقیق سرخ؛ قدرت ضربات دست را بالا می‌برد.",
	},
	"bracers_iron": {
		"id": "bracers_iron",
		"code": "EQP-BRC-01",
		"name_fa": "ساعدبند پولادین زاگرس",
		"category": "equipment",
		"slot": "bracers",
		"rarity": "نامعمول",
		"icon": ICON_DIR + "item_bracers_iron.png",
		"dmg": 2,
		"def": 3,
		"crit_bonus": 0.02,
		"lore_fa": "محافظ ساعد با نوارهای طلایی برای دفع ضربات تیغه و افزایش ثبات مچ.",
	},
	"gloves_leather": {
		"id": "gloves_leather",
		"code": "EQP-GLV-01",
		"name_fa": "دستکش رزم چرمی",
		"category": "equipment",
		"slot": "gloves",
		"rarity": "معمولی",
		"icon": ICON_DIR + "item_gloves_leather.png",
		"dmg": 3,
		"def": 2,
		"crit_bonus": 0.02,
		"lore_fa": "دستکش چرم دباغی‌شده با سرمچ برنزی؛ کنترل قبضه سلاح را دقیق‌تر می‌کند.",
	},
	"belt_royal": {
		"id": "belt_royal",
		"code": "EQP-BLT-01",
		"name_fa": "فتراک و کمربند پهلوانی",
		"category": "equipment",
		"slot": "belt",
		"rarity": "نادر",
		"icon": ICON_DIR + "item_belt_royal.png",
		"dmg": 1,
		"def": 3,
		"hp_bonus": 25,
		"lore_fa": "کمربند چرمی سنگین با سگک زرین و لاجوردی؛ توان بدنی و پایداری رزمنده را می‌افزاید.",
	},
	"trousers_linen": {
		"id": "trousers_linen",
		"code": "EQP-TRS-01",
		"name_fa": "شلوار جنگی زاگرس",
		"category": "equipment",
		"slot": "trousers",
		"rarity": "معمولی",
		"icon": ICON_DIR + "item_trousers_linen.png",
		"def": 4,
		"hp_bonus": 20,
		"lore_fa": "شلوار ضخیم لاجوردی با دوخت مقاوم کوهستانی برای چابکی در مسیرهای سنگلاخی.",
	},
	"boots_zagros": {
		"id": "boots_zagros",
		"code": "EQP-BTS-01",
		"name_fa": "پاپوش کوهستانی پارس",
		"category": "equipment",
		"slot": "boots",
		"rarity": "نامعمول",
		"icon": ICON_DIR + "item_boots_zagros.png",
		"def": 3,
		"hp_bonus": 15,
		"lore_fa": "پاپوش چرمی بنددار با ساق برنزکوب؛ مناسب راهپیمایی طولانی در کوهپایه چنار.",
	},
	"earring_amber": {
		"id": "earring_amber",
		"code": "EQP-EAR-01",
		"name_fa": "گوشواره کهربای آتش",
		"category": "equipment",
		"slot": "earring",
		"rarity": "حماسی",
		"icon": ICON_DIR + "item_earring_amber.png",
		"dmg": 3,
		"crit_bonus": 0.03,
		"lore_fa": "گوشواره زرین با گوهر کهربای درخشان؛ قابل نصب در هر دو جایگاه گوشواره.",
	},
	"earring_lapis": {
		"id": "earring_lapis",
		"code": "EQP-EAR-02",
		"name_fa": "گوشواره لاجوردی مهرایین",
		"category": "equipment",
		"slot": "earring",
		"rarity": "نادر",
		"icon": ICON_DIR + "item_earring_lapis.png",
		"def": 2,
		"hp_bonus": 20,
		"crit_bonus": 0.02,
		"lore_fa": "گوشواره ظریف لاجوردی با نشان نیلوفر؛ قابل نصب در جایگاه گوشواره ۱ یا ۲.",
	},
}


static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {}) as Dictionary


static func get_rarity_color(rarity_fa: String) -> Color:
	return RARITY_COLORS.get(rarity_fa, Color(0.75, 0.70, 0.62, 1.0)) as Color


static func get_slot_label_fa(slot: String) -> String:
	return str(SLOT_LABELS_FA.get(slot, slot))


static func get_weapon_type_label_fa(wtype: String) -> String:
	return str(WEAPON_TYPE_LABELS_FA.get(wtype, "سلاح"))


static func get_move_name_fa(wtype: String, move_idx_1based: int) -> String:
	var arr: Array = WEAPON_MOVE_NAMES_FA.get(wtype, WEAPON_MOVE_NAMES_FA[""]) as Array
	var idx: int = clampi(move_idx_1based - 1, 0, arr.size() - 1)
	return str(arr[idx])


static func is_two_handed_weapon(item_id: String) -> bool:
	if item_id.is_empty():
		return false
	var info: Dictionary = get_item(item_id)
	if bool(info.get("two_handed", false)):
		return true
	return str(info.get("weapon_type", "")) == "greatsword"


static func get_item_category(item_id: String) -> String:
	var info: Dictionary = get_item(item_id)
	if info.has("category"):
		return str(info["category"])
	return "equipment"


static func get_category_label_fa(cat: String) -> String:
	return str(CATEGORY_LABELS_FA.get(cat, "تجهیزات"))


static func is_equippable_item(item_id: String) -> bool:
	return get_item_category(item_id) == "equipment"


static func is_bag_item(item_id: String) -> bool:
	return get_item_category(item_id) == "bag"


static func get_bag_bonus_slots(item_id: String) -> int:
	if item_id.is_empty():
		return 0
	var info: Dictionary = get_item(item_id)
	return maxi(0, int(info.get("bag_bonus_slots", 0)))


static func does_item_fit_slot(item_id: String, target_slot: String) -> bool:
	var info: Dictionary = get_item(item_id)
	if info.is_empty():
		return false
	var s: String = str(info.get("slot", ""))
	if s == target_slot:
		return true
	if s == "earring" and (target_slot == "earring_1" or target_slot == "earring_2"):
		return true
	return false


static func get_starter_bag_ids() -> Array:
	var curated: Array = [
		"bag_caravan_satchel",
		"bag_royal_chest",
		"royal_persian_greatsword",
		"steel_shamshir",
		"khanjar_dagger",
		"bronze_spear",
		"spara_gold",
		"iron_scale_armor",
		"necklace_lapis",
		"armband_gold",
		"earring_lapis",
		"food_sangak",
		"food_kebab",
		"potion_elixir",
		"mat_iron_ore",
		"mat_leather",
		"mat_chenar_wood",
		"quest_seal_shard",
		"quest_royal_scroll",
	]
	var out: Array = []
	for iid in curated:
		if ITEMS.has(iid):
			out.append(str(iid))
	return out
