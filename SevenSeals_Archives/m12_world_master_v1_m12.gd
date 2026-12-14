class_name SSNEM12WorldMaster
extends RefCounted
## M12 — World & Region Master Production Runtime Layer
## Integrates seamlessly into all 7 Book I scenes via SSNEM6GameplayHub:
## - Upgrades each region's GroundLayer to its dedicated M12 seamless biome tile
## - Spawns region-specific architectural landmarks & storytelling props with contact shadows
## - Spawns functional interactive environment objects & hidden discoveries (persisted via SSNEQuestSystem.objectives)
## - Spawns living patrolling NPCs responding to SSNEWorldSim Day/Dusk/Night phases
## - Adds a Persian-first Interactive World Map ("نقشه جهان") overlay showing all 7 connected regions

const TOPOLOGY_PATH: String = "res://data/book1/m12_world_topology.json"


static func _load_topology() -> Dictionary:
	if not FileAccess.file_exists(TOPOLOGY_PATH):
		return {}
	var f: FileAccess = FileAccess.open(TOPOLOGY_PATH, FileAccess.READ)
	if f == null:
		return {}
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed as Dictionary
	return {}


static func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 10, pad_x: int = 12, pad_y: int = 8) -> StyleBoxFlat:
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


static func _style_btn(btn: Button, bg: Color, border: Color, font_sz: int = 15) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), border.lightened(0.15), 2, 10, 10, 6))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.15), border, 2, 10, 10, 6))
	btn.add_theme_color_override("font_color", Color(0.99, 0.96, 0.89, 1.0))
	btn.add_theme_font_size_override("font_size", font_sz)


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M12WorldRoot"):
		return

	var topo: Dictionary = _load_topology()
	if topo.is_empty():
		return
	var regions: Dictionary = topo.get("regions", {})
	if not regions.has(region_key):
		return
	var rdata: Dictionary = regions[region_key]

	var marker := Node.new()
	marker.name = "M12WorldRoot"
	scene_root.add_child(marker)

	# 1. Upgrade GroundLayer to dedicated M12 seamless regional tile
	_upgrade_ground_tile(scene_root, str(rdata.get("ground_tile", "")))

	# 2. Blend subtle regional atmosphere tint with SSNEWorldSim
	var tint_arr: Array = rdata.get("ambient_tint", [])
	if tint_arr.size() == 4 and scene_root is CanvasItem:
		var r_tint := Color(float(tint_arr[0]), float(tint_arr[1]), float(tint_arr[2]), float(tint_arr[3]))
		var ci := scene_root as CanvasItem
		ci.modulate = Color(ci.modulate.r * r_tint.r, ci.modulate.g * r_tint.g, ci.modulate.b * r_tint.b, 1.0)

	# 3. Spawn M12 Architectural Landmarks & Storytelling Props in YSortWorld
	var ysort: Node = scene_root.get_node_or_null("YSortWorld")
	if ysort != null:
		_spawn_landmarks(ysort, rdata.get("landmarks", []))
		_spawn_interactables(scene_root, ysort, rdata.get("interactables", []))
		_spawn_patrolling_npcs(scene_root, ysort, rdata.get("patrolling_npcs", []))

	# 4. Attach Persian-first Interactive World Map ("نقشه جهان") button & overlay
	_attach_world_map_ui(scene_root, topo, region_key, player_node)


static func _upgrade_ground_tile(scene_root: Node, tile_path: String) -> void:
	if tile_path.is_empty() or not ResourceLoader.exists(tile_path):
		return
	var ground_layer: Node = scene_root.get_node_or_null("GroundLayer")
	if ground_layer == null:
		return
	var tex: Texture2D = load(tile_path) as Texture2D
	if tex == null:
		return
	for child in ground_layer.get_children():
		if child is TextureRect:
			var tr := child as TextureRect
			tr.texture = tex
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.stretch_mode = TextureRect.STRETCH_TILE
			break


static func _make_shadow_poly(rx: float, ry: float) -> Polygon2D:
	var poly := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = (float(i) / 16.0) * TAU
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	poly.polygon = pts
	poly.color = Color(0.05, 0.04, 0.03, 0.36)
	poly.z_index = -1
	return poly


static func _spawn_landmarks(ysort: Node, landmarks: Array) -> void:
	for lm_v in landmarks:
		if typeof(lm_v) != TYPE_DICTIONARY:
			continue
		var lm: Dictionary = lm_v
		var tex_path: String = str(lm.get("tex", ""))
		if tex_path.is_empty() or not ResourceLoader.exists(tex_path):
			continue
		var tex: Texture2D = load(tex_path) as Texture2D
		if tex == null:
			continue
		var pos_a: Array = lm.get("pos", [600, 600])
		var col_a: Array = lm.get("col", [64, 32])
		var scl: float = float(lm.get("scale", 1.0))

		var body := StaticBody2D.new()
		body.position = Vector2(float(pos_a[0]), float(pos_a[1]))

		var col := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = Vector2(float(col_a[0]), float(col_a[1]))
		col.shape = box
		col.position = Vector2(0, -box.size.y * 0.35)
		body.add_child(col)

		body.add_child(_make_shadow_poly(box.size.x * 0.56, box.size.y * 0.45))

		var spr := Sprite2D.new()
		spr.texture = tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.scale = Vector2(scl, scl)
		var th: float = float(tex.get_height())
		spr.offset = Vector2(0.0, -th * 0.46)
		body.add_child(spr)

		ysort.add_child(body)


static func _spawn_interactables(scene_root: Node, ysort: Node, items: Array) -> void:
	for item_v in items:
		if typeof(item_v) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_v
		var iid: String = str(item.get("id", ""))
		var pos_a: Array = item.get("pos", [640, 640])
		var kind: String = str(item.get("kind", "storytelling"))
		var lbl_text: String = str(item.get("label", "بررسی محیطی"))

		var holder := Node2D.new()
		holder.name = "M12Int_" + iid
		holder.position = Vector2(float(pos_a[0]), float(pos_a[1]))

		var already_done: bool = SSNEQuestSystem.objectives.get(iid, false)

		# Glowing ground beacon ring
		var ring := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(16):
			var a: float = (float(i) / 16.0) * TAU
			pts.append(Vector2(cos(a) * 18.0, sin(a) * 10.0))
		ring.polygon = pts
		if already_done:
			ring.color = Color(0.35, 0.72, 0.45, 0.32)
		elif kind == "discovery":
			ring.color = Color(0.32, 0.85, 0.96, 0.55)
		else:
			ring.color = Color(0.98, 0.80, 0.28, 0.55)
		holder.add_child(ring)

		# Floating pill label
		var pill := PanelContainer.new()
		var border_col: Color = Color(0.38, 0.88, 0.98, 0.95) if kind == "discovery" else Color(0.96, 0.78, 0.30, 0.95)
		if already_done:
			border_col = Color(0.45, 0.75, 0.52, 0.80)
		pill.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.10, 0.15, 0.88), border_col, 1, 8, 8, 3))
		pill.position = Vector2(-95, -52)
		pill.custom_minimum_size = Vector2(190, 24)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var lbl := Label.new()
		lbl.text = ("✓ " + lbl_text) if already_done else ("✦ " + lbl_text)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.75, 0.96, 0.78, 1.0) if already_done else Color(1.0, 0.95, 0.82, 1.0))
		pill.add_child(lbl)
		holder.add_child(pill)

		# Interactive Area2D subclass with native interact(player) method for SSNEPlayerController
		var area := _M12InteractableArea.new()
		area.collision_layer = 4
		area.collision_mask = 0
		area.set_meta("action_key", "m12_int_" + iid)
		area.set_meta("prompt_text", lbl_text)
		area.configure(scene_root, item, ring, lbl)
		var cs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 68.0
		cs.shape = circ
		area.add_child(cs)
		holder.add_child(area)
		ysort.add_child(holder)


static func _spawn_patrolling_npcs(scene_root: Node, ysort: Node, npcs: Array) -> void:
	for npc_v in npcs:
		if typeof(npc_v) != TYPE_DICTIONARY:
			continue
		var npc: Dictionary = npc_v
		var walker := _M12PatrolNPC.new()
		walker.configure(scene_root, npc)
		ysort.add_child(walker)


static func _attach_world_map_ui(scene_root: Node, topo: Dictionary, current_region: String, _player_node: Node) -> void:
	var hud_layer: Node = scene_root.get_node_or_null("M6HubTopLayer")
	if hud_layer == null:
		hud_layer = CanvasLayer.new()
		hud_layer.name = "M12MapLayer"
		hud_layer.layer = 32
		scene_root.add_child(hud_layer)

	var root_ctrl: Control = hud_layer.get_node_or_null("M6HUDRoot") as Control
	if root_ctrl == null:
		root_ctrl = Control.new()
		root_ctrl.name = "M12MapRoot"
		root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
		root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_ctrl.layout_direction = Control.LAYOUT_DIRECTION_LTR
		hud_layer.add_child(root_ctrl)

	if root_ctrl.has_node("BtnM12WorldMap"):
		return

	# Clean World Map button positioned right below the top-left RPG/Online pill row
	var map_btn := Button.new()
	map_btn.name = "BtnM12WorldMap"
	map_btn.text = "🗺 نقشه جهان"
	map_btn.position = Vector2(14, 152)
	map_btn.custom_minimum_size = Vector2(148, 42)
	_style_btn(map_btn, Color(0.24, 0.17, 0.09, 0.95), Color(0.92, 0.72, 0.28, 1.0), 14)
	root_ctrl.add_child(map_btn)

	# Full-screen Persian Interactive World Map Overlay
	var overlay := PanelContainer.new()
	overlay.name = "M12WorldMapOverlay"
	overlay.visible = false
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 18
	overlay.offset_top = 48
	overlay.offset_right = -18
	overlay.offset_bottom = -48
	overlay.layout_direction = Control.LAYOUT_DIRECTION_RTL
	overlay.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.07, 0.06, 0.97), Color(0.86, 0.67, 0.27, 1.0), 3, 16, 16, 14))
	root_ctrl.add_child(overlay)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	overlay.add_child(vbox)

	# Header
	var hdr := HBoxContainer.new()
	var title_lbl := Label.new()
	title_lbl.text = "نقشه جهان — کتاب اول: مهر اول (پارس تا مرز غربی)"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.44, 1.0))
	hdr.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕ بستن"
	close_btn.custom_minimum_size = Vector2(96, 38)
	_style_btn(close_btn, Color(0.45, 0.14, 0.14, 1.0), Color(0.95, 0.55, 0.45, 1.0), 14)
	hdr.add_child(close_btn)
	vbox.add_child(hdr)

	# Visual Map Canvas (draws routes + 7 clickable region nodes)
	var map_frame := PanelContainer.new()
	map_frame.custom_minimum_size = Vector2(0, 390)
	map_frame.layout_direction = Control.LAYOUT_DIRECTION_LTR
	map_frame.add_theme_stylebox_override("panel", _make_box(Color(0.16, 0.13, 0.09, 1.0), Color(0.68, 0.53, 0.25, 0.95), 2, 12, 8, 8))
	vbox.add_child(map_frame)

	var map_canvas := _M12WorldMapCanvas.new()
	map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(map_canvas)

	# Selected Region Detail Card
	var detail_panel := PanelContainer.new()
	detail_panel.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.11, 0.10, 0.96), Color(0.55, 0.45, 0.25, 0.9), 1, 10, 12, 10))
	vbox.add_child(detail_panel)

	var detail_lbl := RichTextLabel.new()
	detail_lbl.bbcode_enabled = true
	detail_lbl.fit_content = true
	detail_lbl.custom_minimum_size = Vector2(0, 150)
	detail_lbl.add_theme_font_size_override("normal_font_size", 15)
	detail_panel.add_child(detail_lbl)

	# Route Legend
	var legend_lbl := Label.new()
	legend_lbl.text = "راهنمای مسیرها: طلایی = شاهراه اصلی  |  قرمز = مسیر مرزی  |  فیروزه‌ای = مسیر پنهان  |  نارنجی = راه پایانی"
	legend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend_lbl.add_theme_font_size_override("font_size", 13)
	legend_lbl.add_theme_color_override("font_color", Color(0.84, 0.80, 0.72, 1.0))
	vbox.add_child(legend_lbl)

	map_canvas.configure(topo, current_region, detail_lbl)

	map_btn.pressed.connect(func() -> void:
		map_canvas.refresh_details(current_region)
		map_canvas.queue_redraw()
		overlay.visible = not overlay.visible
	)
	close_btn.pressed.connect(func() -> void:
		overlay.visible = false
	)


static func show_discovery_popup(scene_root: Node, title_fa: String, body_fa: String, reward_line: String) -> void:
	var hud_layer: Node = scene_root.get_node_or_null("M6HubTopLayer")
	if hud_layer == null:
		hud_layer = scene_root.get_node_or_null("M12MapLayer")
	if hud_layer == null:
		return
	var root_ctrl: Control = hud_layer.get_node_or_null("M6HUDRoot") as Control
	if root_ctrl == null:
		root_ctrl = hud_layer.get_node_or_null("M12MapRoot") as Control
	if root_ctrl == null:
		return

	var old_pop: Node = root_ctrl.get_node_or_null("M12DiscoveryPopup")
	if old_pop != null:
		old_pop.queue_free()

	var pop := PanelContainer.new()
	pop.name = "M12DiscoveryPopup"
	pop.layout_direction = Control.LAYOUT_DIRECTION_RTL
	pop.set_anchors_preset(Control.PRESET_CENTER)
	pop.offset_left = -310
	pop.offset_right = 310
	pop.offset_top = -150
	pop.offset_bottom = 150
	pop.add_theme_stylebox_override("panel", _make_box(Color(0.09, 0.08, 0.07, 0.97), Color(0.95, 0.76, 0.28, 1.0), 3, 14, 18, 16))
	root_ctrl.add_child(pop)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pop.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = "✦ " + title_fa
	t_lbl.add_theme_font_size_override("font_size", 19)
	t_lbl.add_theme_color_override("font_color", Color(0.99, 0.85, 0.40, 1.0))
	vb.add_child(t_lbl)

	var b_lbl := Label.new()
	b_lbl.text = body_fa
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.add_theme_font_size_override("font_size", 15)
	b_lbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88, 1.0))
	vb.add_child(b_lbl)

	if not reward_line.is_empty():
		var r_lbl := Label.new()
		r_lbl.text = reward_line
		r_lbl.add_theme_font_size_override("font_size", 14)
		r_lbl.add_theme_color_override("font_color", Color(0.55, 0.96, 0.68, 1.0))
		vb.add_child(r_lbl)

	var ok_btn := Button.new()
	ok_btn.text = "تأیید و ثبت در دفترچه"
	ok_btn.custom_minimum_size = Vector2(0, 44)
	_style_btn(ok_btn, Color(0.58, 0.38, 0.10, 1.0), Color(0.98, 0.84, 0.42, 1.0), 15)
	ok_btn.pressed.connect(func() -> void: pop.queue_free())
	vb.add_child(ok_btn)


class _M12InteractableArea extends Area2D:
	var _scene_root: Node
	var _item: Dictionary
	var _ring: Polygon2D
	var _lbl: Label

	func configure(sr: Node, item: Dictionary, ring: Polygon2D, lbl: Label) -> void:
		_scene_root = sr
		_item = item
		_ring = ring
		_lbl = lbl

	func get_prompt_text() -> String:
		return str(_item.get("label", "بررسی محیطی"))

	func interact(_player: Node = null) -> Dictionary:
		var iid: String = str(_item.get("id", ""))
		var title_fa: String = str(_item.get("title_fa", "کشف محیطی"))
		var body_fa: String = str(_item.get("body_fa", ""))
		var already: bool = SSNEQuestSystem.objectives.get(iid, false)
		var reward_line: String = ""

		if not already:
			SSNEQuestSystem.objectives[iid] = true
			var xp: int = int(_item.get("reward_xp", 0))
			var sig: int = int(_item.get("reward_siglos", 0))
			var fac: String = str(_item.get("faction", ""))
			var fdelta: int = int(_item.get("faction_delta", 0))
			if xp > 0:
				SSNEPlayerState.add_xp(xp)
			if sig > 0:
				SSNEPlayerState.add_currency(sig)
			if not fac.is_empty() and fdelta != 0:
				SSNEPlayerState.change_faction_rep(fac, fdelta)
			reward_line = "پاداش ثبت شد: +" + str(xp) + " XP  |  +" + str(sig) + " سکه سیگلوس"
			if _ring != null:
				_ring.color = Color(0.35, 0.72, 0.45, 0.32)
			if _lbl != null:
				_lbl.text = "✓ " + str(_item.get("label", ""))
				_lbl.add_theme_color_override("font_color", Color(0.75, 0.96, 0.78, 1.0))
			if SSNEAudio != null:
				SSNEAudio.play_quest_chime()
		else:
			reward_line = "این کشف قبلاً در حافظه سفر شما ثبت شده است."

		SSNEM12WorldMaster.show_discovery_popup(_scene_root, title_fa, body_fa, reward_line)
		return {"speaker": title_fa, "text": body_fa, "reward_note": reward_line}


class _M12PatrolNPC extends Node2D:
	var _scene_root: Node
	var _name_fa: String = ""
	var _line_fa: String = ""
	var _waypoints: Array = []
	var _night_pos: Vector2 = Vector2.ZERO
	var _speed: float = 40.0
	var _wp_idx: int = 0
	var _pause_t: float = 0.0
	var _spr: Sprite2D

	func configure(sr: Node, data: Dictionary) -> void:
		_scene_root = sr
		_name_fa = str(data.get("name_fa", "نگهبان"))
		_line_fa = str(data.get("line_fa", ""))
		_speed = float(data.get("speed", 40.0))
		var wps: Array = data.get("waypoints", [])
		for w in wps:
			if typeof(w) == TYPE_ARRAY and w.size() >= 2:
				_waypoints.append(Vector2(float(w[0]), float(w[1])))
		var np: Array = data.get("night_pos", [])
		if np.size() >= 2:
			_night_pos = Vector2(float(np[0]), float(np[1]))
		elif _waypoints.size() > 0:
			_night_pos = _waypoints[0]

		if _waypoints.size() > 0:
			position = _waypoints[0]

		# Ground shadow
		var sh := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(12):
			var a: float = (float(i) / 12.0) * TAU
			pts.append(Vector2(cos(a) * 18.0, sin(a) * 8.0))
		sh.polygon = pts
		sh.color = Color(0.05, 0.04, 0.03, 0.38)
		add_child(sh)

		# Sprite
		_spr = Sprite2D.new()
		var tex_path: String = str(data.get("tex", ""))
		if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
			_spr.texture = load(tex_path) as Texture2D
		_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_spr.scale = Vector2(0.62, 0.62)
		_spr.offset = Vector2(0, -54)
		add_child(_spr)

		# Nameplate pill
		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", SSNEM12WorldMaster._make_box(Color(0.09, 0.11, 0.16, 0.85), Color(0.85, 0.72, 0.35, 0.9), 1, 7, 7, 2))
		pill.position = Vector2(-68, -94)
		pill.custom_minimum_size = Vector2(136, 20)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := Label.new()
		lbl.text = _name_fa
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.99, 0.93, 0.72, 1.0))
		pill.add_child(lbl)
		add_child(pill)

		# Interactable Area2D subclass with native interact(player) for regional dialogue
		var area := _M12NpcInteractArea.new()
		area.collision_layer = 4
		area.collision_mask = 0
		area.set_meta("action_key", "m12_npc_" + str(data.get("id", "npc")))
		area.set_meta("prompt_text", "گفتگو با " + _name_fa)
		area.configure(_scene_root, _name_fa, _line_fa)
		var cs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 64.0
		cs.shape = circ
		area.add_child(cs)
		add_child(area)

	func _process(delta: float) -> void:
		if _waypoints.is_empty():
			return
		var target: Vector2 = _waypoints[_wp_idx]
		var wsim: Node = get_tree().root.get_node_or_null("SSNEWorldSim")
		if wsim != null and wsim.has_method("get_phase_name"):
			var phase: String = str(wsim.call("get_phase_name"))
			if phase == "Night" or phase == "شب":
				target = _night_pos

		if _pause_t > 0.0:
			_pause_t -= delta
			return

		var diff: Vector2 = target - position
		var dist: float = diff.length()
		if dist < 8.0:
			_pause_t = 2.2
			_wp_idx = (_wp_idx + 1) % _waypoints.size()
			if _spr != null:
				_spr.position.y = 0.0
			return

		var step: Vector2 = diff.normalized() * _speed * delta
		position += step
		if _spr != null:
			_spr.flip_h = step.x < -0.1
			_spr.position.y = -abs(sin(Time.get_ticks_msec() * 0.008)) * 3.0


class _M12WorldMapCanvas extends Control:
	var _topo: Dictionary = {}
	var _current_region: String = ""
	var _selected_region: String = ""
	var _detail_lbl: RichTextLabel
	var _buttons: Dictionary = {}

	func configure(topo: Dictionary, current_region: String, detail_lbl: RichTextLabel) -> void:
		_topo = topo
		_current_region = current_region
		_selected_region = current_region
		_detail_lbl = detail_lbl
		_build_region_buttons()
		refresh_details(current_region)

	func _build_region_buttons() -> void:
		for ch in get_children():
			ch.queue_free()
		_buttons.clear()
		var regions: Dictionary = _topo.get("regions", {})
		for rkey in regions.keys():
			var rd: Dictionary = regions[rkey]
			var btn := Button.new()
			btn.text = str(rd.get("name_fa", rkey))
			btn.custom_minimum_size = Vector2(126, 38)
			var is_cur: bool = (rkey == _current_region)
			var bg: Color = Color(0.74, 0.50, 0.12, 1.0) if is_cur else Color(0.16, 0.21, 0.30, 0.96)
			var bd: Color = Color(1.0, 0.90, 0.52, 1.0) if is_cur else Color(0.65, 0.58, 0.42, 0.95)
			SSNEM12WorldMaster._style_btn(btn, bg, bd, 13)
			btn.pressed.connect(func() -> void:
				_selected_region = rkey
				refresh_details(rkey)
				queue_redraw()
			)
			add_child(btn)
			_buttons[rkey] = btn
		call_deferred("_reposition_buttons")

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_reposition_buttons()
			queue_redraw()

	func _reposition_buttons() -> void:
		var regions: Dictionary = _topo.get("regions", {})
		var sz: Vector2 = size
		if sz.x < 10.0 or sz.y < 10.0:
			return
		for rkey in _buttons.keys():
			var rd: Dictionary = regions.get(rkey, {})
			var mp: Array = rd.get("map_pos", [0.5, 0.5])
			var btn: Button = _buttons[rkey]
			var cx: float = float(mp[0]) * sz.x
			var cy: float = float(mp[1]) * sz.y
			btn.position = Vector2(clampf(cx - 63.0, 8.0, sz.x - 134.0), clampf(cy - 19.0, 8.0, sz.y - 46.0))

	func _draw() -> void:
		var sz: Vector2 = size
		var regions: Dictionary = _topo.get("regions", {})
		var routes: Array = _topo.get("world_map_routes", [])
		for rt_v in routes:
			if typeof(rt_v) != TYPE_DICTIONARY:
				continue
			var rt: Dictionary = rt_v
			var fkey: String = str(rt.get("from", ""))
			var tkey: String = str(rt.get("to", ""))
			if not regions.has(fkey) or not regions.has(tkey):
				continue
			var fp: Array = regions[fkey].get("map_pos", [0.5, 0.5])
			var tp: Array = regions[tkey].get("map_pos", [0.5, 0.5])
			var p1 := Vector2(float(fp[0]) * sz.x, float(fp[1]) * sz.y)
			var p2 := Vector2(float(tp[0]) * sz.x, float(tp[1]) * sz.y)
			var rtype: String = str(rt.get("type", "اصلی"))
			var col: Color = Color(0.92, 0.74, 0.28, 0.85)
			if rtype == "مرزی":
				col = Color(0.88, 0.36, 0.30, 0.85)
			elif rtype == "پنهان":
				col = Color(0.32, 0.82, 0.92, 0.85)
			elif rtype == "فرعی":
				col = Color(0.95, 0.58, 0.22, 0.85)
			draw_line(p1, p2, col, 4.0, true)

	func refresh_details(rkey: String) -> void:
		if _detail_lbl == null:
			return
		var regions: Dictionary = _topo.get("regions", {})
		if not regions.has(rkey):
			return
		var rd: Dictionary = regions[rkey]
		var ints: Array = rd.get("interactables", [])
		var found: int = 0
		for iv in ints:
			if typeof(iv) == TYPE_DICTIONARY:
				if SSNEQuestSystem.objectives.get(str(iv.get("id", "")), false):
					found += 1
		var here_tag: String = "  [color=#88ff99](موقعیت فعلی شما)[/color]" if rkey == _current_region else ""
		var lines: String = "[b][color=#f7d36a]" + str(rd.get("name_fa", rkey)) + "[/color][/b]" + here_tag + "\n"
		lines += "فصل: " + str(rd.get("chapter", "")) + "  |  ارتفاع: " + str(rd.get("elevation_m", 0)) + " متر  |  اقلیم: " + str(rd.get("climate", "")) + "\n"
		lines += "کشف‌های محیطی این منطقه: " + str(found) + " از " + str(ints.size()) + "\n"
		lines += str(rd.get("summary_fa", ""))
		_detail_lbl.text = lines


class _M12NpcInteractArea extends Area2D:
	var _scene_root: Node
	var _name_fa: String = ""
	var _line_fa: String = ""

	func configure(sr: Node, name_fa: String, line_fa: String) -> void:
		_scene_root = sr
		_name_fa = name_fa
		_line_fa = line_fa

	func get_prompt_text() -> String:
		return "گفتگو با " + _name_fa

	func interact(_player: Node = null) -> Dictionary:
		SSNEM12WorldMaster.show_discovery_popup(_scene_root, _name_fa, _line_fa, "")
		return {"speaker": _name_fa, "text": _line_fa, "reward_note": ""}
