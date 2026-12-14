class_name SSNECraftingService
extends RefCounted
## M6 Historical Crafting, Professions & Equipment Repair System.
## 3 Focused Professions (Smithing, Herbalism, Scribe/Caravan), 8 Regional Materials, 12 Meaningful Recipes.

const PROFESSIONS := {
	"PROF-SMITH": {
		"name_fa": "آهنگری و زره",
		"icon": "res://assets/items/eq_smith_tools_ast_b1_090.png",
		"desc_fa": "ساخت و مرمت سلاح‌های برنزی-آهنی، سپر و کیت نگهداری."
	},
	"PROF-HERBAL": {
		"name_fa": "داروسازی و توشه",
		"icon": "res://assets/items/eq_agri_tools_ast_b1_089.png",
		"desc_fa": "تهیه دم‌نوش‌های کوهی، مرهم‌های رزمی و توشه راه."
	},
	"PROF-SCRIBE": {
		"name_fa": "کاروان و دبیرخانه",
		"icon": "res://assets/items/eq_pottery_tools_ast_b1_091.png",
		"desc_fa": "تولید ردای سفر، سگک کاروانی و ابزارهای مأموریت."
	},
}

const RECIPES := [
	{
		"id": "RCP-REPAIR-KIT",
		"name_fa": "کیت مرمت برنز و چرم",
		"profession": "PROF-SMITH",
		"min_rank": 1,
		"output_id": "CON-REPAIR-KIT",
		"output_qty": 1,
		"inputs": {"MAT-BRONZE-INGOT": 1, "MAT-LEATHER-STRAP": 1},
		"xp": 22,
	},
	{
		"id": "RCP-WICKER-SPARA",
		"name_fa": "سپر اسپارا (نی و چرم)",
		"profession": "PROF-SMITH",
		"min_rank": 1,
		"output_id": "EQP-SHD-WICKER-SPARA",
		"output_qty": 1,
		"inputs": {"MAT-LEATHER-STRAP": 2, "MAT-LINEN-CLOTH": 1},
		"xp": 30,
	},
	{
		"id": "RCP-AKINAKES",
		"name_fa": "آکیناکس برنزی کاروان",
		"profession": "PROF-SMITH",
		"min_rank": 1,
		"output_id": "EQP-WPN-AKINAKES",
		"output_qty": 1,
		"inputs": {"MAT-BRONZE-INGOT": 2, "MAT-LEATHER-STRAP": 1},
		"xp": 32,
	},
	{
		"id": "RCP-BRONZE-BUCKLER",
		"name_fa": "سپر برنزی دژبان پارس",
		"profession": "PROF-SMITH",
		"min_rank": 2,
		"output_id": "EQP-SHD-BRONZE-BUCKLER",
		"output_qty": 1,
		"inputs": {"MAT-BRONZE-INGOT": 3, "MAT-LEATHER-STRAP": 2},
		"xp": 48,
	},
	{
		"id": "RCP-SMITH-KIT",
		"name_fa": "ابزارآلات آهنگری سیار",
		"profession": "PROF-SMITH",
		"min_rank": 2,
		"output_id": "EQP-ACC-SMITH-KIT",
		"output_qty": 1,
		"inputs": {"MAT-IRON-ORE": 2, "MAT-BRONZE-INGOT": 1, "MAT-LEATHER-STRAP": 1},
		"xp": 55,
	},
	{
		"id": "RCP-FRONTIER-PIKE",
		"name_fa": "نیزه سنگین دژ گذرگاه سرخ",
		"profession": "PROF-SMITH",
		"min_rank": 3,
		"output_id": "EQP-WPN-FRONTIER-PIKE",
		"output_qty": 1,
		"inputs": {"MAT-IRON-ORE": 3, "MAT-BRONZE-INGOT": 2, "MAT-LEATHER-STRAP": 2},
		"xp": 75,
	},
	{
		"id": "RCP-DATE-BREAD",
		"name_fa": "نان جو و خرمای کاروان (×۲)",
		"profession": "PROF-HERBAL",
		"min_rank": 1,
		"output_id": "CON-DATE-BREAD",
		"output_qty": 2,
		"inputs": {"MAT-MOUNTAIN-HERB": 1, "MAT-POMEGRANATE-OIL": 1},
		"xp": 20,
	},
	{
		"id": "RCP-HERB-INFUSION",
		"name_fa": "دم‌نوش آویشن و انار کوهی",
		"profession": "PROF-HERBAL",
		"min_rank": 1,
		"output_id": "CON-HERB-INFUSION",
		"output_qty": 1,
		"inputs": {"MAT-MOUNTAIN-HERB": 2, "MAT-POMEGRANATE-OIL": 1},
		"xp": 28,
	},
	{
		"id": "RCP-FRONTIER-SALVE",
		"name_fa": "مرهم زخم دژبانان مرزی",
		"profession": "PROF-HERBAL",
		"min_rank": 2,
		"output_id": "CON-FRONTIER-SALVE",
		"output_qty": 1,
		"inputs": {"MAT-MOUNTAIN-HERB": 2, "MAT-POMEGRANATE-OIL": 1, "MAT-ASH-RESIN": 1},
		"xp": 50,
	},
	{
		"id": "RCP-LINEN-CUIRASS",
		"name_fa": "زره کتانی چندلایه پارس",
		"profession": "PROF-SCRIBE",
		"min_rank": 1,
		"output_id": "EQP-ARM-LINEN-CUIRASS",
		"output_qty": 1,
		"inputs": {"MAT-LINEN-CLOTH": 3, "MAT-LEATHER-STRAP": 1},
		"xp": 32,
	},
	{
		"id": "RCP-TRAVEL-CLOAK",
		"name_fa": "ردای سفر راه شاهی",
		"profession": "PROF-SCRIBE",
		"min_rank": 1,
		"output_id": "EQP-ARM-TRAVEL-CLOAK",
		"output_qty": 1,
		"inputs": {"MAT-LINEN-CLOTH": 3, "MAT-LEATHER-STRAP": 2},
		"xp": 40,
	},
	{
		"id": "RCP-TRAVELER-CLASP",
		"name_fa": "سگک برنزی کاروانسرا",
		"profession": "PROF-SCRIBE",
		"min_rank": 2,
		"output_id": "EQP-ACC-TRAVELER-CLASP",
		"output_qty": 1,
		"inputs": {"MAT-BRONZE-INGOT": 2, "MAT-CLAY-TABLET": 1},
		"xp": 45,
	},
	# --- M19 PRODUCTION CHAINS & REGIONAL TRADE GOODS ---
	{
		"id": "RCP-CLAY-PREP",
		"name_fa": "عمل‌آوری لوح گلی آماده (×۲)",
		"profession": "PROF-SCRIBE",
		"min_rank": 1,
		"output_id": "MAT-CLAY-TABLET",
		"output_qty": 2,
		"inputs": {"MAT-RAW-CLAY": 2},
		"xp": 18,
	},
	{
		"id": "RCP-PERSIS-CERAMIC",
		"name_fa": "ظرف سفالی لعاب‌دار پارس",
		"profession": "PROF-SCRIBE",
		"min_rank": 1,
		"output_id": "TRD-PERSIS-CERAMIC",
		"output_qty": 1,
		"inputs": {"MAT-CLAY-TABLET": 2, "MAT-POMEGRANATE-OIL": 1},
		"xp": 34,
	},
	{
		"id": "RCP-HIDE-TREAT",
		"name_fa": "دباغی تسمه چرمی مقاوم (×۲)",
		"profession": "PROF-SMITH",
		"min_rank": 1,
		"output_id": "MAT-LEATHER-STRAP",
		"output_qty": 2,
		"inputs": {"MAT-RAW-HIDE": 2},
		"xp": 18,
	},
	{
		"id": "RCP-REFINED-BRONZE",
		"name_fa": "گداز و تصفیه برنز مرغوب",
		"profession": "PROF-SMITH",
		"min_rank": 1,
		"output_id": "MAT-REFINED-BRONZE",
		"output_qty": 1,
		"inputs": {"MAT-BRONZE-INGOT": 1, "MAT-IRON-ORE": 1},
		"xp": 32,
	},
	{
		"id": "RCP-ZAGROS-WARE",
		"name_fa": "ظرف و یراق برنزی زاگرس",
		"profession": "PROF-SMITH",
		"min_rank": 1,
		"output_id": "TRD-ZAGROS-COPPER-WARE",
		"output_qty": 1,
		"inputs": {"MAT-REFINED-BRONZE": 1, "MAT-PREPARED-TIMBER": 1},
		"xp": 44,
	},
	{
		"id": "RCP-ROYAL-SCROLL",
		"name_fa": "طومار ممهور دیوانی",
		"profession": "PROF-SCRIBE",
		"min_rank": 1,
		"output_id": "TRD-ROYAL-SILK-SCROLL",
		"output_qty": 1,
		"inputs": {"MAT-LINEN-CLOTH": 2, "MAT-CLAY-TABLET": 1},
		"xp": 38,
	},
	{
		"id": "RCP-CARAVAN-PROVISIONS",
		"name_fa": "بسته توشه و جیره کاروانی",
		"profession": "PROF-HERBAL",
		"min_rank": 1,
		"output_id": "TRD-CARAVAN-PROVISIONS",
		"output_qty": 1,
		"inputs": {"MAT-LEATHER-STRAP": 1, "MAT-MOUNTAIN-HERB": 1, "MAT-POMEGRANATE-OIL": 1},
		"xp": 36,
	},
	{
		"id": "RCP-HERB-POULTICE",
		"name_fa": "ضماد گیاهی صحرایی (×۲)",
		"profession": "PROF-HERBAL",
		"min_rank": 1,
		"output_id": "CON-HERB-POULTICE",
		"output_qty": 2,
		"inputs": {"MAT-MOUNTAIN-HERB": 1, "MAT-LINEN-CLOTH": 1},
		"xp": 24,
	},
]


static func get_recipe(recipe_id: String) -> Dictionary:
	for r in RECIPES:
		if str(r["id"]) == recipe_id:
			return r
	return {}


static func can_craft(recipe_id: String) -> Dictionary:
	var r := get_recipe(recipe_id)
	if r.is_empty():
		return {"ok": false, "reason_fa": "دستور ساخت یافت نشد."}
	var prof := str(r["profession"])
	var rank := SSNEPlayerState.get_profession_rank(prof)
	if rank < int(r["min_rank"]):
		return {"ok": false, "reason_fa": "نیازمند رتبه %d در %s" % [int(r["min_rank"]), str(PROFESSIONS[prof]["name_fa"])]}
	var inputs: Dictionary = r["inputs"]
	for mat_id in inputs.keys():
		var need := int(inputs[mat_id])
		var have := int(SSNEPlayerState.inventory.get(mat_id, 0))
		if have < need:
			var mname := str(SSNEMerchantCatalog.get_item(mat_id).get("name_fa", mat_id))
			return {"ok": false, "reason_fa": "کمبود %s (%d/%d)" % [mname, have, need]}
	return {"ok": true, "reason_fa": "آماده ساخت"}


static func craft_recipe(recipe_id: String) -> Dictionary:
	var chk := can_craft(recipe_id)
	if not bool(chk["ok"]):
		return chk
	var r := get_recipe(recipe_id)
	var inputs: Dictionary = r["inputs"]
	for mat_id in inputs.keys():
		SSNEPlayerState.remove_item(mat_id, int(inputs[mat_id]))
	var out_id := str(r["output_id"])
	var qty := int(r["output_qty"])
	# Insight + Scholar specialization chance for bonus consumable output
	var bonus := 0
	var out_info := SSNEMerchantCatalog.get_item(out_id)
	if str(out_info.get("slot", "")) == "consumable":
		var chance := float(SSNEPlayerState.attributes.get("insight", 5)) * 0.03
		if SSNEPlayerState.specialization == "SPEC-SCHOLAR":
			chance += 0.15
		if randf() < chance:
			bonus = 1
	SSNEPlayerState.add_item(out_id, qty + bonus)
	SSNEPlayerState.add_profession_xp(str(r["profession"]), int(r["xp"]))
	SSNEPlayerState.add_xp(int(roundf(float(r["xp"]) * 0.5)))
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp")
	var msg := "ساخته شد: %s (×%d)" % [str(out_info.get("name_fa", out_id)), qty + bonus]
	if bonus > 0:
		msg += " [+۱ کیفیت برتر]"
	return {"ok": true, "reason_fa": msg}


# ==============================================================================
# M14 — BOUNDED EQUIPMENT IMPROVEMENT / REINFORCEMENT (+1 TO +3)
# ==============================================================================

const IMPROVEMENT_TIERS := {
	1: {
		"tier": 1,
		"title_fa": "+۱ آبدیده",
		"profession": "PROF-SMITH",
		"min_rank": 1,
		"siglos_cost": 15,
		"inputs": {"MAT-BRONZE-INGOT": 1, "MAT-LEATHER-STRAP": 1},
		"xp": 35,
	},
	2: {
		"tier": 2,
		"title_fa": "+۲ استادکار",
		"profession": "PROF-SMITH",
		"min_rank": 2,
		"siglos_cost": 35,
		"inputs": {"MAT-BRONZE-INGOT": 2, "MAT-IRON-ORE": 1},
		"xp": 55,
	},
	3: {
		"tier": 3,
		"title_fa": "+۳ مُهرشاهی",
		"profession": "PROF-SMITH",
		"min_rank": 3,
		"siglos_cost": 65,
		"inputs": {"MAT-IRON-ORE": 2, "MAT-ASH-RESIN": 1, "MAT-BRONZE-INGOT": 2},
		"xp": 85,
	},
}


static func can_improve_equipment(item_id: String) -> Dictionary:
	if item_id == "" or not SSNEPlayerState.has_item(item_id):
		return {"ok": false, "reason_fa": "تجهیز انتخاب‌شده در کوله‌پشتی نیست."}
	var info := SSNEMerchantCatalog.get_item(item_id)
	var slot := str(info.get("slot", ""))
	if slot not in ["weapon", "armor", "shield"]:
		return {"ok": false, "reason_fa": "فقط سلاح، زره و سپر قابل تقویت هستند."}
	var cur_tier := SSNEPlayerState.get_item_improvement_level(item_id)
	if cur_tier >= 3:
		return {"ok": false, "reason_fa": "این تجهیز به بیشینه تقویت (+۳) رسیده است."}
	var next_tier := cur_tier + 1
	var spec: Dictionary = IMPROVEMENT_TIERS[next_tier]
	var prof := str(spec["profession"])
	if SSNEPlayerState.get_profession_rank(prof) < int(spec["min_rank"]):
		return {"ok": false, "reason_fa": "نیازمند رتبه %d در آهنگری و زره." % int(spec["min_rank"])}
	var cost_sig := int(spec["siglos_cost"])
	if SSNEPlayerState.siglos < cost_sig:
		return {"ok": false, "reason_fa": "نیازمند %d سیگلوس." % cost_sig}
	var inputs: Dictionary = spec["inputs"]
	for mat_id in inputs.keys():
		var need := int(inputs[mat_id])
		var have := int(SSNEPlayerState.inventory.get(mat_id, 0))
		if have < need:
			var mname := str(SSNEMerchantCatalog.get_item(mat_id).get("name_fa", mat_id))
			return {"ok": false, "reason_fa": "کمبود %s (%d/%d)" % [mname, have, need]}
	return {"ok": true, "next_tier": next_tier, "spec": spec, "reason_fa": "آماده تقویت به %s" % str(spec["title_fa"])}


static func improve_equipment(item_id: String) -> Dictionary:
	var chk := can_improve_equipment(item_id)
	if not bool(chk.get("ok", false)):
		return chk
	var next_tier := int(chk["next_tier"])
	var spec: Dictionary = chk["spec"]
	var inputs: Dictionary = spec["inputs"]
	for mat_id in inputs.keys():
		SSNEPlayerState.remove_item(mat_id, int(inputs[mat_id]))
	SSNEPlayerState.add_siglos(-int(spec["siglos_cost"]))
	SSNEPlayerState.set_item_improvement_level(item_id, next_tier)
	SSNEPlayerState.add_profession_xp(str(spec["profession"]), int(spec["xp"]))
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp")
	var item_name := str(SSNEMerchantCatalog.get_item(item_id).get("name_fa", item_id))
	return {
		"ok": true,
		"next_tier": next_tier,
		"reason_fa": "%s با موفقیت به %s تقویت شد!" % [item_name, str(spec["title_fa"])],
	}


static func craft_recipe_with_quality(recipe_id: String, use_masterwork_mat: bool = false) -> Dictionary:
	if not use_masterwork_mat:
		return craft_recipe(recipe_id)
	var chk: Dictionary = can_craft(recipe_id)
	if not bool(chk.get("ok", false)):
		return chk
	if int(SSNEPlayerState.inventory.get("MAT-ASH-RESIN", 0)) < 1:
		return {"ok": false, "reason_fa": "برای ساخت کیفیت استادکار به ۱ عدد صمغ خاکستر نیاز است."}
	var res: Dictionary = craft_recipe(recipe_id)
	if not bool(res.get("ok", false)):
		return res
	SSNEPlayerState.remove_item("MAT-ASH-RESIN", 1)
	var r: Dictionary = get_recipe(recipe_id)
	var out_id: String = str(r.get("output_id", ""))
	var out_info: Dictionary = SSNEMerchantCatalog.get_item(out_id)
	var slot: String = str(out_info.get("slot", ""))
	if slot in ["consumable", "trade_good", "material"]:
		SSNEPlayerState.add_item(out_id, 1)
		SSNEPlayerState.add_xp(18)
		res["reason_fa"] = str(res.get("reason_fa", "")) + " ★ استادکار (+۱ محصول اضافه)"
	else:
		SSNEPlayerState.repair_all_equipped(20)
		SSNEPlayerState.add_xp(25)
		res["reason_fa"] = str(res.get("reason_fa", "")) + " ★ کیفیت استادکار (+۲۰٪ دوام و تجربه)"
	return res
