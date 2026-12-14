class_name SSNEM18ExplorationRuntime
extends RefCounted
## M18 — Open-World Exploration, Environmental Interactions, Reusable Puzzle & Investigation Modal,
## Regional Activities, Landmark Compass & World Reactivity across all 7 Book I regions.
## Reuses SSNEPlayerState, SSNEQuestSystem, SSNEAudio & SSNEPlayerController without duplicating managers.
## Godot 4.7.2 strict GDScript compliant.

const M18_DATA_PATH: String = "res://data/book1/m18_world_exploration_master.json"
static var _data_cache: Dictionary = {}


static func _load_data() -> Dictionary:
	if not _data_cache.is_empty():
		return _data_cache
	if not FileAccess.file_exists(M18_DATA_PATH):
		return {}
	var f := FileAccess.open(M18_DATA_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_data_cache = parsed as Dictionary
	return _data_cache


static func _ensure_store() -> void:
	if SSNEQuestSystem == null:
		return
	if not SSNEQuestSystem.objectives.has("m18_discoveries") or typeof(SSNEQuestSystem.objectives["m18_discoveries"]) != TYPE_DICTIONARY:
		SSNEQuestSystem.objectives["m18_discoveries"] = {}
	if not SSNEQuestSystem.objectives.has("m18_solved_puzzles") or typeof(SSNEQuestSystem.objectives["m18_solved_puzzles"]) != TYPE_DICTIONARY:
		SSNEQuestSystem.objectives["m18_solved_puzzles"] = {}
	if not SSNEQuestSystem.objectives.has("m18_activities") or typeof(SSNEQuestSystem.objectives["m18_activities"]) != TYPE_DICTIONARY:
		SSNEQuestSystem.objectives["m18_activities"] = {}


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
	btn.add_theme_stylebox_override("normal", SSNEM18ExplorationRuntime._make_box(bg, border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("hover", SSNEM18ExplorationRuntime._make_box(bg.lightened(0.14), border.lightened(0.14), 2, 10, 10, 6))
	btn.add_theme_stylebox_override("pressed", SSNEM18ExplorationRuntime._make_box(bg.darkened(0.16), border, 2, 10, 10, 6))
	btn.add_theme_color_override("font_color", Color(0.99, 0.96, 0.89, 1.0))
	btn.add_theme_font_size_override("font_size", font_sz)


static func _apply_reward(rew: Dictionary) -> String:
	var parts: Array[String] = []
	var xp: int = int(rew.get("xp", 0))
	var sig: int = int(rew.get("siglos", 0))
	var itm: String = str(rew.get("item_id", ""))
	var qty: int = int(rew.get("item_qty", 1))
	var fac: String = str(rew.get("faction", ""))
	var rep: int = int(rew.get("rep", 0))
	var cdx: String = str(rew.get("codex_id", ""))

	if xp > 0 and SSNEPlayerState != null:
		SSNEPlayerState.add_xp(xp)
		parts.append("+%d تجربه" % xp)
	if sig > 0 and SSNEPlayerState != null:
		SSNEPlayerState.add_siglos(sig)
		parts.append("+%d سیگلوس" % sig)
	if itm != "" and qty > 0 and SSNEPlayerState != null:
		SSNEPlayerState.add_item(itm, qty)
		parts.append("+%d منبع" % qty)
	if fac != "" and rep != 0 and SSNEPlayerState != null:
		var cur_rep: int = int(SSNEPlayerState.faction_rep.get(fac, 0))
		SSNEPlayerState.faction_rep[fac] = cur_rep + rep
		parts.append("+%d اعتبار" % rep)
	if cdx != "" and SSNEQuestSystem != null:
		var unlocked_v: Variant = SSNEQuestSystem.objectives.get("m15_codex_unlocked", [])
		var unlocked: Array = unlocked_v if typeof(unlocked_v) == TYPE_ARRAY else []
		if not unlocked.has(cdx):
			unlocked.append(cdx)
			SSNEQuestSystem.objectives["m15_codex_unlocked"] = unlocked
			parts.append("سند جدید در دفترچه")
	if SSNEAudio != null:
		SSNEAudio.play_sfx("quest_complete")
	return " | ".join(parts)


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M18ExplorationLayer"):
		return
	var data: Dictionary = SSNEM18ExplorationRuntime._load_data()
	var regions_v: Variant = data.get("regions", {})
	if typeof(regions_v) != TYPE_DICTIONARY:
		return
	var regions: Dictionary = regions_v as Dictionary
	if not regions.has(region_key):
		return
	var reg: Dictionary = regions[region_key] as Dictionary
	SSNEM18ExplorationRuntime._ensure_store()

	var layer := CanvasLayer.new()
	layer.name = "M18ExplorationLayer"
	layer.layer = 59
	scene_root.add_child(layer)

	var ysort: Node = scene_root.get_node_or_null("YSort")
	if ysort == null:
		ysort = scene_root

	# Toast banner for discovery & puzzle feedback
	var toast := PanelContainer.new()
	toast.name = "M18Toast"
	toast.visible = false
	toast.layout_direction = Control.LAYOUT_DIRECTION_RTL
	toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast.offset_left = 180
	toast.offset_right = -230
	toast.offset_top = 74
	toast.offset_bottom = 128
	toast.add_theme_stylebox_override("panel", SSNEM18ExplorationRuntime._make_box(Color(0.10, 0.08, 0.06, 0.95), Color(0.90, 0.72, 0.34, 0.96), 2, 12, 14, 8))
	layer.add_child(toast)

	var toast_lbl := Label.new()
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_lbl.add_theme_font_size_override("font_size", 14)
	toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76, 1.0))
	toast.add_child(toast_lbl)

	# Modal container for Discovery / Puzzle / Regional Activity / Compass
	var modal_overlay := ColorRect.new()
	modal_overlay.name = "M18ModalOverlay"
	modal_overlay.visible = false
	modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.color = Color(0.03, 0.03, 0.05, 0.78)
	layer.add_child(modal_overlay)

	var modal_panel := PanelContainer.new()
	modal_panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
	modal_panel.set_anchors_preset(Control.PRESET_CENTER)
	modal_panel.offset_left = -390
	modal_panel.offset_top = -245
	modal_panel.offset_right = 390
	modal_panel.offset_bottom = 245
	modal_panel.add_theme_stylebox_override("panel", SSNEM18ExplorationRuntime._make_box(Color(0.08, 0.07, 0.06, 0.97), Color(0.86, 0.69, 0.34, 0.96), 2, 14, 18, 14))
	modal_overlay.add_child(modal_panel)

	var modal_vb := VBoxContainer.new()
	modal_vb.add_theme_constant_override("separation", 10)
	modal_panel.add_child(modal_vb)

	# Context Touch Prompt Button (appears cleanly when player nears any M18 discovery, puzzle, or activity)
	var btn_prompt := Button.new()
	btn_prompt.name = "M18ContextPromptBtn"
	btn_prompt.visible = false
	btn_prompt.layout_direction = Control.LAYOUT_DIRECTION_RTL
	btn_prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	btn_prompt.offset_left = 260
	btn_prompt.offset_right = -340
	btn_prompt.offset_top = -126
	btn_prompt.offset_bottom = -78
	SSNEM18ExplorationRuntime._style_btn(btn_prompt, Color(0.18, 0.24, 0.14, 0.95), Color(0.76, 0.88, 0.46, 0.96), 15)
	layer.add_child(btn_prompt)

	# Top-right Exploration Compass / Log Button (safely below M14 RPG Sheet button)
	var btn_explore := Button.new()
	btn_explore.name = "M18ExploreCompassBtn"
	btn_explore.text = "🧭 اکتشاف منطقه"
	btn_explore.layout_direction = Control.LAYOUT_DIRECTION_RTL
	btn_explore.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_explore.offset_left = -212
	btn_explore.offset_top = 210
	btn_explore.offset_right = -16
	btn_explore.offset_bottom = 256
	SSNEM18ExplorationRuntime._style_btn(btn_explore, Color(0.12, 0.20, 0.18, 0.94), Color(0.54, 0.82, 0.72, 0.95), 14)
	layer.add_child(btn_explore)

	# Spawn world nodes (Discoveries + Puzzle + Regional Activity)
	var world_nodes: Array[Dictionary] = []
	var disc_v: Variant = reg.get("discoveries", [])
	if typeof(disc_v) == TYPE_ARRAY:
		for d_raw in (disc_v as Array):
			if typeof(d_raw) == TYPE_DICTIONARY:
				var d: Dictionary = d_raw as Dictionary
				var nd: Node2D = SSNEM18ExplorationRuntime._spawn_world_prop(ysort, d, "discovery")
				world_nodes.append({"kind": "discovery", "data": d, "node": nd})

	var puz_v: Variant = reg.get("puzzle", {})
	if typeof(puz_v) == TYPE_DICTIONARY and not (puz_v as Dictionary).is_empty():
		var puz: Dictionary = puz_v as Dictionary
		var pnd: Node2D = SSNEM18ExplorationRuntime._spawn_world_prop(ysort, puz, "puzzle")
		world_nodes.append({"kind": "puzzle", "data": puz, "node": pnd})

	var act_v: Variant = reg.get("regional_activity", {})
	if typeof(act_v) == TYPE_DICTIONARY and not (act_v as Dictionary).is_empty():
		var act: Dictionary = act_v as Dictionary
		var and_node: Node2D = SSNEM18ExplorationRuntime._spawn_world_prop(ysort, act, "activity")
		world_nodes.append({"kind": "activity", "data": act, "node": and_node})

	var active_ref: Dictionary = {"entry": {}}

	btn_prompt.pressed.connect(func() -> void:
		var ent_v: Variant = active_ref.get("entry", {})
		if typeof(ent_v) != TYPE_DICTIONARY or (ent_v as Dictionary).is_empty():
			return
		var ent: Dictionary = ent_v as Dictionary
		var kind: String = str(ent.get("kind", ""))
		var item_d: Dictionary = ent.get("data", {}) as Dictionary
		if kind == "discovery":
			SSNEM18ExplorationRuntime._open_discovery_modal(modal_overlay, modal_vb, toast, toast_lbl, item_d)
		elif kind == "puzzle":
			SSNEM18ExplorationRuntime._open_puzzle_modal(modal_overlay, modal_vb, toast, toast_lbl, item_d)
		elif kind == "activity":
			SSNEM18ExplorationRuntime._open_activity_modal(modal_overlay, modal_vb, toast, toast_lbl, item_d)
	)

	btn_explore.pressed.connect(func() -> void:
		SSNEM18ExplorationRuntime._open_compass_modal(modal_overlay, modal_vb, reg, region_key)
	)

	# Proximity scanner (lightweight 0.18s timer, zero overlap with combat buttons)
	var prox_timer := Timer.new()
	prox_timer.wait_time = 0.18
	prox_timer.autostart = true
	layer.add_child(prox_timer)
	prox_timer.timeout.connect(func() -> void:
		if player_node == null or not is_instance_valid(player_node) or not (player_node is Node2D):
			btn_prompt.visible = false
			return
		var ppos: Vector2 = (player_node as Node2D).global_position
		var best_dist: float = 118.0
		var best_entry: Dictionary = {}
		for wn in world_nodes:
			var nd_v: Variant = wn.get("node", null)
			if nd_v == null or not is_instance_valid(nd_v):
				continue
			var d_px: float = ppos.distance_to((nd_v as Node2D).global_position)
			if d_px < best_dist:
				best_dist = d_px
				best_entry = wn
		if best_entry.is_empty():
			active_ref["entry"] = {}
			btn_prompt.visible = false
		else:
			active_ref["entry"] = best_entry
			var d_info: Dictionary = best_entry.get("data", {}) as Dictionary
			var verb: String = str(d_info.get("verb_fa", "بررسی"))
			var title: String = str(d_info.get("title_fa", "نقطه اکتشاف"))
			btn_prompt.text = "✦ %s: %s" % [verb, title]
			btn_prompt.visible = not modal_overlay.visible
	)


static func _spawn_world_prop(parent_node: Node, info: Dictionary, kind: String) -> Node2D:
	var root := Node2D.new()
	var pos_arr: Array = info.get("pos", [960, 620]) as Array
	root.global_position = Vector2(float(pos_arr[0]), float(pos_arr[1]))
	root.z_index = 2

	# Subtle ground stone/shadow marker (no garish glowing outlines)
	var base_ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(Vector2(cos(a) * 28.0, sin(a) * 16.0))
	base_ring.polygon = pts
	base_ring.color = Color(0.86, 0.72, 0.36, 0.22) if kind == "puzzle" else Color(0.45, 0.65, 0.52, 0.18)
	root.add_child(base_ring)

	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sp_path: String = str(info.get("sprite", ""))
	if sp_path != "" and ResourceLoader.exists(sp_path):
		sp.texture = load(sp_path)
		var sc: float = float(info.get("scale", 0.62))
		sp.scale = Vector2(sc, sc)
		sp.offset = Vector2(0, -24)
	root.add_child(sp)

	var lbl := Label.new()
	lbl.text = str(info.get("title_fa", ""))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.64, 0.92) if kind == "puzzle" else Color(0.86, 0.94, 0.88, 0.88))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.04, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.position = Vector2(-88, -76)
	lbl.size = Vector2(176, 18)
	root.add_child(lbl)

	parent_node.add_child(root)
	return root


static func _clear_modal(vb: VBoxContainer) -> void:
	for c in vb.get_children():
		c.queue_free()


static func _show_toast(toast: PanelContainer, toast_lbl: Label, msg: String) -> void:
	toast_lbl.text = msg
	toast.visible = true
	var tw := toast.create_tween()
	tw.tween_interval(3.4)
	tw.tween_callback(func() -> void:
		if is_instance_valid(toast):
			toast.visible = false
	)


static func _add_modal_header(vb: VBoxContainer, overlay: ColorRect, title_fa: String, subtitle_fa: String = "") -> void:
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)

	var t := Label.new()
	t.text = title_fa
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 17)
	t.add_theme_color_override("font_color", Color(0.98, 0.86, 0.52, 1.0))
	hdr.add_child(t)

	var btn_close := Button.new()
	btn_close.text = "✕ بستن"
	SSNEM18ExplorationRuntime._style_btn(btn_close, Color(0.28, 0.12, 0.10, 0.95), Color(0.85, 0.45, 0.36, 0.95), 13)
	btn_close.pressed.connect(func() -> void:
		overlay.visible = false
	)
	hdr.add_child(btn_close)

	if subtitle_fa != "":
		var sub := Label.new()
		sub.text = subtitle_fa
		sub.add_theme_font_size_override("font_size", 13)
		sub.add_theme_color_override("font_color", Color(0.75, 0.85, 0.80, 0.95))
		vb.add_child(sub)


static func _open_discovery_modal(overlay: ColorRect, vb: VBoxContainer, toast: PanelContainer, toast_lbl: Label, d: Dictionary) -> void:
	SSNEM18ExplorationRuntime._ensure_store()
	SSNEM18ExplorationRuntime._clear_modal(vb)
	var did: String = str(d.get("id", ""))
	var disc_map: Dictionary = SSNEQuestSystem.objectives["m18_discoveries"] as Dictionary
	var already_found: bool = disc_map.has(did)

	SSNEM18ExplorationRuntime._add_modal_header(vb, overlay, str(d.get("title_fa", "کشف محیطی")), "کشف محیطی ثبت‌شده" if already_found else "کشف جدید بدون نشانگر مأموریت")

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88, 1.0))
	body.text = "%s\n\n%s" % [str(d.get("clue_fa", "")), str(d.get("discovery_text_fa", ""))]
	vb.add_child(body)

	var seal_req: String = str(d.get("seal_bonus_id", ""))
	if seal_req != "" and SSNEPlayerState != null and SSNEPlayerState.unlocked_seals.has(seal_req):
		var sb_lbl := Label.new()
		sb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sb_lbl.add_theme_font_size_override("font_size", 14)
		sb_lbl.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0, 1.0))
		sb_lbl.text = "✦ بینش مُهر: " + str(d.get("seal_bonus_fa", ""))
		vb.add_child(sb_lbl)

	if not already_found:
		var btn_claim := Button.new()
		btn_claim.text = "ثبت کشف و دریافت پاداش"
		btn_claim.custom_minimum_size = Vector2(0, 48)
		SSNEM18ExplorationRuntime._style_btn(btn_claim, Color(0.18, 0.30, 0.16, 0.95), Color(0.72, 0.90, 0.45, 0.96), 15)
		btn_claim.pressed.connect(func() -> void:
			disc_map[did] = true
			var rew_txt: String = SSNEM18ExplorationRuntime._apply_reward(d.get("reward", {}) as Dictionary)
			overlay.visible = false
			SSNEM18ExplorationRuntime._show_toast(toast, toast_lbl, "کشف ثبت شد: %s (%s)" % [str(d.get("title_fa", "")), rew_txt])
		)
		vb.add_child(btn_claim)
	else:
		var done_lbl := Label.new()
		done_lbl.text = "✓ این کشف پیش‌تر در دفترچه اکتشاف شما ثبت شده است."
		done_lbl.add_theme_color_override("font_color", Color(0.68, 0.90, 0.62, 1.0))
		vb.add_child(done_lbl)

	overlay.visible = true


static func _open_puzzle_modal(overlay: ColorRect, vb: VBoxContainer, toast: PanelContainer, toast_lbl: Label, puz: Dictionary) -> void:
	SSNEM18ExplorationRuntime._ensure_store()
	SSNEM18ExplorationRuntime._clear_modal(vb)
	var pid: String = str(puz.get("id", ""))
	var solved_map: Dictionary = SSNEQuestSystem.objectives["m18_solved_puzzles"] as Dictionary
	var is_solved: bool = solved_map.has(pid)

	SSNEM18ExplorationRuntime._add_modal_header(vb, overlay, str(puz.get("title_fa", "معمای محیطی")), str(puz.get("category_fa", "")))

	var prompt := Label.new()
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt.add_theme_font_size_override("font_size", 15)
	prompt.add_theme_color_override("font_color", Color(0.96, 0.94, 0.88, 1.0))
	prompt.text = str(puz.get("prompt_fa", ""))
	vb.add_child(prompt)

	var feedback_lbl := Label.new()
	feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback_lbl.add_theme_font_size_override("font_size", 14)
	feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45, 1.0))
	feedback_lbl.text = "✓ این معما حل شده و اثر آن در منطقه ثبت شده است." if is_solved else ""
	vb.add_child(feedback_lbl)

	if not is_solved:
		var btn_hint := Button.new()
		btn_hint.text = "💡 نمایش راهنمایی منطقی"
		SSNEM18ExplorationRuntime._style_btn(btn_hint, Color(0.16, 0.18, 0.24, 0.95), Color(0.55, 0.72, 0.88, 0.95), 13)
		btn_hint.pressed.connect(func() -> void:
			feedback_lbl.text = str(puz.get("hint_fa", ""))
		)
		vb.add_child(btn_hint)

		var opts_v: Variant = puz.get("options", [])
		if typeof(opts_v) == TYPE_ARRAY:
			for opt_raw in (opts_v as Array):
				if typeof(opt_raw) != TYPE_DICTIONARY:
					continue
				var opt: Dictionary = opt_raw as Dictionary
				var ob := Button.new()
				ob.text = str(opt.get("label_fa", ""))
				ob.custom_minimum_size = Vector2(0, 46)
				ob.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				SSNEM18ExplorationRuntime._style_btn(ob, Color(0.20, 0.16, 0.11, 0.95), Color(0.84, 0.68, 0.36, 0.95), 14)
				var is_correct: bool = bool(opt.get("correct", false))
				var fb_s: String = str(opt.get("feedback_fa", ""))
				var oid: String = str(opt.get("id", "A"))
				ob.pressed.connect(func() -> void:
					if is_correct:
						solved_map[pid] = oid
						var rew_txt: String = SSNEM18ExplorationRuntime._apply_reward(puz.get("reward", {}) as Dictionary)
						overlay.visible = false
						SSNEM18ExplorationRuntime._show_toast(toast, toast_lbl, "معما حل شد! %s (%s)" % [fb_s, rew_txt])
					else:
						feedback_lbl.text = fb_s
						if SSNEAudio != null:
							SSNEAudio.play_sfx("ui_click")
				)
				vb.add_child(ob)

	overlay.visible = true


static func _open_activity_modal(overlay: ColorRect, vb: VBoxContainer, toast: PanelContainer, toast_lbl: Label, act: Dictionary) -> void:
	SSNEM18ExplorationRuntime._ensure_store()
	SSNEM18ExplorationRuntime._clear_modal(vb)
	var aid: String = str(act.get("id", ""))
	var act_map: Dictionary = SSNEQuestSystem.objectives["m18_activities"] as Dictionary
	var done: bool = act_map.has(aid)

	SSNEM18ExplorationRuntime._add_modal_header(vb, overlay, str(act.get("title_fa", "فعالیت منطقه‌ای")), "فعالیت اجتماعی و اقتصادی منطقه")

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 15)
	desc.add_theme_color_override("font_color", Color(0.95, 0.93, 0.87, 1.0))
	desc.text = str(act.get("desc_fa", ""))
	vb.add_child(desc)

	if not done:
		var btn_do := Button.new()
		btn_do.text = "انجام فعالیت و ثبت اثر در منطقه"
		btn_do.custom_minimum_size = Vector2(0, 48)
		SSNEM18ExplorationRuntime._style_btn(btn_do, Color(0.16, 0.28, 0.22, 0.95), Color(0.56, 0.86, 0.68, 0.95), 15)
		btn_do.pressed.connect(func() -> void:
			act_map[aid] = true
			var rew_txt: String = SSNEM18ExplorationRuntime._apply_reward(act.get("reward", {}) as Dictionary)
			overlay.visible = false
			SSNEM18ExplorationRuntime._show_toast(toast, toast_lbl, "فعالیت منطقه‌ای تکمیل شد (%s)" % rew_txt)
		)
		vb.add_child(btn_do)
	else:
		var done_l := Label.new()
		done_l.text = "✓ این فعالیت منطقه‌ای با موفقیت انجام و در حافظه منطقه ثبت شده است."
		done_l.add_theme_color_override("font_color", Color(0.68, 0.90, 0.62, 1.0))
		vb.add_child(done_l)

	overlay.visible = true


static func _open_compass_modal(overlay: ColorRect, vb: VBoxContainer, reg: Dictionary, _region_key: String) -> void:
	SSNEM18ExplorationRuntime._ensure_store()
	SSNEM18ExplorationRuntime._clear_modal(vb)
	var disc_map: Dictionary = SSNEQuestSystem.objectives["m18_discoveries"] as Dictionary
	var solved_map: Dictionary = SSNEQuestSystem.objectives["m18_solved_puzzles"] as Dictionary
	var act_map: Dictionary = SSNEQuestSystem.objectives["m18_activities"] as Dictionary

	var disc_arr: Array = reg.get("discoveries", []) as Array
	var found_cnt: int = 0
	for d_raw in disc_arr:
		if typeof(d_raw) == TYPE_DICTIONARY and disc_map.has(str((d_raw as Dictionary).get("id", ""))):
			found_cnt += 1

	var puz: Dictionary = reg.get("puzzle", {}) as Dictionary
	var puz_solved: bool = solved_map.has(str(puz.get("id", "")))
	var act: Dictionary = reg.get("regional_activity", {}) as Dictionary
	var act_done: bool = act_map.has(str(act.get("id", "")))

	SSNEM18ExplorationRuntime._add_modal_header(vb, overlay, "🧭 دفترچه اکتشاف: " + str(reg.get("name_fa", "")), "اکتشافات: %d/%d  |  معما: %s  |  فعالیت: %s" % [found_cnt, disc_arr.size(), "حل‌شده" if puz_solved else "باز", "انجام‌شده" if act_done else "باز"])

	var guide := Label.new()
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.add_theme_font_size_override("font_size", 14)
	guide.add_theme_color_override("font_color", Color(0.94, 0.90, 0.78, 1.0))
	guide.text = "راهنمای جغرافیایی (بدون نشانگر مصنوعی):\n" + str(reg.get("landmark_guide_fa", ""))
	vb.add_child(guide)

	if puz_solved or act_done:
		var react := Label.new()
		react.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		react.add_theme_font_size_override("font_size", 14)
		react.add_theme_color_override("font_color", Color(0.62, 0.90, 0.74, 1.0))
		react.text = "واکنش جهان در بازگشت مجدد:\n" + str(reg.get("revisit_note_fa", ""))
		vb.add_child(react)

	overlay.visible = true
