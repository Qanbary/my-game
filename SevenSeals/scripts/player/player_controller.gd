class_name SSNEPlayerController
extends CharacterBody2D
## Modular 2.5D Player Controller with M17 Refined Action Combat:
## - Single-slot 0.18s Input Buffer (no silent drops, no unintended loops)
## - Active CombatState machine with Dodge/Parry cancel out of recovery
## - Cone-weighted soft-lock 3-hit melee combo + forward micro-lunge
## - Timed Parry -> Riposte Counterattack (1.65x + ARMOR_BREAK + STAGGERED + hit-stop)
## - Tactically distinct Seven Seals + unified 6-status synergy

signal facing_changed(new_facing: Vector2)
signal nearby_interactable_changed(interactable: Node)
signal combat_feedback(text: String)
signal combat_state_changed(new_state: int)

enum CombatState {
	IDLE,
	MOVING,
	WINDUP,
	ATTACKING,
	RECOVERY,
	BLOCKING,
	PARRYING,
	DODGING,
	STUNNED,
	KNOCKED_BACK,
	INTERRUPTED,
	DEAD,
}

@export_group("Movement")
@export var max_speed: float = 240.0
@export var acceleration: float = 1500.0
@export var deceleration: float = 1750.0
@export var allow_keyboard_fallback: bool = true

@export_group("Interaction & Combat")
@export var interaction_reach: float = 44.0
@export var melee_range: float = 115.0
@export var melee_damage: int = 24
@export var ranged_damage: int = 18
@export var respawn_position: Vector2 = Vector2(960, 860)

const INPUT_BUFFER_WINDOW: float = 0.18

var facing_direction: Vector2 = Vector2.DOWN
var _touch_direction: Vector2 = Vector2.ZERO
var _touch_strength: float = 0.0
var _nearby_interactables: Array[Node] = []
var _active_interactable: Node = null
var _melee_cd: float = 0.0
var _ranged_cd: float = 0.0
var _ability_cd: float = 0.0
var _dodge_cd: float = 0.0
var _invuln_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var combat_state: int = CombatState.IDLE
var _parry_timer: float = 0.0
var _counter_ready_timer: float = 0.0
var _seal_cd: float = 0.0
var _combat_lock_timer: float = 0.0
var _heavy_cd: float = 0.0

# M17 combat responsiveness state
var _buffered_action: String = ""
var _buffer_timer: float = 0.0
var _state_timer: float = 0.0
var _stamina_warn_cd: float = 0.0
var _hit_stop_active: bool = false

@onready var visual_rig: SSNEPlayerVisualTemp = $VisualRig
@onready var interaction_anchor: Marker2D = $InteractionAnchor
@onready var interaction_sensor: Area2D = $InteractionAnchor/InteractionSensor


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if interaction_sensor != null:
		interaction_sensor.area_entered.connect(_on_sensor_area_entered)
		interaction_sensor.area_exited.connect(_on_sensor_area_exited)
	_update_interaction_anchor()


func _exit_tree() -> void:
	if _hit_stop_active:
		Engine.time_scale = 1.0
		_hit_stop_active = false


func set_touch_input(snapped_8dir: Vector2, strength: float) -> void:
	_touch_direction = snapped_8dir
	_touch_strength = clampf(strength, 0.0, 1.0)


func _queue_input_buffer(action_name: String) -> void:
	_buffered_action = action_name
	_buffer_timer = INPUT_BUFFER_WINDOW


func _notify_low_stamina() -> void:
	if _stamina_warn_cd <= 0.0:
		_stamina_warn_cd = 0.95
		combat_feedback.emit("استقامت کافی نیست!")


func _trigger_hit_stop(duration_sec: float) -> void:
	if _hit_stop_active or duration_sec <= 0.0 or not is_inside_tree():
		return
	_hit_stop_active = true
	Engine.time_scale = 0.14
	var timer: SceneTreeTimer = get_tree().create_timer(duration_sec, true, false, true)
	timer.timeout.connect(func() -> void:
		Engine.time_scale = 1.0
		_hit_stop_active = false
	)


func trigger_interact() -> Dictionary:
	if _active_interactable == null or not is_instance_valid(_active_interactable):
		return {}
	if visual_rig != null:
		visual_rig.play_action("interact", 0.34)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("ui_click", -3.0)
	if _active_interactable.has_method("interact"):
		var result: Variant = _active_interactable.call("interact", self)
		if typeof(result) == TYPE_DICTIONARY:
			return result
	return {}


func perform_melee_attack() -> void:
	if _melee_cd > 0.0:
		_queue_input_buffer("melee")
		return
	var style: String = SSNEPlayerState.get_equipped_weapon_style()
	var stam_cost: float = 15.0 if style == "akinakes" else (20.0 if style == "spear" else 17.0)
	if not SSNEPlayerState.consume_stamina(stam_cost):
		_notify_low_stamina()
		return

	_combo_step = (_combo_step % 3) + 1
	_combo_reset_timer = 1.15
	_combat_lock_timer = 4.5
	var base_cd: float = 0.34 if style == "akinakes" else (0.46 if style == "spear" else 0.40)
	var agi_speed: float = clampf(1.0 - float(int(SSNEPlayerState.attributes.get("agility", 5)) - 5) * 0.02, 0.80, 1.05)
	_melee_cd = base_cd * agi_speed
	_state_timer = minf(0.24, _melee_cd * 0.65)
	_set_combat_state(CombatState.ATTACKING)

	var eff_range: float = melee_range + (28.0 if style == "spear" else 0.0)
	var dmg: int = SSNEPlayerState.get_effective_melee_damage(melee_damage)
	if _combo_step == 3:
		dmg = int(roundf(float(dmg) * 1.35))

	var is_counter: bool = _counter_ready_timer > 0.0
	if is_counter:
		dmg = int(roundf(float(dmg) * 1.65))
		_counter_ready_timer = 0.0

	var crit_chance: float = 0.08 + float(int(SSNEPlayerState.attributes.get("agility", 5)) - 5) * 0.015
	var is_crit: bool = is_counter or (randf() < crit_chance)
	if is_crit and not is_counter:
		dmg = int(roundf(float(dmg) * 1.35))

	var target: Node2D = _find_nearest_enemy(eff_range, true)
	var atk_dir: Vector2 = facing_direction
	if target != null:
		atk_dir = (target.global_position - global_position).normalized()
		facing_direction = atk_dir
		if visual_rig != null:
			visual_rig.set_facing(atk_dir)

	# Forward micro-lunge for crisp melee feel
	velocity = atk_dir * (190.0 if (_combo_step == 3 or is_counter) else 145.0)

	if visual_rig != null:
		var anim_name: String = "heavy_attack" if (_combo_step == 3 or is_counter) else ("attack_1" if _combo_step == 1 else "attack_2")
		visual_rig.play_action(anim_name, 0.34)
		SSNEM16VisualOverhaul.play_attack_anticipation(self, global_position, atk_dir, _combo_step == 3 or is_counter)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("melee_slash")

	if target != null:
		if target.has_method("take_damage"):
			target.call("take_damage", dmg, atk_dir)
			SSNEPlayerState.wear_equipped_slot("weapon", 1)
			SSNEPlayerState.restore_focus(5.0 if not is_counter else 12.0)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("combat_foley")
			var fx_note: String = ""
			if target.has_method("apply_status_effect"):
				if is_counter:
					target.call("apply_status_effect", "ARMOR_BREAK", 6.0)
					target.call("apply_status_effect", "STAGGERED", 1.3)
					fx_note = " [ضدحمله + شکست زره]"
				elif style == "akinakes" and randf() < 0.34:
					target.call("apply_status_effect", "BLEED", 4.5)
					fx_note = " [خونریزی]"
				elif style == "spear" and _combo_step == 3:
					target.call("apply_status_effect", "ARMOR_BREAK", 5.0)
					target.call("apply_status_effect", "STAGGERED", 0.9)
					fx_note = " [شکستن زره + تلوتلو]"
				elif _combo_step == 3:
					target.call("apply_status_effect", "STAGGERED", 0.75)
					fx_note = " [تلوتلو]"
			if is_counter:
				_trigger_hit_stop(0.055)
				SSNEM16VisualOverhaul.play_impact_feedback(self, target.global_position, "crit")
				combat_feedback.emit("ضدحمله دقیق! -%d HP%s" % [dmg, fx_note])
			elif is_crit:
				_trigger_hit_stop(0.038)
				SSNEM16VisualOverhaul.play_impact_feedback(self, target.global_position, "crit")
				combat_feedback.emit("ضربه %d/3: -%d HP (ضربه کاری!)%s" % [_combo_step, dmg, fx_note])
			else:
				SSNEM16VisualOverhaul.play_impact_feedback(self, target.global_position, "normal")
				combat_feedback.emit("ضربه %d/3: -%d HP%s" % [_combo_step, dmg, fx_note])
	else:
		combat_feedback.emit("ضربه سلاح (%d/3)" % _combo_step)
	_spawn_slash_fx(atk_dir)


func perform_ranged_attack() -> void:
	if _ranged_cd > 0.0:
		_queue_input_buffer("ranged")
		return
	if not SSNEPlayerState.consume_stamina(14.0):
		_notify_low_stamina()
		return
	_ranged_cd = 0.50
	_combat_lock_timer = 4.5
	_state_timer = 0.20
	_set_combat_state(CombatState.ATTACKING)
	if visual_rig != null:
		visual_rig.play_action("attack_2", 0.28)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("sling_shot")
	var dir: Vector2 = facing_direction.normalized()
	var apply_slow: bool = SSNEPlayerState.get_equipped_weapon_style() == "sling" and randf() < 0.35
	_spawn_sling_projectile(dir, SSNEPlayerState.get_effective_ranged_damage(ranged_damage), apply_slow, false)
	combat_feedback.emit("پرتاب فلاخن (Free-Aim)")


func perform_dodge() -> void:
	if _dodge_cd > 0.0:
		_queue_input_buffer("dodge")
		return
	var cost: float = SSNEPlayerState.get_dodge_stamina_cost(16.0)
	if not SSNEPlayerState.consume_stamina(cost):
		_notify_low_stamina()
		return
	# Dodge cancels recovery immediately for crisp mobile feel
	var cd: float = 0.85 if SSNEPlayerState.specialization != "SPEC-SCOUT" else 0.64
	_dodge_cd = cd
	_invuln_timer = maxf(_invuln_timer, 0.40)
	_state_timer = 0.28
	_set_combat_state(CombatState.DODGING)
	var dash_dir: Vector2 = _touch_direction if _touch_strength > 0.1 else facing_direction
	if dash_dir.length_squared() < 0.01:
		dash_dir = Vector2.DOWN
	velocity = dash_dir.normalized() * 560.0
	if visual_rig != null:
		visual_rig.play_action("dodge", 0.34)
		visual_rig.flash_color(Color(0.88, 0.88, 1.0, 0.85), 0.24)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("footstep_sand", -2.0)
	combat_feedback.emit("جاخالی سریع (بدون آسیب لحظه‌ای)")


func perform_guard_block() -> void:
	if not SSNEPlayerState.consume_stamina(14.0):
		_notify_low_stamina()
		return
	# Parry/Guard cancels recovery immediately
	SSNEPlayerState.apply_status("GUARD", 2.6)
	_parry_timer = SSNEPlayerState.get_parry_window_sec()
	_state_timer = maxf(0.32, _parry_timer)
	_set_combat_state(CombatState.PARRYING)
	if visual_rig != null:
		visual_rig.play_action("block", 0.45)
		visual_rig.flash_color(Color(0.55, 0.80, 1.0, 1.0), 0.25)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("combat_foley", -2.0)
	var enemy: Node2D = _find_nearest_enemy(110.0, true)
	if enemy != null and enemy.has_method("apply_status_effect"):
		enemy.call("apply_status_effect", "STAGGERED", 0.85)
		combat_feedback.emit("سپر استوار: دفع ضربه و برهم‌زدن تعادل دشمن!")
	else:
		combat_feedback.emit("حالت دفاع و پنجره دفع دقیق فعال شد")


func perform_context_ability() -> void:
	if _ability_cd > 0.0:
		_queue_input_buffer("ability")
		return
	var enemy: Node2D = _find_nearest_enemy(240.0, true)
	var ab_id: String = SSNEPlayerState.active_combat_ability if enemy != null else SSNEPlayerState.active_explore_ability
	var info: Dictionary = SSNEPlayerState.ABILITIES.get(ab_id, {})
	if info.is_empty():
		return
	var stam: float = float(info.get("stamina", 20.0))
	var cd: float = float(info.get("cooldown", 2.5))
	if not SSNEPlayerState.consume_stamina(stam):
		_notify_low_stamina()
		return
	_ability_cd = cd
	_combat_lock_timer = 4.5
	var potency: float = SSNEPlayerState.get_ability_potency_mult()

	match ab_id:
		"ABL-DUST-STEP":
			velocity = facing_direction * 520.0
			_invuln_timer = maxf(_invuln_timer, 0.28)
			_state_timer = 0.28
			_set_combat_state(CombatState.DODGING)
			if visual_rig != null:
				visual_rig.play_action("heavy_attack", 0.38)
				visual_rig.flash_color(Color(0.95, 0.85, 0.45, 1.0), 0.22)
			var burst_dmg: int = int(roundf(float(SSNEPlayerState.get_effective_melee_damage(melee_damage)) * 0.95 * potency))
			if enemy != null and enemy.global_position.distance_to(global_position) <= 170.0 and enemy.has_method("take_damage"):
				enemy.call("take_damage", burst_dmg, (enemy.global_position - global_position).normalized())
				if SSNEAudio != null:
					SSNEAudio.play_sfx("combat_foley")
			combat_feedback.emit("گام غبار (-%d HP)" % burst_dmg)
		"ABL-SHIELD-BRACE":
			SSNEPlayerState.apply_status("GUARD", 3.2 * potency)
			_state_timer = 0.38
			_set_combat_state(CombatState.BLOCKING)
			if visual_rig != null:
				visual_rig.play_action("block", 0.48)
				visual_rig.flash_color(Color(0.55, 0.82, 1.0, 1.0), 0.28)
			if enemy != null and enemy.global_position.distance_to(global_position) <= 145.0 and enemy.has_method("apply_status_effect"):
				enemy.call("apply_status_effect", "STAGGERED", 1.1)
			combat_feedback.emit("سپر استوار فعال شد (کاهش ۶۰٪ آسیب + دفع مهاجم)")
		"ABL-SUNDER-STRIKE":
			_state_timer = 0.32
			_set_combat_state(CombatState.ATTACKING)
			if visual_rig != null:
				visual_rig.play_action("heavy_attack", 0.42)
				SSNEM16VisualOverhaul.play_attack_anticipation(self, global_position, facing_direction, true)
				visual_rig.flash_color(Color(1.0, 0.55, 0.35, 1.0), 0.25)
			var sdmg: int = int(roundf(float(SSNEPlayerState.get_effective_melee_damage(melee_damage)) * 1.25 * potency))
			if enemy != null and enemy.global_position.distance_to(global_position) <= 155.0:
				if enemy.has_method("take_damage"):
					enemy.call("take_damage", sdmg, (enemy.global_position - global_position).normalized())
				if enemy.has_method("apply_status_effect"):
					enemy.call("apply_status_effect", "ARMOR_BREAK", 6.0)
					enemy.call("apply_status_effect", "STAGGERED", 1.0)
				_trigger_hit_stop(0.040)
				if SSNEAudio != null:
					SSNEAudio.play_sfx("combat_foley")
			_spawn_slash_fx(facing_direction)
			combat_feedback.emit("ضربه شکافنده: -%d HP [شکستن زره]" % sdmg)
		"ABL-CRIPPLE-SHOT":
			_state_timer = 0.24
			_set_combat_state(CombatState.ATTACKING)
			if visual_rig != null:
				visual_rig.play_action("attack_2", 0.32)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("sling_shot")
			var dir: Vector2 = (enemy.global_position - global_position).normalized() if enemy != null else facing_direction.normalized()
			var cdmg: int = int(roundf(float(SSNEPlayerState.get_effective_ranged_damage(ranged_damage)) * 1.2 * potency))
			_spawn_sling_projectile(dir, cdmg, true, true)
			combat_feedback.emit("پرتاب کُندکننده (-%d HP + کُندشدگی و خونریزی)" % cdmg)
		"ABL-STONE-FOCUS":
			var heal_amt: int = int(roundf(26.0 * potency))
			SSNEPlayerState.heal(heal_amt)
			SSNEPlayerState.clear_status("BLEED")
			SSNEPlayerState.clear_status("POISON")
			if visual_rig != null:
				visual_rig.play_action("emote", 0.42)
				visual_rig.flash_color(Color(0.55, 0.90, 0.72, 1.0), 0.25)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("ui_click")
			combat_feedback.emit("تمرکز سنگ‌خوان (+%d سلامت | رفع خونریزی و زهر)" % heal_amt)
		"ABL-FORAGER-EYE":
			SSNEPlayerState.apply_status("FORAGER", 20.0 * potency)
			if visual_rig != null:
				visual_rig.play_action("gather", 0.40)
				visual_rig.flash_color(Color(0.60, 0.95, 0.55, 1.0), 0.25)
			combat_feedback.emit("چشم کاروان فعال شد (+۱ منبع اضافه هنگام برداشت)")
		"ABL-FIELD-MEND":
			var rep: int = SSNEPlayerState.repair_all_equipped(int(roundf(25.0 * potency)))
			if visual_rig != null:
				visual_rig.play_action("craft", 0.42)
				visual_rig.flash_color(Color(0.95, 0.85, 0.55, 1.0), 0.25)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("seal_stamp")
			combat_feedback.emit("مرمت میدانی (+%d دوام تجهیزات)" % rep)
		"ABL-DIPLOMAT-SEAL":
			SSNEPlayerState.apply_status("INSPIRED", 30.0 * potency)
			if visual_rig != null:
				visual_rig.play_action("emote", 0.42)
				visual_rig.flash_color(Color(1.0, 0.88, 0.42, 1.0), 0.25)
			combat_feedback.emit("نشان هم‌پیمانی (الهام ۳۰ ثانیه: +دفاع و تخفیف تجارت)")


func take_damage(amount: int) -> void:
	if _invuln_timer > 0.0:
		return
	_combat_lock_timer = 4.5
	if _parry_timer > 0.0 and amount > 0:
		_parry_timer = 0.0
		_invuln_timer = 0.45
		_counter_ready_timer = 2.4
		_trigger_hit_stop(0.052)
		SSNEPlayerState.restore_focus(20.0)
		SSNEPlayerState.stamina = minf(SSNEPlayerState.max_stamina, SSNEPlayerState.stamina + 18.0)
		SSNEPlayerState.stats_changed.emit()
		var attacker: Node2D = _find_nearest_enemy(175.0, false)
		if attacker != null and attacker.has_method("apply_status_effect"):
			attacker.call("apply_status_effect", "STAGGERED", 1.5)
		if visual_rig != null:
			visual_rig.play_action("block", 0.30)
			SSNEM16VisualOverhaul.play_impact_feedback(self, global_position, "block")
			visual_rig.flash_color(Color(1.0, 0.88, 0.36, 1.0), 0.25)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp")
		combat_feedback.emit("دفع دقیق (PARRY)! +۲۰ تمرکز، +۱۸ استقامت، ضدحمله آماده است")
		return
	_invuln_timer = 0.52
	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact")
	if visual_rig != null:
		visual_rig.play_action("block" if SSNEPlayerState.is_status_active("GUARD") else "hit", 0.28)
		visual_rig.flash_color(Color(0.65, 0.82, 1.0, 1.0) if SSNEPlayerState.is_status_active("GUARD") else Color(1.0, 0.35, 0.35, 1.0), 0.22)
	var died: bool = SSNEPlayerState.apply_damage(amount)
	if ResourceLoader.exists("res://scripts/world/m11_visual_polish.gd"):
		var m11_pfx: GDScript = load("res://scripts/world/m11_visual_polish.gd") as GDScript
		if m11_pfx != null:
			m11_pfx.call("spawn_damage_number", self, global_position, "-" + str(amount), Color(1.0, 0.36, 0.32, 1.0), false)
			m11_pfx.call("spawn_hit_sparks", self, global_position, Color(1.0, 0.32, 0.28, 1.0))
	if died:
		_set_combat_state(CombatState.DEAD)
		if visual_rig != null:
			visual_rig.play_action("death", 0.55)
		SSNEPlayerState.hp = SSNEPlayerState.max_hp
		SSNEPlayerState.stamina = SSNEPlayerState.max_stamina
		SSNEPlayerState.clear_status("BLEED")
		SSNEPlayerState.clear_status("POISON")
		global_position = respawn_position
		_set_combat_state(CombatState.IDLE)
		combat_feedback.emit("بازگشت به نقطه امن منطقه (سلامت بازیابی شد)")


func _process_input_buffer() -> void:
	if _buffered_action == "":
		return
	var act: String = _buffered_action
	match act:
		"melee":
			if _melee_cd <= 0.0:
				_buffered_action = ""
				_buffer_timer = 0.0
				perform_melee_attack()
		"heavy":
			if _heavy_cd <= 0.0:
				_buffered_action = ""
				_buffer_timer = 0.0
				perform_heavy_attack()
		"ranged":
			if _ranged_cd <= 0.0:
				_buffered_action = ""
				_buffer_timer = 0.0
				perform_ranged_attack()
		"dodge":
			if _dodge_cd <= 0.0:
				_buffered_action = ""
				_buffer_timer = 0.0
				perform_dodge()
		"ability":
			if _ability_cd <= 0.0:
				_buffered_action = ""
				_buffer_timer = 0.0
				perform_context_ability()
		"seal":
			if _seal_cd <= 0.0:
				_buffered_action = ""
				_buffer_timer = 0.0
				perform_seal_ability()


func _physics_process(delta: float) -> void:
	_melee_cd = maxf(0.0, _melee_cd - delta)
	_ranged_cd = maxf(0.0, _ranged_cd - delta)
	_ability_cd = maxf(0.0, _ability_cd - delta)
	_dodge_cd = maxf(0.0, _dodge_cd - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_parry_timer = maxf(0.0, _parry_timer - delta)
	_counter_ready_timer = maxf(0.0, _counter_ready_timer - delta)
	_seal_cd = maxf(0.0, _seal_cd - delta)
	_heavy_cd = maxf(0.0, _heavy_cd - delta)
	_combat_lock_timer = maxf(0.0, _combat_lock_timer - delta)
	_stamina_warn_cd = maxf(0.0, _stamina_warn_cd - delta)

	if _buffer_timer > 0.0:
		_buffer_timer -= delta
		if _buffer_timer <= 0.0:
			_buffered_action = ""
		else:
			_process_input_buffer()

	if _state_timer > 0.0:
		_state_timer -= delta
		if _state_timer <= 0.0:
			if combat_state == CombatState.ATTACKING:
				_set_combat_state(CombatState.RECOVERY)
				_state_timer = 0.08
			elif combat_state in [CombatState.RECOVERY, CombatState.DODGING, CombatState.PARRYING, CombatState.BLOCKING]:
				_set_combat_state(CombatState.IDLE)

	SSNEPlayerState.regenerate_focus(delta)
	SSNEPlayerState.in_combat = (_combat_lock_timer > 0.0) or (_find_nearest_enemy(320.0, false) != null)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0
	SSNEPlayerState.regenerate_stamina(delta, 21.0)

	var move_dir: Vector2 = _touch_direction
	var move_strength: float = _touch_strength

	if move_strength <= 0.001 and allow_keyboard_fallback:
		var kb: Vector2 = _read_keyboard_8dir()
		if kb.length_squared() > 0.01:
			move_dir = kb
			move_strength = 1.0

	var spd_mult: float = 0.72 if SSNEPlayerState.is_status_active("SLOW") else 1.0
	if combat_state == CombatState.ATTACKING:
		spd_mult *= 0.55
	var target_velocity: Vector2 = move_dir * (max_speed * spd_mult * move_strength)
	if move_strength > 0.001:
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
		if combat_state == CombatState.IDLE:
			_set_combat_state(CombatState.MOVING)
		if move_dir != facing_direction:
			facing_direction = move_dir
			facing_changed.emit(facing_direction)
			if visual_rig != null:
				visual_rig.set_facing(facing_direction)
			_update_interaction_anchor()
	else:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)
		if combat_state == CombatState.MOVING:
			_set_combat_state(CombatState.IDLE)

	move_and_slide()

	if visual_rig != null:
		visual_rig.update_motion(delta, velocity.length() / maxf(max_speed, 1.0))


func _find_nearest_enemy(max_dist: float, prefer_facing: bool = false) -> Node2D:
	var best: Node2D = null
	var best_score: float = INF
	var f_norm: Vector2 = facing_direction.normalized() if facing_direction.length_squared() > 0.001 else Vector2.DOWN
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en: Node2D = e as Node2D
		var delta_v: Vector2 = en.global_position - global_position
		var d: float = delta_v.length()
		if d > max_dist:
			continue
		var score: float = d
		if prefer_facing and d > 18.0:
			var align: float = f_norm.dot(delta_v / d)
			if align >= 0.35:
				score *= 0.72
			elif align < -0.25:
				score *= 1.35
		if score < best_score:
			best_score = score
			best = en
	return best


func _spawn_slash_fx(dir: Vector2) -> void:
	var fx := Sprite2D.new()
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/vfx/vfx_combat_slash.png"):
		fx.texture = load("res://assets/vfx/vfx_combat_slash.png")
		fx.hframes = 4
		fx.frame = 0
	fx.position = dir * 32.0 + Vector2(0, -24)
	fx.rotation = dir.angle()
	fx.scale = Vector2(1.15, 1.15)
	add_child(fx)
	var tw := create_tween()
	tw.tween_property(fx, "frame", 3, 0.16)
	tw.parallel().tween_property(fx, "modulate:a", 0.0, 0.20)
	tw.tween_callback(fx.queue_free)


func _spawn_sling_projectile(dir: Vector2, dmg: int, apply_slow: bool = false, apply_bleed: bool = false) -> void:
	var proj := Area2D.new()
	proj.global_position = global_position + Vector2(0, -24) + dir * 20.0
	proj.collision_layer = 0
	proj.collision_mask = 4

	var shape := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 12.0
	shape.shape = c
	proj.add_child(shape)

	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/items/eq_ranged_sling_ast_b1_087.png"):
		sp.texture = load("res://assets/items/eq_ranged_sling_ast_b1_087.png")
		sp.scale = Vector2(0.42, 0.42)
	proj.add_child(sp)

	get_parent().add_child(proj)
	proj.body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("enemies") and body.has_method("take_damage"):
			if body is SSNEM9EliteEnemyAI:
				(body as SSNEM9EliteEnemyAI).take_damage(dmg, dir, true)
			else:
				body.call("take_damage", dmg, dir)
			if body.has_method("apply_status_effect"):
				if apply_slow:
					body.call("apply_status_effect", "SLOW", 4.0)
				if apply_bleed:
					body.call("apply_status_effect", "BLEED", 4.5)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("hit_impact")
			if is_instance_valid(proj):
				proj.queue_free()
	)
	var tw := proj.create_tween()
	tw.tween_property(proj, "global_position", proj.global_position + dir * 365.0, 0.48)
	tw.parallel().tween_property(sp, "rotation", 8.0, 0.48)
	tw.tween_callback(func() -> void:
		if is_instance_valid(proj):
			proj.queue_free()
	)


func _read_keyboard_8dir() -> Vector2:
	var x: float = 0.0
	var y: float = 0.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		x += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		x -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		y += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		y -= 1.0
	var v := Vector2(x, y)
	return v.normalized() if v.length_squared() > 0.0 else Vector2.ZERO


func _update_interaction_anchor() -> void:
	if interaction_anchor != null:
		interaction_anchor.position = facing_direction * interaction_reach


func _on_sensor_area_entered(area: Area2D) -> void:
	if area.has_method("interact"):
		if not _nearby_interactables.has(area):
			_nearby_interactables.append(area)
		_refresh_active_interactable()


func _on_sensor_area_exited(area: Area2D) -> void:
	if _nearby_interactables.has(area):
		_nearby_interactables.erase(area)
		_refresh_active_interactable()


func _refresh_active_interactable() -> void:
	var best: Node = null
	var best_dist: float = INF
	for n in _nearby_interactables:
		if not is_instance_valid(n):
			continue
		var d: float = global_position.distance_squared_to((n as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best = n
	if best != _active_interactable:
		_active_interactable = best
		nearby_interactable_changed.emit(_active_interactable)


# ==============================================================================
# M14 / M17 — COMBAT STATE, HEAVY ATTACK, RIPOSTE & TACTICAL SEVEN SEALS
# ==============================================================================

func _set_combat_state(st: int) -> void:
	if combat_state != st:
		combat_state = st
		combat_state_changed.emit(st)


func perform_heavy_attack() -> void:
	if _heavy_cd > 0.0:
		_queue_input_buffer("heavy")
		return
	var style: String = SSNEPlayerState.get_equipped_weapon_style()
	var stam_cost: float = 26.0 if style == "akinakes" else (30.0 if style == "spear" else 28.0)
	if not SSNEPlayerState.consume_stamina(stam_cost):
		_notify_low_stamina()
		return
	_heavy_cd = 1.15
	_combat_lock_timer = 4.5
	_state_timer = 0.34
	_set_combat_state(CombatState.ATTACKING)
	var eff_range: float = melee_range + (32.0 if style == "spear" else 6.0)
	var base_dmg: int = SSNEPlayerState.get_effective_melee_damage(melee_damage)
	var mult: float = 1.55 if style == "akinakes" else (1.65 if style == "spear" else 1.50)
	var is_counter: bool = _counter_ready_timer > 0.0
	if is_counter:
		mult *= 1.45
		_counter_ready_timer = 0.0
	var dmg: int = int(roundf(float(base_dmg) * mult))

	var target: Node2D = _find_nearest_enemy(eff_range, true)
	var atk_dir: Vector2 = facing_direction
	if target != null:
		atk_dir = (target.global_position - global_position).normalized()
		facing_direction = atk_dir
		if visual_rig != null:
			visual_rig.set_facing(atk_dir)

	velocity = atk_dir * 195.0
	if visual_rig != null:
		visual_rig.play_action("heavy_attack", 0.42)
		SSNEM16VisualOverhaul.play_attack_anticipation(self, global_position, atk_dir, true)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("melee_slash")

	if target != null:
		if target.has_method("take_damage"):
			target.call("take_damage", dmg, atk_dir)
		if target.has_method("apply_status_effect"):
			target.call("apply_status_effect", "ARMOR_BREAK", 6.0)
			target.call("apply_status_effect", "STAGGERED", 1.3)
		SSNEPlayerState.wear_equipped_slot("weapon", 2)
		SSNEPlayerState.restore_focus(10.0)
		_trigger_hit_stop(0.055 if is_counter else 0.042)
		SSNEM16VisualOverhaul.play_impact_feedback(self, target.global_position, "crit" if is_counter else "heavy")
		var label_fa: String = "ضدحمله سنگین!" if is_counter else "ضربه سنگین"
		combat_feedback.emit("%s (%d آسیب + شکستن زره و تلوتلو)" % [label_fa, dmg])
	else:
		combat_feedback.emit("ضربه سنگین در هوا")
	_spawn_slash_fx(atk_dir)


func perform_seal_ability() -> Dictionary:
	if _seal_cd > 0.0:
		_queue_input_buffer("seal")
		var msg_cd: String = "مُهر در حال بازیابی است (%.1f ثانیه)" % _seal_cd
		combat_feedback.emit(msg_cd)
		return {"ok": false, "reason_fa": msg_cd}
	var seal_id: String = SSNEPlayerState.active_seal_id
	var info: Dictionary = SSNEPlayerState.get_seal_info(seal_id)
	if info.is_empty():
		return {"ok": false, "reason_fa": "مُهر فعال یافت نشد."}
	var f_cost: float = float(info.get("focus_cost", 25.0))
	var s_cost: float = float(info.get("stamina_cost", 10.0))
	var hp_cost: int = int(info.get("hp_cost", 0))
	if SSNEPlayerState.focus < f_cost:
		var msg_f: String = "تمرکز کافی نیست (نیاز: %d)" % int(f_cost)
		combat_feedback.emit(msg_f)
		return {"ok": false, "reason_fa": msg_f}
	if hp_cost > 0 and SSNEPlayerState.hp <= hp_cost + 5:
		var msg_h: String = "سلامت برای پرداخت بهای این مُهر کافی نیست."
		combat_feedback.emit(msg_h)
		return {"ok": false, "reason_fa": msg_h}
	if s_cost > 0.0 and not SSNEPlayerState.consume_stamina(s_cost):
		_notify_low_stamina()
		return {"ok": false, "reason_fa": "استقامت کافی نیست."}

	SSNEPlayerState.consume_focus(f_cost)
	if hp_cost > 0:
		SSNEPlayerState.hp = maxi(1, SSNEPlayerState.hp - hp_cost)
		SSNEPlayerState.stats_changed.emit()
	_seal_cd = float(info.get("cooldown_sec", 8.0))
	_combat_lock_timer = 4.5
	_state_timer = 0.28
	_set_combat_state(CombatState.ATTACKING)
	var potency: float = SSNEPlayerState.get_ability_potency_mult()
	var base_p: int = int(roundf(float(info.get("base_power", 20)) * potency))
	var s_name: String = str(info.get("name_fa", seal_id))
	var hit_count: int = 0
	var f_norm: Vector2 = facing_direction.normalized() if facing_direction.length_squared() > 0.001 else Vector2.DOWN

	match seal_id:
		"SEAL-MEMORY":
			SSNEPlayerState.apply_status("MEMORY_ECHO", 6.0)
			_counter_ready_timer = 6.0
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and global_position.distance_to((e as Node2D).global_position) <= 195.0:
					if e.has_method("take_damage"):
						e.call("take_damage", base_p, ((e as Node2D).global_position - global_position).normalized())
						hit_count += 1
					if e.has_method("apply_status_effect"):
						e.call("apply_status_effect", "ARMOR_BREAK", 5.5)
		"SEAL-OATH":
			SSNEPlayerState.stamina = minf(SSNEPlayerState.max_stamina, SSNEPlayerState.stamina + 25.0)
			SSNEPlayerState.apply_status("OATH_WARD", 4.5)
			SSNEPlayerState.apply_status("GUARD", 4.0)
			SSNEPlayerState.stats_changed.emit()
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and global_position.distance_to((e as Node2D).global_position) <= 175.0:
					if e.has_method("apply_status_effect"):
						e.call("apply_status_effect", "SLOW", 4.5)
						e.call("apply_status_effect", "STAGGERED", 0.9)
					hit_count += 1
		"SEAL-FIRE":
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D:
					var dv: Vector2 = (e as Node2D).global_position - global_position
					var d: float = dv.length()
					if d <= 205.0 and (d <= 65.0 or f_norm.dot(dv.normalized()) >= 0.42):
						if e.has_method("take_damage"):
							e.call("take_damage", base_p, dv.normalized())
							hit_count += 1
						if e.has_method("apply_status_effect"):
							e.call("apply_status_effect", "BURN", 4.5)
							e.call("apply_status_effect", "STAGGERED", 1.0)
		"SEAL-BLOOD":
			var target: Node2D = _find_nearest_enemy(180.0, true)
			if target != null and target.has_method("take_damage"):
				target.call("take_damage", base_p, (target.global_position - global_position).normalized())
				if target.has_method("apply_status_effect"):
					target.call("apply_status_effect", "BLEED", 5.0)
				SSNEPlayerState.heal(22)
				hit_count = 1
		"SEAL-WISDOM":
			SSNEPlayerState.apply_status("INSPIRED", 15.0)
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and global_position.distance_to((e as Node2D).global_position) <= 230.0:
					if e.has_method("apply_status_effect"):
						e.call("apply_status_effect", "ARMOR_BREAK", 6.0)
						e.call("apply_status_effect", "SLOW", 5.0)
					hit_count += 1
			if hit_count > 0:
				SSNEPlayerState.restore_focus(float(mini(hit_count, 3) * 8))
		"SEAL-SHADOW":
			_invuln_timer = 0.80
			velocity = f_norm * 560.0
			var target: Node2D = _find_nearest_enemy(200.0, true)
			if target != null and target.has_method("take_damage"):
				target.call("take_damage", base_p, (target.global_position - global_position).normalized())
				if target.has_method("apply_status_effect"):
					target.call("apply_status_effect", "POISON", 5.5)
				hit_count = 1
		"SEAL-FATE":
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and global_position.distance_to((e as Node2D).global_position) <= 215.0:
					if e.has_method("take_damage"):
						e.call("take_damage", base_p, ((e as Node2D).global_position - global_position).normalized())
						hit_count += 1
					if e.has_method("apply_status_effect"):
						e.call("apply_status_effect", "STUN", 1.6)
						e.call("apply_status_effect", "ARMOR_BREAK", 7.0)
			_ability_cd = 0.0

	if hit_count > 0:
		_trigger_hit_stop(0.044)
	if visual_rig != null:
		visual_rig.play_action("emote", 0.36)
		SSNEM16VisualOverhaul.play_seal_vfx(self, global_position, seal_id, global_position + f_norm * 90.0)
		visual_rig.flash_color(Color(0.86, 0.72, 0.36, 1.0), 0.25)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp")
	var feedback_s: String = ("%s فعال شد!" % s_name) if hit_count == 0 else ("%s فعال شد (%d هدف)" % [s_name, hit_count])
	combat_feedback.emit(feedback_s)
	return {"ok": true, "seal_id": seal_id, "hits": hit_count, "reason_fa": feedback_s}

func get_m17_combat_hud_state() -> Dictionary:
	return {
		"heavy_cd": _heavy_cd,
		"seal_cd": _seal_cd,
		"dodge_cd": _dodge_cd,
		"counter_ready": _counter_ready_timer,
		"parry_active": _parry_timer > 0.0,
		"combo_step": _combo_step,
		"buffered_action": _buffered_action,
	}
