class_name SSNEWoWCombatMath
extends RefCounted
## Seven Seals — World of Warcraft Authentic Auto-Attack & Melee White-Hit Combat Engine
## Implements:
##   1. Weapon Base Swing Speed & Haste scaling:
##        effective_swing_sec = base_swing_sec / (1.0 + haste_pct)
##   2. WoW Attack Power (AP) Normalization:
##        14 AP = +1.0 DPS  =>  ap_bonus_per_swing = (attack_power / 14.0) * base_swing_sec
##   3. WoW Armor Damage Reduction (Classic / WotLK curve):
##        DR = clamp(armor / (armor + 400 + 85 * attacker_level), 0.0, 0.75)
##   4. WoW Single-Roll Melee White-Hit Combat Table (r in [0, 100)):
##        MISS -> DODGE (0% from behind) -> PARRY (0% from behind) -> GLANCING (cannot crit) -> CRIT (2.0x) -> HIT (1.0x)
##   5. Sliding-Window Real-Time DPS Meter.

enum Outcome {
	MISS,
	DODGE,
	PARRY,
	GLANCING,
	CRIT,
	HIT,
}

const AP_PER_DPS: float = 14.0
const CRIT_MULTIPLIER: float = 2.0
const MAX_ARMOR_DR: float = 0.75


static func get_base_swing_speed(weapon_type: String, speed_mult: float = 1.0) -> float:
	var base_sec: float = 1.50
	match weapon_type:
		"dagger":
			base_sec = 1.55
		"sword":
			base_sec = 1.95
		"axe":
			base_sec = 2.15
		"spear":
			base_sec = 2.35
		"greatsword":
			base_sec = 2.90
		"hammer":
			base_sec = 3.15
		"":
			base_sec = 1.50
		_:
			base_sec = 2.00
	var norm_mult: float = clampf(speed_mult, 0.70, 1.45)
	return clampf(base_sec / norm_mult, 1.15, 3.60)


static func get_effective_swing_speed(base_swing_sec: float, haste_pct: float = 0.0) -> float:
	return maxf(0.75, base_swing_sec / (1.0 + maxf(0.0, haste_pct)))


static func compute_armor_dr(target_armor: float, attacker_level: int, armor_broken: bool = false) -> float:
	var eff_armor: float = maxf(0.0, target_armor * (0.65 if armor_broken else 1.0))
	var denom: float = eff_armor + 400.0 + 85.0 * float(maxi(1, attacker_level))
	if denom <= 0.001:
		return 0.0
	return clampf(eff_armor / denom, 0.0, MAX_ARMOR_DR)


static func resolve_auto_attack(params: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var attacker_level: int = maxi(1, int(params.get("attacker_level", 1)))
	var target_level: int = maxi(1, int(params.get("target_level", attacker_level)))
	var weapon_base_dmg: float = maxf(4.0, float(params.get("weapon_base_dmg", 16.0)))
	var attack_power: float = maxf(0.0, float(params.get("attack_power", 28.0)))
	var base_swing_sec: float = maxf(0.85, float(params.get("base_swing_sec", 1.95)))
	var is_two_handed: bool = bool(params.get("is_two_handed", false))
	var hit_pct: float = clampf(float(params.get("hit_pct", 0.0)), 0.0, 0.25)
	var expertise_pct: float = clampf(float(params.get("expertise_pct", 0.0)), 0.0, 0.20)
	var crit_bonus: float = clampf(float(params.get("crit_bonus", 0.0)), 0.0, 0.65)
	var target_armor: float = maxf(0.0, float(params.get("target_armor", 120.0)))
	var armor_broken: bool = bool(params.get("armor_broken", false))
	var from_behind: bool = bool(params.get("from_behind", false))
	var move_mult: float = clampf(float(params.get("move_mult", 1.0)), 0.85, 1.35)

	var delta_lvl: int = target_level - attacker_level

	# 1. WoW Single-Roll White-Hit Combat Table probabilities (in percent, 0..100)
	var miss_chance: float = 5.0
	if delta_lvl > 0:
		if delta_lvl <= 2:
			miss_chance += float(delta_lvl) * 0.5
		else:
			miss_chance += 1.0 + float(delta_lvl - 2) * 2.0
	elif delta_lvl < 0:
		miss_chance = maxf(1.0, miss_chance + float(delta_lvl) * 0.5)
	miss_chance = maxf(0.0, miss_chance - hit_pct * 100.0)

	var dodge_chance: float = 0.0
	var parry_chance: float = 0.0
	if not from_behind:
		dodge_chance = maxf(0.0, 5.0 + maxf(0.0, float(delta_lvl)) * 0.5 - expertise_pct * 100.0)
		parry_chance = maxf(0.0, 5.0 + maxf(0.0, float(delta_lvl)) * 0.5 - expertise_pct * 100.0)

	var glancing_chance: float = clampf(10.0 + maxf(0.0, float(delta_lvl)) * 10.0, 10.0, 40.0)

	# Crit suppression against higher-level targets (-1% per level above attacker)
	var crit_chance: float = maxf(0.0, (0.05 + crit_bonus) * 100.0 - maxf(0.0, float(delta_lvl)) * 1.0)

	# 2. Single Roll (exact WoW push-off order: Miss -> Dodge -> Parry -> Glancing -> Crit -> Hit)
	var roll: float = rng.randf_range(0.0, 100.0)
	var cursor: float = miss_chance
	var outcome: int = Outcome.HIT
	if roll < cursor:
		outcome = Outcome.MISS
	else:
		cursor += dodge_chance
		if roll < cursor:
			outcome = Outcome.DODGE
		else:
			cursor += parry_chance
			if roll < cursor:
				outcome = Outcome.PARRY
			else:
				cursor += glancing_chance
				if roll < cursor:
					outcome = Outcome.GLANCING
				else:
					cursor += crit_chance
					if roll < cursor:
						outcome = Outcome.CRIT
					else:
						outcome = Outcome.HIT

	# Avoided hits deal 0 damage
	if outcome == Outcome.MISS or outcome == Outcome.DODGE or outcome == Outcome.PARRY:
		var avoid_lbl: String = "خطا"
		if outcome == Outcome.DODGE:
			avoid_lbl = "جاخالی"
		elif outcome == Outcome.PARRY:
			avoid_lbl = "دفع"
		return {
			"outcome": outcome,
			"damage": 0,
			"is_crit": false,
			"is_glancing": false,
			"avoided": true,
			"armor_dr": 0.0,
			"label_fa": avoid_lbl,
			"roll": roll,
		}

	# 3. Weapon Damage Roll + WoW AP/14 Swing-Speed Normalization
	var min_factor: float = 0.88 if is_two_handed else 0.84
	var max_factor: float = 1.22 if is_two_handed else 1.16
	var w_roll: float = rng.randf_range(weapon_base_dmg * min_factor, weapon_base_dmg * max_factor)
	var ap_bonus: float = (attack_power / AP_PER_DPS) * base_swing_sec
	var raw_dmg: float = (w_roll + ap_bonus) * move_mult

	# 4. Outcome Multiplier (Glancing 0.70-0.85x, Crit 2.0x, Hit 1.0x)
	var out_mult: float = 1.0
	if outcome == Outcome.CRIT:
		out_mult = CRIT_MULTIPLIER
	elif outcome == Outcome.GLANCING:
		var g_lo: float = 0.65 if delta_lvl >= 3 else 0.72
		var g_hi: float = 0.78 if delta_lvl >= 3 else 0.86
		out_mult = rng.randf_range(g_lo, g_hi)

	# 5. Armor Mitigation
	var dr: float = compute_armor_dr(target_armor, attacker_level, armor_broken)
	var final_dmg: int = maxi(1, int(round(raw_dmg * out_mult * (1.0 - dr))))

	var hit_lbl: String = ""
	if outcome == Outcome.CRIT:
		hit_lbl = "ضربه حیاتی!"
	elif outcome == Outcome.GLANCING:
		hit_lbl = "سطحی"

	return {
		"outcome": outcome,
		"damage": final_dmg,
		"is_crit": outcome == Outcome.CRIT,
		"is_glancing": outcome == Outcome.GLANCING,
		"avoided": false,
		"armor_dr": dr,
		"label_fa": hit_lbl,
		"roll": roll,
	}


static func compute_rolling_dps(events: Array, now_t: float, window_sec: float = 6.0) -> float:
	# Prune events older than window_sec in-place
	var cutoff: float = now_t - window_sec
	while events.size() > 0 and float((events[0] as Dictionary).get("t", 0.0)) < cutoff:
		events.remove_at(0)
	if events.is_empty():
		return 0.0
	var total_dmg: float = 0.0
	for ev in events:
		total_dmg += float((ev as Dictionary).get("dmg", 0))
	var first_t: float = float((events[0] as Dictionary).get("t", now_t))
	var span: float = clampf(now_t - first_t, 1.5, window_sec)
	return total_dmg / span

enum ResourceType {
	RAGE,
	ENERGY,
}

const RAGE_MAX: float = 100.0
const ENERGY_MAX: float = 100.0
const RAGE_DECAY_PER_SEC: float = 3.0
const ENERGY_BASE_REGEN_PER_SEC: float = 10.0


static func get_resource_type_for_weapon(weapon_type: String) -> int:
	# Daggers & unarmed agility fighters use Energy; Swords, 2H Greatswords, Axes, Hammers, Spears use Rage
	if weapon_type == "dagger" or weapon_type.is_empty():
		return ResourceType.ENERGY
	return ResourceType.RAGE


static func get_resource_label_fa(res_type: int) -> String:
	return "خشم" if res_type == ResourceType.RAGE else "انرژی"


static func get_rage_conversion_factor(attacker_level: int) -> float:
	# Authentic WoW Rage conversion curve: c(L) = 0.0091107836*L^2 + 3.225598133*L + 4.2652911
	var lv: float = float(maxi(1, attacker_level))
	return 0.0091107836 * lv * lv + 3.225598133 * lv + 4.2652911


static func compute_rage_from_damage_dealt(damage: int, attacker_level: int, base_swing_sec: float, is_crit: bool) -> float:
	if damage <= 0:
		return 0.0
	var c: float = get_rage_conversion_factor(attacker_level)
	var hit_factor: float = 7.0 if is_crit else 3.5
	var rage_gain: float = (15.0 * float(damage)) / (4.0 * c) + (hit_factor * base_swing_sec) * 0.5
	return clampf(rage_gain, 2.0, 35.0)


static func compute_rage_from_damage_taken(damage_taken: int, defender_level: int, was_blocked_or_parried: bool = false) -> float:
	if was_blocked_or_parried:
		return 4.0
	if damage_taken <= 0:
		return 0.0
	var c: float = get_rage_conversion_factor(defender_level)
	var rage_gain: float = (5.0 * float(damage_taken)) / (2.0 * c)
	return clampf(rage_gain, 1.5, 22.0)


static func compute_energy_regen_per_sec(haste_pct: float = 0.0) -> float:
	return ENERGY_BASE_REGEN_PER_SEC * (1.0 + maxf(0.0, haste_pct))

static func get_gcd_duration(res_type: int, haste_pct: float = 0.0) -> float:
	# WoW Rogue (Energy) has fixed 1.0s GCD; Warrior (Rage) has 1.5s GCD reduced by Haste (1.0s floor)
	if res_type == ResourceType.ENERGY:
		return 1.0
	return maxf(1.0, 1.5 / (1.0 + maxf(0.0, haste_pct)))


static func get_normalized_weapon_speed(weapon_type: String, is_two_handed: bool) -> float:
	# Authentic WoW Normalization speeds: 1.7s Dagger, 2.4s 1H, 3.3s 2H
	if weapon_type == "dagger":
		return 1.7
	if is_two_handed:
		return 3.3
	return 2.4


static func get_yellow_ability_spec(res_type: int, slot_idx: int) -> Dictionary:
	if res_type == ResourceType.ENERGY:
		if slot_idx == 1:
			return {
				"id": "sinister_strike",
				"name_fa": "ضربه خائنانه",
				"short_fa": "خائنانه",
				"cost": 35.0,
				"cooldown": 1.5,
				"dmg_mult": 1.38,
				"flat_bonus": 8.0,
				"crit_mult": 2.0,
				"back_crit_bonus": 0.20,
				"status": "bleeding",
				"status_dur": 4.5,
				"status_dps": 4.5,
				"synergy_status": "",
				"synergy_mult": 1.0,
			}
		return {
			"id": "eviscerate",
			"name_fa": "نیش مرگبار",
			"short_fa": "نیش مرگ",
			"cost": 45.0,
			"cooldown": 5.0,
			"dmg_mult": 1.85,
			"flat_bonus": 16.0,
			"crit_mult": 2.2,
			"back_crit_bonus": 0.15,
			"status": "",
			"status_dur": 0.0,
			"status_dps": 0.0,
			"synergy_status": "bleeding",
			"synergy_mult": 1.35,
		}
	# RAGE (Warrior)
	if slot_idx == 1:
		return {
			"id": "mortal_strike",
			"name_fa": "ضربه مرگبار",
			"short_fa": "مرگبار",
			"cost": 25.0,
			"cooldown": 6.0,
			"dmg_mult": 1.60,
			"flat_bonus": 14.0,
			"crit_mult": 2.1,
			"back_crit_bonus": 0.05,
			"status": "armor_break",
			"status_dur": 5.0,
			"status_dps": 0.0,
			"synergy_status": "",
			"synergy_mult": 1.0,
		}
	return {
		"id": "heroic_strike",
		"name_fa": "ضربه قهرمانانه",
		"short_fa": "قهرمانانه",
		"cost": 15.0,
		"cooldown": 3.0,
		"dmg_mult": 1.30,
		"flat_bonus": 10.0,
		"crit_mult": 2.0,
		"back_crit_bonus": 0.05,
		"status": "",
		"status_dur": 0.0,
		"status_dps": 0.0,
		"synergy_status": "armor_break",
		"synergy_mult": 1.25,
	}


static func resolve_yellow_ability(params: Dictionary, spec: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	# Authentic WoW Yellow-Hit Melee Table: ZERO Glancing Blows, normalized AP speed, 2-step feel
	var attacker_level: int = maxi(1, int(params.get("attacker_level", 1)))
	var target_level: int = maxi(1, int(params.get("target_level", attacker_level)))
	var weapon_base_dmg: float = maxf(4.0, float(params.get("weapon_base_dmg", 16.0)))
	var attack_power: float = maxf(0.0, float(params.get("attack_power", 28.0)))
	var weapon_type: String = str(params.get("weapon_type", "sword"))
	var is_two_handed: bool = bool(params.get("is_two_handed", false))
	var hit_pct: float = clampf(float(params.get("hit_pct", 0.0)), 0.0, 0.25)
	var expertise_pct: float = clampf(float(params.get("expertise_pct", 0.0)), 0.0, 0.20)
	var crit_bonus: float = clampf(float(params.get("crit_bonus", 0.0)), 0.0, 0.65)
	var target_armor: float = maxf(0.0, float(params.get("target_armor", 120.0)))
	var armor_broken: bool = bool(params.get("armor_broken", false))
	var from_behind: bool = bool(params.get("from_behind", false))
	var has_synergy: bool = bool(params.get("has_synergy", false))

	var delta_lvl: int = target_level - attacker_level
	# Yellow abilities have higher base hit accuracy (no dual-wield penalty, no glancing)
	var miss_chance: float = maxf(0.0, 3.0 + maxf(0.0, float(delta_lvl)) * 1.0 - hit_pct * 100.0)
	var dodge_chance: float = 0.0 if from_behind else maxf(0.0, 5.0 + maxf(0.0, float(delta_lvl)) * 0.5 - expertise_pct * 100.0)
	var parry_chance: float = 0.0 if from_behind else maxf(0.0, 5.0 + maxf(0.0, float(delta_lvl)) * 0.5 - expertise_pct * 100.0)

	var roll_hit: float = rng.randf_range(0.0, 100.0)
	var cursor: float = miss_chance
	if roll_hit < cursor:
		return {"outcome": Outcome.MISS, "damage": 0, "is_crit": false, "avoided": true, "label_fa": "خطا"}
	cursor += dodge_chance
	if roll_hit < cursor:
		return {"outcome": Outcome.DODGE, "damage": 0, "is_crit": false, "avoided": true, "label_fa": "جاخالی"}
	cursor += parry_chance
	if roll_hit < cursor:
		return {"outcome": Outcome.PARRY, "damage": 0, "is_crit": false, "avoided": true, "label_fa": "دفع"}

	# Second roll for Yellow Crit (cannot be pushed off by glancing)
	var extra_crit: float = float(spec.get("back_crit_bonus", 0.0)) if from_behind else 0.0
	var crit_chance: float = maxf(0.0, (0.08 + crit_bonus + extra_crit) * 100.0 - maxf(0.0, float(delta_lvl)) * 1.0)
	var is_crit: bool = rng.randf_range(0.0, 100.0) < crit_chance

	var min_factor: float = 0.90 if is_two_handed else 0.86
	var max_factor: float = 1.24 if is_two_handed else 1.18
	var w_roll: float = rng.randf_range(weapon_base_dmg * min_factor, weapon_base_dmg * max_factor)
	var norm_spd: float = get_normalized_weapon_speed(weapon_type, is_two_handed)
	var ap_bonus: float = (attack_power / AP_PER_DPS) * norm_spd
	var dmg_mult: float = float(spec.get("dmg_mult", 1.35))
	var flat_bonus: float = float(spec.get("flat_bonus", 10.0))
	var syn_mult: float = float(spec.get("synergy_mult", 1.0)) if has_synergy else 1.0
	var crit_mult: float = float(spec.get("crit_mult", 2.0)) if is_crit else 1.0

	var raw_dmg: float = ((w_roll + ap_bonus) * dmg_mult + flat_bonus) * syn_mult * crit_mult
	var dr: float = compute_armor_dr(target_armor, attacker_level, armor_broken)
	var final_dmg: int = maxi(2, int(round(raw_dmg * (1.0 - dr))))

	return {
		"outcome": Outcome.CRIT if is_crit else Outcome.HIT,
		"damage": final_dmg,
		"is_crit": is_crit,
		"avoided": false,
		"synergy_triggered": has_synergy and syn_mult > 1.01,
		"armor_dr": dr,
		"label_fa": "ضربه حیاتی!" if is_crit else str(spec.get("short_fa", "مهارت")),
	}
