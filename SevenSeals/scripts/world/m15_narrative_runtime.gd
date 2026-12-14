class_name SSNEM15NarrativeRuntime
extends RefCounted
## M15 — Playable Narrative Intelligence, Branching Choices, Character Psychology,
## Environmental Storytelling Discoveries & Knowledge-Reliability Journal/Codex (Android RTL).


static func _make_box(bg: Color, border: Color, bw: int = 2, radius: int = 10, px: int = 12, py: int = 8) -> StyleBoxFlat:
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


static func _style_btn(btn: Button, bg: Color, border: Color, font_sz: int = 14) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), border.lightened(0.14), 2, 10, 10, 6))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.16), border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("disabled", _make_box(Color(0.14, 0.15, 0.18, 0.72), Color(0.35, 0.37, 0.42, 0.65), 1, 10, 10, 6))
	btn.add_theme_color_override("font_color", Color(0.99, 0.96, 0.89, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.60, 0.62, 0.66, 0.85))
	btn.add_theme_font_size_override("font_size", font_sz)


static func attach_to_scene(scene_root: Node, region_key: String, _player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M15NarrativeLayer"):
		return

	var layer := CanvasLayer.new()
	layer.name = "M15NarrativeLayer"
	layer.layer = 59
	scene_root.add_child(layer)

	# 1. Spawn world-embedded Environmental Storytelling markers for this region
	var ysort: Node = scene_root.get_node_or_null("YSortWorld")
	if ysort != null:
		_spawn_environmental_clues(ysort, region_key)

	# 2. Check & trigger any delayed consequences for this region
	var delayed_list: Array = SSNEQuestSystem.trigger_delayed_consequences_for_region(region_key)
	if not delayed_list.is_empty():
		var first_d: Dictionary = delayed_list[0]
		_show_narrative_toast(layer, str(first_d.get("summary_fa", "")))

	# 3. Top-right Journal & Narrative Button (below M14 button, zero overlap)
	var btn_journal := Button.new()
	btn_journal.name = "M15JournalBtn"
	btn_journal.text = "📜 روایت و دفترچه"
	btn_journal.layout_direction = Control.LAYOUT_DIRECTION_RTL
	btn_journal.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_journal.offset_left = -212
	btn_journal.offset_top = 210
	btn_journal.offset_right = -16
	btn_journal.offset_bottom = 258
	_style_btn(btn_journal, Color(0.16, 0.14, 0.24, 0.94), Color(0.76, 0.64, 0.92, 0.95), 15)
	layer.add_child(btn_journal)

	# 4. Modal 4-Tab Narrative & Codex Panel
	var overlay := ColorRect.new()
	overlay.name = "M15JournalOverlay"
	overlay.visible = false
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.03, 0.03, 0.05, 0.80)
	layer.add_child(overlay)

	var panel := PanelContainer.new()
	panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -440
	panel.offset_top = -275
	panel.offset_right = 440
	panel.offset_bottom = 275
	panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.07, 0.09, 0.97), Color(0.78, 0.66, 0.90, 0.95), 2, 14, 16, 14))
	overlay.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "دفترچه روایت، روابط شخصیت‌ها و شواهد کتاب اول (M15)"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62, 1.0))
	hdr.add_child(title_lbl)

	var btn_close := Button.new()
	btn_close.text = "بستن ✕"
	btn_close.custom_minimum_size = Vector2(92, 38)
	_style_btn(btn_close, Color(0.32, 0.12, 0.14, 0.95), Color(0.88, 0.44, 0.42, 0.95), 14)
	hdr.add_child(btn_close)

	var feedback_lbl := Label.new()
	feedback_lbl.text = "هر تصمیم در جهان هفت مُهر پیامد فوری و تأخیری ماندگار دارد."
	feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_lbl.add_theme_font_size_override("font_size", 13)
	feedback_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 0.82, 1.0))
	root_vb.add_child(feedback_lbl)

	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	root_vb.add_child(tab_bar)

	var tab_titles := ["داستان و تصمیم‌ها", "شخصیت‌ها و روابط", "دفترچه دانش و شواهد", "رویدادها و پیامدها"]
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(scroll)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(body_vb)

	var st := {"tab": 0}
	var rebuild: Callable = func() -> void:
		for c in body_vb.get_children():
			c.queue_free()
		var t: int = int(st["tab"])
		if t == 0:
			SSNEM15NarrativeRuntime._build_story_tab(body_vb, feedback_lbl, region_key)
		elif t == 1:
			SSNEM15NarrativeRuntime._build_characters_tab(body_vb)
		elif t == 2:
			SSNEM15NarrativeRuntime._build_codex_tab(body_vb)
		else:
			SSNEM15NarrativeRuntime._build_events_tab(body_vb)

	for i in range(tab_titles.size()):
		var tb := Button.new()
		tb.text = tab_titles[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 38)
		_style_btn(tb, Color(0.16, 0.14, 0.22, 0.95), Color(0.68, 0.56, 0.82, 0.9), 13)
		var idx: int = int(i)
		tb.pressed.connect(func() -> void:
			st["tab"] = idx
			rebuild.call()
		)
		tab_bar.add_child(tb)

	btn_journal.pressed.connect(func() -> void:
		overlay.visible = not overlay.visible
		if overlay.visible:
			rebuild.call()
	)
	btn_close.pressed.connect(func() -> void:
		overlay.visible = false
	)


static func _add_lbl(parent: VBoxContainer, txt: String, col: Color = Color(0.95, 0.93, 0.88, 1.0), sz: int = 14) -> void:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	parent.add_child(l)


static func _show_narrative_toast(layer: CanvasLayer, msg: String) -> void:
	if msg.is_empty():
		return
	var toast := PanelContainer.new()
	toast.layout_direction = Control.LAYOUT_DIRECTION_RTL
	toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast.offset_left = 80
	toast.offset_right = -240
	toast.offset_top = 18
	toast.offset_bottom = 74
	toast.add_theme_stylebox_override("panel", _make_box(Color(0.12, 0.10, 0.18, 0.94), Color(0.86, 0.72, 0.36, 0.95), 2, 10, 14, 8))
	layer.add_child(toast)
	var l := Label.new()
	l.text = "✦ " + msg
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76, 1.0))
	toast.add_child(l)
	var tw := toast.create_tween()
	tw.tween_interval(6.5)
	tw.tween_property(toast, "modulate:a", 0.0, 0.8)
	tw.tween_callback(toast.queue_free)


static func _spawn_environmental_clues(ysort: Node, region_key: String) -> void:
	var data: Dictionary = SSNEQuestSystem.get_m15_data()
	for e_v in data.get("environmental_discoveries", []):
		if typeof(e_v) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = e_v
		if str(ev.get("region_key", "")) != region_key:
			continue
		var env_id := str(ev.get("id", ""))
		var pos_a: Array = ev.get("pos", [800, 800])
		var node := _M15EnvClueArea.new()
		node.name = "M15Clue_" + env_id
		node.env_id = env_id
		node.title_fa = str(ev.get("title_fa", env_id))
		node.position = Vector2(float(pos_a[0]), float(pos_a[1]))
		ysort.add_child(node)


static func _build_story_tab(parent: VBoxContainer, feedback_lbl: Label, _region_key: String) -> void:
	var data: Dictionary = SSNEQuestSystem.get_m15_data()
	var dlgs: Dictionary = data.get("branching_dialogues", {})
	var dlg: Dictionary = dlgs.get("DLG-M15-PERSIS-TABLET", {})
	var dec_id := str(dlg.get("decision_id", "DEC-PERSIS-TABLET"))

	_add_lbl(parent, "۱. زنجیره اصلی فصل ۱ — لوح تراشیده‌شده پارس (تصمیم چندپیامدی):", Color(1.0, 0.88, 0.50, 1.0), 15)
	_add_lbl(parent, str(dlg.get("prompt_fa", "")), Color(0.95, 0.93, 0.88, 1.0), 14)

	if SSNEQuestSystem.m15_decisions.has(dec_id):
		_add_lbl(parent, "✓ تصمیم ثبت‌شده: %s (برگشت‌ناپذیر — پیامد فوری اعمال شده است)" % str(SSNEQuestSystem.m15_decisions[dec_id]), Color(0.62, 0.95, 0.72, 1.0), 14)
	else:
		for c_v in dlg.get("choices", []):
			if typeof(c_v) != TYPE_DICTIONARY:
				continue
			var ch: Dictionary = c_v
			var cid := str(ch.get("id", ""))
			var b := Button.new()
			b.text = str(ch.get("text_fa", cid))
			b.custom_minimum_size = Vector2(0, 42)
			_style_btn(b, Color(0.20, 0.16, 0.28, 0.95), Color(0.84, 0.68, 0.36, 0.95), 13)
			b.pressed.connect(func() -> void:
				var res: Dictionary = SSNEQuestSystem.apply_dialogue_choice("DLG-M15-PERSIS-TABLET", cid)
				feedback_lbl.text = str(res.get("response_fa", res.get("reason_fa", "")))
			)
			parent.add_child(b)

	_add_lbl(parent, "۲. خط‌های داستانی شخصیت‌ها و فعالیت‌های روایی منطقه‌ای:", Color(1.0, 0.88, 0.50, 1.0), 15)
	var vs: Dictionary = data.get("vertical_slice_quests", {})
	for qid in ["M15-CHAR-AZARBOD", "M15-CHAR-MEHRAYIN", "M15-REG-PERSIS-LEDGER", "M15-REG-ROYAL-CARAVAN", "M15-REG-RUIN-ECHO"]:
		var qd: Dictionary = vs.get(qid, {})
		var qst := str(SSNEQuestSystem.quest_states.get(qid, "AVAILABLE"))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		parent.add_child(hb)
		var l := Label.new()
		l.text = "• %s [%s] — %s" % [str(qd.get("title_fa", qid)), qst, str(qd.get("summary_fa", ""))]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.add_theme_font_size_override("font_size", 13)
		hb.add_child(l)
		var btn_ok := Button.new()
		btn_ok.text = "اجرا"
		btn_ok.disabled = (qst == "COMPLETED")
		btn_ok.custom_minimum_size = Vector2(78, 38)
		_style_btn(btn_ok, Color(0.14, 0.26, 0.18, 0.95), Color(0.45, 0.82, 0.55, 0.95), 13)
		var aid: String = str(qid)
		btn_ok.pressed.connect(func() -> void:
			var r: Dictionary = SSNEQuestSystem.complete_m15_activity(aid, "SUCCESS")
			feedback_lbl.text = str(r.get("note_fa", r.get("reason_fa", "")))
		)
		hb.add_child(btn_ok)


static func _build_characters_tab(parent: VBoxContainer) -> void:
	var ci: Dictionary = SSNEQuestSystem.get_m15_data().get("character_intelligence", {})
	for cid in ["CHR-FIC-001", "CHR-FIC-002", "CHR-FIC-003", "CHR-MEM-001", "CHR-FIC-004"]:
		if not ci.has(cid):
			continue
		var p: Dictionary = ci[cid]
		var rel: Dictionary = SSNEQuestSystem.get_character_relationship(cid)
		_add_lbl(parent, "■ %s (%s) — %s" % [str(p.get("name_fa", cid)), str(p.get("classification", "FICTION")), str(p.get("role_fa", ""))], Color(1.0, 0.88, 0.50, 1.0), 15)
		_add_lbl(parent, "  روابط: اعتماد %d | احترام %d | تردید %d | ترس %d | تعهد %d" % [
			int(rel.get("trust", 0)), int(rel.get("respect", 0)), int(rel.get("suspicion", 0)), int(rel.get("fear", 0)), int(rel.get("obligation", 0))
		], Color(0.70, 0.92, 1.0, 1.0), 13)
		_add_lbl(parent, "  ترس درونی: %s | مرز آگاهی: %s" % [str(p.get("fear_fa", "")), str(p.get("knowledge_boundary_fa", ""))], Color(0.88, 0.86, 0.82, 1.0), 13)


static func _build_codex_tab(parent: VBoxContainer) -> void:
	var data: Dictionary = SSNEQuestSystem.get_m15_data()
	var rel_labels: Dictionary = data.get("knowledge_reliability_labels", {})
	var codex: Dictionary = data.get("codex_entries", {})
	_add_lbl(parent, "مدارک و شواهد ثبت‌شده (با برچسب دقیق اعتبار و عدم قطعیت):", Color(1.0, 0.88, 0.50, 1.0), 15)
	for cid in SSNEQuestSystem.m15_codex_unlocked:
		if not codex.has(cid):
			continue
		var c: Dictionary = codex[cid]
		var rkey := str(c.get("reliability", "INCOMPLETE"))
		var r_fa := str((rel_labels.get(rkey, {}) as Dictionary).get("fa", rkey))
		_add_lbl(parent, "• %s [%s | %s]: %s" % [str(c.get("title_fa", cid)), r_fa, str(c.get("classification", "FICTION")), str(c.get("body_fa", ""))], Color(0.94, 0.92, 0.86, 1.0), 13)

	_add_lbl(parent, "اکتشافات محیطی یافت‌شده در جهان:", Color(0.70, 0.90, 1.0, 1.0), 14)
	for e_v in data.get("environmental_discoveries", []):
		if typeof(e_v) != TYPE_DICTIONARY:
			continue
		var ev: Dictionary = e_v
		var eid := str(ev.get("id", ""))
		if bool(SSNEQuestSystem.m15_env_discoveries.get(eid, false)):
			var rkey2 := str(ev.get("reliability", "INCOMPLETE"))
			var r_fa2 := str((rel_labels.get(rkey2, {}) as Dictionary).get("fa", rkey2))
			_add_lbl(parent, "✦ %s [%s]: %s" % [str(ev.get("title_fa", eid)), r_fa2, str(ev.get("desc_fa", ""))], Color(0.76, 0.96, 0.80, 1.0), 13)


static func _build_events_tab(parent: VBoxContainer) -> void:
	_add_lbl(parent, "رویدادهای روایی ثبت‌شده (%d رویداد):" % SSNEQuestSystem.m15_narrative_events.size(), Color(1.0, 0.88, 0.50, 1.0), 15)
	for ev_v in SSNEQuestSystem.m15_narrative_events:
		if typeof(ev_v) == TYPE_DICTIONARY:
			var ev: Dictionary = ev_v
			_add_lbl(parent, "• [%s] %s" % [str(ev.get("event_type", "")), str(ev.get("summary_fa", ""))], Color(0.92, 0.90, 0.85, 1.0), 13)
	_add_lbl(parent, "پیامدهای تأخیری در انتظار یا رخ‌داده:", Color(0.75, 0.90, 1.0, 1.0), 14)
	for did in SSNEQuestSystem.m15_delayed_consequences.keys():
		var d: Dictionary = SSNEQuestSystem.m15_delayed_consequences[did]
		_add_lbl(parent, "↳ [%s] %s" % [str(d.get("status", "PENDING")), str(d.get("summary_fa", ""))], Color(0.98, 0.84, 0.56, 1.0), 13)


class _M15EnvClueArea extends Area2D:
	var env_id: String = ""
	var title_fa: String = ""

	func _ready() -> void:
		collision_layer = 8
		collision_mask = 0
		var col := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 34.0
		col.shape = c
		add_child(col)

		var ring := Polygon2D.new()
		var pts := PackedVector2Array()
		for i in range(12):
			var a := (float(i) / 12.0) * TAU
			pts.append(Vector2(cos(a) * 14.0, sin(a) * 9.0))
		ring.polygon = pts
		ring.color = Color(0.78, 0.68, 0.96, 0.55)
		add_child(ring)

		var lbl := Label.new()
		lbl.text = "✦ " + title_fa
		lbl.position = Vector2(-64, -34)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.90, 1.0, 0.92))
		add_child(lbl)

	func interact(_player: Node = null) -> Dictionary:
		var r: Dictionary = SSNEQuestSystem.discover_m15_environmental_clue(env_id)
		return {
			"speaker": str(r.get("title_fa", title_fa)),
			"text": str(r.get("desc_fa", "")),
			"reward_note": "نشانه محیطی در دفترچه دانش ثبت شد (+۳۰ XP)" if bool(r.get("first_time", false)) else "پیش‌تر بررسی شده است",
		}
