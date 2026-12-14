class_name SSNEM12ExtensionSystems
extends RefCounted
## M12 EXTENSION — Advanced World Engineering, Living Ecosystem, Regional Weather,
## Persis Benchmark Modular Architecture & Hydraulic Qanat Puzzle,
## Regional Map with Live 8x6 Fog-of-War & Custom Player Pin Markers, and Android Distance Culling.

const ENG_PATH: String = "res://data/book1/m12_world_engineering.json"
const ACTIVATION_RADIUS: float = 920.0


static func _load_eng() -> Dictionary:
	if not FileAccess.file_exists(ENG_PATH):
		return {}
	var f: FileAccess = FileAccess.open(ENG_PATH, FileAccess.READ)
	if f == null:
		return {}
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed as Dictionary
	return {}


static func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 10, pad_x: int = 10, pad_y: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func _style_btn(btn: Button, bg: Color, border: Color, font_sz: int = 14) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), border.lightened(0.15), 2, 10, 10, 6))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.15), border, 2, 10, 10, 6))
	btn.add_theme_color_override("font_color", Color(0.99, 0.96, 0.89, 1.0))
	btn.add_theme_font_size_override("font_size", font_sz)


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M12ExtRoot"):
		return
	var eng: Dictionary = _load_eng()
	if eng.is_empty():
		return

	# Mark current region as discovered for World Map Fog-of-War tracking
	SSNEQuestSystem.objectives["M12-VISITED-" + region_key] = true

	var ext_root := Node.new()
	ext_root.name = "M12ExtRoot"
	scene_root.add_child(ext_root)

	# 1. Attach Regional Weather & Atmosphere Controller (with HUD Weather Pill)
	var weather_ctrl := _M12WeatherController.new()
	weather_ctrl.name = "M12WeatherController"
	weather_ctrl.configure(scene_root, region_key, eng, player_node)
	ext_root.add_child(weather_ctrl)

	# 2. Persis Benchmark — Modular Architecture, Hydraulic Qanat Puzzle, Reactive NPCs & Ambient Wildlife
	if region_key == "persis":
		var ysort: Node = scene_root.get_node_or_null("YSortWorld")
		var bench: Dictionary = eng.get("persis_benchmark", {})
		if ysort != null:
			_spawn_modular_architecture(ysort, bench.get("modular_architecture", []))
			_spawn_qanat_puzzle(scene_root, ysort, bench.get("qanat_puzzle", {}))
			_spawn_reactive_npcs(scene_root, ysort, bench.get("living_ecosystem_npcs", []), player_node, weather_ctrl)
			_spawn_ambient_wildlife(ysort, bench.get("ambient_wildlife", []), player_node)

	# 3. Attach Live Regional Map + 8x6 Fog-of-War Tracker + Tap-to-Place Custom Player Markers
	var fog_tracker := _M12FogTracker.new()
	fog_tracker.name = "M12FogTracker"
	fog_tracker.configure(region_key, eng, player_node)
	ext_root.add_child(fog_tracker)

	_attach_regional_map_ui(scene_root, region_key, eng, player_node, fog_tracker, weather_ctrl)


static func _get_ui_root(scene_root: Node) -> Control:
	var layer: Node = scene_root.get_node_or_null("M6HubTopLayer")
	if layer == null:
		layer = scene_root.get_node_or_null("M12MapLayer")
	if layer == null:
		return null
	var rc: Control = layer.get_node_or_null("M6HUDRoot") as Control
	if rc == null:
		rc = layer.get_node_or_null("M12MapRoot") as Control
	return rc


static func _spawn_modular_architecture(ysort: Node, modules: Array) -> void:
	for mv in modules:
		if typeof(mv) != TYPE_DICTIONARY:
			continue
		var m: Dictionary = mv
		var tex_path: String = str(m.get("tex", ""))
		if tex_path.is_empty() or not ResourceLoader.exists(tex_path):
			continue
		var tex: Texture2D = load(tex_path) as Texture2D
		if tex == null:
			continue
		var pos_a: Array = m.get("pos", [600, 600])
		var col_a: Array = m.get("col", [0, 0])
		var scl: float = float(m.get("scale", 1.0))

		var cw: float = float(col_a[0])
		var ch: float = float(col_a[1])

		if cw > 1.0 and ch > 1.0:
			var body := StaticBody2D.new()
			body.position = Vector2(float(pos_a[0]), float(pos_a[1]))
			var col := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = Vector2(cw, ch)
			col.shape = box
			col.position = Vector2(0, -ch * 0.35)
			body.add_child(col)

			var spr := Sprite2D.new()
			spr.texture = tex
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.scale = Vector2(scl, scl)
			spr.offset = Vector2(0.0, -float(tex.get_height()) * 0.44)
			body.add_child(spr)
			ysort.add_child(body)
		else:
			# Walkable architectural module (e.g. carved sandstone terrace stairs)
			var node := Node2D.new()
			node.position = Vector2(float(pos_a[0]), float(pos_a[1]))
			node.z_index = -2
			var spr := Sprite2D.new()
			spr.texture = tex
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.scale = Vector2(scl, scl)
			spr.offset = Vector2(0.0, -float(tex.get_height()) * 0.38)
			node.add_child(spr)
			ysort.add_child(node)


static func _spawn_qanat_puzzle(scene_root: Node, ysort: Node, puz: Dictionary) -> void:
	var steps: Array = puz.get("steps", [])
	if steps.is_empty():
		return
	var puz_id: String = str(puz.get("puzzle_id", "M12-PUZ-PERSIS-QANAT"))
	var title_fa: String = str(puz.get("title_fa", "معمای قنات پارس"))
	var rxp: int = int(puz.get("reward_xp", 80))
	var rsig: int = int(puz.get("reward_siglos", 40))

	for sv in steps:
		if typeof(sv) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = sv
		var step_num: int = int(s.get("step", 1))
		var sid: String = str(s.get("id", "Q1"))
		var pos_a: Array = s.get("pos", [1040, 445])
		var lbl_txt: String = str(s.get("label", "دریچه قنات"))

		var holder := Node2D.new()
		holder.position = Vector2(float(pos_a[0]), float(pos_a[1]))

		var done: bool = SSNEQuestSystem.objectives.get(sid, false)
		var ring := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(14):
			var a: float = (float(i) / 14.0) * TAU
			pts.append(Vector2(cos(a) * 16.0, sin(a) * 9.0))
		ring.polygon = pts
		ring.color = Color(0.28, 0.90, 0.60, 0.45) if done else Color(0.20, 0.78, 0.96, 0.62)
		holder.add_child(ring)

		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", _make_box(Color(0.06, 0.12, 0.16, 0.88), Color(0.32, 0.86, 0.96, 0.95), 1, 7, 7, 2))
		pill.position = Vector2(-98, -48)
		pill.custom_minimum_size = Vector2(196, 22)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := Label.new()
		lbl.text = ("✓ " + lbl_txt) if done else ("💧 " + lbl_txt)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.76, 0.98, 0.84, 1.0) if done else Color(0.84, 0.96, 1.0, 1.0))
		pill.add_child(lbl)
		holder.add_child(pill)

		var area := _M12QanatSluiceArea.new()
		area.collision_layer = 4
		area.collision_mask = 0
		area.set_meta("prompt_text", lbl_txt)
		area.configure(scene_root, puz_id, title_fa, step_num, sid, str(s.get("hint_fa", "")), rxp, rsig, ring, lbl, lbl_txt)
		var cs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 64.0
		cs.shape = circ
		area.add_child(cs)
		holder.add_child(area)
		ysort.add_child(holder)


static func _spawn_reactive_npcs(scene_root: Node, ysort: Node, npcs: Array, player_node: Node, weather_ctrl: Node) -> void:
	for nv in npcs:
		if typeof(nv) != TYPE_DICTIONARY:
			continue
		var walker := _M12ReactiveNPC.new()
		walker.configure(scene_root, nv as Dictionary, player_node, weather_ctrl)
		ysort.add_child(walker)


static func _spawn_ambient_wildlife(ysort: Node, animals: Array, player_node: Node) -> void:
	for av in animals:
		if typeof(av) != TYPE_DICTIONARY:
			continue
		var critter := _M12AmbientWildlife.new()
		critter.configure(av as Dictionary, player_node)
		ysort.add_child(critter)


static func _attach_regional_map_ui(scene_root: Node, region_key: String, eng: Dictionary, player_node: Node, fog_tracker: Node, weather_ctrl: Node) -> void:
	var root_ctrl: Control = _get_ui_root(scene_root)
	if root_ctrl == null or root_ctrl.has_node("BtnM12RegionalMap"):
		return

	var btn := Button.new()
	btn.name = "BtnM12RegionalMap"
	btn.text = "🧭 نقشه منطقه"
	btn.position = Vector2(170, 152)
	btn.custom_minimum_size = Vector2(142, 42)
	_style_btn(btn, Color(0.11, 0.22, 0.26, 0.95), Color(0.42, 0.86, 0.94, 1.0), 14)
	root_ctrl.add_child(btn)

	var overlay := PanelContainer.new()
	overlay.name = "M12RegionalMapOverlay"
	overlay.visible = false
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 18
	overlay.offset_top = 48
	overlay.offset_right = -18
	overlay.offset_bottom = -48
	overlay.layout_direction = Control.LAYOUT_DIRECTION_RTL
	overlay.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.09, 0.11, 0.97), Color(0.42, 0.86, 0.94, 1.0), 3, 16, 16, 14))
	root_ctrl.add_child(overlay)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	overlay.add_child(vb)

	var hdr := HBoxContainer.new()
	var t_lbl := Label.new()
	t_lbl.text = "نقشه محلی و مه جنگ — لمس روی نقشه برای ثبت نشانگر شخصی"
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.add_theme_font_size_override("font_size", 16)
	t_lbl.add_theme_color_override("font_color", Color(0.68, 0.95, 1.0, 1.0))
	hdr.add_child(t_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕ بستن"
	close_btn.custom_minimum_size = Vector2(92, 36)
	_style_btn(close_btn, Color(0.45, 0.14, 0.14, 1.0), Color(0.95, 0.55, 0.45, 1.0), 14)
	hdr.add_child(close_btn)
	vb.add_child(hdr)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(0, 380)
	frame.layout_direction = Control.LAYOUT_DIRECTION_LTR
	frame.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.12, 0.10, 1.0), Color(0.48, 0.68, 0.72, 0.9), 2, 12, 6, 6))
	vb.add_child(frame)

	var canvas := _M12RegionalMapCanvas.new()
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(canvas)

	var info_lbl := Label.new()
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lbl.add_theme_font_size_override("font_size", 14)
	info_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.86, 1.0))
	vb.add_child(info_lbl)

	var actions_hb := HBoxContainer.new()
	actions_hb.add_theme_constant_override("separation", 10)
	var clear_pin_btn := Button.new()
	clear_pin_btn.text = "پاک کردن نشانگر شخصی"
	clear_pin_btn.custom_minimum_size = Vector2(180, 40)
	_style_btn(clear_pin_btn, Color(0.32, 0.22, 0.12, 1.0), Color(0.88, 0.68, 0.32, 1.0), 13)
	actions_hb.add_child(clear_pin_btn)

	var cycle_weather_btn := Button.new()
	cycle_weather_btn.text = "تغییر وضعیت هوا (تست)"
	cycle_weather_btn.custom_minimum_size = Vector2(180, 40)
	_style_btn(cycle_weather_btn, Color(0.14, 0.24, 0.34, 1.0), Color(0.50, 0.80, 0.98, 1.0), 13)
	actions_hb.add_child(cycle_weather_btn)
	vb.add_child(actions_hb)

	var legend := Label.new()
	legend.text = "راهنما: نقطه سبز = شما  |  نقطه طلایی = کشف/لندمارک  |  نقطه آبی = معمای قنات  |  سوزن قرمز = نشانگر شخصی شما  |  خانه‌های تیره = مه جنگ"
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.add_theme_font_size_override("font_size", 12)
	legend.add_theme_color_override("font_color", Color(0.78, 0.82, 0.84, 1.0))
	vb.add_child(legend)

	canvas.configure(region_key, eng, player_node, fog_tracker, info_lbl)

	btn.pressed.connect(func() -> void:
		canvas.refresh_info()
		canvas.queue_redraw()
		overlay.visible = not overlay.visible
	)
	close_btn.pressed.connect(func() -> void:
		overlay.visible = false
	)
	clear_pin_btn.pressed.connect(func() -> void:
		canvas.clear_custom_pin()
	)
	cycle_weather_btn.pressed.connect(func() -> void:
		if weather_ctrl != null and weather_ctrl.has_method("cycle_weather"):
			weather_ctrl.call("cycle_weather")
			canvas.refresh_info()
	)


class _M12QanatSluiceArea extends Area2D:
	var _scene_root: Node
	var _puz_id: String
	var _title_fa: String
	var _step_num: int
	var _sid: String
	var _hint_fa: String
	var _rxp: int
	var _rsig: int
	var _ring: Polygon2D
	var _lbl: Label
	var _base_lbl: String

	func configure(sr: Node, pid: String, title_fa: String, step_num: int, sid: String, hint_fa: String, rxp: int, rsig: int, ring: Polygon2D, lbl: Label, base_lbl: String) -> void:
		_scene_root = sr
		_puz_id = pid
		_title_fa = title_fa
		_step_num = step_num
		_sid = sid
		_hint_fa = hint_fa
		_rxp = rxp
		_rsig = rsig
		_ring = ring
		_lbl = lbl
		_base_lbl = base_lbl

	func get_prompt_text() -> String:
		return _base_lbl

	func interact(_player: Node = null) -> Dictionary:
		var msg: String = ""
		var rew: String = ""
		if SSNEQuestSystem.objectives.get(_sid, false):
			msg = "این دریچه قنات قبلاً باز شده و آب به روانی در آن جریان دارد."
		elif _step_num == 2 and not SSNEQuestSystem.objectives.get("M12-PUZ-Q1", false):
			msg = "فشار آب کافی نیست! ابتدا باید دریچه ۱ (سرچشمه شمالی قنات در بالادست) را باز کنید."
		elif _step_num == 3 and not SSNEQuestSystem.objectives.get("M12-PUZ-Q2", false):
			msg = "کانال باغ هنوز خشک است! ابتدا باید دریچه ۲ (حوضچه میانی قنات) را تنظیم کنید."
		else:
			SSNEQuestSystem.objectives[_sid] = true
			msg = _hint_fa
			if _ring != null:
				_ring.color = Color(0.28, 0.90, 0.60, 0.45)
			if _lbl != null:
				_lbl.text = "✓ " + _base_lbl
				_lbl.add_theme_color_override("font_color", Color(0.76, 0.98, 0.84, 1.0))
			if _step_num == 3 and not SSNEQuestSystem.objectives.get(_puz_id, false):
				SSNEQuestSystem.objectives[_puz_id] = true
				SSNEPlayerState.add_xp(_rxp)
				SSNEPlayerState.add_currency(_rsig)
				SSNEPlayerState.change_faction_rep("FACTION-PERSIS", 6)
				rew = "★ معمای قنات پارس کامل شد: +" + str(_rxp) + " XP  |  +" + str(_rsig) + " سکه سیگلوس"
			if SSNEAudio != null:
				SSNEAudio.play_quest_chime()

		if ResourceLoader.exists("res://scripts/world/m12_world_master.gd"):
			var m12_sc: GDScript = load("res://scripts/world/m12_world_master.gd") as GDScript
			if m12_sc != null:
				m12_sc.call("show_discovery_popup", _scene_root, _title_fa, msg, rew)
		return {"speaker": _title_fa, "text": msg, "reward_note": rew}


class _M12WeatherController extends Node2D:
	var _scene_root: Node
	var _region_key: String = ""
	var _profiles: Array = ["CLEAR"]
	var _labels_fa: Dictionary = {}
	var _idx: int = 0
	var _current_weather: String = "CLEAR"
	var _timer: float = 0.0
	var _player: Node2D
	var _hud_lbl: Label
	var _streaks: Array[Dictionary] = []

	func configure(sr: Node, rkey: String, eng: Dictionary, player_node: Node) -> void:
		_scene_root = sr
		_region_key = rkey
		var wp: Dictionary = eng.get("weather_profiles", {})
		if wp.has(rkey) and wp[rkey] is Array and (wp[rkey] as Array).size() > 0:
			_profiles = wp[rkey]
		_labels_fa = eng.get("weather_labels_fa", {})
		_current_weather = str(_profiles[0])
		if player_node is Node2D:
			_player = player_node as Node2D
		z_index = 45

	func _ready() -> void:
		_build_weather_pill()
		_rebuild_weather_streaks()

	func get_weather() -> String:
		return _current_weather

	func get_weather_label_fa() -> String:
		return str(_labels_fa.get(_current_weather, "آفتابی"))

	func is_inclement() -> bool:
		return _current_weather == "DUST_WIND" or _current_weather == "HIGHLAND_RAIN"

	func cycle_weather() -> void:
		_idx = (_idx + 1) % _profiles.size()
		_current_weather = str(_profiles[_idx])
		_update_weather_pill()
		_rebuild_weather_streaks()

	func _build_weather_pill() -> void:
		var rc: Control = SSNEM12ExtensionSystems._get_ui_root(_scene_root)
		if rc == null or rc.has_node("M12WeatherPill"):
			return
		var pill := PanelContainer.new()
		pill.name = "M12WeatherPill"
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.position = Vector2(320, 152)
		pill.custom_minimum_size = Vector2(150, 36)
		pill.add_theme_stylebox_override("panel", SSNEM12ExtensionSystems._make_box(Color(0.08, 0.10, 0.14, 0.86), Color(0.75, 0.68, 0.44, 0.90), 1, 9, 8, 4))
		_hud_lbl = Label.new()
		_hud_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hud_lbl.add_theme_font_size_override("font_size", 12)
		_hud_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82, 1.0))
		pill.add_child(_hud_lbl)
		rc.add_child(pill)
		_update_weather_pill()

	func _update_weather_pill() -> void:
		if _hud_lbl != null:
			_hud_lbl.text = "☀ " + get_weather_label_fa()
			if _current_weather == "HIGHLAND_RAIN":
				_hud_lbl.text = "🌧 " + get_weather_label_fa()
			elif _current_weather == "DUST_WIND":
				_hud_lbl.text = "🌬 " + get_weather_label_fa()
			elif _current_weather == "ASH_DRIFT":
				_hud_lbl.text = "🔥 " + get_weather_label_fa()

	func _rebuild_weather_streaks() -> void:
		for s in _streaks:
			var n: Node = s["node"]
			if is_instance_valid(n):
				n.queue_free()
		_streaks.clear()
		if _current_weather != "HIGHLAND_RAIN" and _current_weather != "DUST_WIND":
			return
		var is_rain: bool = (_current_weather == "HIGHLAND_RAIN")
		var origin: Vector2 = _player.global_position if _player != null else Vector2(960, 800)
		for i in range(18):
			var p := Polygon2D.new()
			if is_rain:
				p.polygon = PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(-4, 16), Vector2(-6, 16)])
				p.color = Color(0.68, 0.86, 0.98, 0.45)
			else:
				p.polygon = PackedVector2Array([Vector2(0, 0), Vector2(18, 1), Vector2(18, 3), Vector2(0, 2)])
				p.color = Color(0.92, 0.78, 0.54, 0.36)
			p.position = origin + Vector2(randf_range(-420.0, 420.0), randf_range(-460.0, 460.0))
			add_child(p)
			var vel := Vector2(-110.0, 320.0) if is_rain else Vector2(180.0, 24.0)
			_streaks.append({"node": p, "vel": vel * randf_range(0.85, 1.2)})

	func _process(delta: float) -> void:
		_timer += delta
		if _timer >= 140.0:
			_timer = 0.0
			cycle_weather()
		if _streaks.is_empty():
			return
		var center: Vector2 = _player.global_position if (_player != null and is_instance_valid(_player)) else Vector2(960, 800)
		for s in _streaks:
			var n: Polygon2D = s["node"]
			n.position += (s["vel"] as Vector2) * delta
			if n.position.distance_to(center) > 640.0:
				n.position = center + Vector2(randf_range(-420.0, 420.0), randf_range(-460.0, 460.0))


class _M12ReactiveNPC extends Node2D:
	var _scene_root: Node
	var _data: Dictionary
	var _player: Node2D
	var _weather_ctrl: Node
	var _waypoints: Array = []
	var _shelter_pos: Vector2 = Vector2.ZERO
	var _speed: float = 36.0
	var _wp_idx: int = 0
	var _pause_t: float = 0.0
	var _spr: Sprite2D

	func configure(sr: Node, data: Dictionary, player_node: Node, weather_ctrl: Node) -> void:
		_scene_root = sr
		_data = data
		if player_node is Node2D:
			_player = player_node as Node2D
		_weather_ctrl = weather_ctrl
		_speed = float(data.get("speed", 36.0))
		for w in data.get("waypoints", []):
			if typeof(w) == TYPE_ARRAY and w.size() >= 2:
				_waypoints.append(Vector2(float(w[0]), float(w[1])))
		var sp: Array = data.get("shelter_pos", [])
		if sp.size() >= 2:
			_shelter_pos = Vector2(float(sp[0]), float(sp[1]))
		elif _waypoints.size() > 0:
			_shelter_pos = _waypoints[0]
		if _waypoints.size() > 0:
			position = _waypoints[0]

		_spr = Sprite2D.new()
		var tp: String = str(data.get("tex", ""))
		if not tp.is_empty() and ResourceLoader.exists(tp):
			_spr.texture = load(tp) as Texture2D
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.scale = Vector2(0.62, 0.62)
		_spr.offset = Vector2(0, -54)
		add_child(_spr)

		var name_fa: String = str(data.get("name_fa", "ساکن پارس"))
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", SSNEM12ExtensionSystems._make_box(Color(0.08, 0.12, 0.14, 0.86), Color(0.55, 0.88, 0.72, 0.9), 1, 7, 7, 2))
		pill.position = Vector2(-68, -94)
		pill.custom_minimum_size = Vector2(136, 20)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := Label.new()
		lbl.text = name_fa
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.86, 0.98, 0.88, 1.0))
		pill.add_child(lbl)
		add_child(pill)

		var area := _M12ReactiveNpcArea.new()
		area.collision_layer = 4
		area.collision_mask = 0
		area.set_meta("prompt_text", "گفتگو با " + name_fa)
		area.configure(_scene_root, _data, _weather_ctrl)
		var cs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 64.0
		cs.shape = circ
		area.add_child(cs)
		add_child(area)

	func _process(delta: float) -> void:
		if _waypoints.is_empty():
			return
		# Android Performance: distance-based NPC activation culling
		if _player != null and is_instance_valid(_player):
			if position.distance_to(_player.global_position) > SSNEM12ExtensionSystems.ACTIVATION_RADIUS:
				return

		var target: Vector2 = _waypoints[_wp_idx]
		var shelter: bool = false
		var wsim: Node = get_tree().root.get_node_or_null("SSNEWorldSim")
		if wsim != null and wsim.has_method("get_phase_name"):
			var ph: String = str(wsim.call("get_phase_name"))
			if ph == "Night" or ph == "شب":
				shelter = true
		if _weather_ctrl != null and _weather_ctrl.has_method("is_inclement") and bool(_weather_ctrl.call("is_inclement")):
			shelter = true
		if shelter:
			target = _shelter_pos

		if _pause_t > 0.0:
			_pause_t -= delta
			return
		var diff: Vector2 = target - position
		if diff.length() < 8.0:
			_pause_t = 2.5
			if not shelter:
				_wp_idx = (_wp_idx + 1) % _waypoints.size()
			return
		var step: Vector2 = diff.normalized() * _speed * delta
		position += step
		if _spr != null:
			_spr.flip_h = step.x < -0.1
			_spr.position.y = -abs(sin(Time.get_ticks_msec() * 0.008)) * 2.5


class _M12ReactiveNpcArea extends Area2D:
	var _scene_root: Node
	var _data: Dictionary
	var _weather_ctrl: Node

	func configure(sr: Node, data: Dictionary, wc: Node) -> void:
		_scene_root = sr
		_data = data
		_weather_ctrl = wc

	func get_prompt_text() -> String:
		return "گفتگو با " + str(_data.get("name_fa", "ساکن"))

	func interact(_player: Node = null) -> Dictionary:
		var name_fa: String = str(_data.get("name_fa", "ساکن"))
		var line: String = str(_data.get("line_default", ""))
		if _weather_ctrl != null and _weather_ctrl.has_method("is_inclement") and bool(_weather_ctrl.call("is_inclement")):
			line = str(_data.get("line_weather", line))
		elif SSNEQuestSystem.objectives.get("M12-PUZ-PERSIS-QANAT", false):
			line = str(_data.get("line_puzzle_done", line))
		if ResourceLoader.exists("res://scripts/world/m12_world_master.gd"):
			var m12_sc: GDScript = load("res://scripts/world/m12_world_master.gd") as GDScript
			if m12_sc != null:
				m12_sc.call("show_discovery_popup", _scene_root, name_fa, line, "")
		return {"speaker": name_fa, "text": line, "reward_note": ""}


class _M12AmbientWildlife extends Node2D:
	var _home: Vector2 = Vector2.ZERO
	var _radius: float = 80.0
	var _target: Vector2 = Vector2.ZERO
	var _player: Node2D
	var _pause_t: float = 1.0

	func configure(data: Dictionary, player_node: Node) -> void:
		var h: Array = data.get("home", [1680, 900])
		_home = Vector2(float(h[0]), float(h[1]))
		_radius = float(data.get("radius", 80.0))
		position = _home
		_target = _home
		if player_node is Node2D:
			_player = player_node as Node2D
		var c: Array = data.get("color", [0.8, 0.72, 0.6, 1.0])
		var body := Polygon2D.new()
		body.polygon = PackedVector2Array([Vector2(-9, 0), Vector2(-6, -10), Vector2(7, -10), Vector2(10, 0)])
		body.color = Color(float(c[0]), float(c[1]), float(c[2]), float(c[3]))
		add_child(body)

	func _process(delta: float) -> void:
		if _player != null and is_instance_valid(_player):
			if position.distance_to(_player.global_position) > SSNEM12ExtensionSystems.ACTIVATION_RADIUS:
				return
		if _pause_t > 0.0:
			_pause_t -= delta
			return
		var diff: Vector2 = _target - position
		if diff.length() < 6.0:
			_pause_t = randf_range(1.6, 3.8)
			var a: float = randf() * TAU
			_target = _home + Vector2(cos(a), sin(a)) * randf_range(18.0, _radius)
			return
		position += diff.normalized() * 24.0 * delta


class _M12FogTracker extends Node:
	var _region_key: String = ""
	var _world_size: Vector2 = Vector2(2200, 1500)
	var _cols: int = 8
	var _rows: int = 6
	var _player: Node2D
	var _timer: float = 0.0

	func configure(rkey: String, eng: Dictionary, player_node: Node) -> void:
		_region_key = rkey
		var rects: Dictionary = eng.get("region_world_rects", {})
		if rects.has(rkey) and rects[rkey] is Array and (rects[rkey] as Array).size() >= 2:
			_world_size = Vector2(float(rects[rkey][0]), float(rects[rkey][1]))
		var perf: Dictionary = eng.get("android_performance", {})
		_cols = int(perf.get("fog_grid_cols", 8))
		_rows = int(perf.get("fog_grid_rows", 6))
		if player_node is Node2D:
			_player = player_node as Node2D

	func _fog_key() -> String:
		return "M12-FOG-" + _region_key

	func get_revealed_dict() -> Dictionary:
		var v: Variant = SSNEQuestSystem.objectives.get(_fog_key(), {})
		if typeof(v) == TYPE_DICTIONARY:
			return v as Dictionary
		return {}

	func get_exploration_percent() -> int:
		var d: Dictionary = get_revealed_dict()
		return int(round((float(d.size()) / float(_cols * _rows)) * 100.0))

	func _process(delta: float) -> void:
		if _player == null or not is_instance_valid(_player):
			return
		_timer += delta
		if _timer < 0.35:
			return
		_timer = 0.0
		var gx: int = clampi(int((_player.global_position.x / max(_world_size.x, 1.0)) * _cols), 0, _cols - 1)
		var gy: int = clampi(int((_player.global_position.y / max(_world_size.y, 1.0)) * _rows), 0, _rows - 1)
		var d: Dictionary = get_revealed_dict()
		var changed: bool = false
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var cx: int = clampi(gx + dx, 0, _cols - 1)
				var cy: int = clampi(gy + dy, 0, _rows - 1)
				var k: String = str(cx) + "_" + str(cy)
				if not d.has(k):
					d[k] = true
					changed = true
		if changed:
			SSNEQuestSystem.objectives[_fog_key()] = d


class _M12RegionalMapCanvas extends Control:
	var _region_key: String = ""
	var _world_size: Vector2 = Vector2(2200, 1500)
	var _cols: int = 8
	var _rows: int = 6
	var _player: Node2D
	var _fog_tracker: Node
	var _info_lbl: Label
	var _eng: Dictionary = {}

	func configure(rkey: String, eng: Dictionary, player_node: Node, fog_tracker: Node, info_lbl: Label) -> void:
		_region_key = rkey
		_eng = eng
		var rects: Dictionary = eng.get("region_world_rects", {})
		if rects.has(rkey) and rects[rkey] is Array and (rects[rkey] as Array).size() >= 2:
			_world_size = Vector2(float(rects[rkey][0]), float(rects[rkey][1]))
		var perf: Dictionary = eng.get("android_performance", {})
		_cols = int(perf.get("fog_grid_cols", 8))
		_rows = int(perf.get("fog_grid_rows", 6))
		if player_node is Node2D:
			_player = player_node as Node2D
		_fog_tracker = fog_tracker
		_info_lbl = info_lbl
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _pin_key() -> String:
		return "M12-PIN-" + _region_key

	func clear_custom_pin() -> void:
		SSNEQuestSystem.objectives.erase(_pin_key())
		refresh_info()
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var local_pos: Vector2 = (event as InputEventMouseButton).position
			if size.x > 10.0 and size.y > 10.0:
				var nx: float = clampf(local_pos.x / size.x, 0.02, 0.98)
				var ny: float = clampf(local_pos.y / size.y, 0.02, 0.98)
				SSNEQuestSystem.objectives[_pin_key()] = [nx, ny]
				refresh_info()
				queue_redraw()

	func refresh_info() -> void:
		if _info_lbl == null:
			return
		var pct: int = int(_fog_tracker.call("get_exploration_percent")) if _fog_tracker != null else 0
		var has_pin: bool = SSNEQuestSystem.objectives.has(_pin_key())
		var pin_txt: String = "نشانگر شخصی: ثبت شده (روی نقشه قابل جابه‌جایی)" if has_pin else "نشانگر شخصی: ندارد (برای ثبت، روی نقشه لمس کنید)"
		_info_lbl.text = "میزان کاوش این منطقه: " + str(pct) + "%  |  " + pin_txt

	func _draw() -> void:
		var sz: Vector2 = size
		var cw: float = sz.x / float(_cols)
		var ch: float = sz.y / float(_rows)
		var revealed: Dictionary = _fog_tracker.call("get_revealed_dict") if _fog_tracker != null else {}

		# 1. Draw explored terrain cells vs Fog-of-War shroud
		for gy in range(_rows):
			for gx in range(_cols):
				var rect := Rect2(gx * cw, gy * ch, cw - 1.0, ch - 1.0)
				var k: String = str(gx) + "_" + str(gy)
				if revealed.has(k):
					draw_rect(rect, Color(0.28, 0.24, 0.17, 0.92), true)
				else:
					draw_rect(rect, Color(0.05, 0.06, 0.08, 0.96), true)
					draw_rect(rect, Color(0.14, 0.16, 0.20, 0.35), false, 1.0)

		# 2. Draw Persis Qanat Puzzle markers if in Persis
		if _region_key == "persis":
			var steps: Array = _eng.get("persis_benchmark", {}).get("qanat_puzzle", {}).get("steps", [])
			for sv in steps:
				if typeof(sv) == TYPE_DICTIONARY:
					var pa: Array = sv.get("pos", [0, 0])
					var pt := Vector2((float(pa[0]) / _world_size.x) * sz.x, (float(pa[1]) / _world_size.y) * sz.y)
					draw_circle(pt, 6.0, Color(0.25, 0.85, 0.98, 0.95))

		# 3. Draw Custom Player Pin Marker
		var pin: Variant = SSNEQuestSystem.objectives.get(_pin_key(), null)
		if typeof(pin) == TYPE_ARRAY and (pin as Array).size() >= 2:
			var pp := Vector2(float(pin[0]) * sz.x, float(pin[1]) * sz.y)
			draw_circle(pp, 7.5, Color(0.98, 0.28, 0.24, 1.0))
			draw_circle(pp, 3.0, Color(1.0, 0.96, 0.88, 1.0))

		# 4. Draw Live Player Marker
		if _player != null and is_instance_valid(_player):
			var pl := Vector2((_player.global_position.x / _world_size.x) * sz.x, (_player.global_position.y / _world_size.y) * sz.y)
			draw_circle(pl, 7.5, Color(0.28, 0.96, 0.48, 1.0))
			draw_circle(pl, 11.0, Color(0.28, 0.96, 0.48, 0.38))
