class_name SSNEFactionSimulation
extends RefCounted
## Seven-Faction Reputation, Alliance/Hostility Matrix & Gameplay Consequences (M3–M6).
## Covers all 7 canonical Book I factions with real trade, repair, access, intel & side-quest consequences.

const FACTION_META := {
	"FACTION-ROYAL": {
		"name_fa": "نهادهای شاهی و مأموران شاهنشاهی",
		"rival": "FACTION-LOCAL",
		"ally": "FACTION-TRADE",
		"perk_fa": "دسترسی به زرادخانه مرزی و اسناد دیوان شاهی",
	},
	"FACTION-LOCAL": {
		"name_fa": "خاندان‌های محلی پارس",
		"rival": "FACTION-ROYAL",
		"ally": "FACTION-NOMAD",
		"perk_fa": "تخفیف مرمت در کارگاه‌های پارس و پشتیبانی آبادی",
	},
	"FACTION-TRADE": {
		"name_fa": "بازرگانان و شبکه‌های کاروانی",
		"rival": "",
		"ally": "FACTION-ROYAL",
		"perk_fa": "کاهش قیمت خرید، افزایش قیمت فروش و سهمیه بیشتر کاروان",
	},
	"FACTION-ARCHIVE": {
		"name_fa": "کاتبان، بایگانان و پژوهشگران",
		"rival": "",
		"ally": "FACTION-VEIL",
		"perk_fa": "رمزگشایی معماهای بایگانی و افزایش XP کشفیات",
	},
	"FACTION-VEIL": {
		"name_fa": "گروه پرده (مرتبط با هفت مهر)",
		"rival": "FACTION-ROYAL",
		"ally": "FACTION-ARCHIVE",
		"perk_fa": "نشانه‌های پنهان ویرانه و تقویت مهارت‌های مُهر",
	},
	"FACTION-NOMAD": {
		"name_fa": "جوامع کوچ‌رو و دیده‌بانان مرزی",
		"rival": "",
		"ally": "FACTION-LOCAL",
		"perk_fa": "اطلاعات کمین مرزی و دسترسی به زره دژبانان گذرگاه سرخ",
	},
	"FACTION-PLAYER": {
		"name_fa": "هم‌پیمانان و انجمن مسافر",
		"rival": "",
		"ally": "",
		"perk_fa": "افزایش تاب‌آوری در نبردهای پایانی و همبستگی همراهان",
	},
}


static func get_standing_label_fa(score: int) -> String:
	if score >= 35:
		return "متحد"
	if score >= 15:
		return "دوست"
	if score >= -10:
		return "بی‌طرف"
	if score >= -35:
		return "مظنون"
	return "متخاصم"


static func apply_diplomatic_shift(primary_faction: String, delta: int) -> Array[String]:
	var notes: Array[String] = []
	var eff_delta := delta
	if delta > 0 and SSNEPlayerState.specialization == "SPEC-SCHOLAR":
		eff_delta = int(ceilf(float(delta) * 1.15))
	SSNEPlayerState.change_reputation(primary_faction, eff_delta)
	var meta: Dictionary = FACTION_META.get(primary_faction, {})
	notes.append("%s: %+d" % [str(meta.get("name_fa", primary_faction)), eff_delta])

	var rival := str(meta.get("rival", ""))
	if rival != "" and abs(eff_delta) >= 10:
		var rival_delta := int(-roundf(float(eff_delta) * 0.35))
		if rival_delta != 0:
			SSNEPlayerState.change_reputation(rival, rival_delta)
			var rmeta: Dictionary = FACTION_META.get(rival, {})
			notes.append("%s: %+d" % [str(rmeta.get("name_fa", rival)), rival_delta])

	var ally := str(meta.get("ally", ""))
	if ally != "" and eff_delta >= 15:
		var ally_delta := int(roundf(float(eff_delta) * 0.25))
		if ally_delta > 0:
			SSNEPlayerState.change_reputation(ally, ally_delta)
			var ameta: Dictionary = FACTION_META.get(ally, {})
			notes.append("%s: %+d" % [str(ameta.get("name_fa", ally)), ally_delta])
	return notes


static func get_trade_price_modifier() -> float:
	var trade_rep := int(SSNEPlayerState.faction_rep.get("FACTION-TRADE", 0))
	var mod := 1.0
	if trade_rep >= 35:
		mod *= 0.88
	elif trade_rep >= 15:
		mod *= 0.94
	elif trade_rep <= -35:
		mod *= 1.25
	if SSNEPlayerState.specialization == "SPEC-SCHOLAR":
		mod *= 0.92
	if SSNEPlayerState.is_status_active("INSPIRED"):
		mod *= 0.90
	return clampf(mod, 0.72, 1.35)


static func get_repair_cost(missing_durability: int) -> int:
	if missing_durability <= 0:
		return 0
	var base := maxi(4, int(ceilf(float(missing_durability) * 0.28)))
	var local_rep := int(SSNEPlayerState.faction_rep.get("FACTION-LOCAL", 0))
	if local_rep >= 35:
		base = int(roundf(float(base) * 0.65))
	elif local_rep >= 15:
		base = int(roundf(float(base) * 0.82))
	return maxi(2, base)


static func can_access_faction_item(item_info: Dictionary) -> Dictionary:
	if not item_info.has("faction_req"):
		return {"ok": true, "reason_fa": ""}
	var req: Dictionary = item_info["faction_req"]
	var fid := str(req.get("id", ""))
	var min_val := int(req.get("min", 0))
	var cur := int(SSNEPlayerState.faction_rep.get(fid, 0))
	if cur >= min_val:
		return {"ok": true, "reason_fa": ""}
	var fname := str(FACTION_META.get(fid, {}).get("name_fa", fid))
	return {"ok": false, "reason_fa": "نیازمند اعتبار %d نزد %s (فعلی: %d)" % [min_val, fname, cur]}


static func has_royal_archive_clearance() -> bool:
	return int(SSNEPlayerState.faction_rep.get("FACTION-ROYAL", 0)) >= 15 or int(SSNEPlayerState.faction_rep.get("FACTION-ARCHIVE", 0)) >= 20


static func has_nomad_scout_intel() -> bool:
	return int(SSNEPlayerState.faction_rep.get("FACTION-NOMAD", 0)) >= 10 or int(SSNEPlayerState.faction_rep.get("FACTION-LOCAL", 0)) >= 20


static func format_factions_report_fa() -> PackedStringArray:
	var out := PackedStringArray()
	for fid in FACTION_META.keys():
		var sc := int(SSNEPlayerState.faction_rep.get(fid, 0))
		var meta: Dictionary = FACTION_META[fid]
		var active_tag := " [امتیاز فعال]" if sc >= 15 else (" [جریمه فعال]" if sc <= -15 else "")
		out.append("- %s: %d [%s]%s — %s" % [
			str(meta["name_fa"]), sc, get_standing_label_fa(sc), active_tag, str(meta["perk_fa"])
		])
	return out
