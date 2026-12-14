class_name SSNEM14RpgHubRuntime
extends RefCounted
## M14 — Unified Mobile-First RPG Character Sheet, Build Presets, Equipment Improvement (+1..+3),
## Seven Seals Framework & Heavy/Seal Combat Controls (Persian-first RTL, Android-safe).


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


static func _style_btn(btn: Button, bg: Color, border: Color, font_sz: int = 15) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(bg, border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("hover", _make_box(bg.lightened(0.14), border.lightened(0.14), 2, 10, 10, 6))
	btn.add_theme_stylebox_override("pressed", _make_box(bg.darkened(0.16), border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("disabled", _make_box(Color(0.14, 0.15, 0.18, 0.72), Color(0.35, 0.37, 0.42, 0.65), 1, 10, 10, 6))
	btn.add_theme_color_override("font_color", Color(0.99, 0.96, 0.89, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.60, 0.62, 0.66, 0.85))
	btn.add_theme_font_size_override("font_size", font_sz)


static func attach_to_scene(scene_root: Node, _region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M14RpgHubLayer"):
		return

	var layer := CanvasLayer.new()
	layer.name = "M14RpgHubLayer"
	layer.layer = 58
	scene_root.add_child(layer)

	# 1. Top-right RPG Sheet Button (below M12/M13 buttons, safe mobile margin)
	var btn_sheet := Button.new()
	btn_sheet.name = "M14RpgSheetBtn"
	btn_sheet.text = "⚔ شخصیت و مُهرها"
	btn_sheet.layout_direction = Control.LAYOUT_DIRECTION_RTL
	btn_sheet.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_sheet.offset_left = -212
	btn_sheet.offset_top = 154
	btn_sheet.offset_right = -16
	btn_sheet.offset_bottom = 202
	_style_btn(btn_sheet, Color(0.22, 0.15, 0.08, 0.94), Color(0.86, 0.68, 0.32, 0.95), 15)
	layer.add_child(btn_sheet)

	# 2. Compact Combat Action Buttons (Heavy Strike & Active Seven Seal) — LTR locked for thumb ergonomics
	var combat_bar := HBoxContainer.new()
	combat_bar.name = "M14CombatQuickBar"
	combat_bar.layout_direction = Control.LAYOUT_DIRECTION_LTR
	combat_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	combat_bar.offset_left = -316
	combat_bar.offset_top = -256
	combat_bar.offset_right = -16
	combat_bar.offset_bottom = -204
	combat_bar.add_theme_constant_override("separation", 8)
	layer.add_child(combat_bar)

	var btn_heavy := Button.new()
	btn_heavy.text = "ضربه سنگین"
	btn_heavy.custom_minimum_size = Vector2(142, 48)
	_style_btn(btn_heavy, Color(0.32, 0.14, 0.10, 0.92), Color(0.92, 0.56, 0.30, 0.95), 14)
	combat_bar.add_child(btn_heavy)

	var btn_seal := Button.new()
	btn_seal.text = "✦ اجرای مُهر"
	btn_seal.custom_minimum_size = Vector2(146, 48)
	_style_btn(btn_seal, Color(0.11, 0.19, 0.32, 0.94), Color(0.45, 0.78, 0.96, 0.95), 14)
	combat_bar.add_child(btn_seal)

	btn_heavy.pressed.connect(func() -> void:
		if player_node != null and is_instance_valid(player_node) and player_node.has_method("perform_heavy_attack"):
			player_node.call("perform_heavy_attack")
	)

	btn_seal.pressed.connect(func() -> void:
		if player_node != null and is_instance_valid(player_node) and player_node.has_method("perform_seal_ability"):
			player_node.call("perform_seal_ability")
	)

	# M17 Live Mobile Combat Telemetry Pill (Riposte window + Player Statuses + Live Cooldowns)
	var m17_pill := Label.new()
	m17_pill.anchor_left = 1.0
	m17_pill.anchor_right = 1.0
	m17_pill.anchor_top = 1.0
	m17_pill.anchor_bottom = 1.0
	m17_pill.offset_left = -336
	m17_pill.offset_right = -24
	m17_pill.offset_top = -172
	m17_pill.offset_bottom = -142
	m17_pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	m17_pill.add_theme_font_size_override("font_size", 13)
	m17_pill.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.04, 0.95))
	m17_pill.add_theme_constant_override("outline_size", 3)
	m17_pill.visible = false
	layer.add_child(m17_pill)

	var m17_timer := Timer.new()
	m17_timer.wait_time = 0.12
	m17_timer.autostart = true
	layer.add_child(m17_timer)
	var status_fa_map: Dictionary = {
		"GUARD": "سپر",
		"OATH_WARD": "پیمان",
		"MEMORY_ECHO": "پژواک",
		"INSPIRED": "الهام",
		"BLEED": "خونریزی",
		"POISON": "زهر",
		"BURN": "سوختگی",
		"SLOW": "کُند",
	}
	m17_timer.timeout.connect(func() -> void:
		if player_node == null or not is_instance_valid(player_node) or not player_node.has_method("get_m17_combat_hud_state"):
			return
		var st_v: Variant = player_node.call("get_m17_combat_hud_state")
		if typeof(st_v) != TYPE_DICTIONARY:
			return
		var st: Dictionary = st_v as Dictionary
		var h_cd: float = float(st.get("heavy_cd", 0.0))
		var s_cd: float = float(st.get("seal_cd", 0.0))
		var c_rem: float = float(st.get("counter_ready", 0.0))
		if c_rem > 0.0:
			btn_heavy.text = "⚡ ضدحمله!"
			btn_heavy.modulate = Color(1.0, 0.94, 0.55, 1.0)
		elif h_cd > 0.05:
			btn_heavy.text = "سنگین (%.1f)" % h_cd
			btn_heavy.modulate = Color(0.68, 0.68, 0.72, 0.92)
		else:
			btn_heavy.text = "ضربه سنگین"
			btn_heavy.modulate = Color(1.0, 1.0, 1.0, 1.0)
		if s_cd > 0.05:
			btn_seal.text = "✦ مُهر (%.1f)" % s_cd
			btn_seal.modulate = Color(0.68, 0.72, 0.78, 0.92)
		else:
			btn_seal.text = "✦ اجرای مُهر"
			btn_seal.modulate = Color(1.0, 1.0, 1.0, 1.0)
		var pill_parts: Array[String] = []
		if c_rem > 0.0:
			pill_parts.append("⚡ ضدحمله آماده (%.1fث)" % c_rem)
		for sk in SSNEPlayerState.status_timers.keys():
			var sk_s: String = str(sk)
			if status_fa_map.has(sk_s):
				pill_parts.append("[%s]" % str(status_fa_map[sk_s]))
		if pill_parts.is_empty():
			m17_pill.visible = false
		else:
			m17_pill.text = "  ".join(pill_parts)
			m17_pill.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35, 1.0) if c_rem > 0.0 else Color(0.92, 0.88, 0.78, 1.0))
			m17_pill.visible = true
	)

	# 3. Modal M14 RPG Sheet Panel (4 Tabs)
	var overlay := ColorRect.new()
	overlay.name = "M14SheetOverlay"
	overlay.visible = false
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.03, 0.03, 0.05, 0.78)
	layer.add_child(overlay)

	var panel := PanelContainer.new()
	panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -430
	panel.offset_top = -270
	panel.offset_right = 430
	panel.offset_bottom = 270
	panel.add_theme_stylebox_override("panel", _make_box(Color(0.08, 0.07, 0.06, 0.97), Color(0.84, 0.67, 0.32, 0.96), 2, 14, 16, 14))
	overlay.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "برگه جامع شخصیت، تجهیزات و هفت مُهر (M14)"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.85, 0.45, 1.0))
	hdr.add_child(title_lbl)

	var btn_close := Button.new()
	btn_close.text = "بستن ✕"
	btn_close.custom_minimum_size = Vector2(96, 40)
	_style_btn(btn_close, Color(0.32, 0.12, 0.12, 0.95), Color(0.88, 0.44, 0.38, 0.95), 14)
	hdr.add_child(btn_close)

	# Feedback banner
	var status_lbl := Label.new()
	status_lbl.text = "همه آمارها از فرمول شفاف مرکزی محاسبه می‌شوند."
	status_lbl.add_theme_font_size_override("font_size", 13)
	status_lbl.add_theme_color_override("font_color", Color(0.75, 0.92, 0.80, 1.0))
	root_vb.add_child(status_lbl)

	# Tab Bar
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	root_vb.add_child(tab_bar)

	var tab_names := ["آمار شفاف و بازآرایی", "مهارت‌ها و الگوها", "تقویت تجهیزات (+۳)", "هفت مُهر"]
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(scroll)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 8)
	scroll.add_child(body_vb)

	var state_ref := {"tab": 0}

	var rebuild_fn: Callable = func() -> void:
		for c in body_vb.get_children():
			c.queue_free()
		var t: int = int(state_ref["tab"])
		if t == 0:
			SSNEM14RpgHubRuntime._build_stats_tab(body_vb, status_lbl)
		elif t == 1:
			SSNEM14RpgHubRuntime._build_skills_tab(body_vb, status_lbl)
		elif t == 2:
			SSNEM14RpgHubRuntime._build_improve_tab(body_vb, status_lbl)
		else:
			SSNEM14RpgHubRuntime._build_seals_tab(body_vb, status_lbl)

	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 40)
		_style_btn(tb, Color(0.16, 0.14, 0.11, 0.95), Color(0.72, 0.58, 0.28, 0.9), 14)
		var idx: int = int(i)
		tb.pressed.connect(func() -> void:
			state_ref["tab"] = idx
			rebuild_fn.call()
		)
		tab_bar.add_child(tb)

	btn_sheet.pressed.connect(func() -> void:
		overlay.visible = not overlay.visible
		if overlay.visible:
			rebuild_fn.call()
	)
	btn_close.pressed.connect(func() -> void:
		overlay.visible = false
	)


static func _add_info_row(parent: VBoxContainer, text_s: String, col: Color = Color(0.95, 0.92, 0.85, 1.0)) -> void:
	var lbl := Label.new()
	lbl.text = text_s
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", col)
	parent.add_child(lbl)


static func _build_stats_tab(parent: VBoxContainer, status_lbl: Label) -> void:
	var bd: Dictionary = SSNEPlayerState.compute_derived_stats_breakdown()
	var hp_d: Dictionary = bd.get("max_hp", {})
	var def_d: Dictionary = bd.get("defense", {})
	var mel_d: Dictionary = bd.get("melee_damage", {})
	var rng_d: Dictionary = bd.get("ranged_damage", {})
	var foc_d: Dictionary = bd.get("max_focus", {})

	_add_info_row(parent, "نام: %s | سطح %d | سیگلوس: %d | امتیاز صفت: %d | امتیاز مهارت: %d" % [
		SSNEPlayerState.player_name, SSNEPlayerState.level, SSNEPlayerState.siglos,
		SSNEPlayerState.attribute_points, SSNEPlayerState.skill_points
	], Color(1.0, 0.90, 0.55, 1.0))

	_add_info_row(parent, "• حداکثر سلامت: %d (پایه %d + استقامت %+d + تجهیزات %+d)" % [
		int(hp_d.get("final", 100)), int(hp_d.get("base", 100)), int(hp_d.get("attributes", 0)), int(hp_d.get("equipment", 0))
	])
	_add_info_row(parent, "• تمرکز (Focus) هفت مُهر: %d / %d" % [int(SSNEPlayerState.focus), int(foc_d.get("final", 100))])
	_add_info_row(parent, "• دفاع کل: %d (کاهش آسیب %d%% — سقف ۵۲%%) | صفت %+d | تجهیز %+d | تقویت %+d | موقت %+d" % [
		int(def_d.get("final", 0)), int(bd.get("damage_reduction_pct", 0)),
		int(def_d.get("attributes", 0)), int(def_d.get("equipment", 0)),
		int(def_d.get("improvement", 0)), int(def_d.get("temporary", 0))
	])
	_add_info_row(parent, "• آسیب نزدیک: %d (پایه %d + تجهیز %+d + تقویت %+d) | آسیب دوربرد: %d" % [
		int(mel_d.get("final", 24)), int(mel_d.get("base", 24)),
		int(mel_d.get("equipment", 0)), int(mel_d.get("improvement", 0)), int(rng_d.get("final", 18))
	])
	_add_info_row(parent, "• شانس ضربه حیاتی: %d%% (سقف ۴۵%%) | پنجره دفع دقیق (Parry): %.2f ثانیه | هزینه جاخالی: %.1f" % [
		int(bd.get("crit_chance_pct", 8)), float(bd.get("parry_window_sec", 0.32)), float(bd.get("dodge_stamina_cost", 16.0))
	])

	var attr_hb := HBoxContainer.new()
	attr_hb.add_theme_constant_override("separation", 6)
	parent.add_child(attr_hb)
	var attr_labels := {"might": "قدرت", "agility": "چابکی", "endurance": "استقامت", "insight": "بصیرت"}
	for k in ["might", "agility", "endurance", "insight"]:
		var b := Button.new()
		b.text = "+۱ %s (%d)" % [attr_labels[k], int(SSNEPlayerState.attributes.get(k, 5))]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 40)
		b.disabled = SSNEPlayerState.attribute_points <= 0
		_style_btn(b, Color(0.15, 0.24, 0.16, 0.94), Color(0.42, 0.78, 0.48, 0.95), 13)
		var ak: String = str(k)
		b.pressed.connect(func() -> void:
			if SSNEPlayerState.allocate_attribute(ak):
				status_lbl.text = "صفت %s افزایش یافت و آمارها به‌روز شد." % attr_labels[ak]
		)
		attr_hb.add_child(b)

	var respec_btn := Button.new()
	respec_btn.text = "بازآرایی کنترل‌شده شخصیت (هزینه: %d سیگلوس)" % SSNEPlayerState.get_respec_cost_siglos()
	respec_btn.custom_minimum_size = Vector2(0, 42)
	_style_btn(respec_btn, Color(0.30, 0.16, 0.10, 0.94), Color(0.88, 0.56, 0.28, 0.95), 14)
	respec_btn.pressed.connect(func() -> void:
		var res: Dictionary = SSNEPlayerState.respec_character()
		status_lbl.text = str(res.get("reason_fa", ""))
	)
	parent.add_child(respec_btn)


static func _build_skills_tab(parent: VBoxContainer, status_lbl: Label) -> void:
	_add_info_row(parent, "ارتقای رتبه مهارت‌های آزادشده (رتبه ۱ تا ۳ | هر ارتقا = ۱ امتیاز مهارت):", Color(1.0, 0.88, 0.50, 1.0))
	for ab_id in SSNEPlayerState.unlocked_abilities:
		var ab_info: Dictionary = SSNEPlayerState.ABILITIES.get(ab_id, {})
		var rk := SSNEPlayerState.get_ability_rank(ab_id)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		parent.add_child(hb)
		var lbl := Label.new()
		lbl.text = "%s — رتبه %d/۳" % [str(ab_info.get("name_fa", ab_id)), rk]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 14)
		hb.add_child(lbl)
		var up_btn := Button.new()
		up_btn.text = "ارتقا (+۱۲٪)"
		up_btn.disabled = (rk >= 3 or SSNEPlayerState.skill_points <= 0)
		up_btn.custom_minimum_size = Vector2(124, 38)
		_style_btn(up_btn, Color(0.18, 0.22, 0.30, 0.94), Color(0.55, 0.75, 0.95, 0.95), 13)
		var aid: String = str(ab_id)
		up_btn.pressed.connect(func() -> void:
			var r: Dictionary = SSNEPlayerState.upgrade_ability_rank(aid)
			status_lbl.text = str(r.get("reason_fa", ""))
		)
		hb.add_child(up_btn)

	_add_info_row(parent, "الگوهای آماده سبک بازی (Build Presets — خارج از نبرد):", Color(1.0, 0.88, 0.50, 1.0))
	var data := SSNEPlayerState.get_m14_master_data()
	for bp_v in data.get("build_presets", []):
		if typeof(bp_v) != TYPE_DICTIONARY:
			continue
		var bp: Dictionary = bp_v
		var pid := str(bp.get("id", ""))
		var hb2 := HBoxContainer.new()
		hb2.add_theme_constant_override("separation", 8)
		parent.add_child(hb2)
		var desc := Label.new()
		desc.text = "%s: %s" % [str(bp.get("name_fa", pid)), str(bp.get("desc_fa", ""))]
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.add_theme_font_size_override("font_size", 13)
		hb2.add_child(desc)
		var ap_btn := Button.new()
		ap_btn.text = "فعال" if SSNEPlayerState.active_build_preset == pid else "اعمال"
		ap_btn.custom_minimum_size = Vector2(92, 38)
		_style_btn(ap_btn, Color(0.24, 0.18, 0.10, 0.94), Color(0.84, 0.68, 0.34, 0.95), 13)
		ap_btn.pressed.connect(func() -> void:
			var r: Dictionary = SSNEPlayerState.apply_build_preset(pid)
			status_lbl.text = str(r.get("reason_fa", ""))
		)
		hb2.add_child(ap_btn)


static func _build_improve_tab(parent: VBoxContainer, status_lbl: Label) -> void:
	_add_info_row(parent, "تقویت کنترل‌شده تجهیزات پوشیده (بیشینه +۳ بدون تورم عددی | آهنگری رتبه %d):" % SSNEPlayerState.get_profession_rank("PROF-SMITH"), Color(1.0, 0.88, 0.50, 1.0))
	for slot in ["weapon", "armor", "shield"]:
		var item_id := str(SSNEPlayerState.equipped.get(slot, ""))
		if item_id == "":
			_add_info_row(parent, "• جایگاه %s: خالی" % slot, Color(0.68, 0.66, 0.62, 1.0))
			continue
		var info := SSNEMerchantCatalog.get_item(item_id)
		var tier := SSNEPlayerState.get_item_improvement_level(item_id)
		var chk: Dictionary = SSNECraftingService.can_improve_equipment(item_id)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		parent.add_child(hb)
		var lbl := Label.new()
		lbl.text = "%s (+%d/۳) — %s" % [str(info.get("name_fa", item_id)), tier, str(chk.get("reason_fa", ""))]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 14)
		hb.add_child(lbl)
		var btn := Button.new()
		btn.text = "تقویت +%d" % mini(3, tier + 1)
		btn.disabled = not bool(chk.get("ok", false))
		btn.custom_minimum_size = Vector2(118, 40)
		_style_btn(btn, Color(0.28, 0.18, 0.08, 0.95), Color(0.92, 0.72, 0.32, 0.96), 13)
		var iid: String = str(item_id)
		btn.pressed.connect(func() -> void:
			var r: Dictionary = SSNECraftingService.improve_equipment(iid)
			status_lbl.text = str(r.get("reason_fa", ""))
		)
		hb.add_child(btn)


static func _build_seals_tab(parent: VBoxContainer, status_lbl: Label) -> void:
	_add_info_row(parent, "چارچوب هفت مُهر (منبع: تمرکز %d/%d | افسانه مستقل بازی):" % [int(SSNEPlayerState.focus), int(SSNEPlayerState.max_focus)], Color(0.62, 0.86, 1.0, 1.0))
	var data := SSNEPlayerState.get_m14_master_data()
	for s_v in data.get("seven_seals", []):
		if typeof(s_v) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = s_v
		var sid := str(s.get("id", ""))
		var is_unlocked := SSNEPlayerState.unlocked_seals.has(sid)
		var is_active := SSNEPlayerState.active_seal_id == sid
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		parent.add_child(hb)
		var lbl := Label.new()
		lbl.text = "%s (سطح %d | تمرکز %d) — %s" % [
			str(s.get("name_fa", sid)), int(s.get("min_level", 1)), int(s.get("focus_cost", 25)), str(s.get("desc_fa", ""))
		]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		hb.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(112, 40)
		if is_active:
			btn.text = "✦ فعال"
			btn.disabled = true
			_style_btn(btn, Color(0.14, 0.28, 0.42, 0.95), Color(0.50, 0.85, 1.0, 0.95), 13)
		elif is_unlocked:
			btn.text = "تجهیز"
			_style_btn(btn, Color(0.14, 0.24, 0.34, 0.95), Color(0.45, 0.78, 0.96, 0.95), 13)
			btn.pressed.connect(func() -> void:
				if SSNEPlayerState.equip_seal(sid):
					status_lbl.text = "%s به عنوان مُهر فعال انتخاب شد." % str(s.get("name_fa", sid))
			)
		else:
			btn.text = "بیدارسازی"
			_style_btn(btn, Color(0.28, 0.18, 0.10, 0.95), Color(0.88, 0.68, 0.34, 0.95), 13)
			btn.pressed.connect(func() -> void:
				var r: Dictionary = SSNEPlayerState.unlock_seal(sid)
				status_lbl.text = str(r.get("reason_fa", ""))
			)
		hb.add_child(btn)
