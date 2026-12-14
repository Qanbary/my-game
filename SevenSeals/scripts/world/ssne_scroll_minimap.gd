extends Control
## ==============================================================================
## SEVEN SEALS — MODEL 2 VERTICAL LEATHER SCROLL MINIMAP (ANCIENT CARTOGRAPHY)
## ==============================================================================
## Top-Right HUD Widget (LTR-pinned, Drag-to-Move & Resizable via Settings):
##   - Top & bottom sculpted leather-wrapped rollers with hammered-bronze end-caps
##   - Hand-inked aged parchment map with authentic ancient cartographic symbols:
##       * Winding ink-outlined river with ripple strokes
##       * Dashed sepia caravan roads & cobble plazas
##       * Miniature ink-outlined buildings with cast drop-shadows
##       * Tiny cartographic cypress/plane-tree icons & northern Zagros mountain peaks
##       * Ornate 8-point vintage compass rose (North)
##       * Live 360-degree rotating Persian turquoise player arrowhead, enemy & NPC markers
##   - Integrated stitched dark-leather bottom apron directly above the bottom roller:
##       * Row 1: Historical Date & Live Game Clock
##       * Row 2: Village & Live District
##   - Persistent Layout (user://minimap_layout.cfg):
##       * Drag anywhere on screen in Edit Mode (touch & mouse)
##       * Scale from 65% to 150% via Settings / HUD Layout sliders
## ==============================================================================

const SCROLL_W: float = 216.0
const SCROLL_H: float = 252.0
const ROLLER_H: float = 18.0
const PARCH_X: float = 14.0
const PARCH_W: float = 188.0
const PARCH_Y: float = 17.0
const PARCH_H: float = 160.0
const APRON_Y: float = 177.0
const APRON_H: float = 57.0
const LAYOUT_CFG_PATH: String = "user://minimap_layout.cfg"

var _player_pos: Vector3 = Vector3.ZERO
var _player_yaw: float = 0.0
var _buildings: Array = []          # Array of { "pos": Vector3, "size": Vector2, "is_plaza": bool }
var _river_pts: Array = []          # Ordered world points of the winding Chenar river
var _road_segs: Array = []          # Array of [Vector3, Vector3]
var _tree_icons: Array = []         # Array of { "pos": Vector3, "is_cypress": bool }
var _enemies: Array = []
var _npcs: Array = []
var _map_scale: float = 1.95        # Pixels per world meter (tap parchment to cycle)

var _date_time_lbl: Label = null
var _location_lbl: Label = null
var _done_edit_btn: Button = null
var _redraw_accum: float = 0.0

# User-customizable screen placement & size (persisted in user://minimap_layout.cfg)
var _edit_mode: bool = false
var _dragging: bool = false
var _drag_touch_idx: int = -1
var _drag_grab_offset: Vector2 = Vector2.ZERO
var _ui_scale: float = 1.0
var _custom_positioned: bool = false


func _init() -> void:
	# Lock LTR coordinate space so internal parchment/apron rects never mirror under Persian RTL
	layout_direction = Control.LAYOUT_DIRECTION_LTR
	custom_minimum_size = Vector2(SCROLL_W, SCROLL_H)
	size = Vector2(SCROLL_W, SCROLL_H)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	add_to_group("ssne_scroll_minimap")

	# Stitched-leather footer apron text labels (centered inside dark leather apron, Persian RTL text)
	var apron_vb := VBoxContainer.new()
	apron_vb.layout_direction = Control.LAYOUT_DIRECTION_LTR
	apron_vb.position = Vector2(PARCH_X + 6.0, APRON_Y + 5.0)
	apron_vb.size = Vector2(PARCH_W - 12.0, APRON_H - 10.0)
	apron_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	apron_vb.add_theme_constant_override("separation", 3)
	apron_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(apron_vb)

	_date_time_lbl = Label.new()
	_date_time_lbl.text = "🍂 ۱۶ مهر • ۱۶:۴۵"
	_date_time_lbl.text_direction = Control.TEXT_DIRECTION_RTL
	_date_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_date_time_lbl.clip_text = true
	_date_time_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_date_time_lbl.add_theme_font_size_override("font_size", 11)
	_date_time_lbl.add_theme_color_override("font_color", Color(0.98, 0.89, 0.68, 1.0))
	_date_time_lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.05, 0.02, 0.95))
	_date_time_lbl.add_theme_constant_override("outline_size", 2)
	apron_vb.add_child(_date_time_lbl)

	_location_lbl = Label.new()
	_location_lbl.text = "📍 روستای چنار • میدان چنار کهن"
	_location_lbl.text_direction = Control.TEXT_DIRECTION_RTL
	_location_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_location_lbl.clip_text = true
	_location_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_location_lbl.add_theme_font_size_override("font_size", 10)
	_location_lbl.add_theme_color_override("font_color", Color(0.88, 0.78, 0.58, 1.0))
	_location_lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.05, 0.02, 0.95))
	_location_lbl.add_theme_constant_override("outline_size", 2)
	apron_vb.add_child(_location_lbl)

	# Floating "Done Dragging" button shown only while user is moving the minimap
	_done_edit_btn = Button.new()
	_done_edit_btn.text = "✓ ذخیره مکان مینی‌مپ"
	_done_edit_btn.visible = false
	_done_edit_btn.position = Vector2(PARCH_X + 10.0, PARCH_Y + 6.0)
	_done_edit_btn.size = Vector2(PARCH_W - 20.0, 28.0)
	_done_edit_btn.add_theme_font_size_override("font_size", 11)
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.10, 0.36, 0.16, 0.96)
	dsb.border_color = Color(0.96, 0.82, 0.36, 1.0)
	dsb.set_border_width_all(2)
	dsb.set_corner_radius_all(6)
	_done_edit_btn.add_theme_stylebox_override("normal", dsb)
	_done_edit_btn.pressed.connect(func() -> void:
		set_edit_mode(false)
	)
	add_child(_done_edit_btn)

	load_layout()
	if get_viewport() != null:
		get_viewport().size_changed.connect(_on_viewport_resized)


func _on_viewport_resized() -> void:
	if not _custom_positioned:
		snap_to_top_right()
	else:
		_clamp_to_viewport()


func snap_to_top_right() -> void:
	var vp_sz: Vector2 = _get_vp_size()
	position = Vector2(vp_sz.x - SCROLL_W * _ui_scale - 12.0, 58.0)
	_clamp_to_viewport()


func _get_vp_size() -> Vector2:
	if get_viewport() != null:
		var r: Rect2 = get_viewport().get_visible_rect()
		if r.size.x > 64.0 and r.size.y > 64.0:
			return r.size
	return Vector2(1280.0, 720.0)


func _clamp_to_viewport() -> void:
	var vp_sz: Vector2 = _get_vp_size()
	var eff_w: float = SCROLL_W * _ui_scale
	var eff_h: float = SCROLL_H * _ui_scale
	position.x = clampf(position.x, 6.0, maxf(6.0, vp_sz.x - eff_w - 6.0))
	position.y = clampf(position.y, 48.0, maxf(48.0, vp_sz.y - eff_h - 6.0))


func set_edit_mode(enabled: bool) -> void:
	_edit_mode = enabled
	_dragging = false
	_drag_touch_idx = -1
	if _done_edit_btn != null:
		_done_edit_btn.visible = enabled
	if not enabled:
		save_layout()
	queue_redraw()


func is_edit_mode() -> bool:
	return _edit_mode


func set_minimap_scale(new_scale: float) -> void:
	_ui_scale = clampf(new_scale, 0.65, 1.50)
	scale = Vector2(_ui_scale, _ui_scale)
	if not _custom_positioned:
		snap_to_top_right()
	else:
		_clamp_to_viewport()
	save_layout()
	queue_redraw()


func get_minimap_scale() -> float:
	return _ui_scale


func reset_layout() -> void:
	_ui_scale = 1.0
	scale = Vector2.ONE
	_custom_positioned = false
	snap_to_top_right()
	save_layout()
	queue_redraw()


func save_layout() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("minimap", "scale", _ui_scale)
	cfg.set_value("minimap", "custom_positioned", _custom_positioned)
	cfg.set_value("minimap", "pos_x", position.x)
	cfg.set_value("minimap", "pos_y", position.y)
	cfg.save(LAYOUT_CFG_PATH)


func load_layout() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(LAYOUT_CFG_PATH) == OK:
		_ui_scale = clampf(float(cfg.get_value("minimap", "scale", 1.0)), 0.65, 1.50)
		_custom_positioned = bool(cfg.get_value("minimap", "custom_positioned", false))
		scale = Vector2(_ui_scale, _ui_scale)
		if _custom_positioned:
			position = Vector2(
				float(cfg.get_value("minimap", "pos_x", 1040.0)),
				float(cfg.get_value("minimap", "pos_y", 58.0))
			)
			_clamp_to_viewport()
		else:
			snap_to_top_right()
	else:
		_ui_scale = 1.0
		scale = Vector2.ONE
		_custom_positioned = false
		snap_to_top_right()


func configure_static_map(buildings: Array, river_pts: Array, road_segs: Array, tree_icons: Array) -> void:
	_buildings = buildings
	_river_pts = river_pts
	_road_segs = road_segs
	_tree_icons = tree_icons
	queue_redraw()


func update_live_state(player_pos: Vector3, player_yaw: float, date_time_fa: String, location_fa: String, enemies: Array = [], npcs: Array = []) -> void:
	_player_pos = player_pos
	_player_yaw = player_yaw
	_enemies = enemies
	_npcs = npcs
	if _date_time_lbl != null and _date_time_lbl.text != date_time_fa:
		_date_time_lbl.text = date_time_fa
	if _location_lbl != null and _location_lbl.text != location_fa:
		_location_lbl.text = location_fa


func _process(delta: float) -> void:
	_redraw_accum += delta
	if _redraw_accum >= 0.06:  # ~16 Hz crisp smooth minimap & compass arrow updates
		_redraw_accum = 0.0
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _edit_mode:
		# Smooth touch & mouse drag anywhere on the screen
		if event is InputEventScreenTouch:
			var st: InputEventScreenTouch = event as InputEventScreenTouch
			if st.pressed and not _dragging:
				_dragging = true
				_drag_touch_idx = st.index
				_drag_grab_offset = st.position * _ui_scale
				accept_event()
			elif not st.pressed and _dragging and st.index == _drag_touch_idx:
				_dragging = false
				_drag_touch_idx = -1
				_custom_positioned = true
				save_layout()
				accept_event()
			return
		if event is InputEventScreenDrag and _dragging:
			var sd: InputEventScreenDrag = event as InputEventScreenDrag
			if sd.index == _drag_touch_idx:
				position += sd.relative * _ui_scale
				_custom_positioned = true
				_clamp_to_viewport()
				accept_event()
			return
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_dragging = true
					_drag_grab_offset = mb.position * _ui_scale
				else:
					_dragging = false
					_custom_positioned = true
					save_layout()
				accept_event()
			return
		if event is InputEventMouseMotion and _dragging:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			position += mm.relative * _ui_scale
			_custom_positioned = true
			_clamp_to_viewport()
			accept_event()
			return
		return

	# Normal gameplay mode: tap on parchment cycles zoom level (1.55x <-> 2.15x <-> 2.85x)
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.position.y >= PARCH_Y and mb.position.y <= PARCH_Y + PARCH_H:
				if _map_scale < 1.8:
					_map_scale = 2.15
				elif _map_scale < 2.5:
					_map_scale = 2.85
				else:
					_map_scale = 1.55
				queue_redraw()
				accept_event()


# ==============================================================================
# ANCIENT CARTOGRAPHIC RENDERER (MODEL 2 VERTICAL LEATHER SCROLL)
# ==============================================================================
func _world_to_map(wpos: Vector3) -> Vector2:
	var ctr := Vector2(PARCH_X + PARCH_W * 0.5, PARCH_Y + PARCH_H * 0.5)
	var dx: float = (wpos.x - _player_pos.x) * _map_scale
	var dz: float = (wpos.z - _player_pos.z) * _map_scale
	return ctr + Vector2(dx, dz)


func _is_inside_parchment(p: Vector2, pad: float = 4.0) -> bool:
	return p.x >= PARCH_X + pad and p.x <= PARCH_X + PARCH_W - pad and p.y >= PARCH_Y + pad and p.y <= PARCH_Y + PARCH_H - pad


func _draw() -> void:
	# 1. Soft drop shadow behind entire scroll
	draw_rect(Rect2(PARCH_X + 3.0, PARCH_Y + 3.0, PARCH_W, PARCH_H + APRON_H), Color(0.03, 0.02, 0.01, 0.45), true)

	# 2. Aged Parchment Base + Warm Cartographic Vignette
	var parch_rect := Rect2(PARCH_X, PARCH_Y, PARCH_W, PARCH_H)
	draw_rect(parch_rect, Color(0.84, 0.74, 0.54, 0.98), true)
	draw_rect(Rect2(PARCH_X + 6.0, PARCH_Y + 6.0, PARCH_W - 12.0, PARCH_H - 12.0), Color(0.89, 0.80, 0.61, 0.85), true)
	draw_rect(Rect2(PARCH_X, PARCH_Y, PARCH_W, 8.0), Color(0.28, 0.17, 0.08, 0.35), true)

	# 3. Delicate Vintage Parchment Contour & Latitude Ink Lines
	var grid_col := Color(0.52, 0.40, 0.24, 0.22)
	for gx in range(1, 5):
		var lx: float = PARCH_X + PARCH_W * float(gx) / 5.0
		draw_line(Vector2(lx, PARCH_Y + 4.0), Vector2(lx, PARCH_Y + PARCH_H - 4.0), grid_col, 1.0)
	for gy in range(1, 4):
		var ly: float = PARCH_Y + PARCH_H * float(gy) / 4.0
		draw_line(Vector2(PARCH_X + 4.0, ly), Vector2(PARCH_X + PARCH_W - 4.0, ly), grid_col, 1.0)

	# 4. Hand-Inked Winding River (Antique Turquoise-Blue + Sepia Banks + Current Strokes)
	if _river_pts.size() >= 2:
		var r_poly: PackedVector2Array = PackedVector2Array()
		for rp_var in _river_pts:
			var mp := _world_to_map(rp_var as Vector3)
			mp.x = clampf(mp.x, PARCH_X + 5.0, PARCH_X + PARCH_W - 5.0)
			mp.y = clampf(mp.y, PARCH_Y + 5.0, PARCH_Y + PARCH_H - 5.0)
			r_poly.append(mp)
		draw_polyline(r_poly, Color(0.32, 0.22, 0.12, 0.82), 11.0, true)
		draw_polyline(r_poly, Color(0.42, 0.66, 0.68, 0.94), 8.2, true)
		draw_polyline(r_poly, Color(0.68, 0.84, 0.84, 0.55), 2.4, true)

	# 5. Dashed Ancient Caravan Roads (Sepia Cartographic Trail)
	var road_col := Color(0.48, 0.34, 0.19, 0.72)
	for seg_var in _road_segs:
		var seg: Array = seg_var as Array
		if seg.size() < 2:
			continue
		var a := _world_to_map(seg[0] as Vector3)
		var b := _world_to_map(seg[1] as Vector3)
		_draw_clipped_dashed_line(a, b, road_col, 2.0, 5.0, 4.0)

	# 6. Hand-Inked Miniature Buildings & Cobble Plazas (With Tiny Cast Ink Shadows)
	for b_var in _buildings:
		var b: Dictionary = b_var as Dictionary
		var bp := _world_to_map(b["pos"] as Vector3)
		if not _is_inside_parchment(bp, 8.0):
			continue
		var bsz: Vector2 = (b["size"] as Vector2) * _map_scale
		bsz.x = clampf(bsz.x, 6.0, 26.0)
		bsz.y = clampf(bsz.y, 5.0, 22.0)
		var r := Rect2(bp - bsz * 0.5, bsz)
		if bool(b.get("is_plaza", false)):
			draw_rect(r, Color(0.76, 0.65, 0.45, 0.78), true)
			draw_rect(r, Color(0.42, 0.29, 0.16, 0.65), false, 1.2)
		else:
			draw_rect(Rect2(r.position + Vector2(1.8, 1.8), r.size), Color(0.24, 0.15, 0.08, 0.45), true)
			draw_rect(r, Color(0.74, 0.58, 0.38, 0.95), true)
			draw_rect(r, Color(0.26, 0.16, 0.08, 0.92), false, 1.2)
			draw_line(Vector2(r.position.x + 1.5, bp.y), Vector2(r.end.x - 1.5, bp.y), Color(0.36, 0.24, 0.12, 0.50), 1.0)

	# 7. Tiny Hand-Inked Cartographic Trees (Cypress Spires & Plane-Tree Canopies)
	for t_var in _tree_icons:
		var t: Dictionary = t_var as Dictionary
		var tp := _world_to_map(t["pos"] as Vector3)
		if not _is_inside_parchment(tp, 9.0):
			continue
		var ink := Color(0.24, 0.17, 0.09, 0.85)
		if bool(t.get("is_cypress", false)):
			var pts := PackedVector2Array([tp + Vector2(0, -5.5), tp + Vector2(2.6, 2.5), tp + Vector2(-2.6, 2.5)])
			draw_colored_polygon(pts, Color(0.28, 0.44, 0.28, 0.88))
			draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), ink, 1.0, true)
		else:
			draw_circle(tp + Vector2(0, -1.5), 3.6, Color(0.46, 0.50, 0.26, 0.82))
			draw_arc(tp + Vector2(0, -1.5), 3.6, 0.0, TAU, 10, ink, 1.0, true)
			draw_line(tp + Vector2(0, 2.0), tp + Vector2(0, 4.5), ink, 1.2)

	# 8. Ancient Hand-Inked Mountain Chevrons along Top Rim (Northern Zagros Peaks)
	var m_ink := Color(0.34, 0.24, 0.14, 0.58)
	for mi in range(5):
		var mx: float = PARCH_X + 20.0 + float(mi) * 32.0
		var my: float = PARCH_Y + 14.0 + (3.0 if mi % 2 == 1 else 0.0)
		draw_line(Vector2(mx - 8.0, my + 5.0), Vector2(mx, my - 4.0), m_ink, 1.3)
		draw_line(Vector2(mx, my - 4.0), Vector2(mx + 8.0, my + 5.0), m_ink, 1.3)
		draw_line(Vector2(mx, my - 4.0), Vector2(mx + 2.0, my + 4.5), Color(0.34, 0.24, 0.14, 0.34), 1.0)

	# 9. Live Friendly NPCs & Hostile Enemies
	for np_var in _npcs:
		var mp := _world_to_map(np_var as Vector3)
		if _is_inside_parchment(mp, 7.0):
			draw_circle(mp, 2.6, Color(0.22, 0.14, 0.06, 0.90))
			draw_circle(mp, 1.8, Color(0.95, 0.78, 0.28, 0.96))

	for ep_var in _enemies:
		var mp := _world_to_map(ep_var as Vector3)
		if _is_inside_parchment(mp, 7.0):
			var d_pts := PackedVector2Array([mp + Vector2(0, -4.0), mp + Vector2(3.6, 0), mp + Vector2(0, 4.0), mp + Vector2(-3.6, 0)])
			draw_colored_polygon(d_pts, Color(0.84, 0.16, 0.14, 0.96))
			draw_polyline(PackedVector2Array([d_pts[0], d_pts[1], d_pts[2], d_pts[3], d_pts[0]]), Color(0.18, 0.04, 0.04, 0.95), 1.1, true)

	# 10. Player Directional Arrowhead (Live 360-degree Rotating Persian Turquoise Arrow)
	var p_ctr := Vector2(PARCH_X + PARCH_W * 0.5, PARCH_Y + PARCH_H * 0.5)
	var rot: float = -_player_yaw
	var fwd := Vector2(sin(rot), -cos(rot))
	var right := Vector2(-fwd.y, fwd.x)
	var arrow := PackedVector2Array([
		p_ctr + fwd * 9.0,
		p_ctr - fwd * 5.8 + right * 6.0,
		p_ctr - fwd * 2.5,
		p_ctr - fwd * 5.8 - right * 6.0,
	])
	var arrow_sh := PackedVector2Array()
	for ap in arrow:
		arrow_sh.append(ap + Vector2(1.4, 1.6))
	draw_colored_polygon(arrow_sh, Color(0.12, 0.07, 0.03, 0.55))
	draw_colored_polygon(arrow, Color(0.16, 0.86, 0.90, 1.0))
	draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.08, 0.18, 0.20, 0.98), 1.4, true)

	# 11. Ornate Vintage 8-Point Cartographer's Compass Rose (Top-Right of Parchment)
	_draw_vintage_compass_rose(Vector2(PARCH_X + PARCH_W - 22.0, PARCH_Y + 24.0), 12.0)

	# 12. Double Hand-Inked Parchment Cartographic Frame
	draw_rect(parch_rect, Color(0.32, 0.20, 0.10, 0.95), false, 2.0)
	draw_rect(Rect2(PARCH_X + 4.0, PARCH_Y + 4.0, PARCH_W - 8.0, PARCH_H - 8.0), Color(0.46, 0.31, 0.16, 0.65), false, 1.0)

	# 13. Integrated Stitched Dark-Leather Bottom Apron (Model 2 Signature)
	var apron_rect := Rect2(PARCH_X - 2.0, APRON_Y, PARCH_W + 4.0, APRON_H)
	draw_rect(apron_rect, Color(0.22, 0.14, 0.09, 0.98), true)
	draw_rect(Rect2(apron_rect.position + Vector2(2.0, 2.0), apron_rect.size - Vector2(4.0, 4.0)), Color(0.28, 0.18, 0.11, 0.96), true)
	draw_rect(apron_rect, Color(0.58, 0.42, 0.22, 0.92), false, 1.8)
	var st_r := Rect2(apron_rect.position + Vector2(5.0, 5.0), apron_rect.size - Vector2(10.0, 10.0))
	draw_rect(st_r, Color(0.68, 0.52, 0.30, 0.45), false, 1.0)
	for rv in [
		apron_rect.position + Vector2(7.0, 7.0),
		Vector2(apron_rect.end.x - 7.0, apron_rect.position.y + 7.0),
		Vector2(apron_rect.position.x + 7.0, apron_rect.end.y - 7.0),
		apron_rect.end - Vector2(7.0, 7.0),
	]:
		draw_circle(rv, 2.2, Color(0.76, 0.58, 0.30, 0.95))
		draw_circle(rv + Vector2(-0.5, -0.5), 0.9, Color(0.98, 0.88, 0.62, 0.90))

	# 14. Top & Bottom Sculpted Leather-Wrapped Rollers with Hammered-Bronze End-Caps
	_draw_scroll_roller(0.0)
	_draw_scroll_roller(APRON_Y + APRON_H - 1.0)

	# 15. Golden Highlight Frame while in Drag/Move Edit Mode
	if _edit_mode:
		draw_rect(Rect2(0.0, 0.0, SCROLL_W, SCROLL_H), Color(1.0, 0.84, 0.26, 0.96), false, 3.0)


func _draw_scroll_roller(y_top: float) -> void:
	draw_rect(Rect2(8.0, y_top + ROLLER_H - 2.0, SCROLL_W - 16.0, 4.0), Color(0.04, 0.02, 0.01, 0.45), true)
	var shaft := Rect2(14.0, y_top + 1.0, SCROLL_W - 28.0, ROLLER_H - 2.0)
	draw_rect(shaft, Color(0.26, 0.15, 0.09, 1.0), true)
	draw_rect(Rect2(shaft.position.x, shaft.position.y + 2.0, shaft.size.x, 4.0), Color(0.46, 0.30, 0.18, 0.72), true)
	draw_rect(Rect2(shaft.position.x, shaft.end.y - 4.0, shaft.size.x, 4.0), Color(0.13, 0.07, 0.04, 0.80), true)
	draw_rect(shaft, Color(0.16, 0.09, 0.05, 0.95), false, 1.2)

	for side_x in [4.0, SCROLL_W - 16.0]:
		var cap := Rect2(side_x, y_top, 12.0, ROLLER_H)
		draw_rect(cap, Color(0.64, 0.46, 0.22, 1.0), true)
		draw_rect(Rect2(side_x + 1.0, y_top + 2.0, 10.0, 4.0), Color(0.92, 0.78, 0.46, 0.82), true)
		draw_rect(cap, Color(0.24, 0.15, 0.07, 0.95), false, 1.2)
		var knob_x: float = 2.0 if side_x < 10.0 else (SCROLL_W - 2.0)
		draw_circle(Vector2(knob_x, y_top + ROLLER_H * 0.5), 3.6, Color(0.76, 0.58, 0.28, 1.0))
		draw_arc(Vector2(knob_x, y_top + ROLLER_H * 0.5), 3.6, 0.0, TAU, 10, Color(0.24, 0.14, 0.06, 0.95), 1.0)


func _draw_vintage_compass_rose(ctr: Vector2, rad: float) -> void:
	var ink := Color(0.26, 0.16, 0.08, 0.86)
	draw_circle(ctr, rad, Color(0.88, 0.78, 0.58, 0.75))
	draw_arc(ctr, rad, 0.0, TAU, 20, ink, 1.1, true)
	draw_arc(ctr, rad * 0.78, 0.0, TAU, 16, Color(0.42, 0.28, 0.14, 0.48), 0.8, true)
	for k in range(4):
		var a: float = PI * 0.25 + float(k) * PI * 0.5
		draw_line(ctr, ctr + Vector2(cos(a), sin(a)) * (rad * 0.72), ink, 1.0)
	var n_pts := PackedVector2Array([ctr + Vector2(0, -rad - 1.5), ctr + Vector2(2.6, 0), ctr + Vector2(-2.6, 0)])
	draw_colored_polygon(n_pts, Color(0.18, 0.64, 0.66, 0.95))
	var s_pts := PackedVector2Array([ctr + Vector2(0, rad), ctr + Vector2(2.4, 0), ctr + Vector2(-2.4, 0)])
	draw_colored_polygon(s_pts, Color(0.46, 0.30, 0.16, 0.88))
	draw_line(ctr + Vector2(-rad, 0), ctr + Vector2(rad, 0), ink, 1.2)
	draw_circle(ctr, 2.0, Color(0.84, 0.66, 0.30, 1.0))


func _draw_clipped_dashed_line(a: Vector2, b: Vector2, col: Color, width: float, dash: float, gap: float) -> void:
	var diff := b - a
	var total: float = diff.length()
	if total < 1.0:
		return
	var dir := diff / total
	var d: float = 0.0
	while d < total:
		var p0 := a + dir * d
		var p1 := a + dir * minf(total, d + dash)
		if _is_inside_parchment(p0, 5.0) and _is_inside_parchment(p1, 5.0):
			draw_line(p0, p1, col, width, true)
		d += dash + gap
