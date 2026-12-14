extends RefCounted
## Seven Seals — Tactical Combat Resolution & Synergy Engine (Infrastructure Module)
## Pure data-driven, stateless combat modifier & tactical event resolver.
## Loaded via preload() so it never depends on Android's global script class cache.

const BACKSTAB_DOT_THRESHOLD: float = 0.42   # Attacker behind target (~115°+ from target's front)
const FLANK_DOT_THRESHOLD: float = -0.35     # Attacker on target's side (~55°..115°)

const BACKSTAB_DMG_MULT: float = 1.25
const BACKSTAB_CRIT_BONUS: float = 0.12
const FLANK_DMG_MULT: float = 1.10
const FRONT_SHIELD_DMG_MULT: float = 0.80

const COMBO_STUN_FLURRY_MULT: float = 1.30
const COUNTER_READY_DMG_MULT: float = 1.25
const INTERRUPT_VULN_SEC: float = 2.6
const INTERRUPT_BREATH_REFUND: float = 20.0


## Evaluates attacker position relative to target facing direction & front shield.
## Returns: { "zone": "back"|"flank"|"front_shield"|"front", "dmg_mult": float, "crit_bonus": float, "tag_fa": String, "tag_color": Color }
static func evaluate_positional(attacker_pos: Vector3, target_pos: Vector3, target_forward: Vector3, target_front_shield: bool) -> Dictionary:
	var to_target: Vector3 = target_pos - attacker_pos
	to_target.y = 0.0
	var fwd: Vector3 = target_forward
	fwd.y = 0.0
	if to_target.length_squared() < 0.0004 or fwd.length_squared() < 0.0004:
		return {
			"zone": "front",
			"dmg_mult": 1.0,
			"crit_bonus": 0.0,
			"tag_fa": "",
			"tag_color": Color(1, 1, 1),
		}
	# Both vectors point forward: dot > 0 means attacker is behind target facing same way
	var attack_dir: Vector3 = to_target.normalized()
	var alignment: float = attack_dir.dot(fwd.normalized())

	if alignment >= BACKSTAB_DOT_THRESHOLD:
		return {
			"zone": "back",
			"dmg_mult": BACKSTAB_DMG_MULT,
			"crit_bonus": BACKSTAB_CRIT_BONUS,
			"tag_fa": "از پشت! (+۲۵٪)",
			"tag_color": Color(1.0, 0.78, 0.22),
		}
	if alignment >= FLANK_DOT_THRESHOLD:
		return {
			"zone": "flank",
			"dmg_mult": FLANK_DMG_MULT,
			"crit_bonus": 0.04,
			"tag_fa": "پهلو!",
			"tag_color": Color(0.95, 0.88, 0.56),
		}
	if target_front_shield:
		return {
			"zone": "front_shield",
			"dmg_mult": FRONT_SHIELD_DMG_MULT,
			"crit_bonus": -0.05,
			"tag_fa": "سپر! (-۲۰٪)",
			"tag_color": Color(0.66, 0.76, 0.90),
		}
	return {
		"zone": "front",
		"dmg_mult": 1.0,
		"crit_bonus": 0.0,
		"tag_fa": "",
		"tag_color": Color(1, 1, 1),
	}


## Evaluates tactical ability combos & player counter-ready buff.
## Returns: { "dmg_mult": float, "combo_tag_fa": String, "consumed_counter": bool }
static func evaluate_synergy(ability_id: String, target_is_stunned_or_vuln: bool, player_counter_ready: bool) -> Dictionary:
	var mult: float = 1.0
	var tags: Array[String] = []
	var consumed_counter: bool = false

	if ability_id == "warrior_wrath_flurry" and target_is_stunned_or_vuln:
		mult *= COMBO_STUN_FLURRY_MULT
		tags.append("ضربه ترکیبی!")

	if player_counter_ready:
		mult *= COUNTER_READY_DMG_MULT
		tags.append("ضدحمله!")
		consumed_counter = true

	return {
		"dmg_mult": mult,
		"combo_tag_fa": " • ".join(tags),
		"consumed_counter": consumed_counter,
	}


## Computes predictive projectile intercept point for ranged enemies (Archer/Mage)
## so moving players must strafe or dodge tactically rather than walking in a straight line.
static func compute_predictive_aim(shooter_pos: Vector3, target_pos: Vector3, target_vel: Vector3, proj_speed: float, lead_factor: float = 0.55) -> Vector3:
	var flat_dist: float = Vector2(target_pos.x - shooter_pos.x, target_pos.z - shooter_pos.z).length()
	var travel_t: float = clampf(flat_dist / maxf(4.0, proj_speed), 0.05, 0.75)
	var lead := Vector3(target_vel.x, 0.0, target_vel.z) * (travel_t * lead_factor)
	if lead.length() > 2.4:
		lead = lead.normalized() * 2.4
	return target_pos + lead
