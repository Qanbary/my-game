extends Node2D
## Book I — Chapter 4: "Fire Under Ash" (LOC-DNG-RUIN01, The Nameless Ruin ~480 BCE)
## Complete explorable dungeon featuring ENY-FIC-003 (Ruin Creature Alpha), ENY-FIC-004 (Ruin Creature Beta),
## Erased Inscription Altar (ITM-FIC-003), multi-phase Boss ENY-BOSS-001 (Faceless Guardian), and South Portal.

const MAIN_MENU_SCENE: String = "res://scenes/menus/main_menu.tscn"
const ROYAL_ROAD_SCENE: String = "res://scenes/world/royal_road_waystation.tscn"
const SELF_SCENE: String = "res://scenes/world/nameless_ruin_dungeon.tscn"
const JOYSTICK_SCENE: PackedScene = preload("res://ui/controls/virtual_joystick.tscn")
const RUIN_CREATURE_SCENE: PackedScene = preload("res://scenes/enemies/ruin_creature.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/enemies/faceless_guardian.tscn")

const WORLD_RECT := Rect2(0.0, 0.0, 2000.0, 1680.0)
const WALL_T: float = 52.0

@onready var ground_layer: Node2D = $GroundLayer
@onready var ysort_world: Node2D = $YSortWorld
@onready var player: SSNEPlayerController = $YSortWorld/Player
@onready var ortho_camera: SSNEOrthoCamera2D = $OrthoCamera2D

var _hud: CanvasLayer
var _joystick: SSNEVirtualJoystick
var _hp_bar: ProgressBar
var _stam_bar: ProgressBar
var _stats_lbl: Label
var _quest_lbl: Label
var _combat_lbl: Label
var _boss_box: VBoxContainer
var _boss_lbl: Label
var _boss_bar: ProgressBar
var _btn_interact: Button

var _dlg_panel: PanelContainer
var _dlg_speaker: Label
var _dlg_body: Label
var _dlg_reward: Label


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	SSNEPlayerState.current_scene_path = SELF_SCENE
	SSNEQuestSystem.on_enter_nameless_ruin()
	player.global_position = SSNEPlayerState.last_player_pos
	player.respawn_position = Vector2(1000, 1460)
	ortho_camera.set_world_bounds(WORLD_RECT)
	ortho_camera.set_target(player)
	if SSNEAudio != null:
		SSNEAudio.start_ambient()

	_build_environment()
	_spawn_dungeon_architecture()
	_spawn_altar_and_portal()
	_spawn_dungeon_enemies_and_boss()
	_build_gameplay_hud()

	player.nearby_interactable_changed.connect(_on_nearby_interactable_changed)
	player.combat_feedback.connect(_on_combat_feedback)
	SSNEPlayerState.stats_changed.connect(_refresh_hud_stats)
	SSNEQuestSystem.quest_updated.connect(func(_q: String, _s: String) -> void: _refresh_quest_banner())
	_refresh_hud_stats()
	_refresh_quest_banner()
	SSNEDiagnostics.log_info("Book1Ch4", "Nameless Ruin Dungeon (LOC-DNG-RUIN01) live and playable")
	SSNEM5WorldEnhancer.enhance_scene(self, "nameless_ruin", player)

func _add_tiled_surface(tex_path: String, rect: Rect2, tint: Color = Color.WHITE) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var tr := TextureRect.new()
	tr.texture = load(tex_path)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.stretch_mode = TextureRect.STRETCH_TILE
	tr.position = rect.position
	tr.size = rect.size
	tr.modulate = tint
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(tr)


func _add_ground_border(rect: Rect2, col: Color, pad: float = 8.0) -> void:
	var f := ColorRect.new()
	f.color = col
	f.position = rect.position - Vector2(pad, pad)
	f.size = rect.size + Vector2(pad * 2.0, pad * 2.0)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(f)


func _add_contact_shadow(host: Node2D, rx: float, ry: float, alpha: float = 0.34, y_off: float = 4.0) -> void:
	if rx <= 0.0:
		return
	var sh := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry + y_off))
	sh.polygon = pts
	sh.color = Color(0.05, 0.04, 0.03, alpha)
	sh.z_index = -1
	host.add_child(sh)


func _build_environment() -> void:
	# 1. Fractured ancient dark basalt flagstones across the ruin complex
	_add_tiled_surface("res://assets/environments/env_nameless_ruin_tile_m12.png", WORLD_RECT)

	# 2. Sunken processional nave leading north to the Faceless Guardian Sanctum
	var nave := Rect2(830.0, 220.0, 340.0, 1340.0)
	_add_ground_border(nave, Color(0.14, 0.16, 0.22, 0.68), 10.0)
	_add_tiled_surface("res://assets/environments/env_nameless_ruin_tile_m12.png", nave, Color(0.84, 0.88, 0.98, 1.0))

	# 3. Ancient Boss Sanctum ash-stone dais (readable high-contrast combat floor)
	var sanctum := Rect2(630.0, 195.0, 740.0, 430.0)
	_add_ground_border(sanctum, Color(0.38, 0.44, 0.56, 0.45), 8.0)
	_add_tiled_surface("res://assets/environments/env_crown_dust_tile_m12.png", sanctum, Color(0.68, 0.72, 0.82, 0.88))

	# 4. Central erased-inscription altar stone plinth apron
	var altar_pad := Rect2(870.0, 680.0, 260.0, 190.0)
	_add_ground_border(altar_pad, Color(0.45, 0.54, 0.68, 0.42), 6.0)
	_add_tiled_surface("res://assets/environments/env_crown_dust_tile_m12.png", altar_pad, Color(0.76, 0.80, 0.88, 0.90))

	_add_wall(Rect2(0, 0, WORLD_RECT.size.x, WALL_T))
	_add_wall(Rect2(0, WORLD_RECT.size.y - WALL_T, WORLD_RECT.size.x, WALL_T))
	_add_wall(Rect2(0, 0, WALL_T, WORLD_RECT.size.y))
	_add_wall(Rect2(WORLD_RECT.size.x - WALL_T, 0, WALL_T, WORLD_RECT.size.y))


func _add_wall(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.position + rect.size * 0.5
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	add_child(body)

	var vis := ColorRect.new()
	vis.color = Color(0.11, 0.10, 0.12, 1.0)
	vis.position = rect.position
	vis.size = rect.size
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_layer.add_child(vis)


func _spawn_dungeon_architecture() -> void:
	var basalt_col_tex: Texture2D = load("res://assets/environments/env_ruin_basalt_column_m20c.png")
	var monolith_tex: Texture2D = load("res://assets/environments/env_ruin_monolith_m12.png")
	var altar_tex: Texture2D = load("res://assets/environments/env_ruin_altar.png")
	var brazier_tex: Texture2D = load("res://assets/environments/env_fire_brazier_m11.png")
	var shattered_tex: Texture2D = load("res://assets/environments/env_shattered_column_m12.png")
	var boulder_tex: Texture2D = load("res://assets/environments/nat_boulder_ast_b1_064.png")

	# Fractured pre-Achaemenid basalt columns & fallen lintels framing the nave (replaces flat env_ruin_pillar)
	for pp in [
		Vector2(745, 1310), Vector2(1255, 1310),
		Vector2(745, 975), Vector2(1255, 975),
		Vector2(665, 555), Vector2(1335, 555),
	]:
		_spawn_ysort_prop(pp, basalt_col_tex, Vector2(1.06, 1.06), Vector2(0, -68), Vector2(72, 34), 48.0)

	# Towering obsidian memory monoliths guarding the Boss Sanctum & side alcoves
	for mp in [Vector2(695, 285), Vector2(1305, 285), Vector2(470, 820), Vector2(1530, 820)]:
		_spawn_ysort_prop(mp, monolith_tex, Vector2(1.12, 1.12), Vector2(0, -82), Vector2(68, 36), 46.0)

	# Bronze fire braziers casting controlled warm-amber contrast along the nave (replaces flat env_ruin_brazier)
	for bp in [Vector2(860, 1145), Vector2(1140, 1145), Vector2(755, 345), Vector2(1245, 345), Vector2(885, 760), Vector2(1115, 760)]:
		_spawn_ysort_prop(bp, brazier_tex, Vector2(0.76, 0.76), Vector2(0, -44), Vector2(30, 18), 24.0)

	# Ancient basalt altar centerpiece behind ITM-FIC-003 (1000, 815)
	_spawn_ysort_prop(Vector2(1000, 735), altar_tex, Vector2(1.12, 1.12), Vector2(0, -68), Vector2(126, 48), 64.0)

	# Collapsed masonry debris & boulders framing the buried perimeter
	_spawn_ysort_prop(Vector2(520, 1180), shattered_tex, Vector2(0.92, 0.92), Vector2(0, -52), Vector2(92, 36), 54.0)
	_spawn_ysort_prop(Vector2(1480, 1180), shattered_tex, Vector2(0.92, 0.92), Vector2(0, -52), Vector2(92, 36), 54.0)
	for rp in [Vector2(420, 520), Vector2(1580, 520), Vector2(440, 1420), Vector2(1560, 1420)]:
		_spawn_ysort_prop(rp, boulder_tex, Vector2(0.95, 0.95), Vector2(0, -34), Vector2(46, 22), 34.0)


func _spawn_ysort_prop(pos: Vector2, tex: Texture2D, scl: Vector2, off: Vector2, col_sz: Vector2, shadow_rx: float = 34.0) -> void:
	if tex == null:
		return
	var host: Node2D
	if col_sz.x > 0.0 and col_sz.y > 0.0:
		var body := StaticBody2D.new()
		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = col_sz
		col.shape = box
		col.position = Vector2(0, -col_sz.y * 0.35)
		body.add_child(col)
		host = body
	else:
		host = Node2D.new()
	host.position = pos
	_add_contact_shadow(host, shadow_rx, shadow_rx * 0.38, 0.34, 4.0)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = scl
	spr.offset = off
	host.add_child(spr)
	ysort_world.add_child(host)


func _spawn_altar_and_portal() -> void:
	# Erased Inscription Altar (ITM-FIC-003) — Real PNG AST-B1-082
	var altar := Node2D.new()
	altar.position = Vector2(1000, 815)
	var spr := Sprite2D.new()
	spr.texture = load("res://assets/items/itm_inscription_copy_ast_b1_082.png")
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.90, 0.90)
	spr.offset = Vector2(0, -18)
	altar.add_child(spr)
	var lbl := Label.new()
	lbl.text = "محراب کتیبه پاک‌شده (ITM-FIC-003)"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", Color(0.96, 0.85, 0.55, 1.0))
	lbl.position = Vector2(-100, -58)
	lbl.size = Vector2(200, 18)
	altar.add_child(lbl)
	altar.add_child(_make_interact_area("ruin_altar", "محراب کتیبه پاک‌شده"))
	ysort_world.add_child(altar)

	# South Portal -> Royal Road Waystation (LOC-RTE-ROYAL)
	var portal := Node2D.new()
	portal.position = Vector2(1000, 1575)
	var rect := ColorRect.new()
	rect.size = Vector2(96, 36)
	rect.position = Vector2(-48, -18)
	rect.color = Color(0.55, 0.85, 0.96, 0.35)
	portal.add_child(rect)
	var plbl := Label.new()
	plbl.text = "بازگشت به راه شاهی (جنوب)"
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plbl.add_theme_font_size_override("font_size", 13)
	plbl.add_theme_color_override("font_color", Color(0.65, 0.90, 1.0, 1.0))
	plbl.position = Vector2(-95, -48)
	plbl.size = Vector2(190, 22)
	portal.add_child(plbl)
	portal.add_child(_make_interact_area("portal_royal_road", "بازگشت به راه شاهی"))
	ysort_world.add_child(portal)


func _make_interact_area(action_key: String, label_text: String) -> Area2D:
	var area := SSNEWorldInteractable.new()
	area.display_name_fa = label_text
	area.canonical_id = action_key
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 60.0
	col.shape = c
	area.add_child(col)
	return area


func _spawn_dungeon_enemies_and_boss() -> void:
	# 2x ENY-FIC-003 (Ruin Creature Alpha — Melee Rusher)
	for pos_a in [Vector2(820, 1100), Vector2(1180, 1020)]:
		var e_a := RUIN_CREATURE_SCENE.instantiate() as SSNERuinCreatureAI
		e_a.is_ranged = false
		e_a.position = pos_a
		ysort_world.add_child(e_a)

	# 2x ENY-FIC-004 (Ruin Creature Beta — Ranged Ash-Bolt Skirmisher)
	for pos_b in [Vector2(660, 860), Vector2(1340, 840)]:
		var e_b := RUIN_CREATURE_SCENE.instantiate() as SSNERuinCreatureAI
		e_b.is_ranged = true
		e_b.position = pos_b
		ysort_world.add_child(e_b)

	# Complete Multi-Phase Boss: ENY-BOSS-001 (Faceless Guardian)
	if not SSNEQuestSystem.objectives.get("q4_boss_defeated", false):
		var boss := BOSS_SCENE.instantiate() as SSNEFacelessGuardianBoss
		boss.position = Vector2(1000, 390)
		boss.boss_hp_changed.connect(_on_boss_hp_changed)
		boss.boss_defeated.connect(_on_boss_defeated)
		ysort_world.add_child(boss)


func _build_gameplay_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 20
	add_child(_hud)

	var hud_bg := ColorRect.new()
	hud_bg.color = Color(0.07, 0.05, 0.04, 0.78)
	hud_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud_bg.offset_bottom = 186
	hud_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(hud_bg)

	var top := MarginContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.add_theme_constant_override("margin_left", 14)
	top.add_theme_constant_override("margin_right", 14)
	top.add_theme_constant_override("margin_top", 40)
	_hud.add_child(top)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 6)
	top.add_child(top_vbox)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	top_vbox.add_child(row1)

	var bars := VBoxContainer.new()
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.add_theme_constant_override("separation", 4)
	row1.add_child(bars)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(0, 18)
	_hp_bar.show_percentage = false
	bars.add_child(_hp_bar)

	_stam_bar = ProgressBar.new()
	_stam_bar.custom_minimum_size = Vector2(0, 12)
	_stam_bar.show_percentage = false
	bars.add_child(_stam_bar)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_font_size_override("font_size", 13)
	bars.add_child(_stats_lbl)

	var btn_heal := _make_hud_btn("توشه", 74, 48)
	btn_heal.pressed.connect(_on_quick_heal)
	row1.add_child(btn_heal)

	var btn_save := _make_hud_btn("ذخیره", 74, 48)
	btn_save.pressed.connect(_on_save_pressed)
	row1.add_child(btn_save)

	var btn_menu := _make_hud_btn("منو", 66, 48)
	btn_menu.pressed.connect(_on_menu_pressed)
	row1.add_child(btn_menu)

	_quest_lbl = Label.new()
	_quest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quest_lbl.add_theme_font_size_override("font_size", 15)
	_quest_lbl.add_theme_color_override("font_color", Color(0.98, 0.87, 0.52, 1.0))
	top_vbox.add_child(_quest_lbl)

	_boss_box = VBoxContainer.new()
	_boss_box.visible = false
	_boss_box.add_theme_constant_override("separation", 4)
	top_vbox.add_child(_boss_box)

	_boss_lbl = Label.new()
	_boss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_lbl.add_theme_font_size_override("font_size", 15)
	_boss_lbl.add_theme_color_override("font_color", Color(1.0, 0.60, 0.30, 1.0))
	_boss_box.add_child(_boss_lbl)

	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(0, 18)
	_boss_bar.show_percentage = false
	_boss_box.add_child(_boss_bar)

	_combat_lbl = Label.new()
	_combat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combat_lbl.add_theme_font_size_override("font_size", 14)
	_combat_lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.65, 1.0))
	_combat_lbl.text = "سیاه‌چال: ویرانه بی‌نام (LOC-DNG-RUIN01)"
	top_vbox.add_child(_combat_lbl)

	_joystick = JOYSTICK_SCENE.instantiate() as SSNEVirtualJoystick
	_joystick.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_joystick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joystick.offset_left = 22
	_joystick.offset_bottom = -34
	_joystick.offset_right = 212
	_joystick.offset_top = -224
	_joystick.direction_changed.connect(func(_r: Vector2, s8: Vector2, st: float) -> void: player.set_touch_input(s8, st))
	_hud.add_child(_joystick)

	var cluster := GridContainer.new()
	cluster.columns = 2
	cluster.add_theme_constant_override("h_separation", 10)
	cluster.add_theme_constant_override("v_separation", 10)
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.offset_left = -250
	cluster.offset_right = -20
	cluster.offset_top = -196
	cluster.offset_bottom = -36
	_hud.add_child(cluster)

	var btn_melee := _make_hud_btn("ضربه", 108, 70)
	btn_melee.pressed.connect(func() -> void: player.perform_melee_attack())
	cluster.add_child(btn_melee)

	var btn_ranged := _make_hud_btn("فلاخن", 108, 70)
	btn_ranged.pressed.connect(func() -> void: player.perform_ranged_attack())
	cluster.add_child(btn_ranged)

	var btn_ability := _make_hud_btn("مهارت", 108, 70)
	btn_ability.pressed.connect(func() -> void: player.perform_context_ability())
	cluster.add_child(btn_ability)

	_btn_interact = _make_hud_btn("تعامل", 108, 70)
	_btn_interact.disabled = true
	_btn_interact.pressed.connect(_on_interact_pressed)
	cluster.add_child(_btn_interact)

	_build_dialogue_panel()


func _make_hud_btn(txt: String, w: int, h: int) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", 16)
	return b


func _build_dialogue_panel() -> void:
	_dlg_panel = PanelContainer.new()
	_dlg_panel.visible = false
	_dlg_panel.set_anchors_preset(Control.PRESET_CENTER)
	_dlg_panel.offset_left = -320
	_dlg_panel.offset_right = 320
	_dlg_panel.offset_top = -170
	_dlg_panel.offset_bottom = 170
	_hud.add_child(_dlg_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_dlg_panel.add_child(vbox)

	_dlg_speaker = Label.new()
	_dlg_speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_speaker.add_theme_font_size_override("font_size", 21)
	_dlg_speaker.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50, 1.0))
	vbox.add_child(_dlg_speaker)

	_dlg_body = Label.new()
	_dlg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_body.add_theme_font_size_override("font_size", 16)
	vbox.add_child(_dlg_body)

	_dlg_reward = Label.new()
	_dlg_reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_reward.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dlg_reward.add_theme_font_size_override("font_size", 14)
	_dlg_reward.add_theme_color_override("font_color", Color(0.68, 0.94, 0.72, 1.0))
	vbox.add_child(_dlg_reward)

	var close_btn := _make_hud_btn("ادامه", 0, 52)
	close_btn.pressed.connect(func() -> void: _dlg_panel.visible = false)
	vbox.add_child(close_btn)


func _on_boss_hp_changed(cur: int, mx: int, phase: int) -> void:
	if _boss_box == null:
		return
	_boss_box.visible = cur > 0
	_boss_bar.max_value = mx
	_boss_bar.value = cur
	_boss_lbl.text = "نگهبان بی‌چهره (ENY-BOSS-001) — فاز %d | %d/%d HP" % [phase, cur, mx]


func _on_boss_defeated() -> void:
	if _boss_box != null:
		_boss_box.visible = false
	_dlg_speaker.text = "پیروزی بر نگهبان بی‌چهره (ENY-BOSS-001)"
	_dlg_body.text = "پیکر بازالتی نگهبان در خاکستر سرد فرو می‌ریزد [FICTION]. نه صدایی می‌ماند و نه نامی؛ اما رونوشت کتیبه و یادداشت‌های ویرانه نشان می‌دهد که فراموشی در پارس تازه آغاز شده است."
	_dlg_reward.text = "مأموریت QST-B1-004 تکمیل شد! +۱۸۰ XP | +۸۵ سکه | +۲۵ بایگانی | +۱۵ پرده‌داران"
	_dlg_panel.visible = true


func _on_quick_heal() -> void:
	var healed := SSNEPlayerState.use_consumable("CON-HERB-INFUSION")
	if healed <= 0:
		healed = SSNEPlayerState.use_consumable("CON-DATE-BREAD")
	if healed > 0:
		_combat_lbl.text = "توشه مصرف شد (+%d HP)" % healed
	else:
		_combat_lbl.text = "توشه در کیف ندارید (از بازرگان راه شاهی بخرید)"


func _on_nearby_interactable_changed(interactable: Node) -> void:
	_btn_interact.disabled = (interactable == null or not is_instance_valid(interactable))


func _on_interact_pressed() -> void:
	var res := player.trigger_interact()
	if res.is_empty():
		return
	var key := str(res.get("canonical_id", ""))
	if key == "portal_royal_road":
		SSNEPlayerState.set_region_transition(ROYAL_ROAD_SCENE, Vector2(1210, 260))
		SSNEPlayerState.save_game(Vector2(1210, 260), ROYAL_ROAD_SCENE)
		SSNESceneFlow.change_scene(ROYAL_ROAD_SCENE)
		return
	if key == "ruin_altar":
		var dlg := SSNEQuestSystem.on_inspect_ruin_altar()
		_dlg_speaker.text = str(dlg.get("speaker", ""))
		_dlg_body.text = str(dlg.get("text", ""))
		_dlg_reward.text = str(dlg.get("reward_note", ""))
		_dlg_panel.visible = true


func _refresh_hud_stats() -> void:
	if _hp_bar != null:
		_hp_bar.max_value = SSNEPlayerState.max_hp
		_hp_bar.value = SSNEPlayerState.hp
	if _stam_bar != null:
		_stam_bar.max_value = SSNEPlayerState.max_stamina
		_stam_bar.value = SSNEPlayerState.stamina
	if _stats_lbl != null:
		_stats_lbl.text = "سطح %d | HP %d/%d | ATK %d | سکه %d" % [
			SSNEPlayerState.level, SSNEPlayerState.hp, SSNEPlayerState.max_hp,
			SSNEPlayerState.get_effective_melee_damage(), SSNEPlayerState.siglos
		]


func _refresh_quest_banner() -> void:
	if _quest_lbl != null:
		_quest_lbl.text = SSNEQuestSystem.get_active_objective_text_fa()


func _on_combat_feedback(txt: String) -> void:
	if _combat_lbl != null:
		_combat_lbl.text = txt


func _on_save_pressed() -> void:
	var ok := SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	_combat_lbl.text = "پیشرفت در ویرانه بی‌نام ذخیره شد" if ok else "خطا در ذخیره"


func _on_menu_pressed() -> void:
	SSNEPlayerState.save_game(player.global_position, SELF_SCENE)
	if _joystick != null:
		_joystick.reset()
	SSNESceneFlow.change_scene(MAIN_MENU_SCENE)
