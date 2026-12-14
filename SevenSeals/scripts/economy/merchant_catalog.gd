class_name SSNEMerchantCatalog
extends RefCounted
## Authentic ~500-330 BCE Persis, Royal Road & Red Pass Equipment, Materials, Consumables & Dynamic Regional Pricing (M2-M6).
## Preserves all canonical M1-M5 IDs, protects narrative artifacts (ITM-FIC-*) from repeatable loot/selling,
## and adds Shield/Accessory slots, materials, weight, durability, weapon behaviors & item comparison.

const ITEMS := {
	# --- WEAPONS ---
	"EQP-WPN-AKINAKES": {
		"id": "EQP-WPN-AKINAKES",
		"name_fa": "آکیناکس برنزی کاروان",
		"name_en": "Bronze Akinakes Short-Sword",
		"slot": "weapon",
		"weapon_style": "akinakes",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"material_fa": "برنز ریخته‌گری",
		"weight": 1.8,
		"max_durability": 100,
		"repair_mat": "MAT-BRONZE-INGOT",
		"base_price": 30,
		"melee_bonus": 10,
		"ranged_bonus": 0,
		"hp_bonus": 0,
		"defense_bonus": 0,
		"icon": "res://assets/ui/ico_sword_ast_b1_173.png",
		"desc_fa": "خنجر-شمشیر کوتاه مادی-پارسی؛ ضربه سریع با احتمال خونریزی (+۱۰ نزدیک)."
	},
	"EQP-WPN-ROYAL-SPEAR": {
		"id": "EQP-WPN-ROYAL-SPEAR",
		"name_fa": "نیزه برنزی نگهبان راه شاهی",
		"name_en": "Royal Road Bronze Spear",
		"slot": "weapon",
		"weapon_style": "spear",
		"rarity": "RARE",
		"era": "~490 BCE [FACT]",
		"material_fa": "چوب زبان‌گنجشک و برنز",
		"weight": 3.1,
		"max_durability": 115,
		"repair_mat": "MAT-BRONZE-INGOT",
		"base_price": 65,
		"melee_bonus": 20,
		"ranged_bonus": 4,
		"hp_bonus": 0,
		"defense_bonus": 2,
		"icon": "res://assets/ui/ico_spear_ast_b1_174.png",
		"desc_fa": "نیزه با برد بیشتر و توان شکستن گارد دشمن (+۲۰ نزدیک / +۴ دوربرد)."
	},
	"EQP-WPN-FRONTIER-PIKE": {
		"id": "EQP-WPN-FRONTIER-PIKE",
		"name_fa": "نیزه سنگین دژ گذرگاه سرخ",
		"name_en": "Red Pass Garrison Heavy Spear",
		"slot": "weapon",
		"weapon_style": "spear",
		"rarity": "EPIC",
		"era": "~420 BCE [FACT]",
		"material_fa": "آهن-برنز مرزی",
		"weight": 4.2,
		"max_durability": 130,
		"repair_mat": "MAT-IRON-ORE",
		"faction_req": {"id": "FACTION-ROYAL", "min": 10},
		"base_price": 105,
		"melee_bonus": 32,
		"ranged_bonus": 8,
		"hp_bonus": 0,
		"defense_bonus": 4,
		"icon": "res://assets/ui/ico_spear_ast_b1_174.png",
		"desc_fa": "نیزه سنگین مرزی برای درهم شکستن سپر مهاجمان (+۳۲ نزدیک / +۸ دوربرد)."
	},
	"EQP-WPN-RECURVE-SLING": {
		"id": "EQP-WPN-RECURVE-SLING",
		"name_fa": "فلاخن بافته پارس با سنگ سربی",
		"name_en": "Braided Persian Lead-Shot Sling",
		"slot": "weapon",
		"weapon_style": "sling",
		"rarity": "UNCOMMON",
		"era": "~490 BCE [FACT]",
		"material_fa": "چرم، کتان و سرب",
		"weight": 1.1,
		"max_durability": 100,
		"repair_mat": "MAT-LEATHER-STRAP",
		"base_price": 45,
		"melee_bonus": 4,
		"ranged_bonus": 16,
		"hp_bonus": 0,
		"defense_bonus": 0,
		"icon": "res://assets/ui/ico_bow_ast_b1_175.png",
		"desc_fa": "فلاخن دقیق کاروانی با توان کُند کردن دشمن از دور (+۱۶ دوربرد)."
	},
	# --- ARMOR ---
	"EQP-ARM-LINEN-CUIRASS": {
		"id": "EQP-ARM-LINEN-CUIRASS",
		"name_fa": "زره کتانی چندلایه پارس",
		"name_en": "Layered Linen Cuirass",
		"slot": "armor",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"material_fa": "کتان چندلایه",
		"weight": 2.4,
		"max_durability": 100,
		"repair_mat": "MAT-LINEN-CLOTH",
		"base_price": 35,
		"melee_bonus": 0,
		"ranged_bonus": 0,
		"hp_bonus": 35,
		"defense_bonus": 4,
		"icon": "res://assets/ui/ico_armor_ast_b1_177.png",
		"desc_fa": "تن‌پوش کتانی سبک برای سفر در گرمای فلات (+۳۵ سلامت / +۴ دفاع)."
	},
	"EQP-ARM-TRAVEL-CLOAK": {
		"id": "EQP-ARM-TRAVEL-CLOAK",
		"name_fa": "ردای سفر راه شاهی",
		"name_en": "Royal Road Traveler Cloak",
		"slot": "armor",
		"rarity": "UNCOMMON",
		"era": "~480 BCE [FACT]",
		"material_fa": "پشم نیلگون و چرم",
		"weight": 1.9,
		"max_durability": 110,
		"repair_mat": "MAT-LINEN-CLOTH",
		"base_price": 52,
		"melee_bonus": 0,
		"ranged_bonus": 4,
		"hp_bonus": 48,
		"defense_bonus": 5,
		"icon": "res://assets/items/eq_travel_cloth_ast_b1_097.png",
		"desc_fa": "لباس سفر سبک با جیب‌های تدارکاتی (+۴۸ سلامت / +۵ دفاع / +۴ دوربرد)."
	},
	"EQP-ARM-BRONZE-SCALE": {
		"id": "EQP-ARM-BRONZE-SCALE",
		"name_fa": "جوشن پولک‌برنزی کاروان",
		"name_en": "Bronze Scale Corselet",
		"slot": "armor",
		"rarity": "RARE",
		"era": "~485 BCE [FACT]",
		"material_fa": "پولک برنزی روی چرم",
		"weight": 5.5,
		"max_durability": 120,
		"repair_mat": "MAT-BRONZE-INGOT",
		"base_price": 75,
		"melee_bonus": 0,
		"ranged_bonus": 0,
		"hp_bonus": 70,
		"defense_bonus": 9,
		"icon": "res://assets/ui/ico_armor_ast_b1_177.png",
		"desc_fa": "جوشن پولکی مقاوم در برابر ضربات ویرانه (+۷۰ سلامت / +۹ دفاع)."
	},
	"EQP-ARM-FRONTIER-SCALE": {
		"id": "EQP-ARM-FRONTIER-SCALE",
		"name_fa": "زره پولکی دژبان گذرگاه سرخ",
		"name_en": "Frontier Garrison Reinforced Corselet",
		"slot": "armor",
		"rarity": "EPIC",
		"era": "~420 BCE [FACT]",
		"material_fa": "آهن-برنز و چرم سنگین",
		"weight": 6.8,
		"max_durability": 140,
		"repair_mat": "MAT-IRON-ORE",
		"faction_req": {"id": "FACTION-NOMAD", "min": 10},
		"base_price": 120,
		"melee_bonus": 0,
		"ranged_bonus": 0,
		"hp_bonus": 115,
		"defense_bonus": 14,
		"icon": "res://assets/ui/ico_armor_ast_b1_177.png",
		"desc_fa": "جوشن تقویت‌شده مرزی با شانه‌بند برنزی (+۱۱۵ سلامت / +۱۴ دفاع)."
	},
	# --- SHIELDS (NEW M6 SLOT) ---
	"EQP-SHD-WICKER-SPARA": {
		"id": "EQP-SHD-WICKER-SPARA",
		"name_fa": "سپر نی‌بافت و چرم (اسپارا)",
		"name_en": "Achaemenid Wicker-Leather Spara",
		"slot": "shield",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"material_fa": "نی فشرده و چرم گاو",
		"weight": 2.6,
		"max_durability": 100,
		"repair_mat": "MAT-LEATHER-STRAP",
		"base_price": 32,
		"melee_bonus": 0,
		"ranged_bonus": 0,
		"hp_bonus": 20,
		"defense_bonus": 7,
		"icon": "res://assets/ui/ico_shield_ast_b1_176.png",
		"desc_fa": "سپر سنتی هخامنشی؛ آسیب تیر و ضربه نزدیک را هنگام دفاع کاهش می‌دهد (+۷ دفاع / +۲۰ سلامت)."
	},
	"EQP-SHD-BRONZE-BUCKLER": {
		"id": "EQP-SHD-BRONZE-BUCKLER",
		"name_fa": "سپر برنزی دژبان پارس",
		"name_en": "Persis Bronze Garrison Buckler",
		"slot": "shield",
		"rarity": "RARE",
		"era": "~450 BCE [FACT]",
		"material_fa": "ورق برنز و بند چرمی",
		"weight": 3.8,
		"max_durability": 125,
		"repair_mat": "MAT-BRONZE-INGOT",
		"base_price": 72,
		"melee_bonus": 4,
		"ranged_bonus": 0,
		"hp_bonus": 35,
		"defense_bonus": 13,
		"icon": "res://assets/items/eq_shield_bronze_ast_b1_088.png",
		"desc_fa": "سپر برنزی مستحکم برای دفع ضربه و برهم زدن تعادل مهاجم (+۱۳ دفاع / +۳۵ سلامت)."
	},
	# --- ACCESSORIES & CRAFT TOOLS (NEW M6 SLOT) ---
	"EQP-ACC-TRAVELER-CLASP": {
		"id": "EQP-ACC-TRAVELER-CLASP",
		"name_fa": "سگک برنزی کاروانسرا",
		"name_en": "Royal Road Caravan Clasp",
		"slot": "accessory",
		"rarity": "UNCOMMON",
		"era": "~490 BCE [FACT]",
		"material_fa": "برنز قلم‌زنی‌شده",
		"weight": 0.4,
		"max_durability": 120,
		"repair_mat": "MAT-BRONZE-INGOT",
		"base_price": 48,
		"melee_bonus": 3,
		"ranged_bonus": 3,
		"hp_bonus": 15,
		"defense_bonus": 2,
		"icon": "res://assets/items/eq_travel_pack_ast_b1_094.png",
		"desc_fa": "نشان کاروانیان راه شاهی؛ پایداری سفر و امتیاز معامله را بهبود می‌دهد."
	},
	"EQP-ACC-SMITH-KIT": {
		"id": "EQP-ACC-SMITH-KIT",
		"name_fa": "ابزارآلات آهنگری سیار",
		"name_en": "Field Metalworking Kit",
		"slot": "accessory",
		"rarity": "RARE",
		"era": "~480 BCE [FACT]",
		"material_fa": "آهن و چوب گردو",
		"weight": 1.2,
		"max_durability": 130,
		"repair_mat": "MAT-IRON-ORE",
		"base_price": 62,
		"melee_bonus": 6,
		"ranged_bonus": 0,
		"hp_bonus": 10,
		"defense_bonus": 4,
		"icon": "res://assets/items/eq_smith_tools_ast_b1_090.png",
		"desc_fa": "چکش و انبر برنزکاری؛ آسیب سلاح را تقویت و فرسودگی تجهیزات را کم می‌کند."
	},
	"EQP-ACC-ARCHIVE-SIGNET": {
		"id": "EQP-ACC-ARCHIVE-SIGNET",
		"name_fa": "نگین مُهر آرشیو پارس",
		"name_en": "Persis Archive Signet Ring",
		"slot": "accessory",
		"rarity": "EPIC",
		"era": "~450 BCE [FICTION]",
		"unique_artifact": true,
		"material_fa": "عقیق و برنز کهن",
		"weight": 0.2,
		"max_durability": 200,
		"repair_mat": "MAT-CLAY-TABLET",
		"base_price": 0,
		"melee_bonus": 5,
		"ranged_bonus": 5,
		"hp_bonus": 30,
		"defense_bonus": 5,
		"icon": "res://assets/ui/ico_seal_ast_b1_181.png",
		"desc_fa": "پاداش یک‌باره معمای آرشیو (SQ-B1-03)؛ غیرقابل فروش؛ توان مهارت‌ها و بصیرت را افزایش می‌دهد."
	},
	# --- CONSUMABLES ---
	"CON-DATE-BREAD": {
		"id": "CON-DATE-BREAD",
		"name_fa": "نان جو و خرمای کاروان",
		"name_en": "Caravan Barley & Date Ration",
		"slot": "consumable",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"base_price": 12,
		"heal_amount": 45,
		"icon": "res://assets/ui/ico_potion_ast_b1_178.png",
		"desc_fa": "توشه رایج جاده شاهی؛ ۴۵ واحد سلامت بازیابی می‌کند."
	},
	"CON-HERB-INFUSION": {
		"id": "CON-HERB-INFUSION",
		"name_fa": "دم‌نوش آویشن و انار کوهی",
		"name_en": "Wild Thyme & Pomegranate Draught",
		"slot": "consumable",
		"rarity": "UNCOMMON",
		"era": "~490 BCE [FACT]",
		"base_price": 24,
		"heal_amount": 95,
		"cleanses_bleed": true,
		"icon": "res://assets/ui/ico_potion_ast_b1_178.png",
		"desc_fa": "داروی گیاهی کاروانسرا؛ ۹۵ واحد سلامت بازیابی و خونریزی را متوقف می‌کند."
	},
	"CON-FRONTIER-SALVE": {
		"id": "CON-FRONTIER-SALVE",
		"name_fa": "مرهم زخم دژبانان مرزی",
		"name_en": "Frontier Garrison Herbal Salve",
		"slot": "consumable",
		"rarity": "RARE",
		"era": "~420 BCE [FACT]",
		"base_price": 36,
		"heal_amount": 150,
		"cleanses_bleed": true,
		"icon": "res://assets/ui/ico_potion_ast_b1_178.png",
		"desc_fa": "مرهم رزمی برای بازیابی فوری ۱۵۰ واحد سلامت در نبردهای سنگین."
	},
	"CON-REPAIR-KIT": {
		"id": "CON-REPAIR-KIT",
		"name_fa": "کیت مرمت برنز و چرم",
		"name_en": "Bronze & Leather Field Repair Kit",
		"slot": "consumable",
		"rarity": "UNCOMMON",
		"era": "~480 BCE [FACT]",
		"base_price": 22,
		"repair_amount": 50,
		"icon": "res://assets/items/eq_smith_tools_ast_b1_090.png",
		"desc_fa": "۵۰ واحد دوام تمامی تجهیزات پوشیده‌شده را در میدان بازیابی می‌کند."
	},
	# --- REGIONAL CRAFTING MATERIALS (8 MANAGEABLE SOURCES) ---
	"MAT-BRONZE-INGOT": {
		"id": "MAT-BRONZE-INGOT",
		"name_fa": "شمش برنز فلات",
		"name_en": "Plateau Bronze Ingot",
		"slot": "material",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"source_region": "دیوان پارس / ویرانه",
		"base_price": 14,
		"icon": "res://assets/items/eq_smith_tools_ast_b1_090.png",
		"desc_fa": "آلیاژ برنز برای ساخت و مرمت سلاح‌ها و سپرهای هخامنشی."
	},
	"MAT-IRON-ORE": {
		"id": "MAT-IRON-ORE",
		"name_fa": "سنگ‌آهن کوهستان",
		"name_en": "Highland Iron Ore",
		"slot": "material",
		"rarity": "UNCOMMON",
		"era": "~450 BCE [FACT]",
		"source_region": "گذرگاه سرخ / دیده‌بانی غرب",
		"base_price": 20,
		"icon": "res://assets/items/eq_smith_tools_ast_b1_090.png",
		"desc_fa": "کانه آهن مرزی برای نیزه‌ها و زره سنگین دژبانان."
	},
	"MAT-LINEN-CLOTH": {
		"id": "MAT-LINEN-CLOTH",
		"name_fa": "پارچه کتان بافته",
		"name_en": "Woven Persian Linen",
		"slot": "material",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"source_region": "آبادی پارس / دیوان",
		"base_price": 10,
		"icon": "res://assets/items/eq_weaving_tools_ast_b1_092.png",
		"desc_fa": "کتان چندلایه برای زره سبک، ردای سفر و پانسمان زخم."
	},
	"MAT-LEATHER-STRAP": {
		"id": "MAT-LEATHER-STRAP",
		"name_fa": "تسمه چرم دباغی",
		"name_en": "Tanned Leather Straps",
		"slot": "material",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"source_region": "راه شاهی / دیده‌بانی غرب",
		"base_price": 11,
		"icon": "res://assets/items/eq_workwear_ast_b1_096.png",
		"desc_fa": "چرم مقاوم برای فلاخن، سپر اسپارا و کیت مرمت."
	},
	"MAT-MOUNTAIN-HERB": {
		"id": "MAT-MOUNTAIN-HERB",
		"name_fa": "آویشن و گیاه کوهی",
		"name_en": "Zagros Mountain Herbs",
		"slot": "material",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"source_region": "گذرگاه سرخ / حاشیه قنات",
		"base_price": 9,
		"icon": "res://assets/items/eq_agri_tools_ast_b1_089.png",
		"desc_fa": "گیاه دارویی زاگرس برای تهیه دم‌نوش و مرهم رزمی."
	},
	"MAT-POMEGRANATE-OIL": {
		"id": "MAT-POMEGRANATE-OIL",
		"name_fa": "روغن انار و کنجد",
		"name_en": "Pomegranate & Sesame Oil",
		"slot": "material",
		"rarity": "UNCOMMON",
		"era": "~490 BCE [FACT]",
		"source_region": "راه شاهی / آبادی پارس",
		"base_price": 13,
		"icon": "res://assets/items/eq_pottery_tools_ast_b1_091.png",
		"desc_fa": "روغن پایه برای مرهم زخم و صیقل‌دادن سلاح‌های برنزی."
	},
	"MAT-CLAY-TABLET": {
		"id": "MAT-CLAY-TABLET",
		"name_fa": "لوح گِلی خام دبیرخانه",
		"name_en": "Unfired Archive Clay Tablet",
		"slot": "material",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"source_region": "آبادی پارس / دیوان پارس",
		"base_price": 10,
		"icon": "res://assets/items/eq_pottery_tools_ast_b1_091.png",
		"desc_fa": "لوح رسی برای مرمت اسناد، ثبت مهرهای کاروانی و معماهای بایگانی."
	},
	"MAT-ASH-RESIN": {
		"id": "MAT-ASH-RESIN",
		"name_fa": "صمغ خاکستر ویرانه",
		"name_en": "Ruin Ash Resin",
		"slot": "material",
		"rarity": "RARE",
		"era": "~480 BCE [FICTION]",
		"source_region": "ویرانه بی‌نام / پارسه",
		"base_price": 24,
		"icon": "res://assets/ui/ico_rarity_ast_b1_188.png",
		"desc_fa": "صمغ کمیاب ویرانه‌های خاموش؛ برای مرهم‌های قوی و تقویت تجهیزات."
	},
	# --- M18/M19 PROCESSED MATERIALS, RAW RESOURCES & REGIONAL TRADE GOODS ---
	"CON-HERB-POULTICE": {
		"id": "CON-HERB-POULTICE",
		"name_fa": "ضماد گیاهی صحرایی",
		"name_en": "Field Herbal Poultice",
		"slot": "consumable",
		"rarity": "COMMON",
		"era": "~490 BCE [FACT]",
		"material_fa": "گیاه کوهستانی و پارچه کتان",
		"weight": 0.4,
		"heal_amount": 38,
		"base_price": 18,
		"icon": "res://assets/ui/ui_crafting_ast_b1_360.png",
		"desc_fa": "ضماد التیام‌بخش سریع برای مداوای زخم‌ها در سفر و نبرد (+۳۸ سلامت)."
	},
	"MAT-REFINED-BRONZE": {
		"id": "MAT-REFINED-BRONZE",
		"name_fa": "برنز تصفیه‌شده",
		"name_en": "Refined Bronze Alloy",
		"slot": "material",
		"rarity": "UNCOMMON",
		"era": "~480 BCE [FACT]",
		"material_fa": "آلیاژ مس و قلع تصفیه‌شده",
		"weight": 1.1,
		"base_price": 24,
		"icon": "res://assets/ui/ui_crafting_ast_b1_360.png",
		"desc_fa": "آلیاژ برنز با خلوص بالا؛ کلید مرمت میدانی، یراق زاگرس و تقویت سلاح."
	},
	"MAT-RAW-CLAY": {
		"id": "MAT-RAW-CLAY",
		"name_fa": "خاک رس خام پارس",
		"name_en": "Raw Persis River Clay",
		"slot": "material",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"material_fa": "رس رودخانه‌ای پارس",
		"weight": 1.2,
		"base_price": 6,
		"icon": "res://assets/ui/ico_map_trade_ast_b1_261.png",
		"desc_fa": "ماده خام سفالگری و ساخت لوح‌های گلی؛ در کارگاه پارس به لوح آماده تبدیل می‌شود."
	},
	"MAT-RAW-HIDE": {
		"id": "MAT-RAW-HIDE",
		"name_fa": "پوست خام دامی",
		"name_en": "Untreated Animal Hide",
		"slot": "material",
		"rarity": "COMMON",
		"era": "~500 BCE [FACT]",
		"material_fa": "پوست دباغی‌نشده",
		"weight": 1.0,
		"base_price": 7,
		"icon": "res://assets/ui/ico_map_trade_ast_b1_261.png",
		"desc_fa": "پوست خام کاروانی؛ پس از دباغی به تسمه چرمی مقاوم تبدیل می‌شود."
	},
	"MAT-PREPARED-TIMBER": {
		"id": "MAT-PREPARED-TIMBER",
		"name_fa": "چوب تراش‌خورده زاگرس",
		"name_en": "Prepared Zagros Timber",
		"slot": "material",
		"rarity": "COMMON",
		"era": "~480 BCE [FACT]",
		"material_fa": "چوب بلوط و زبان‌گنجشک",
		"weight": 1.5,
		"base_price": 11,
		"icon": "res://assets/ui/ico_map_trade_ast_b1_261.png",
		"desc_fa": "چوب خشک‌شده برای دسته نیزه، تعمیر ارابه‌های کاروانی و سازه‌های مرزی."
	},
	"TRD-PERSIS-CERAMIC": {
		"id": "TRD-PERSIS-CERAMIC",
		"name_fa": "ظرف سفالی لعاب‌دار پارس",
		"name_en": "Glazed Persis Ceramic Vessel",
		"slot": "trade_good",
		"rarity": "UNCOMMON",
		"era": "~490 BCE [FACT]",
		"material_fa": "سفال پخته با لعاب معدنی",
		"weight": 1.4,
		"base_price": 28,
		"icon": "res://assets/ui/ui_trade_ast_b1_361.png",
		"desc_fa": "کالای بازرگانی شاخص پارس؛ در راه شاهی و دربار با سود بالا به فروش می‌رسد."
	},
	"TRD-CARAVAN-PROVISIONS": {
		"id": "TRD-CARAVAN-PROVISIONS",
		"name_fa": "بسته توشه و جیره کاروانی",
		"name_en": "Sealed Caravan Provision Pack",
		"slot": "trade_good",
		"rarity": "UNCOMMON",
		"era": "~480 BCE [FACT]",
		"material_fa": "غلات خشک، خرما و مشکیزه چرمی",
		"weight": 1.6,
		"base_price": 30,
		"icon": "res://assets/ui/ui_trade_ast_b1_361.png",
		"desc_fa": "تدارکات استاندارد سفرهای طولانی؛ در ویرانه بی‌نام، گردنه سرخ و مرز غرب بسیار پرمتقاضی است."
	},
	"TRD-ZAGROS-COPPER-WARE": {
		"id": "TRD-ZAGROS-COPPER-WARE",
		"name_fa": "ظرف و یراق برنزی زاگرس",
		"name_en": "Zagros Bronze-Crafted Ware",
		"slot": "trade_good",
		"rarity": "RARE",
		"era": "~460 BCE [PLAUSIBLE]",
		"material_fa": "برنز چکش‌کاری‌شده",
		"weight": 1.8,
		"base_price": 42,
		"icon": "res://assets/ui/ui_trade_ast_b1_361.png",
		"desc_fa": "ساخته صنعتگران کوهستان؛ در پارس و تالارهای دربار شاهی ارزش بازرگانی بالایی دارد."
	},
	"TRD-ROYAL-SILK-SCROLL": {
		"id": "TRD-ROYAL-SILK-SCROLL",
		"name_fa": "طومار ممهور دیوانی",
		"name_en": "Sealed Royal Chancellery Scroll",
		"slot": "trade_good",
		"rarity": "RARE",
		"era": "~450 BCE [PLAUSIBLE]",
		"material_fa": "کتان اعلا، چرم و مُهر گلی",
		"weight": 0.6,
		"base_price": 38,
		"icon": "res://assets/ui/ui_trade_ast_b1_361.png",
		"desc_fa": "طومار رسمی دیوان شاهی؛ در ایستگاه‌های راه شاهی و مرزها تقاضای بالایی دارد."
	},
}

const SELL_VALUES := {
	"EQP-WPN-AKINAKES": 15,
	"EQP-WPN-ROYAL-SPEAR": 32,
	"EQP-WPN-FRONTIER-PIKE": 52,
	"EQP-WPN-RECURVE-SLING": 22,
	"EQP-ARM-LINEN-CUIRASS": 18,
	"EQP-ARM-TRAVEL-CLOAK": 26,
	"EQP-ARM-BRONZE-SCALE": 38,
	"EQP-ARM-FRONTIER-SCALE": 60,
	"EQP-SHD-WICKER-SPARA": 16,
	"EQP-SHD-BRONZE-BUCKLER": 36,
	"EQP-ACC-TRAVELER-CLASP": 24,
	"EQP-ACC-SMITH-KIT": 31,
	"CON-DATE-BREAD": 6,
	"CON-HERB-INFUSION": 12,
	"CON-FRONTIER-SALVE": 18,
	"CON-REPAIR-KIT": 11,
	"MAT-BRONZE-INGOT": 7,
	"MAT-IRON-ORE": 10,
	"MAT-LINEN-CLOTH": 5,
	"MAT-LEATHER-STRAP": 6,
	"MAT-MOUNTAIN-HERB": 5,
	"MAT-POMEGRANATE-OIL": 7,
	"MAT-CLAY-TABLET": 5,
	"MAT-ASH-RESIN": 13,
	"LOOT-ASH-SHARD": 18,
	"LOOT-BANDIT-TOKEN": 14,
	"LOOT-RAIDER-INSIGNIA": 26,
	"CON-HERB-POULTICE": 10,
	"MAT-REFINED-BRONZE": 14,
	"MAT-RAW-CLAY": 3,
	"MAT-RAW-HIDE": 4,
	"MAT-PREPARED-TIMBER": 6,
	"TRD-PERSIS-CERAMIC": 19,
	"TRD-CARAVAN-PROVISIONS": 21,
	"TRD-ZAGROS-COPPER-WARE": 29,
	"TRD-ROYAL-SILK-SCROLL": 26,
}

const REGIONAL_STOCK := {
	"persis": ["EQP-WPN-AKINAKES", "EQP-ARM-LINEN-CUIRASS", "EQP-SHD-WICKER-SPARA", "CON-DATE-BREAD", "CON-REPAIR-KIT", "MAT-LINEN-CLOTH", "MAT-CLAY-TABLET"],
	"royal_road": ["EQP-WPN-RECURVE-SLING", "EQP-WPN-ROYAL-SPEAR", "EQP-ARM-TRAVEL-CLOAK", "EQP-ACC-TRAVELER-CLASP", "CON-HERB-INFUSION", "CON-REPAIR-KIT", "MAT-LEATHER-STRAP", "MAT-POMEGRANATE-OIL"],
	"nameless_ruin": ["EQP-ARM-BRONZE-SCALE", "CON-HERB-INFUSION", "CON-REPAIR-KIT", "MAT-ASH-RESIN", "MAT-BRONZE-INGOT"],
	"royal_court": ["EQP-WPN-ROYAL-SPEAR", "EQP-SHD-BRONZE-BUCKLER", "EQP-ACC-SMITH-KIT", "CON-HERB-INFUSION", "MAT-BRONZE-INGOT", "MAT-CLAY-TABLET"],
	"red_pass": ["EQP-WPN-FRONTIER-PIKE", "EQP-ARM-FRONTIER-SCALE", "EQP-SHD-BRONZE-BUCKLER", "CON-FRONTIER-SALVE", "CON-REPAIR-KIT", "MAT-IRON-ORE", "MAT-MOUNTAIN-HERB"],
	"west_watchpost": ["EQP-WPN-FRONTIER-PIKE", "EQP-ARM-BRONZE-SCALE", "EQP-ACC-TRAVELER-CLASP", "CON-FRONTIER-SALVE", "CON-REPAIR-KIT", "MAT-IRON-ORE", "MAT-LEATHER-STRAP"],
	"crown_in_dust": ["EQP-WPN-FRONTIER-PIKE", "EQP-ARM-FRONTIER-SCALE", "CON-FRONTIER-SALVE", "CON-REPAIR-KIT", "MAT-ASH-RESIN"],
}


static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})


static func is_unique_narrative_artifact(item_id: String) -> bool:
	if item_id.begins_with("ITM-FIC-"):
		return true
	var info := get_item(item_id)
	return bool(info.get("unique_artifact", false))


static func get_merchant_stock_ids() -> Array[String]:
	return [
		"EQP-WPN-AKINAKES",
		"EQP-WPN-RECURVE-SLING",
		"EQP-WPN-ROYAL-SPEAR",
		"EQP-WPN-FRONTIER-PIKE",
		"EQP-ARM-LINEN-CUIRASS",
		"EQP-ARM-TRAVEL-CLOAK",
		"EQP-ARM-BRONZE-SCALE",
		"EQP-ARM-FRONTIER-SCALE",
		"EQP-SHD-WICKER-SPARA",
		"EQP-SHD-BRONZE-BUCKLER",
		"EQP-ACC-TRAVELER-CLASP",
		"EQP-ACC-SMITH-KIT",
		"CON-DATE-BREAD",
		"CON-HERB-INFUSION",
		"CON-FRONTIER-SALVE",
		"CON-REPAIR-KIT",
	]


static func get_regional_stock_ids(region_key: String) -> Array[String]:
	var out: Array[String] = []
	var src: Array = REGIONAL_STOCK.get(region_key, REGIONAL_STOCK["royal_road"])
	for id_v in src:
		out.append(str(id_v))
	return out


static func get_buy_price(item_id: String, trade_rep: int, region_key: String = "royal_road") -> int:
	var item := get_item(item_id)
	if item.is_empty():
		return 999
	var base := float(item.get("base_price", 20))
	var rep_mod := clampf(1.0 - (float(trade_rep) * 0.004), 0.78, 1.24)
	var reg_mod := 1.0
	if Engine.get_main_loop() != null:
		var root := (Engine.get_main_loop() as SceneTree).root
		if root != null and root.has_node("SSNEWorldSim"):
			reg_mod = float(root.get_node("SSNEWorldSim").call("get_region_price_multiplier", region_key, item_id))
	var perk_mod := SSNEFactionSimulation.get_trade_price_modifier()
	return maxi(1, int(roundf(base * rep_mod * reg_mod * perk_mod)))


static func get_sell_price(item_id: String, trade_rep: int, region_key: String = "royal_road") -> int:
	if is_unique_narrative_artifact(item_id):
		return 0
	var base := float(SELL_VALUES.get(item_id, 8))
	var rep_mod := clampf(1.0 + (float(trade_rep) * 0.003), 0.85, 1.28)
	var reg_mod := 1.0
	if Engine.get_main_loop() != null:
		var root := (Engine.get_main_loop() as SceneTree).root
		if root != null and root.has_node("SSNEWorldSim"):
			reg_mod = float(root.get_node("SSNEWorldSim").call("get_region_price_multiplier", region_key, item_id))
	return maxi(1, int(roundf(base * rep_mod * clampf(reg_mod, 0.85, 1.30))))


static func format_item_comparison_fa(candidate_id: String, current_id: String) -> String:
	var c := get_item(candidate_id)
	if c.is_empty():
		return ""
	var cur := get_item(current_id) if current_id != "" else {}
	var dm := int(c.get("melee_bonus", 0)) - int(cur.get("melee_bonus", 0))
	var dr := int(c.get("ranged_bonus", 0)) - int(cur.get("ranged_bonus", 0))
	var dh := int(c.get("hp_bonus", 0)) - int(cur.get("hp_bonus", 0))
	var dd := int(c.get("defense_bonus", 0)) - int(cur.get("defense_bonus", 0))
	var parts := PackedStringArray()
	if dm != 0:
		parts.append("نزدیک %+d" % dm)
	if dr != 0:
		parts.append("دوربرد %+d" % dr)
	if dh != 0:
		parts.append("سلامت %+d" % dh)
	if dd != 0:
		parts.append("دفاع %+d" % dd)
	if parts.is_empty():
		return "برابر با تجهیز فعلی"
	return " | ".join(parts)


static func get_m19_buy_price(item_id: String, trade_rep: int, region_key: String, region_econ: Dictionary, shortage_resolved: bool = false) -> int:
	var base_buy: int = get_buy_price(item_id, trade_rep, region_key)
	var mod: float = 1.0
	var prod: Array = region_econ.get("produces", []) as Array
	var dem: Array = region_econ.get("demands", []) as Array
	if prod.has(item_id):
		mod *= 0.84
	elif dem.has(item_id):
		mod *= 1.22
	if not shortage_resolved and str(region_econ.get("initial_shortage", "")) == item_id:
		mod *= 1.12
	return maxi(2, int(roundf(float(base_buy) * mod)))


static func get_m19_sell_price(item_id: String, trade_rep: int, region_key: String, region_econ: Dictionary, shortage_resolved: bool = false) -> int:
	if is_unique_narrative_artifact(item_id):
		return 0
	var base_sell: int = get_sell_price(item_id, trade_rep, region_key)
	var mod: float = 1.0
	var prod: Array = region_econ.get("produces", []) as Array
	var dem: Array = region_econ.get("demands", []) as Array
	if prod.has(item_id):
		mod *= 0.82
	elif dem.has(item_id):
		mod *= 1.24
	if not shortage_resolved and str(region_econ.get("initial_shortage", "")) == item_id:
		mod *= 1.12
	var raw_sell: int = maxi(1, int(roundf(float(base_sell) * mod)))
	# Anti-arbitrage invariant: selling in the same region can NEVER exceed 78% of buy price
	var buy_cap: int = maxi(1, int(floorf(float(get_m19_buy_price(item_id, trade_rep, region_key, region_econ, shortage_resolved)) * 0.78)))
	return mini(raw_sell, buy_cap)


static func get_regional_price_tag_fa(item_id: String, region_econ: Dictionary, shortage_resolved: bool = false) -> String:
	if not shortage_resolved and str(region_econ.get("initial_shortage", "")) == item_id:
		return "کمبود بحرانی (گران)"
	var prod: Array = region_econ.get("produces", []) as Array
	var dem: Array = region_econ.get("demands", []) as Array
	if prod.has(item_id):
		return "مازاد محلی (ارزان)"
	if dem.has(item_id):
		return "پرمتقاضی (سود بالا)"
	return "قیمت متعادل"
