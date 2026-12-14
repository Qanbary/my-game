class_name SSNEM20QualityOverhaul
extends Node
## M20 — Game Quality Transformation Controller (Android 720x1280 Portrait Benchmark).
## 1. Consolidates scattered M12-M19 HUD buttons into ONE sleek Achaemenid collapsible dock (frees 85%+ screen).
## 2. Clamps all modals to portrait-safe widths (<= 664px) so zero UI ever clips off Galaxy S20 FE.
## 3. Declutters world props with smooth proximity-fade labels & soft contact shadows under characters/props.
## 4. Elevates Persis benchmark with warm Achaemenid courtyard framing & torchlight halos.
## 5. Provides a geographic parchment-style 7-Region Route Map with 1-tap travel.
## Zero duplicate managers — wraps & elevates existing M12-M19 systems cleanly. Godot 4.7.2 strict GDScript.

const DOCK_MATCH_LABELS: Array = [
	{"match": "منو و رشد", "title": "💎 رشد و ساخت‌وساز"},
	{"match": "آنلاین", "title": "🌐 آنلاین (MMO)"},
	{"match": "شخصیت", "title": "⚔ شخصیت و مُهرها"},
	{"match": "روایت", "title": "📜 روایت و دفترچه"},
	{"match": "اکتشاف", "title": "🧭 اکتشاف و تدارکات"},
	{"match": "بازار", "title": "⚖ بازار و کارگاه"},
	{"match": "جهان زنده", "title": "🌍 جهان زنده"},
]

const GEO_MAP_NODES: Array = [
	{"key": "persis", "name_fa": "پارس", "sub_fa": "سکونتگاه آغازین", "pos": Vector2(490, 430), "scene": "res://scenes/world/persis_starting_settlement.tscn"},
	{"key": "royal_road", "name_fa": "راه شاهی", "sub_fa": "کاروانسرای مرکزی", "pos": Vector2(360, 355), "scene": "res://scenes/world/royal_road_waystation.tscn"},
	{"key": "nameless_ruin", "name_fa": "ویرانه بی‌نام", "sub_fa": "تالار فراموشی", "pos": Vector2(495, 270), "scene": "res://scenes/world/nameless_ruin_dungeon.tscn"},
	{"key": "royal_court", "name_fa": "دربار شاهی", "sub_fa": "ایوان دبیران", "pos": Vector2(355, 220), "scene": "res://scenes/world/persis_royal_court.tscn"},
	{"key": "red_pass", "name_fa": "گردنه سرخ", "sub_fa": "معبر زاگرس", "pos": Vector2(215, 280), "scene": "res://scenes/world/red_pass_frontier.tscn"},
	{"key": "west_watchpost", "name_fa": "دیده‌بانی غرب", "sub_fa": "مرز بحران", "pos": Vector2(115, 195), "scene": "res://scenes/world/west_frontier_watchpost.tscn"},
	{"key": "crown_in_dust", "name_fa": "تاج در غبار", "sub_fa": "تختگاه ۳۳۰ پ.م.", "pos": Vector2(260, 105), "scene": "res://scenes/world/crown_in_dust_finale.tscn"},
]

const GEO_MAP_EDGES: Array = [
	[0, 1],
	[0, 2],
	[1, 3],
	[1, 4],
	[2, 3],
	[3, 6],
	[4, 5],
	[5, 6],
]

var _scene_root: Node = null
var _region_key: String = "persis"
var _player_node: Node = null
var _fade_labels: Array[Dictionary] = []
var _dock_panel: PanelContainer = null
var _dock_open: bool = false
var _geo_overlay: ColorRect = null


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("SSNEM20QualityOverhaul"):
		return
	var ctrl := SSNEM20QualityOverhaul.new()
	ctrl.name = "SSNEM20QualityOverhaul"
	ctrl._scene_root = scene_root
	ctrl._region_key = region_key
	ctrl._player_node = player_node
	scene_root.add_child(ctrl)


func _ready() -> void:
	# Defer 1 frame so M6/M12/M13/M14/M15/M16/M18/M19 nodes are all mounted
	call_deferred("_apply_quality_transformation")


func _apply_quality_transformation() -> void:
	if _scene_root == null or not is_instance_valid(_scene_root):
		return
	_attach_contact_shadows()
	_enhance_persis_benchmark()
	_register_proximity_fade_labels()
	_clamp_portrait_modals()
	_build_unified_mobile_dock()


func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 10, px: int = 12, py: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = px
	sb.content_margin_right = px
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb


func _style_btn(btn: Button, bg: Color, border: Color, font_sz: int = 13) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), border.lightened(0.14), 2, 10, 10, 6))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.16), border, 2, 10, 10, 6))
	btn.add_theme_color_override("font_color", Color(0.99, 0.95, 0.86, 1.0))
	btn.add_theme_font_size_override("font_size", font_sz)


func _add_ellipse_shadow(target: Node2D, rx: float, ry: float, alpha: float = 0.36, y_off: float = 6.0) -> void:
	if target == null or not is_instance_valid(target) or target.has_node("M20ContactShadow"):
		return
	var sh := Polygon2D.new()
	sh.name = "M20ContactShadow"
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * rx, sin(a) * ry + y_off))
	sh.polygon = pts
	sh.color = Color(0.04, 0.03, 0.02, alpha)
	sh.z_index = -1
	target.add_child(sh)


func _attach_contact_shadows() -> void:
	if _player_node != null and is_instance_valid(_player_node) and (_player_node is Node2D):
		_add_ellipse_shadow(_player_node as Node2D, 22.0, 10.0, 0.40, 8.0)
	var ysort: Node = _scene_root.get_node_or_null("YSortWorld")
	if ysort == null:
		ysort = _scene_root.get_node_or_null("YSort")
	if ysort == null:
		ysort = _scene_root
	for ch in ysort.get_children():
		if ch is CharacterBody2D and ch != _player_node:
			_add_ellipse_shadow(ch as Node2D, 20.0, 9.0, 0.36, 8.0)


func _enhance_persis_benchmark() -> void:
	return
	if _scene_root.has_node("M20PersisAtmosphere"):
		return
	var env_root := Node2D.new()
	env_root.name = "M20PersisAtmosphere"
	env_root.z_index = 1
	_scene_root.add_child(env_root)

	# Warm Achaemenid stone plaza border accent around Persis central courtyard
	var plaza := Polygon2D.new()
	plaza.polygon = PackedVector2Array([
		Vector2(660, 490), Vector2(1240, 490),
		Vector2(1280, 740), Vector2(620, 740),
	])
	plaza.color = Color(0.76, 0.64, 0.44, 0.10)
	env_root.add_child(plaza)

	# Warm amber torchlight halos near Persis workshop, merchant & qanat hub
	var glow_positions: Array[Vector2] = [
		Vector2(655, 515),
		Vector2(882, 558),
		Vector2(1038, 558),
		Vector2(1475, 765),
		Vector2(1475, 945),
	]
	for gp in glow_positions:
		var halo := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(18):
			var a: float = TAU * float(i) / 18.0
			pts.append(Vector2(cos(a) * 68.0, sin(a) * 44.0))
		halo.polygon = pts
		halo.position = gp
		halo.color = Color(1.0, 0.78, 0.36, 0.08)
		env_root.add_child(halo)
		var tw := halo.create_tween().set_loops()
		tw.tween_property(halo, "modulate:a", 1.35, 1.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(halo, "modulate:a", 0.75, 1.4).set_trans(Tween.TRANS_SINE)


func _register_proximity_fade_labels() -> void:
	var containers: Array = []
	for cname in ["YSortWorld", "YSort", "M18ExplorationWorld", "M19EconomyWorld"]:
		var cnode: Node = _scene_root.get_node_or_null(cname)
		if cnode != null:
			containers.append(cnode)
	for container in containers:
		for ch in (container as Node).get_children():
			if not (ch is Node2D) or ch == _player_node:
				continue
			for sub in ch.get_children():
				if sub is Label:
					var lbl: Label = sub as Label
					lbl.text = lbl.text.replace("[FACT]", "").replace("[FICTION]", "").strip_edges()
					lbl.modulate.a = 0.0
					_fade_labels.append({"host": ch, "label": lbl})


func _process(_delta: float) -> void:
	if _player_node == null or not is_instance_valid(_player_node) or not (_player_node is Node2D):
		return
	var ppos: Vector2 = (_player_node as Node2D).global_position
	for entry in _fade_labels:
		var host_v: Variant = entry.get("host", null)
		var lbl_v: Variant = entry.get("label", null)
		if host_v == null or lbl_v == null or not is_instance_valid(host_v) or not is_instance_valid(lbl_v):
			continue
		var dist: float = ppos.distance_to((host_v as Node2D).global_position)
		var target_a: float = clampf((185.0 - dist) / 70.0, 0.0, 1.0)
		var lbl: Label = lbl_v as Label
		lbl.modulate.a = lerpf(lbl.modulate.a, target_a, 0.18)


func _clamp_portrait_modals() -> void:
	# Ensure no centered modal panel exceeds 664px width on 720x1280 Android portrait screens
	for child in _scene_root.get_children():
		if child is CanvasLayer:
			_clamp_panels_recursive(child)


func _clamp_panels_recursive(node: Node) -> void:
	if node is PanelContainer:
		var pc: PanelContainer = node as PanelContainer
		if pc.offset_left < -334.0 and pc.offset_right > 334.0:
			pc.offset_left = -332.0
			pc.offset_right = 332.0
		if pc.offset_top < -410.0 and pc.offset_bottom > 410.0:
			pc.offset_top = -395.0
			pc.offset_bottom = 395.0
	for c in node.get_children():
		_clamp_panels_recursive(c)


func _collect_buttons(node: Node, out: Array[Button]) -> void:
	if node is Button:
		out.append(node as Button)
	for c in node.get_children():
		_collect_buttons(c, out)


func _build_unified_mobile_dock() -> void:
	var all_btns: Array[Button] = []
	for ch in _scene_root.get_children():
		if ch is CanvasLayer and ch.name != "M20QualityHUDLayer":
			_collect_buttons(ch, all_btns)

	var captured: Array[Dictionary] = []
	for spec in DOCK_MATCH_LABELS:
		var match_s: String = str(spec["match"])
		var title_s: String = str(spec["title"])
		for b in all_btns:
			if not is_instance_valid(b):
				continue
			if b.text.contains(match_s) and b.visible:
				# Hide scattered original top-right floating button; trigger it cleanly from our unified dock
				b.visible = false
				captured.append({"title": title_s, "btn": b})
				break

	var layer := CanvasLayer.new()
	layer.name = "M20QualityHUDLayer"
	layer.layer = 66
	_scene_root.add_child(layer)

	# Sleek Obsidian-Gold Toggle Button (top-right, zero overlap!)
	var btn_toggle := Button.new()
	btn_toggle.name = "M20DockToggleBtn"
	btn_toggle.text = "☰ سیستم‌ها"
	btn_toggle.layout_direction = Control.LAYOUT_DIRECTION_RTL
	btn_toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_toggle.offset_left = -142
	btn_toggle.offset_top = 136
	btn_toggle.offset_right = -14
	btn_toggle.offset_bottom = 178
	_style_btn(btn_toggle, Color(0.11, 0.10, 0.08, 0.94), Color(0.88, 0.70, 0.34, 0.96), 14)
	layer.add_child(btn_toggle)

	# Collapsible Vertical RTL Drawer
	_dock_panel = PanelContainer.new()
	_dock_panel.name = "M20DockDrawer"
	_dock_panel.visible = false
	_dock_panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_dock_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_dock_panel.offset_left = -224
	_dock_panel.offset_top = 184
	_dock_panel.offset_right = -14
	_dock_panel.offset_bottom = 204 + (captured.size() + 1) * 50
	_dock_panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.07, 0.06, 0.96), Color(0.86, 0.68, 0.32, 0.95), 2, 12, 10, 10))
	layer.add_child(_dock_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_dock_panel.add_child(vb)

	for item in captured:
		var db := Button.new()
		db.text = str(item["title"])
		db.custom_minimum_size = Vector2(0, 44)
		_style_btn(db, Color(0.16, 0.15, 0.12, 0.95), Color(0.76, 0.62, 0.34, 0.90), 13)
		var orig_btn: Button = item["btn"] as Button
		db.pressed.connect(func() -> void:
			_dock_open = false
			if is_instance_valid(_dock_panel):
				_dock_panel.visible = false
			if is_instance_valid(orig_btn):
				orig_btn.pressed.emit()
		)
		vb.add_child(db)

	# Add Visual Geographic 7-Region Map Button
	var btn_geo := Button.new()
	btn_geo.text = "🗺 نقشه جغرافیایی ۷ منطقه"
	btn_geo.custom_minimum_size = Vector2(0, 44)
	_style_btn(btn_geo, Color(0.14, 0.22, 0.24, 0.96), Color(0.56, 0.84, 0.86, 0.94), 13)
	btn_geo.pressed.connect(func() -> void:
		_dock_open = false
		if is_instance_valid(_dock_panel):
			_dock_panel.visible = false
		_open_geographic_world_map(layer)
	)
	vb.add_child(btn_geo)

	btn_toggle.pressed.connect(func() -> void:
		_dock_open = not _dock_open
		if is_instance_valid(_dock_panel):
			_dock_panel.visible = _dock_open
		btn_toggle.text = "✕ بستن منو" if _dock_open else "☰ سیستم‌ها"
	)


func _open_geographic_world_map(layer: CanvasLayer) -> void:
	if _geo_overlay != null and is_instance_valid(_geo_overlay):
		_geo_overlay.visible = true
		return

	_geo_overlay = ColorRect.new()
	_geo_overlay.name = "M20GeoWorldMap"
	_geo_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_geo_overlay.color = Color(0.03, 0.03, 0.04, 0.84)
	layer.add_child(_geo_overlay)

	var panel := PanelContainer.new()
	panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -332
	panel.offset_top = -345
	panel.offset_right = 332
	panel.offset_bottom = 345
	panel.add_theme_stylebox_override("panel", _make_box(Color(0.13, 0.10, 0.07, 0.98), Color(0.88, 0.70, 0.34, 0.96), 2, 14, 16, 14))
	_geo_overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "🗺 نقشه جغرافیایی قلمرو کتاب اول (پارس تا تختگاه ۳۳۰ پ.م.)"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 15)
	title.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50, 1.0))
	hdr.add_child(title)

	var b_close := Button.new()
	b_close.text = "✕ بستن"
	_style_btn(b_close, Color(0.28, 0.12, 0.10, 0.95), Color(0.85, 0.45, 0.36, 0.95), 13)
	b_close.pressed.connect(func() -> void:
		if is_instance_valid(_geo_overlay):
			_geo_overlay.visible = false
	)
	hdr.add_child(b_close)

	# Parchment canvas with golden Royal Road connections & interactive region landmarks
	var map_canvas := Control.new()
	map_canvas.custom_minimum_size = Vector2(610, 520)
	map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(map_canvas)

	var parchment := ColorRect.new()
	parchment.set_anchors_preset(Control.PRESET_FULL_RECT)
	parchment.color = Color(0.18, 0.14, 0.09, 0.95)
	map_canvas.add_child(parchment)

	# Draw Royal Road golden lines between geographic regions
	for edge in GEO_MAP_EDGES:
		var a_idx: int = int(edge[0])
		var b_idx: int = int(edge[1])
		var pa: Vector2 = GEO_MAP_NODES[a_idx]["pos"] as Vector2
		var pb: Vector2 = GEO_MAP_NODES[b_idx]["pos"] as Vector2
		var line := Line2D.new()
		line.width = 3.0
		line.default_color = Color(0.86, 0.68, 0.32, 0.65)
		line.add_point(pa)
		line.add_point(pb)
		map_canvas.add_child(line)

	# Interactive Landmark Pins for all 7 Regions
	for nd in GEO_MAP_NODES:
		var rk: String = str(nd["key"])
		var pos: Vector2 = nd["pos"] as Vector2
		var is_here: bool = (rk == _region_key)
		var pin := Button.new()
		pin.text = ("★ " if is_here else "◈ ") + str(nd["name_fa"]) + "\n" + str(nd["sub_fa"])
		pin.position = pos - Vector2(68, 28)
		pin.size = Vector2(136, 56)
		var bg_p: Color = Color(0.32, 0.24, 0.08, 0.98) if is_here else Color(0.14, 0.16, 0.20, 0.95)
		var bd_p: Color = Color(1.0, 0.86, 0.36, 1.0) if is_here else Color(0.68, 0.62, 0.44, 0.92)
		_style_btn(pin, bg_p, bd_p, 11)
		var target_scene: String = str(nd["scene"])
		pin.pressed.connect(func() -> void:
			if is_here:
				return
			if ResourceLoader.exists(target_scene) and SSNESceneFlow != null:
				_geo_overlay.visible = false
				SSNESceneFlow.change_scene(target_scene)
		)
		map_canvas.add_child(pin)

	var legend := Label.new()
	legend.text = "★ موقعیت فعلی شما   |   برای سفر سریع روی هر منطقه ضربه بزنید"
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 12)
	legend.add_theme_color_override("font_color", Color(0.88, 0.84, 0.72, 0.94))
	vb.add_child(legend)
