class_name SSNEWorldMapModal
extends Control
## Seven Seals — Interactive World Map Modal & Top-Right (!) Quest Side-Drawer
## - Full-screen Seven Seals Basalt/Bronze/Lapis map with zoom, pan, compass, landmarks & live hero arrow
## - Top-right "!" button toggles the Quest List side panel right next to the map
## - Clicking an Active Quest highlights its objective zone on the map and offers Overhead 3D GPS Guide
## - Clicking a Completed / Ready-to-Turn-In Quest highlights the exact Turn-In NPC location on the map
## - Exposes live quest zone & objective data to the HUD for proximity-triggered on-screen quest tracking

signal gps_tracking_changed(active: bool, quest_id: String, target_pos: Vector3, label_fa: String, is_turn_in: bool)

const COL_BASALT_DEEP: Color = Color(0.055, 0.063, 0.078, 0.97)
const COL_BASALT_PANEL: Color = Color(0.086, 0.098, 0.118, 0.96)
const COL_BASALT_SLOT: Color = Color(0.068, 0.078, 0.094, 0.95)
const COL_BRONZE: Color = Color(0.74, 0.57, 0.29, 0.96)
const COL_BRONZE_DIM: Color = Color(0.42, 0.33, 0.19, 0.85)
const COL_BRONZE_BRIGHT: Color = Color(0.96, 0.80, 0.44, 1.0)
const COL_LAPIS: Color = Color(0.14, 0.56, 0.64, 0.96)
const COL_LAPIS_GLOW: Color = Color(0.24, 0.80, 0.86, 1.0)
const COL_IVORY: Color = Color(0.96, 0.93, 0.86, 1.0)
const COL_SAND: Color = Color(0.74, 0.69, 0.60, 1.0)
const COL_GOLD_COMPLETE: Color = Color(1.0, 0.84, 0.26, 1.0)

var _player: SSNE3DPlayer = null
var _map_data: Dictionary = {}
var _region_title: String = "روستای چنار"

var _backdrop: ColorRect = null
var _window: PanelContainer = null
var _title_lbl: Label = null
var _quest_toggle_btn: Button = null
var _quest_drawer_panel: PanelContainer = null
var _quest_drawer_open: bool = false
var _last_viewport_size: Vector2 = Vector2.ZERO

# Map Canvas State
var _map_canvas: Control = null
var _map_zoom: float = 1.0
var _map_pan: Vector2 = Vector2.ZERO
var _panning: bool = false
var _pan_last_pos: Vector2 = Vector2.ZERO
var _pulse_t: float = 0.0

# Quest List & Detail State
var _quest_list_vbox: VBoxContainer = null
var _detail_title_lbl: Label = null
var _detail_status_lbl: Label = null
var _detail_objectives_lbl: Label = null
var _detail_turnin_lbl: Label = null
var _btn_gps_toggle: Button = null

var _selected_quest_id: String = ""
var _gps_active: bool = false
var _gps_quest_id: String = ""
var _cached_quests: Array = []


func setup(target_player: SSNE3DPlayer, region_title: String = "روستای چنار") -> void:
	_player = target_player
	_region_title = region_title
	name = "WorldMapModal"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	_sync_modal_bounds(true)


func set_map_data(data: Dictionary) -> void:
	_map_data = data.duplicate(true)
	if _map_data.has("region_title_fa"):
		_region_title = str(_map_data["region_title_fa"])
		if _title_lbl != null:
			_title_lbl.text = "❁ نقشه %s ❁" % _region_title
	refresh_quests()


func open_modal(open_quest_drawer: bool = false) -> void:
	visible = true
	_sync_modal_bounds(true)
	_quest_drawer_open = open_quest_drawer
	if _quest_drawer_panel != null:
		_quest_drawer_panel.visible = _quest_drawer_open
	refresh_quests()
	_update_quest_toggle_btn()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func close_modal() -> void:
	_panning = false
	visible = false


func is_gps_active() -> bool:
	return _gps_active


func get_gps_quest_id() -> String:
	return _gps_quest_id


func set_gps_disabled() -> void:
	_gps_active = false
	_gps_quest_id = ""
	gps_tracking_changed.emit(false, "", Vector3.ZERO, "", false)
	_refresh_selected_quest_detail()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _sync_modal_bounds(force: bool = false) -> void:
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vsize: Vector2 = vp.get_visible_rect().size
	if vsize.x < 100.0 or vsize.y < 100.0:
		return
	if not force and vsize.is_equal_approx(_last_viewport_size):
		return
	_last_viewport_size = vsize
	position = Vector2.ZERO
	size = vsize
	if _backdrop != null:
		_backdrop.position = Vector2.ZERO
		_backdrop.size = vsize
	if _window != null:
		var mx: float = clampf(vsize.x * 0.02, 12.0, 28.0)
		var my: float = clampf(vsize.y * 0.025, 8.0, 20.0)
		_window.position = Vector2(mx, my)
		_window.size = Vector2(vsize.x - mx * 2.0, vsize.y - my * 2.0)


# ==============================================================================
# UI CONSTRUCTION
# ==============================================================================

func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.position = Vector2.ZERO
	_backdrop.color = Color(0.015, 0.02, 0.03, 0.84)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			close_modal()
	)
	add_child(_backdrop)

	_window = PanelContainer.new()
	_window.mouse_filter = Control.MOUSE_FILTER_STOP
	_window.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_DEEP, COL_BRONZE, 2, 14))
	add_child(_window)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_window.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 7)
	margin.add_child(root_vb)

	# --- Top Header Bar: [Close] --- [Map Title] --- [Top-Right "!" Quest Toggle] ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_vb.add_child(header)

	var close_btn := Button.new()
	close_btn.text = "✕ بستن"
	close_btn.custom_minimum_size = Vector2(82, 32)
	_style_btn(close_btn, Color(0.28, 0.09, 0.09, 0.96), Color(0.92, 0.44, 0.36, 1.0), 12, 6)
	close_btn.pressed.connect(close_modal)
	header.add_child(close_btn)

	_title_lbl = Label.new()
	_title_lbl.text = "❁ نقشه %s ❁" % _region_title
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 16)
	_title_lbl.add_theme_color_override("font_color", COL_BRONZE_BRIGHT)
	header.add_child(_title_lbl)

	# Top-right "!" Exclamation Icon Button to toggle Quest List beside the map
	_quest_toggle_btn = Button.new()
	_quest_toggle_btn.text = " !  مأموریت‌ها"
	_quest_toggle_btn.custom_minimum_size = Vector2(124, 34)
	_style_btn(_quest_toggle_btn, Color(0.24, 0.17, 0.06, 0.98), COL_GOLD_COMPLETE, 13, 8)
	_quest_toggle_btn.pressed.connect(func() -> void:
		_quest_drawer_open = not _quest_drawer_open
		if _quest_drawer_panel != null:
			_quest_drawer_panel.visible = _quest_drawer_open
		_update_quest_toggle_btn()
		if _map_canvas != null:
			_map_canvas.queue_redraw()
	)
	header.add_child(_quest_toggle_btn)

	var h_div := ColorRect.new()
	h_div.custom_minimum_size = Vector2(0, 1)
	h_div.color = COL_BRONZE_DIM
	h_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_vb.add_child(h_div)

	# --- Main Body: [Interactive Map Area] + [Right-Side Quest Drawer toggled by "!"] ---
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(body_hb)

	# Left/Main: Map Canvas + Map Options Bar
	var map_vb := VBoxContainer.new()
	map_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_vb.size_flags_stretch_ratio = 1.45
	map_vb.add_theme_constant_override("separation", 6)
	body_hb.add_child(map_vb)

	var map_frame := PanelContainer.new()
	map_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.clip_contents = true
	map_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.07, 0.085, 1.0), COL_BRONZE, 2, 10))
	map_vb.add_child(map_frame)

	_map_canvas = Control.new()
	_map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.clip_contents = true
	_map_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_canvas.draw.connect(_on_map_canvas_draw)
	_map_canvas.gui_input.connect(_on_map_canvas_input)
	map_frame.add_child(_map_canvas)

	# Map Options Toolbar (Zoom In, Zoom Out, Center on Hero, Reset View + Legend)
	var opt_bar := HBoxContainer.new()
	opt_bar.add_theme_constant_override("separation", 6)
	map_vb.add_child(opt_bar)

	var btn_zin := Button.new()
	btn_zin.text = "＋ بزرگ‌نمایی"
	btn_zin.custom_minimum_size = Vector2(96, 28)
	_style_btn(btn_zin, COL_BASALT_PANEL, COL_BRONZE_DIM, 11, 6)
	btn_zin.pressed.connect(func() -> void:
		_map_zoom = clampf(_map_zoom * 1.25, 0.65, 2.8)
		_map_canvas.queue_redraw()
	)
	opt_bar.add_child(btn_zin)

	var btn_zout := Button.new()
	btn_zout.text = "－ کوچک‌نمایی"
	btn_zout.custom_minimum_size = Vector2(98, 28)
	_style_btn(btn_zout, COL_BASALT_PANEL, COL_BRONZE_DIM, 11, 6)
	btn_zout.pressed.connect(func() -> void:
		_map_zoom = clampf(_map_zoom / 1.25, 0.65, 2.8)
		_map_canvas.queue_redraw()
	)
	opt_bar.add_child(btn_zout)

	var btn_hero := Button.new()
	btn_hero.text = "◎ موقعیت من"
	btn_hero.custom_minimum_size = Vector2(96, 28)
	_style_btn(btn_hero, Color(0.09, 0.22, 0.26, 0.96), COL_LAPIS_GLOW, 11, 6)
	btn_hero.pressed.connect(_center_on_player)
	opt_bar.add_child(btn_hero)

	var btn_reset := Button.new()
	btn_reset.text = "کل نقشه"
	btn_reset.custom_minimum_size = Vector2(74, 28)
	_style_btn(btn_reset, COL_BASALT_PANEL, COL_BRONZE_DIM, 11, 6)
	btn_reset.pressed.connect(func() -> void:
		_map_zoom = 1.0
		_map_pan = Vector2.ZERO
		_map_canvas.queue_redraw()
	)
	opt_bar.add_child(btn_reset)

	var legend := Label.new()
	legend.text = "▲ شما   ◉ محدوده مأموریت   ؟ محل تحویل"
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	legend.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 10)
	legend.add_theme_color_override("font_color", COL_SAND)
	opt_bar.add_child(legend)

	# Right Side Panel: Quest List & Selected Quest Controls (toggled by top-right "!")
	_quest_drawer_panel = PanelContainer.new()
	_quest_drawer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_drawer_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_quest_drawer_panel.size_flags_stretch_ratio = 0.78
	_quest_drawer_panel.visible = false
	_quest_drawer_panel.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_PANEL, COL_BRONZE, 2, 10))
	body_hb.add_child(_quest_drawer_panel)

	var qm := MarginContainer.new()
	qm.add_theme_constant_override("margin_left", 8)
	qm.add_theme_constant_override("margin_right", 8)
	qm.add_theme_constant_override("margin_top", 8)
	qm.add_theme_constant_override("margin_bottom", 8)
	_quest_drawer_panel.add_child(qm)

	var q_vb := VBoxContainer.new()
	q_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q_vb.add_theme_constant_override("separation", 6)
	qm.add_child(q_vb)

	var q_hdr := Label.new()
	q_hdr.text = "❗ فهرست مأموریت‌های گرفته‌شده"
	q_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	q_hdr.add_theme_font_size_override("font_size", 13)
	q_hdr.add_theme_color_override("font_color", COL_GOLD_COMPLETE)
	q_vb.add_child(q_hdr)

	var q_scroll := ScrollContainer.new()
	q_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	q_vb.add_child(q_scroll)

	_quest_list_vbox = VBoxContainer.new()
	_quest_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_list_vbox.add_theme_constant_override("separation", 5)
	q_scroll.add_child(_quest_list_vbox)

	# Selected Quest Detail & GPS Activation Box
	var detail_panel := PanelContainer.new()
	detail_panel.add_theme_stylebox_override("panel", _make_panel_style(COL_BASALT_SLOT, COL_LAPIS, 1, 8))
	q_vb.add_child(detail_panel)

	var dm := MarginContainer.new()
	dm.add_theme_constant_override("margin_left", 8)
	dm.add_theme_constant_override("margin_right", 8)
	dm.add_theme_constant_override("margin_top", 6)
	dm.add_theme_constant_override("margin_bottom", 6)
	detail_panel.add_child(dm)

	var d_vb := VBoxContainer.new()
	d_vb.add_theme_constant_override("separation", 4)
	dm.add_child(d_vb)

	_detail_title_lbl = Label.new()
	_detail_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail_title_lbl.add_theme_font_size_override("font_size", 12)
	_detail_title_lbl.add_theme_color_override("font_color", COL_BRONZE_BRIGHT)
	_detail_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_vb.add_child(_detail_title_lbl)

	_detail_status_lbl = Label.new()
	_detail_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail_status_lbl.add_theme_font_size_override("font_size", 10)
	_detail_status_lbl.add_theme_color_override("font_color", COL_LAPIS_GLOW)
	d_vb.add_child(_detail_status_lbl)

	_detail_objectives_lbl = Label.new()
	_detail_objectives_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail_objectives_lbl.add_theme_font_size_override("font_size", 10)
	_detail_objectives_lbl.add_theme_color_override("font_color", COL_IVORY)
	_detail_objectives_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_vb.add_child(_detail_objectives_lbl)

	_detail_turnin_lbl = Label.new()
	_detail_turnin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail_turnin_lbl.add_theme_font_size_override("font_size", 10)
	_detail_turnin_lbl.add_theme_color_override("font_color", COL_GOLD_COMPLETE)
	_detail_turnin_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_vb.add_child(_detail_turnin_lbl)

	_btn_gps_toggle = Button.new()
	_btn_gps_toggle.text = "🧭 فعال‌سازی راهنمای مسیر (GPS)"
	_btn_gps_toggle.custom_minimum_size = Vector2(0, 32)
	_style_btn(_btn_gps_toggle, Color(0.10, 0.34, 0.38, 0.98), COL_LAPIS_GLOW, 11, 6)
	_btn_gps_toggle.pressed.connect(_on_gps_toggle_pressed)
	d_vb.add_child(_btn_gps_toggle)


# ==============================================================================
# LIVE QUEST DATA BRIDGE (SHARED WITH PROXIMITY HUD)
# ==============================================================================

func get_live_quest_entries() -> Array:
	var out: Array = []
	var q_zones: Dictionary = _map_data.get("quest_zones", {}) as Dictionary
	var q_states: Dictionary = SSNEQuestSystem.quest_states if SSNEQuestSystem != null else {"QST-B1-001": "ACTIVE"}
	var objs: Dictionary = SSNEQuestSystem.objectives if SSNEQuestSystem != null else {}

	# Canonical quest metadata for Book I — Chenar Village & surrounding regions
	var defs: Array = [
		{
			"id": "QST-B1-001",
			"title_fa": "سنگ بی‌نام و راز هفت خط",
			"zone_pos": q_zones.get("QST-B1-001_zone", Vector3(8.0, 0.0, -36.0)),
			"zone_radius": float(q_zones.get("QST-B1-001_radius", 16.0)),
			"zone_name_fa": "مظهر قنات و سنگ بی‌نام (شمال چنار)",
			"turn_in_pos": q_zones.get("QST-B1-001_turnin", Vector3(14.0, 0.0, -14.0)),
			"turn_in_name_fa": "آذربد — بایگانی چنار (H02)",
			"items": [
				{"text": "بررسی سنگ سیاه", "cur": 1 if bool(objs.get("q1_inspected_stone", false)) else 0, "req": 1},
				{"text": "گفت‌وگو با مهرآیین", "cur": 1 if bool(objs.get("q1_talked_mehrayin", false)) else 0, "req": 1},
				{"text": "گزارش به آذربد", "cur": 1 if bool(objs.get("q1_talked_azarbod", false)) else 0, "req": 1},
			],
		},
		{
			"id": "QST-B1-002",
			"title_fa": "پیمان آب قنات چنار",
			"zone_pos": q_zones.get("QST-B1-002_zone", Vector3(26.0, 0.0, -8.0)),
			"zone_radius": float(q_zones.get("QST-B1-002_radius", 18.0)),
			"zone_name_fa": "کانال قنات و شرق آبادی",
			"turn_in_pos": q_zones.get("QST-B1-002_turnin", Vector3(14.0, 0.0, -14.0)),
			"turn_in_name_fa": "آذربد — بایگانی چنار (H02)",
			"items": [
				{"text": "بررسی کانال قنات", "cur": 1 if bool(objs.get("q2_inspected_qanat", false)) else 0, "req": 1},
				{"text": "شکست راهزنان جاده", "cur": int(objs.get("q2_bandits_defeated", 0)), "req": maxi(1, int(objs.get("q2_bandits_target", 2)))},
			],
		},
		{
			"id": "QST-B1-003",
			"title_fa": "پیام رمزگذاری‌شده راه شاهی",
			"zone_pos": q_zones.get("QST-B1-003_zone", Vector3(36.0, 0.0, -3.0)),
			"zone_radius": float(q_zones.get("QST-B1-003_radius", 18.0)),
			"zone_name_fa": "کاروانسرا و گذرگاه راه شاهی",
			"turn_in_pos": q_zones.get("QST-B1-003_turnin", Vector3(34.0, 0.0, 4.0)),
			"turn_in_name_fa": "مرد سه‌سایه — کاروانسرا (C02)",
			"items": [
				{"text": "یافتن پیام رمزگذاری‌شده", "cur": 1 if bool(objs.get("q3_found_coded_msg", false)) else 0, "req": 1},
				{"text": "شکست راهزنان کاروان", "cur": int(objs.get("q3_road_bandits_defeated", 0)), "req": maxi(1, int(objs.get("q3_road_bandits_target", 2)))},
			],
		},
		{
			"id": "M15-MAIN-C1",
			"title_fa": "پژواکِ زمین در روستای چنار",
			"zone_pos": q_zones.get("M15-MAIN-C1_zone", Vector3(0.0, 0.0, 0.0)),
			"zone_radius": float(q_zones.get("M15-MAIN-C1_radius", 15.0)),
			"zone_name_fa": "حوض هشت‌ضلعی و میدان چنار (C01)",
			"turn_in_pos": q_zones.get("M15-MAIN-C1_turnin", Vector3(14.0, 0.0, -14.0)),
			"turn_in_name_fa": "آذربد — بایگانی چنار (H02)",
			"items": [
				{"text": "بررسی نشانه چنار کهن", "cur": 1 if bool(objs.get("q1_inspected_stone", false)) else 0, "req": 1},
			],
		},
	]

	for d in defs:
		var qid: String = str(d["id"])
		var raw_state: String = str(q_states.get(qid, "AVAILABLE"))
		if raw_state != "ACTIVE" and raw_state != "COMPLETED":
			continue
		var items: Array = d["items"] as Array
		var done_cnt: int = 0
		var req_cnt: int = 0
		for it in items:
			var cur: int = mini(int(it["cur"]), int(it["req"]))
			done_cnt += cur
			req_cnt += int(it["req"])
		var all_obj_done: bool = (req_cnt > 0 and done_cnt >= req_cnt)
		var status_key: String = "COMPLETED" if raw_state == "COMPLETED" else ("READY_TURN_IN" if all_obj_done else "ACTIVE")
		var entry: Dictionary = d.duplicate(true)
		entry["status"] = status_key
		entry["done_cnt"] = done_cnt
		entry["req_cnt"] = maxi(1, req_cnt)
		out.append(entry)

	return out


func refresh_quests() -> void:
	_cached_quests = get_live_quest_entries()
	if _selected_quest_id.is_empty() and not _cached_quests.is_empty():
		_selected_quest_id = str(_cached_quests[0]["id"])
	_update_quest_toggle_btn()
	_rebuild_quest_list_ui()
	_refresh_selected_quest_detail()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _update_quest_toggle_btn() -> void:
	if _quest_toggle_btn == null:
		return
	var cnt: int = _cached_quests.size()
	if _quest_drawer_open:
		_quest_toggle_btn.text = " !  بستن لیست (%d)" % cnt
		_style_btn(_quest_toggle_btn, Color(0.12, 0.34, 0.38, 0.98), COL_LAPIS_GLOW, 12, 8)
	else:
		_quest_toggle_btn.text = " !  مأموریت‌ها (%d)" % cnt
		_style_btn(_quest_toggle_btn, Color(0.26, 0.18, 0.06, 0.98), COL_GOLD_COMPLETE, 12, 8)


func _rebuild_quest_list_ui() -> void:
	if _quest_list_vbox == null:
		return
	for ch in _quest_list_vbox.get_children():
		ch.queue_free()

	if _cached_quests.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "هیچ مأموریت فعالی ثبت نشده است."
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.add_theme_color_override("font_color", COL_SAND)
		_quest_list_vbox.add_child(empty_lbl)
		return

	for q in _cached_quests:
		var qid: String = str(q["id"])
		var status: String = str(q["status"])
		var is_sel: bool = (qid == _selected_quest_id)
		var is_gps: bool = (_gps_active and _gps_quest_id == qid)

		var card := Button.new()
		card.custom_minimum_size = Vector2(0, 48)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.alignment = HORIZONTAL_ALIGNMENT_RIGHT

		var badge: String = "● در جریان"
		var border_col: Color = COL_BRONZE_DIM
		if status == "COMPLETED":
			badge = "؟ تکمیل‌شده (محل تحویل)"
			border_col = COL_GOLD_COMPLETE
		elif status == "READY_TURN_IN":
			badge = "؟ آماده تحویل"
			border_col = COL_GOLD_COMPLETE
		if is_sel:
			border_col = COL_LAPIS_GLOW

		var gps_tag: String = "  [🧭 GPS]" if is_gps else ""
		card.text = "%s\n%s  (%d/%d)%s" % [str(q["title_fa"]), badge, int(q["done_cnt"]), int(q["req_cnt"]), gps_tag]
		_style_btn(card, Color(0.11, 0.14, 0.18, 0.96) if is_sel else COL_BASALT_SLOT, border_col, 11, 8)
		var qid_copy: String = qid
		card.pressed.connect(func() -> void:
			_select_quest(qid_copy, true)
		)
		_quest_list_vbox.add_child(card)


func _find_quest_by_id(qid: String) -> Dictionary:
	for q in _cached_quests:
		if str(q["id"]) == qid:
			return q as Dictionary
	return {}


func _select_quest(qid: String, focus_on_map: bool) -> void:
	_selected_quest_id = qid
	_rebuild_quest_list_ui()
	_refresh_selected_quest_detail()
	if focus_on_map:
		var q: Dictionary = _find_quest_by_id(qid)
		if not q.is_empty():
			var status: String = str(q["status"])
			var target: Vector3 = (q["turn_in_pos"] as Vector3) if (status == "COMPLETED" or status == "READY_TURN_IN") else (q["zone_pos"] as Vector3)
			_center_on_world_pos(target)
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _refresh_selected_quest_detail() -> void:
	if _detail_title_lbl == null:
		return
	var q: Dictionary = _find_quest_by_id(_selected_quest_id)
	if q.is_empty():
		_detail_title_lbl.text = "یک مأموریت انتخاب کنید"
		_detail_status_lbl.text = "محدوده انجام یا محل تحویل روی نقشه نمایش داده می‌شود"
		_detail_objectives_lbl.text = ""
		_detail_turnin_lbl.text = ""
		_btn_gps_toggle.visible = false
		return

	var status: String = str(q["status"])
	_detail_title_lbl.text = str(q["title_fa"])
	if status == "COMPLETED" or status == "READY_TURN_IN":
		_detail_status_lbl.text = "وضعیت: تکمیل‌شده — محل تحویل روی نقشه مشخص شد"
		_detail_status_lbl.add_theme_color_override("font_color", COL_GOLD_COMPLETE)
		_detail_turnin_lbl.text = "📍 محل تحویل: %s" % str(q["turn_in_name_fa"])
	else:
		_detail_status_lbl.text = "محدوده انجام: %s" % str(q["zone_name_fa"])
		_detail_status_lbl.add_theme_color_override("font_color", COL_LAPIS_GLOW)
		_detail_turnin_lbl.text = ""

	var lines: Array = []
	for it in (q["items"] as Array):
		var cur: int = mini(int(it["cur"]), int(it["req"]))
		var req: int = int(it["req"])
		var mark: String = "✓" if cur >= req else "○"
		lines.append("%s %s (%d/%d)" % [mark, str(it["text"]), cur, req])
	_detail_objectives_lbl.text = "\n".join(lines)

	_btn_gps_toggle.visible = true
	var is_this_gps: bool = (_gps_active and _gps_quest_id == _selected_quest_id)
	if is_this_gps:
		_btn_gps_toggle.text = "🧭 خاموش کردن راهنمای مسیر (GPS)"
		_style_btn(_btn_gps_toggle, Color(0.28, 0.14, 0.08, 0.98), COL_BRONZE_BRIGHT, 11, 6)
	else:
		_btn_gps_toggle.text = "🧭 فعال‌سازی راهنمای مسیر بالای سر (GPS)"
		_style_btn(_btn_gps_toggle, Color(0.10, 0.34, 0.38, 0.98), COL_LAPIS_GLOW, 11, 6)


func _on_gps_toggle_pressed() -> void:
	var q: Dictionary = _find_quest_by_id(_selected_quest_id)
	if q.is_empty():
		return
	if _gps_active and _gps_quest_id == _selected_quest_id:
		set_gps_disabled()
		return
	var status: String = str(q["status"])
	var is_turn_in: bool = (status == "COMPLETED" or status == "READY_TURN_IN")
	var target: Vector3 = (q["turn_in_pos"] as Vector3) if is_turn_in else (q["zone_pos"] as Vector3)
	var lbl: String = ("تحویل: " + str(q["turn_in_name_fa"])) if is_turn_in else str(q["title_fa"])
	_gps_active = true
	_gps_quest_id = _selected_quest_id
	gps_tracking_changed.emit(true, _gps_quest_id, target, lbl, is_turn_in)
	_rebuild_quest_list_ui()
	_refresh_selected_quest_detail()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


# ==============================================================================
# MAP PROJECTION, PANNING & CUSTOM TOPOGRAPHIC DRAWING
# ==============================================================================

func _world_to_map(wpos: Vector3) -> Vector2:
	if _map_canvas == null:
		return Vector2.ZERO
	var sz: Vector2 = _map_canvas.size
	var half_x: float = maxf(25.0, float(_map_data.get("world_half_x", 72.0)))
	var half_z: float = maxf(25.0, float(_map_data.get("world_half_z", 72.0)))
	var scale_px: float = minf(sz.x / (half_x * 2.15), sz.y / (half_z * 2.15)) * _map_zoom
	var center: Vector2 = sz * 0.5 + _map_pan
	return Vector2(center.x + wpos.x * scale_px, center.y + wpos.z * scale_px)


func _world_radius_to_map_px(radius_m: float) -> float:
	if _map_canvas == null:
		return 24.0
	var sz: Vector2 = _map_canvas.size
	var half_x: float = maxf(25.0, float(_map_data.get("world_half_x", 72.0)))
	var half_z: float = maxf(25.0, float(_map_data.get("world_half_z", 72.0)))
	var scale_px: float = minf(sz.x / (half_x * 2.15), sz.y / (half_z * 2.15)) * _map_zoom
	return maxf(18.0, radius_m * scale_px)


func _center_on_world_pos(wpos: Vector3) -> void:
	if _map_canvas == null:
		return
	var sz: Vector2 = _map_canvas.size
	var half_x: float = maxf(25.0, float(_map_data.get("world_half_x", 72.0)))
	var half_z: float = maxf(25.0, float(_map_data.get("world_half_z", 72.0)))
	var scale_px: float = minf(sz.x / (half_x * 2.15), sz.y / (half_z * 2.15)) * _map_zoom
	_map_pan = Vector2(-wpos.x * scale_px, -wpos.z * scale_px)
	_map_canvas.queue_redraw()


func _center_on_player() -> void:
	if _player != null:
		_center_on_world_pos(_player.global_position)


func _on_map_canvas_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_panning = mb.pressed
			_pan_last_pos = mb.position
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_map_zoom = clampf(_map_zoom * 1.15, 0.65, 2.8)
			_map_canvas.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_map_zoom = clampf(_map_zoom / 1.15, 0.65, 2.8)
			_map_canvas.queue_redraw()
	elif ev is InputEventMouseMotion and _panning:
		var mm := ev as InputEventMouseMotion
		_map_pan += mm.position - _pan_last_pos
		_pan_last_pos = mm.position
		_map_canvas.queue_redraw()
	elif ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		_panning = st.pressed
		_pan_last_pos = st.position
	elif ev is InputEventScreenDrag and _panning:
		var sd := ev as InputEventScreenDrag
		_map_pan += sd.position - _pan_last_pos
		_pan_last_pos = sd.position
		_map_canvas.queue_redraw()


func _on_map_canvas_draw() -> void:
	if _map_canvas == null:
		return
	var sz: Vector2 = _map_canvas.size
	var font: Font = ThemeDB.fallback_font

	# 1. Ancient Slate-Parchment Topographic Base
	_map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.085, 0.092, 0.105, 1.0), true)

	# Subtle stone grid
	var step: float = maxf(24.0, 44.0 * _map_zoom)
	var ox: float = fmod(sz.x * 0.5 + _map_pan.x, step)
	var oy: float = fmod(sz.y * 0.5 + _map_pan.y, step)
	var grid_col := Color(0.38, 0.32, 0.22, 0.14)
	var gx: float = ox
	while gx < sz.x:
		_map_canvas.draw_line(Vector2(gx, 0.0), Vector2(gx, sz.y), grid_col, 1.0)
		gx += step
	var gy: float = oy
	while gy < sz.y:
		_map_canvas.draw_line(Vector2(0.0, gy), Vector2(sz.x, gy), grid_col, 1.0)
		gy += step

	# Region boundary frame
	var hx: float = float(_map_data.get("world_half_x", 72.0))
	var hz: float = float(_map_data.get("world_half_z", 72.0))
	var tl: Vector2 = _world_to_map(Vector3(-hx, 0.0, -hz))
	var br: Vector2 = _world_to_map(Vector3(hx, 0.0, hz))
	_map_canvas.draw_rect(Rect2(tl, br - tl), Color(0.12, 0.115, 0.10, 0.55), true)
	_map_canvas.draw_rect(Rect2(tl, br - tl), COL_BRONZE_DIM, false, 2.0)

	# 2. Village Roads & Landmarks
	var landmarks: Array = _map_data.get("landmarks", []) as Array
	var plaza_p: Vector2 = _world_to_map(Vector3.ZERO)
	for lm in landmarks:
		var lpos: Vector3 = lm.get("pos", Vector3.ZERO) as Vector3
		var mp: Vector2 = _world_to_map(lpos)
		_map_canvas.draw_line(plaza_p, mp, Color(0.46, 0.37, 0.24, 0.30), 2.0)

	for lm in landmarks:
		var lpos: Vector3 = lm.get("pos", Vector3.ZERO) as Vector3
		var lname: String = str(lm.get("name_fa", ""))
		var lcol: Color = lm.get("color", COL_BRONZE) as Color
		var mp: Vector2 = _world_to_map(lpos)
		_map_canvas.draw_circle(mp, 5.5, Color(0.07, 0.08, 0.10, 0.95))
		_map_canvas.draw_circle(mp, 4.0, lcol)
		if font != null and not lname.is_empty():
			_map_canvas.draw_string(font, mp + Vector2(-28.0, 16.0), lname, HORIZONTAL_ALIGNMENT_CENTER, 80.0, 10, COL_SAND)

	# 3. Quest Zones (Active) & Turn-In Locations (Completed / Ready-to-Turn-In)
	var pulse: float = 0.5 + 0.5 * sin(_pulse_t * 3.6)
	for q in _cached_quests:
		var qid: String = str(q["id"])
		var status: String = str(q["status"])
		var is_sel: bool = (qid == _selected_quest_id)
		var is_turn_in: bool = (status == "COMPLETED" or status == "READY_TURN_IN")

		if is_turn_in:
			var tpos: Vector3 = q["turn_in_pos"] as Vector3
			var tp: Vector2 = _world_to_map(tpos)
			var r_ring: float = (18.0 + pulse * 6.0) if is_sel else 11.0
			_map_canvas.draw_circle(tp, r_ring, Color(1.0, 0.84, 0.24, 0.22 if is_sel else 0.12))
			_map_canvas.draw_arc(tp, r_ring, 0.0, TAU, 32, COL_GOLD_COMPLETE, 2.5 if is_sel else 1.5)
			_map_canvas.draw_circle(tp, 8.5, Color(0.18, 0.13, 0.04, 0.96))
			if font != null:
				_map_canvas.draw_string(font, tp + Vector2(-4.0, 4.0), "؟", HORIZONTAL_ALIGNMENT_CENTER, 12.0, 13, COL_GOLD_COMPLETE)
				if is_sel:
					_map_canvas.draw_string(font, tp + Vector2(-60.0, -r_ring - 6.0), "محل تحویل: " + str(q["turn_in_name_fa"]), HORIZONTAL_ALIGNMENT_CENTER, 140.0, 11, COL_GOLD_COMPLETE)
		else:
			var zpos: Vector3 = q["zone_pos"] as Vector3
			var zp: Vector2 = _world_to_map(zpos)
			var rad_px: float = _world_radius_to_map_px(float(q.get("zone_radius", 16.0)))
			if is_sel:
				_map_canvas.draw_circle(zp, rad_px, Color(0.18, 0.72, 0.80, 0.18 + pulse * 0.08))
				_map_canvas.draw_arc(zp, rad_px, 0.0, TAU, 40, COL_LAPIS_GLOW, 2.5)
				_map_canvas.draw_arc(zp, rad_px * (0.72 + pulse * 0.14), 0.0, TAU, 32, Color(0.96, 0.80, 0.44, 0.55), 1.5)
				if font != null:
					_map_canvas.draw_string(font, zp + Vector2(-65.0, -rad_px - 6.0), "محدوده: " + str(q["title_fa"]), HORIZONTAL_ALIGNMENT_CENTER, 150.0, 11, COL_LAPIS_GLOW)
			else:
				_map_canvas.draw_arc(zp, maxf(10.0, rad_px * 0.45), 0.0, TAU, 24, Color(0.24, 0.78, 0.84, 0.50), 1.2)

	# 4. GPS Guide Line (if active)
	if _gps_active and _player != null:
		var gq: Dictionary = _find_quest_by_id(_gps_quest_id)
		if not gq.is_empty():
			var is_ti: bool = (str(gq["status"]) == "COMPLETED" or str(gq["status"]) == "READY_TURN_IN")
			var gtarget: Vector3 = (gq["turn_in_pos"] as Vector3) if is_ti else (gq["zone_pos"] as Vector3)
			var p_mp: Vector2 = _world_to_map(_player.global_position)
			var t_mp: Vector2 = _world_to_map(gtarget)
			_map_canvas.draw_dashed_line(p_mp, t_mp, COL_GOLD_COMPLETE if is_ti else COL_LAPIS_GLOW, 2.2, 8.0)

	# 5. Live Player Position Arrow
	if _player != null:
		var pp: Vector2 = _world_to_map(_player.global_position)
		_map_canvas.draw_circle(pp, 11.0 + pulse * 3.0, Color(0.24, 0.84, 0.92, 0.22))
		_map_canvas.draw_circle(pp, 7.0, Color(0.05, 0.08, 0.12, 0.98))
		_map_canvas.draw_circle(pp, 5.2, Color(0.98, 0.96, 0.88, 1.0))
		_map_canvas.draw_arc(pp, 7.2, 0.0, TAU, 20, COL_LAPIS_GLOW, 2.0)

	# 6. Top-Left Compass Rose
	var comp_c := Vector2(30.0, 30.0)
	_map_canvas.draw_circle(comp_c, 18.0, Color(0.05, 0.06, 0.08, 0.84))
	_map_canvas.draw_arc(comp_c, 18.0, 0.0, TAU, 24, COL_BRONZE, 1.5)
	if font != null:
		_map_canvas.draw_string(font, comp_c + Vector2(-4.0, -4.0), "ش", HORIZONTAL_ALIGNMENT_CENTER, 12.0, 10, COL_BRONZE_BRIGHT)


func _process(delta: float) -> void:
	if not visible:
		return
	_sync_modal_bounds(false)
	_pulse_t += delta
	if _map_canvas != null:
		_map_canvas.queue_redraw()


# ==============================================================================
# STYLE HELPERS
# ==============================================================================

func _make_panel_style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	return s


func _style_btn(btn: Button, bg: Color, border: Color, font_size: int, radius: int) -> void:
	var normal := _make_panel_style(bg, border, 1, radius)
	var hover := _make_panel_style(bg.lightened(0.12), border.lightened(0.14), 2, radius)
	var pressed := _make_panel_style(bg.darkened(0.15), COL_LAPIS_GLOW, 2, radius)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COL_IVORY)
	btn.add_theme_color_override("font_hover_color", COL_BRONZE_BRIGHT)
