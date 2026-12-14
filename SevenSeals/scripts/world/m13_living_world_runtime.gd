class_name SSNEM13LivingWorldRuntime
extends RefCounted
## M13 — Living World Gameplay Integration & Presentation Runtime (Layer C + Layer D).
## Loaded safely via ResourceLoader from SSNEM12WorldMaster across all 7 Book I scenes:
## - Connects scene presentation to authoritative SSNEWorldSim (Layer A/B)
## - Spawns M13 Hybrid FSM+Utility Intelligent NPCs with LOD 0 Android distance culling (920px)
## - Spawns Interactive In-World Scenario Nodes (Scenarios A–E) with persistent consequences
## - Adds the Persian-first Living World Intelligence & Chronicle HUD Overlay ("🌍 جهان زنده")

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


static func _style_btn(btn: Button, bg: Color, border: Color, font_sz: int = 13) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), border.lightened(0.14), 2, 10, 10, 6))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.15), border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("disabled", _make_box(Color(0.15, 0.16, 0.20, 0.72), Color(0.35, 0.37, 0.42, 0.65), 1, 10, 10, 6))
	btn.add_theme_color_override("font_color", Color(0.99, 0.96, 0.89, 1.0))
	btn.add_theme_font_size_override("font_size", font_sz)


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M13LivingWorldRoot"):
		return
	var wsim: Node = scene_root.get_tree().root.get_node_or_null("SSNEWorldSim")
	if wsim == null:
		return

	wsim.set("active_region_key", region_key)
	var m13_data: Dictionary = wsim.get("m13_data") as Dictionary
	if m13_data.is_empty():
		return

	var marker := Node.new()
	marker.name = "M13LivingWorldRoot"
	scene_root.add_child(marker)

	var ysort: Node = scene_root.get_node_or_null("YSortWorld")
	if ysort != null:
		_spawn_intelligent_npcs(scene_root, ysort, wsim, m13_data, region_key, player_node)
		_spawn_scenario_nodes(scene_root, ysort, wsim, m13_data, region_key)

	_attach_living_world_hud(scene_root, wsim, m13_data, region_key)


static func _spawn_intelligent_npcs(scene_root: Node, ysort: Node, wsim: Node, m13_data: Dictionary, region_key: String, player_node: Node) -> void:
	for npc_v in m13_data.get("npc_profiles", []):
		if typeof(npc_v) != TYPE_DICTIONARY:
			continue
		var prof: Dictionary = npc_v
		if str(prof.get("region", "")) != region_key:
			continue
		var agent := _M13IntelligentNPC.new()
		agent.name = "M13NPC_" + str(prof.get("npc_id", "npc"))
		agent.configure(scene_root, wsim, prof, player_node)
		ysort.add_child(agent)


static func _spawn_scenario_nodes(scene_root: Node, ysort: Node, wsim: Node, m13_data: Dictionary, region_key: String) -> void:
	var dyn_events: Dictionary = wsim.get("dynamic_events") as Dictionary
	for sc_v in m13_data.get("integrated_scenarios", []):
		if typeof(sc_v) != TYPE_DICTIONARY:
			continue
		var sc: Dictionary = sc_v
		if str(sc.get("region", "")) != region_key:
			continue
		var eid: String = str(sc.get("event_id", ""))
		var ev_state: String = str((dyn_events.get(eid, {}) as Dictionary).get("state", "ACTIVE"))
		var pos_a: Array = sc.get("world_pos", [760, 860])

		var holder := Node2D.new()
		holder.name = "M13Scenario_" + eid
		holder.position = Vector2(float(pos_a[0]), float(pos_a[1]))

		var beacon := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(16):
			var a: float = (float(i) / 16.0) * TAU
			pts.append(Vector2(cos(a) * 24.0, sin(a) * 13.0))
		beacon.polygon = pts
		beacon.color = Color(0.32, 0.85, 0.48, 0.35) if ev_state == "RESOLVED" else Color(0.98, 0.62, 0.18, 0.58)
		holder.add_child(beacon)

		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.09, 0.14, 0.90), Color(0.98, 0.72, 0.24, 0.96), 2, 8, 8, 3))
		pill.position = Vector2(-110, -56)
		pill.custom_minimum_size = Vector2(220, 26)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var lbl := Label.new()
		lbl.text = ("✓ " if ev_state == "RESOLVED" else "⚡ رویداد جهان: ") + str(sc.get("title_fa", eid))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.74, 1.0) if ev_state == "RESOLVED" else Color(1.0, 0.92, 0.68, 1.0))
		pill.add_child(lbl)
		holder.add_child(pill)

		var area := _M13ScenarioInteractArea.new()
		area.collision_layer = 4
		area.collision_mask = 0
		area.set_meta("action_key", "m13_evt_" + eid)
		area.set_meta("prompt_text", str(sc.get("action_label_fa", "مشارکت در رویداد")))
		area.configure(scene_root, wsim, sc, beacon, lbl)
		var cs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 74.0
		cs.shape = circ
		area.add_child(cs)
		holder.add_child(area)
		ysort.add_child(holder)


static func _get_ui_root(scene_root: Node) -> Control:
	var layer: Node = scene_root.get_node_or_null("M6HubTopLayer")
	if layer == null:
		layer = scene_root.get_node_or_null("M12MapLayer")
	if layer == null:
		return null
	var root_ctrl: Control = layer.get_node_or_null("M6HUDRoot") as Control
	if root_ctrl == null:
		root_ctrl = layer.get_node_or_null("M12MapRoot") as Control
	return root_ctrl


static func _attach_living_world_hud(scene_root: Node, wsim: Node, m13_data: Dictionary, region_key: String) -> void:
	var root_ctrl: Control = _get_ui_root(scene_root)
	if root_ctrl == null or root_ctrl.has_node("BtnM13LivingWorld"):
		return

	var btn := Button.new()
	btn.name = "BtnM13LivingWorld"
	btn.text = "🌍 جهان زنده"
	btn.position = Vector2(14, 202)
	btn.custom_minimum_size = Vector2(148, 40)
	_style_btn(btn, Color(0.12, 0.24, 0.28, 0.95), Color(0.42, 0.86, 0.88, 0.98), 14)
	root_ctrl.add_child(btn)

	var overlay := PanelContainer.new()
	overlay.name = "M13LivingWorldOverlay"
	overlay.visible = false
	overlay.layout_direction = Control.LAYOUT_DIRECTION_RTL
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 18
	overlay.offset_top = 46
	overlay.offset_right = -18
	overlay.offset_bottom = -46
	overlay.add_theme_stylebox_override("panel", _make_box(Color(0.07, 0.08, 0.11, 0.97), Color(0.44, 0.84, 0.88, 1.0), 3, 16, 16, 14))
	root_ctrl.add_child(overlay)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	overlay.add_child(vb)

	var hdr := HBoxContainer.new()
	var title_lbl := Label.new()
	title_lbl.text = "جهان زنده و تاریخچه — کتاب اول (M13)"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(0.60, 0.95, 0.96, 1.0))
	hdr.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕ بستن"
	close_btn.custom_minimum_size = Vector2(92, 36)
	_style_btn(close_btn, Color(0.45, 0.14, 0.14, 1.0), Color(0.95, 0.55, 0.45, 1.0), 14)
	hdr.add_child(close_btn)
	vb.add_child(hdr)

	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	vb.add_child(tab_bar)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	var content_vb := VBoxContainer.new()
	content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(content_vb)

	var state_ref := {"tab": "economy"}

	var rebuild := func() -> void:
		for ch in content_vb.get_children():
			ch.queue_free()
		SSNEM13LivingWorldRuntime._populate_tab(content_vb, state_ref["tab"], scene_root, wsim, m13_data, region_key)

	var tabs := [
		{"id": "economy", "label": "آبادی و اقتصاد"},
		{"id": "events", "label": "کاروان و رویدادها"},
		{"id": "rep", "label": "اعتبار و جناح‌ها"},
		{"id": "chronicle", "label": "تاریخچه جهان"},
	]
	for t in tabs:
		var tb := Button.new()
		tb.text = str(t["label"])
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_btn(tb, Color(0.14, 0.18, 0.24, 0.96), Color(0.54, 0.74, 0.84, 0.92), 13)
		var tid: String = str(t["id"])
		tb.pressed.connect(func() -> void:
			state_ref["tab"] = tid
			rebuild.call()
		)
		tab_bar.add_child(tb)

	btn.pressed.connect(func() -> void:
		overlay.visible = not overlay.visible
		if overlay.visible:
			rebuild.call()
	)
	close_btn.pressed.connect(func() -> void:
		overlay.visible = false
	)


static func _add_info_card(parent: VBoxContainer, title_fa: String, body_fa: String, border_col: Color) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_box(Color(0.11, 0.13, 0.18, 0.95), border_col, 1, 10, 12, 10))
	parent.add_child(card)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	card.add_child(inner)

	var t := Label.new()
	t.text = title_fa
	t.add_theme_font_size_override("font_size", 15)
	t.add_theme_color_override("font_color", Color(0.99, 0.88, 0.48, 1.0))
	inner.add_child(t)

	var b := Label.new()
	b.text = body_fa
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color(0.90, 0.92, 0.95, 1.0))
	inner.add_child(b)
	return inner


static func _populate_tab(parent: VBoxContainer, tab_id: String, scene_root: Node, wsim: Node, m13_data: Dictionary, region_key: String) -> void:
	var date_fa: String = str(wsim.call("get_world_date_fa")) if wsim.has_method("get_world_date_fa") else "روز ۱"
	var stls: Dictionary = wsim.get("settlements") as Dictionary
	var cond_defs: Dictionary = m13_data.get("settlement_conditions", {})

	if tab_id == "economy":
		_add_info_card(parent, "ساعت و چرخه جهان زنده", "زمان کنونی: %s | منطقه فعال: %s" % [date_fa, str(wsim.REGION_NAMES_FA.get(region_key, region_key))], Color(0.45, 0.85, 0.90, 0.95))
		for rk in stls.keys():
			var s: Dictionary = stls[rk]
			var cond: String = str(s.get("condition", "STABLE"))
			var cond_fa: String = str((cond_defs.get(cond, {}) as Dictionary).get("label_fa", cond))
			var storage: Dictionary = s.get("storage", {})
			var stock_parts := PackedStringArray()
			for ik in storage.keys():
				stock_parts.append("%s: %d" % [str(ik), int(storage[ik])])
			var body := "جمعیت: %d | وضعیت: %s | امنیت: %d/100 | تجارت: %d/100\nانبار محلی: %s" % [
				int(s.get("population", 0)), cond_fa, int(s.get("security", 50)), int(s.get("trade", 50)), " ، ".join(stock_parts)
			]
			_add_info_card(parent, str(s.get("name_fa", rk)), body, Color(0.86, 0.68, 0.30, 0.85) if rk == region_key else Color(0.40, 0.48, 0.60, 0.80))

	elif tab_id == "events":
		var cars: Dictionary = wsim.get("caravans") as Dictionary
		for cid in cars.keys():
			var c: Dictionary = cars[cid]
			var body := "مسیر: %s ◄ %s | وضعیت: %s (%d%%) | اسکورت: %d | جناح: %s" % [
				str(wsim.REGION_NAMES_FA.get(c.get("origin", ""), c.get("origin", ""))),
				str(wsim.REGION_NAMES_FA.get(c.get("destination", ""), c.get("destination", ""))),
				str(c.get("state", "")), int(roundf(float(c.get("progress", 0.0)) * 100.0)),
				int(c.get("escort_strength", 50)), str(c.get("faction", ""))
			]
			_add_info_card(parent, "🐪 " + str(c.get("name_fa", cid)), body, Color(0.75, 0.62, 0.28, 0.88))

		var evts: Dictionary = wsim.get("dynamic_events") as Dictionary
		for eid in evts.keys():
			var ev: Dictionary = evts[eid]
			var st: String = str(ev.get("state", "ACTIVE"))
			var ev_rk: String = str(ev.get("region", ""))
			var body := "منطقه: %s | وضعیت: %s\nعلت: %s" % [
				str(wsim.REGION_NAMES_FA.get(ev_rk, ev_rk)),
				"حل‌شده ✓" if st == "RESOLVED" else ("فعال ⚡" if st == "ACTIVE" else "در انتظار"),
				str(ev.get("cause_fa", ""))
			]
			var box: VBoxContainer = _add_info_card(parent, "سناریو %s — %s" % [str(ev.get("scenario_code", "")), str(ev.get("title_fa", eid))], body, Color(0.35, 0.85, 0.52, 0.90) if st == "RESOLVED" else Color(0.96, 0.60, 0.22, 0.95))
			if st == "ACTIVE" and ev_rk == region_key:
				var act_btn := Button.new()
				act_btn.text = "⚡ " + str(ev.get("action_label_fa", "اجرای اقدام"))
				_style_btn(act_btn, Color(0.16, 0.42, 0.30, 1.0), Color(0.48, 0.94, 0.72, 1.0), 13)
				act_btn.pressed.connect(func() -> void:
					var res: Dictionary = wsim.call("resolve_world_scenario", eid, "HUD-" + eid)
					if bool(res.get("ok", false)):
						act_btn.text = "✓ ثبت شد (+%d XP / +%d سیگلوس)" % [int(res.get("xp", 0)), int(res.get("siglos", 0))]
						act_btn.disabled = true
				)
				box.add_child(act_btn)

	elif tab_id == "rep":
		var rreps: Dictionary = wsim.get("regional_reputation") as Dictionary
		var rep_lines := PackedStringArray()
		for rk in rreps.keys():
			var sc: int = int(rreps[rk])
			var tier: Dictionary = wsim.call("get_reputation_tier", sc)
			rep_lines.append("• %s: %d (%s | دسترسی: %s)" % [
				str(wsim.REGION_NAMES_FA.get(rk, rk)), sc, str(tier.get("label_fa", "")), str(tier.get("access", "STANDARD"))
			])
		_add_info_card(parent, "اعتبار منطقه‌ای و سطح دسترسی", "\n".join(rep_lines), Color(0.55, 0.85, 0.95, 0.90))

		var mems: Dictionary = wsim.get("npc_memories") as Dictionary
		if mems.is_empty():
			_add_info_card(parent, "حافظه اجتماعی شخصیت‌ها", "هنوز خاطره برجسته‌ای در این سفر ثبت نشده است؛ با حل رویدادها و کمک به مردم، شخصیت‌ها شما را به خاطر می‌سپارند.", Color(0.50, 0.54, 0.62, 0.80))
		else:
			var mlines := PackedStringArray()
			for nid in mems.keys():
				var arr: Array = mems[nid]
				if not arr.is_empty():
					var last_m: Dictionary = arr[arr.size() - 1]
					mlines.append("• %s (روز %d): %s" % [str(nid), int(last_m.get("day", 1)), str(last_m.get("summary_fa", ""))])
			_add_info_card(parent, "آخرین خاطرات ثبت‌شده نزد NPCها", "\n".join(mlines), Color(0.90, 0.74, 0.32, 0.90))

	elif tab_id == "chronicle":
		var chron: Array = wsim.get("world_chronicle") as Array
		for i in range(chron.size() - 1, -1, -1):
			var e: Dictionary = chron[i]
			var is_canon: bool = str(e.get("origin", "")) == "HISTORICAL_CANON"
			var tag: String = "[لنگر تاریخی ثابت]" if is_canon else "[تاریخچه سفر بازیکن]"
			var body := "%s | %s\n%s" % [tag, str(e.get("world_time_fa", "")), str(e.get("summary_fa", ""))]
			_add_info_card(parent, str(e.get("title_fa", "")), body, Color(0.88, 0.68, 0.28, 0.95) if is_canon else Color(0.45, 0.88, 0.72, 0.92))


class _M13ScenarioInteractArea extends Area2D:
	var _scene_root: Node
	var _wsim: Node
	var _spec: Dictionary
	var _beacon: Polygon2D
	var _lbl: Label

	func configure(sr: Node, wsim: Node, spec: Dictionary, beacon: Polygon2D, lbl: Label) -> void:
		_scene_root = sr
		_wsim = wsim
		_spec = spec
		_beacon = beacon
		_lbl = lbl

	func get_prompt_text() -> String:
		return str(_spec.get("action_label_fa", "مشارکت در رویداد جهان"))

	func interact(_player: Node = null) -> Dictionary:
		var eid: String = str(_spec.get("event_id", ""))
		var title_fa: String = str(_spec.get("title_fa", "رویداد جهان"))
		var res: Dictionary = _wsim.call("resolve_world_scenario", eid, "WORLD-" + eid)
		if bool(res.get("ok", false)):
			if _beacon != null:
				_beacon.color = Color(0.32, 0.85, 0.48, 0.35)
			if _lbl != null:
				_lbl.text = "✓ " + title_fa
				_lbl.add_theme_color_override("font_color", Color(0.68, 0.96, 0.74, 1.0))
			var reward_txt: String = "پاداش: +%d XP | +%d سیگلوس — در تاریخچه جهان ثبت شد." % [int(res.get("xp", 0)), int(res.get("siglos", 0))]
			if ResourceLoader.exists("res://scripts/world/m12_world_master.gd"):
				var wm: GDScript = load("res://scripts/world/m12_world_master.gd") as GDScript
				if wm != null:
					wm.call("show_discovery_popup", _scene_root, title_fa, str(res.get("chronicle_fa", "")), reward_txt)
			return {"speaker": title_fa, "text": str(res.get("chronicle_fa", "")), "reward_note": reward_txt}
		return {"speaker": title_fa, "text": str(res.get("message_fa", "این رویداد پیش‌تر تکمیل شده است.")), "reward_note": ""}


class _M13IntelligentNPC extends Node2D:
	var _scene_root: Node
	var _wsim: Node
	var _prof: Dictionary
	var _player: Node2D
	var _home_pos: Vector2 = Vector2.ZERO
	var _work_pos: Vector2 = Vector2.ZERO
	var _social_pos: Vector2 = Vector2.ZERO
	var _current_state: String = "WORKING"
	var _decision_accum: float = 0.0
	var _state_lbl: Label

	func configure(sr: Node, wsim: Node, prof: Dictionary, player_node: Node) -> void:
		_scene_root = sr
		_wsim = wsim
		_prof = prof
		if player_node is Node2D:
			_player = player_node as Node2D
		var hp: Array = prof.get("home_pos", [600, 800])
		var wp: Array = prof.get("work_pos", [700, 800])
		var sp: Array = prof.get("social_pos", [650, 840])
		_home_pos = Vector2(float(hp[0]), float(hp[1]))
		_work_pos = Vector2(float(wp[0]), float(wp[1]))
		_social_pos = Vector2(float(sp[0]), float(sp[1]))
		position = _work_pos

		var dot := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(12):
			var a: float = (float(i) / 12.0) * TAU
			pts.append(Vector2(cos(a) * 14.0, sin(a) * 10.0))
		dot.polygon = pts
		dot.color = Color(0.28, 0.72, 0.88, 0.85)
		add_child(dot)

		var pill := PanelContainer.new()
		pill.add_theme_stylebox_override("panel", SSNEM13LivingWorldRuntime._make_box(Color(0.08, 0.11, 0.16, 0.88), Color(0.45, 0.85, 0.92, 0.90), 1, 7, 6, 2))
		pill.position = Vector2(-82, -48)
		pill.custom_minimum_size = Vector2(164, 22)
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE

		_state_lbl = Label.new()
		_state_lbl.text = str(prof.get("name_fa", "ساکن"))
		_state_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_state_lbl.add_theme_font_size_override("font_size", 11)
		_state_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.88, 1.0))
		pill.add_child(_state_lbl)
		add_child(pill)

		var area := _M13NpcTalkArea.new()
		area.collision_layer = 4
		area.collision_mask = 0
		area.set_meta("action_key", "m13_npc_" + str(prof.get("npc_id", "")))
		area.set_meta("prompt_text", "گفتگو با " + str(prof.get("name_fa", "")))
		area.configure(_scene_root, _wsim, _prof)
		var cs := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 60.0
		cs.shape = circ
		area.add_child(cs)
		add_child(area)

	func _process(delta: float) -> void:
		# Android LOD 0 distance culling (920px)
		if _player != null and is_instance_valid(_player):
			if global_position.distance_to(_player.global_position) > 920.0:
				return

		_decision_accum += delta
		if _decision_accum >= 1.5:
			_decision_accum = 0.0
			_evaluate_utility_state()

		var target: Vector2 = _work_pos
		if _current_state == "RESTING" or _current_state == "FLEEING":
			target = _home_pos
		elif _current_state == "SOCIALIZING":
			target = _social_pos
		var diff: Vector2 = target - position
		if diff.length() > 10.0:
			position += diff.normalized() * 36.0 * delta

	func _evaluate_utility_state() -> void:
		if _wsim == null:
			return
		var rk: String = str(_prof.get("region", "persis"))
		var stls: Dictionary = _wsim.get("settlements") as Dictionary
		var sec: int = int((stls.get(rk, {}) as Dictionary).get("security", 60))
		var ph: String = str(int(_wsim.get("phase_index")))
		var sched: Dictionary = _prof.get("schedule", {})
		if sec < 35:
			_current_state = str(_prof.get("threat_reaction", "FLEEING"))
		else:
			_current_state = str(sched.get(ph, "WORKING"))


class _M13NpcTalkArea extends Area2D:
	var _scene_root: Node
	var _wsim: Node
	var _prof: Dictionary

	func configure(sr: Node, wsim: Node, prof: Dictionary) -> void:
		_scene_root = sr
		_wsim = wsim
		_prof = prof

	func get_prompt_text() -> String:
		return "گفتگو با " + str(_prof.get("name_fa", ""))

	func interact(_player: Node = null) -> Dictionary:
		var rk: String = str(_prof.get("region", "persis"))
		var nid: String = str(_prof.get("npc_id", ""))
		var rrep: int = int((_wsim.get("regional_reputation") as Dictionary).get(rk, 0))
		var mems: Array = _wsim.call("get_npc_memories", nid)
		var line: String = str(_prof.get("dialogue_trusted_fa", "")) if (rrep >= 20 or not mems.is_empty()) else str(_prof.get("dialogue_default_fa", ""))
		var mem_note: String = ""
		if not mems.is_empty():
			var last_m: Dictionary = mems[mems.size() - 1]
			mem_note = "حافظه شخصیت: «%s»" % str(last_m.get("summary_fa", ""))
		if ResourceLoader.exists("res://scripts/world/m12_world_master.gd"):
			var wm: GDScript = load("res://scripts/world/m12_world_master.gd") as GDScript
			if wm != null:
				wm.call("show_discovery_popup", _scene_root, str(_prof.get("name_fa", "")), line, mem_note)
		return {"speaker": str(_prof.get("name_fa", "")), "text": line, "reward_note": mem_note}
