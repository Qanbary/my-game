class_name SSNEPlayerController
extends CharacterBody2D
## Modular 2.5D Player Controller with Expanded Hybrid Combat (M1–M6):
## - Soft-lock 3-hit melee combo with distinct weapon behaviors (akinakes / spear / sling)
## - Free-aim ranged sling with status effects (SLOW / BLEED)
## - Active Dodge Roll (i-frames) & Shield Block / Guard Parry
## - 8 Unlockable Combat & Exploration Abilities wired to SSNEPlayerState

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


func set_touch_input(snapped_8dir: Vector2, strength: float) -> void:
	_touch_direction = snapped_8dir
	_touch_strength = clampf(strength, 0.0, 1.0)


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
	var style := SSNEPlayerState.get_equipped_weapon_style()
	var stam_cost := 15.0 if style == "akinakes" else (20.0 if style == "spear" else 17.0)
	if _melee_cd > 0.0 or not SSNEPlayerState.consume_stamina(stam_cost):
		return

	_combo_step = (_combo_step % 3) + 1
	_combo_reset_timer = 1.15
	var base_cd := 0.34 if style == "akinakes" else (0.46 if style == "spear" else 0.40)
	var agi_speed: float = clampf(1.0 - float(int(SSNEPlayerState.attributes.get("agility", 5)) - 5) * 0.02, 0.80, 1.05)
	_melee_cd = base_cd * agi_speed

	var eff_range := melee_range + (28.0 if style == "spear" else 0.0)
	var dmg := SSNEPlayerState.get_effective_melee_damage(melee_damage)
	if _combo_step == 3:
		dmg = int(roundf(float(dmg) * 1.35))

	var crit_chance: float = 0.08 + float(int(SSNEPlayerState.attributes.get("agility", 5)) - 5) * 0.015
	var is_crit := randf() < crit_chance
	if is_crit:
		dmg = int(roundf(float(dmg) * 1.35))

	if visual_rig != null:
		var anim_name := "attack_1" if _combo_step == 1 else ("attack_2" if _combo_step == 2 else "heavy_attack")
		visual_rig.play_action(anim_name, 0.34)
		SSNEM16VisualOverhaul.play_attack_anticipation(self, global_position, facing_direction, _combo_step == 3)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("melee_slash")

	var target := _find_nearest_enemy(eff_range)
	var atk_dir := facing_direction
	if target != null:
		atk_dir = (target.global_position - global_position).normalized()
		facing_direction = atk_dir
		if visual_rig != null:
			visual_rig.set_facing(atk_dir)
		if target.has_method("take_damage"):
			target.call("take_damage", dmg, atk_dir)
			SSNEPlayerState.wear_equipped_slot("weapon", 1)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("combat_foley")
			# Weapon & combo tactical effects
			var fx_note := ""
			if target.has_method("apply_status_effect"):
				if style == "akinakes" and randf() < 0.32:
					target.call("apply_status_effect", "BLEED", 4.5)
					fx_note = " [خونریزی]"
				elif style == "spear" and _combo_step == 3:
					target.call("apply_status_effect", "ARMOR_BREAK", 5.0)
					target.call("apply_status_effect", "STAGGERED", 0.9)
					fx_note = " [شکستن زره + تلوتلو]"
				elif _combo_step == 3:
					target.call("apply_status_effect", "STAGGERED", 0.75)
					fx_note = " [تلوتلو]"
			var crit_txt := " (ضربه کاری!)" if is_crit else ""
			combat_feedback.emit("ضربه %d/3: -%d HP%s%s" % [_combo_step, dmg, crit_txt, fx_note])
	else:
		combat_feedback.emit("ضربه سلاح (%d/3)" % _combo_step)
	_spawn_slash_fx(atk_dir)


func perform_ranged_attack() -> void:
	if _ranged_cd > 0.0 or not SSNEPlayerState.consume_stamina(14.0):
		return
	_ranged_cd = 0.50
	if visual_rig != null:
		visual_rig.play_action("attack_2", 0.28)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("sling_shot")
	var dir := facing_direction.normalized()
	var apply_slow := SSNEPlayerState.get_equipped_weapon_style() == "sling" and randf() < 0.35
	_spawn_sling_projectile(dir, SSNEPlayerState.get_effective_ranged_damage(ranged_damage), apply_slow, false)
	combat_feedback.emit("پرتاب فلاخن (Free-Aim)")


func perform_dodge() -> void:
	var cost := SSNEPlayerState.get_dodge_stamina_cost(16.0)
	if _dodge_cd > 0.0 or not SSNEPlayerState.consume_stamina(cost):
		return
	var cd := 0.85 if SSNEPlayerState.specialization != "SPEC-SCOUT" else 0.64
	_dodge_cd = cd
	_invuln_timer = maxf(_invuln_timer, 0.38)
	var dash_dir := _touch_direction if _touch_strength > 0.1 else facing_direction
	if dash_dir.length_squared() < 0.01:
		dash_dir = Vector2.DOWN
	velocity = dash_dir.normalized() * 540.0
	if visual_rig != null:
		visual_rig.play_action("dodge", 0.34)
		visual_rig.flash_color(Color(0.88, 0.88, 1.0, 0.85), 0.24)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("footstep_sand", -2.0)
	combat_feedback.emit("جاخالی سریع (بدون آسیب لحظه‌ای)")


func perform_guard_block() -> void:
	if not SSNEPlayerState.consume_stamina(14.0):
		return
	SSNEPlayerState.apply_status("GUARD", 2.6)
	if visual_rig != null:
		visual_rig.play_action("block", 0.45)
		visual_rig.flash_color(Color(0.55, 0.80, 1.0, 1.0), 0.25)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("combat_foley", -2.0)
	var enemy := _find_nearest_enemy(110.0)
	if enemy != null and enemy.has_method("apply_status_effect"):
		enemy.call("apply_status_effect", "STAGGERED", 0.85)
		combat_feedback.emit("سپر استوار: دفع ضربه و برهم‌زدن تعادل دشمن!")
	else:
		combat_feedback.emit("حالت دفاع فعال شد (کاهش آسیب به مدت ۲.۶ ثانیه)")


	_parry_timer = SSNEPlayerState.get_parry_window_sec()
	_set_combat_state(CombatState.PARRYING)

func perform_context_ability() -> void:
	var enemy := _find_nearest_enemy(240.0)
	var ab_id := SSNEPlayerState.active_combat_ability if enemy != null else SSNEPlayerState.active_explore_ability
	var info: Dictionary = SSNEPlayerState.ABILITIES.get(ab_id, {})
	if info.is_empty():
		return
	var stam := float(info.get("stamina", 20.0))
	var cd := float(info.get("cooldown", 2.5))
	if _ability_cd > 0.0 or not SSNEPlayerState.consume_stamina(stam):
		return
	_ability_cd = cd
	var potency := SSNEPlayerState.get_ability_potency_mult()

	match ab_id:
		"ABL-DUST-STEP":
			velocity = facing_direction * 520.0
			_invuln_timer = maxf(_invuln_timer, 0.28)
			if visual_rig != null:
				visual_rig.play_action("heavy_attack", 0.38)
				visual_rig.flash_color(Color(0.95, 0.85, 0.45, 1.0), 0.22)
			var burst_dmg := int(roundf(float(SSNEPlayerState.get_effective_melee_damage(melee_damage)) * 0.95 * potency))
			if enemy != null and enemy.global_position.distance_to(global_position) <= 170.0 and enemy.has_method("take_damage"):
				enemy.call("take_damage", burst_dmg, (enemy.global_position - global_position).normalized())
				if SSNEAudio != null:
					SSNEAudio.play_sfx("combat_foley")
			combat_feedback.emit("گام غبار (-%d HP)" % burst_dmg)
		"ABL-SHIELD-BRACE":
			SSNEPlayerState.apply_status("GUARD", 3.2 * potency)
			if visual_rig != null:
				visual_rig.play_action("block", 0.48)
				visual_rig.flash_color(Color(0.55, 0.82, 1.0, 1.0), 0.28)
			if enemy != null and enemy.global_position.distance_to(global_position) <= 145.0 and enemy.has_method("apply_status_effect"):
				enemy.call("apply_status_effect", "STAGGERED", 1.1)
			combat_feedback.emit("سپر استوار فعال شد (کاهش ۶۰٪ آسیب + دفع مهاجم)")
		"ABL-SUNDER-STRIKE":
			if visual_rig != null:
				visual_rig.play_action("heavy_attack", 0.42)
		SSNEM16VisualOverhaul.play_attack_anticipation(self, global_position, facing_direction, true)
				visual_rig.flash_color(Color(1.0, 0.55, 0.35, 1.0), 0.25)
			var sdmg := int(roundf(float(SSNEPlayerState.get_effective_melee_damage(melee_damage)) * 1.25 * potency))
			if enemy != null and enemy.global_position.distance_to(global_position) <= 155.0:
				if enemy.has_method("take_damage"):
					enemy.call("take_damage", sdmg, (enemy.global_position - global_position).normalized())
				if enemy.has_method("apply_status_effect"):
					enemy.call("apply_status_effect", "ARMOR_BREAK", 6.0)
					enemy.call("apply_status_effect", "STAGGERED", 1.0)
				if SSNEAudio != null:
					SSNEAudio.play_sfx("combat_foley")
			_spawn_slash_fx(facing_direction)
			combat_feedback.emit("ضربه شکافنده: -%d HP [شکستن زره]" % sdmg)
		"ABL-CRIPPLE-SHOT":
			if visual_rig != null:
				visual_rig.play_action("attack_2", 0.32)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("sling_shot")
			var dir := (enemy.global_position - global_position).normalized() if enemy != null else facing_direction.normalized()
			var cdmg := int(roundf(float(SSNEPlayerState.get_effective_ranged_damage(ranged_damage)) * 1.2 * potency))
			_spawn_sling_projectile(dir, cdmg, true, true)
			combat_feedback.emit("پرتاب کُندکننده (-%d HP + کُندشدگی و خونریزی)" % cdmg)
		"ABL-STONE-FOCUS":
			var heal_amt := int(roundf(26.0 * potency))
			SSNEPlayerState.heal(heal_amt)
			SSNEPlayerState.clear_status("BLEED")
			if visual_rig != null:
				visual_rig.play_action("emote", 0.42)
				visual_rig.flash_color(Color(0.55, 0.90, 0.72, 1.0), 0.25)
			if SSNEAudio != null:
				SSNEAudio.play_sfx("ui_click")
			combat_feedback.emit("تمرکز سنگ‌خوان (+%d سلامت | رفع خونریزی)" % heal_amt)
		"ABL-FORAGER-EYE":
			SSNEPlayerState.apply_status("FORAGER", 20.0 * potency)
			if visual_rig != null:
				visual_rig.play_action("gather", 0.40)
				visual_rig.flash_color(Color(0.60, 0.95, 0.55, 1.0), 0.25)
			combat_feedback.emit("چشم کاروان فعال شد (+۱ منبع اضافه هنگام برداشت)")
		"ABL-FIELD-MEND":
			var rep := SSNEPlayerState.repair_all_equipped(int(roundf(25.0 * potency)))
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
		SSNEPlayerState.restore_focus(20.0)
		SSNEPlayerState.stamina = minf(SSNEPlayerState.max_stamina, SSNEPlayerState.stamina + 18.0)
		SSNEPlayerState.stats_changed.emit()
		var attacker := _find_nearest_enemy(175.0)
		if attacker != null and attacker.has_method("apply_status_effect"):
			attacker.call("apply_status_effect", "STAGGERED", 1.4)
		if visual_rig != null:
			visual_rig.play_action("block", 0.30)
			SSNEM16VisualOverhaul.play_impact_feedback(self, global_position, "block")
			visual_rig.flash_color(Color(1.0, 0.88, 0.36, 1.0), 0.25)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("seal_stamp")
		combat_feedback.emit("دفع دقیق (PARRY)! +۲۰ تمرکز، +۱۸ استقامت، پنجره ضدحمله فعال شد")
		return
	_invuln_timer = 0.52
	if SSNEAudio != null:
		SSNEAudio.play_sfx("hit_impact")
	if visual_rig != null:
		visual_rig.play_action("block" if SSNEPlayerState.is_status_active("GUARD") else "hit", 0.28)
		visual_rig.flash_color(Color(0.65, 0.82, 1.0, 1.0) if SSNEPlayerState.is_status_active("GUARD") else Color(1.0, 0.35, 0.35, 1.0), 0.22)
	var died := SSNEPlayerState.apply_damage(amount)
	if ResourceLoader.exists("res://scripts/world/m11_visual_polish.gd"):
		var m11_pfx: GDScript = load("res://scripts/world/m11_visual_polish.gd") as GDScript
		if m11_pfx != null:
			m11_pfx.call("spawn_damage_number", self, global_position, "-" + str(amount), Color(1.0, 0.36, 0.32, 1.0), false)
			m11_pfx.call("spawn_hit_sparks", self, global_position, Color(1.0, 0.32, 0.28, 1.0))
	if died:
		if visual_rig != null:
			visual_rig.play_action("death", 0.55)
		SSNEPlayerState.hp = SSNEPlayerState.max_hp
		SSNEPlayerState.stamina = SSNEPlayerState.max_stamina
		SSNEPlayerState.clear_status("BLEED")
		global_position = respawn_position
		combat_feedback.emit("بازگشت به نقطه امن منطقه (سلامت بازیابی شد)")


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
	SSNEPlayerState.regenerate_focus(delta)
	SSNEPlayerState.in_combat = (_combat_lock_timer > 0.0) or (_find_nearest_enemy(320.0) != null)
	if _combo_reset_timer > 0.0:
		_combo_reset_timer -= delta
		if _combo_reset_timer <= 0.0:
			_combo_step = 0
	SSNEPlayerState.regenerate_stamina(delta, 21.0)

	var move_dir := _touch_direction
	var move_strength := _touch_strength

	if move_strength <= 0.001 and allow_keyboard_fallback:
		var kb := _read_keyboard_8dir()
		if kb.length_squared() > 0.01:
			move_dir = kb
			move_strength = 1.0

	var spd_mult := 0.72 if SSNEPlayerState.is_status_active("SLOW") else 1.0
	var target_velocity := move_dir * (max_speed * spd_mult * move_strength)
	if move_strength > 0.001:
		velocity = velocity.move_toward(target_velocity, acceleration * delta)
		if move_dir != facing_direction:
			facing_direction = move_dir
			facing_changed.emit(facing_direction)
			if visual_rig != null:
				visual_rig.set_facing(facing_direction)
			_update_interaction_anchor()
	else:
		velocity = velocity.move_toward(Vector2.ZERO, deceleration * delta)

	move_and_slide()

	if visual_rig != null:
		visual_rig.update_motion(delta, velocity.length() / maxf(max_speed, 1.0))


func _find_nearest_enemy(max_dist: float) -> Node2D:
	var best: Node2D = null
	var best_d := max_dist
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var d := global_position.distance_to((e as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = e as Node2D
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
	var x := 0.0
	var y := 0.0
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
	var best_dist := INF
	for n in _nearby_interactables:
		if not is_instance_valid(n):
			continue
		var d := global_position.distance_squared_to((n as Node2D).global_position)
		if d < best_dist:
			best_dist = d
			best = n
	if best != _active_interactable:
		_active_interactable = best
		nearby_interactable_changed.emit(_active_interactable)


# ==============================================================================
# M14 — COMBAT STATE, HEAVY ATTACK, DAMAGE PIPELINE & SEVEN SEALS EXECUTION
# ==============================================================================

func _set_combat_state(st: int) -> void:
	if combat_state != st:
		combat_state = st
		combat_state_changed.emit(st)


func perform_heavy_attack() -> void:
	var style := SSNEPlayerState.get_equipped_weapon_style()
	var stam_cost := 26.0 if style == "akinakes" else (30.0 if style == "spear" else 28.0)
	if _heavy_cd > 0.0 or not SSNEPlayerState.consume_stamina(stam_cost):
		return
	_heavy_cd = 1.15
	_combat_lock_timer = 4.5
	_set_combat_state(CombatState.ATTACKING)
	var eff_range := melee_range + (32.0 if style == "spear" else 6.0)
	var base_dmg := SSNEPlayerState.get_effective_melee_damage(melee_damage)
	var mult := 1.55 if style == "akinakes" else (1.65 if style == "spear" else 1.50)
	if _counter_ready_timer > 0.0:
		mult *= 1.45
		_counter_ready_timer = 0.0
	var dmg := int(roundf(float(base_dmg) * mult))
	if visual_rig != null:
		visual_rig.play_action("heavy_attack", 0.42)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("melee_slash")
	var target := _find_nearest_enemy(eff_range)
	var atk_dir := facing_direction
	if target != null:
		atk_dir = (target.global_position - global_position).normalized()
		facing_direction = atk_dir
		if visual_rig != null:
			visual_rig.set_facing(atk_dir)
		if target.has_method("take_damage"):
			target.call("take_damage", dmg, atk_dir)
		if target.has_method("apply_status_effect"):
			target.call("apply_status_effect", "ARMOR_BREAK", 6.0)
			target.call("apply_status_effect", "STAGGERED", 1.2)
		SSNEPlayerState.wear_equipped_slot("weapon", 2)
		SSNEPlayerState.restore_focus(8.0)
		combat_feedback.emit("ضربه سنگین (%d آسیب + شکستن زره و تلوتلو)" % dmg)
	else:
		combat_feedback.emit("ضربه سنگین در هوا")
	_spawn_slash_fx(atk_dir)


func perform_seal_ability() -> Dictionary:
	if _seal_cd > 0.0:
		var msg_cd := "مُهر در حال بازیابی است (%.1f ثانیه)" % _seal_cd
		combat_feedback.emit(msg_cd)
		return {"ok": false, "reason_fa": msg_cd}
	var seal_id := SSNEPlayerState.active_seal_id
	var info := SSNEPlayerState.get_seal_info(seal_id)
	if info.is_empty():
		return {"ok": false, "reason_fa": "مُهر فعال یافت نشد."}
	var f_cost := float(info.get("focus_cost", 25.0))
	var s_cost := float(info.get("stamina_cost", 10.0))
	var hp_cost := int(info.get("hp_cost", 0))
	if SSNEPlayerState.focus < f_cost:
		var msg_f := "تمرکز کافی نیست (نیاز: %d)" % int(f_cost)
		combat_feedback.emit(msg_f)
		return {"ok": false, "reason_fa": msg_f}
	if hp_cost > 0 and SSNEPlayerState.hp <= hp_cost + 5:
		var msg_h := "سلامت برای پرداخت بهای این مُهر کافی نیست."
		combat_feedback.emit(msg_h)
		return {"ok": false, "reason_fa": msg_h}
	if s_cost > 0.0 and not SSNEPlayerState.consume_stamina(s_cost):
		combat_feedback.emit("استقامت کافی نیست.")
		return {"ok": false, "reason_fa": "استقامت کافی نیست."}

	SSNEPlayerState.consume_focus(f_cost)
	if hp_cost > 0:
		SSNEPlayerState.hp = maxi(1, SSNEPlayerState.hp - hp_cost)
		SSNEPlayerState.stats_changed.emit()
	_seal_cd = float(info.get("cooldown_sec", 8.0))
	_combat_lock_timer = 4.5
	var potency := SSNEPlayerState.get_ability_potency_mult()
	var base_p := int(roundf(float(info.get("base_power", 20)) * potency))
	var s_name := str(info.get("name_fa", seal_id))
	var hit_count := 0

	match seal_id:
		"SEAL-MEMORY":
			SSNEPlayerState.apply_status("MEMORY_ECHO", 6.0)
			_counter_ready_timer = 6.0
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and global_position.distance_to((e as Node2D).global_position) <= 185.0:
					if e.has_method("take_damage"):
						e.call("take_damage", base_p, ((e as Node2D).global_position - global_position).normalized())
						hit_count += 1
		"SEAL-OATH":
			SSNEPlayerState.stamina = minf(SSNEPlayerState.max_stamina, SSNEPlayerState.stamina + 25.0)
			SSNEPlayerState.apply_status("OATH_WARD", 4.5)
			SSNEPlayerState.apply_status("GUARD", 4.0)
			SSNEPlayerState.stats_changed.emit()
		"SEAL-FIRE":
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and global_position.distance_to((e as Node2D).global_position) <= 190.0:
					if e.has_method("take_damage"):
						e.call("take_damage", base_p, ((e as Node2D).global_position - global_position).normalized())
						hit_count += 1
					if e.has_method("apply_status_effect"):
						e.call("apply_status_effect", "BURN", 4.5)
		"SEAL-BLOOD":
			var target := _find_nearest_enemy(175.0)
			if target != null and target.has_method("take_damage"):
				target.call("take_damage", base_p, (target.global_position - global_position).normalized())
				if target.has_method("apply_status_effect"):
					target.call("apply_status_effect", "BLEED", 5.0)
				SSNEPlayerState.heal(18)
				hit_count = 1
		"SEAL-WISDOM":
			SSNEPlayerState.apply_status("INSPIRED", 15.0)
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and global_position.distance_to((e as Node2D).global_position) <= 220.0:
					if e.has_method("apply_status_effect"):
						e.call("apply_status_effect", "SLOW", 5.0)
					hit_count += 1
		"SEAL-SHADOW":
			_invuln_timer = 0.80
			var target := _find_nearest_enemy(190.0)
			if target != null and target.has_method("take_damage"):
				target.call("take_damage", base_p, (target.global_position - global_position).normalized())
				hit_count = 1
		"SEAL-FATE":
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and e is Node2D and global_position.distance_to((e as Node2D).global_position) <= 210.0:
					if e.has_method("take_damage"):
						e.call("take_damage", base_p, ((e as Node2D).global_position - global_position).normalized())
						hit_count += 1
					if e.has_method("apply_status_effect"):
						e.call("apply_status_effect", "STUN", 1.6)
						e.call("apply_status_effect", "ARMOR_BREAK", 7.0)
			_ability_cd = 0.0

	if visual_rig != null:
		visual_rig.play_action("emote", 0.36)
		SSNEM16VisualOverhaul.play_seal_vfx(self, global_position, seal_id, global_position + facing_direction * 90.0)
		visual_rig.flash_color(Color(0.86, 0.72, 0.36, 1.0), 0.25)
	if SSNEAudio != null:
		SSNEAudio.play_sfx("seal_stamp")
	var feedback_s: String = ("%s فعال شد!" % s_name) if hit_count == 0 else ("%s فعال شد (%d هدف)" % [s_name, hit_count])
	combat_feedback.emit(feedback_s)
	return {"ok": true, "seal_id": seal_id, "hits": hit_count, "reason_fa": feedback_s}

