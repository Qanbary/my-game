class_name SSNEM19EconomyRuntime
extends RefCounted
## M19 — Living Economic Ecosystem, Specialized Regional Merchants (Limited Stock & Capital),
## Multi-Stage Production Chains with Masterwork Quality, 7-Region Price Comparison,
## Caravan Assistance & Settlement Supply Contracts across all 7 Book I Regions.
## Reuses SSNEMerchantCatalog, SSNECraftingService, SSNEPlayerState, SSNEQuestSystem & SSNEAudio.
## Godot 4.7.2 strict GDScript compliant.

const M19_DATA_PATH: String = "res://data/book1/m19_economy_master.json"
const REGION_ORDER: Array[String] = [
	"persis",
	"royal_road",
	"nameless_ruin",
	"royal_court",
	"red_pass",
	"west_watchpost",
	"crown_in_dust",
]
const COMPARE_TRADE_IDS: Array[String] = [
	"TRD-PERSIS-CERAMIC",
	"TRD-CARAVAN-PROVISIONS",
	"TRD-ZAGROS-COPPER-WARE",
	"TRD-ROYAL-SILK-SCROLL",
	"MAT-REFINED-BRONZE",
	"CON-HERB-POULTICE",
]
static var _data_cache: Dictionary = {}


static func _load_data() -> Dictionary:
	if not _data_cache.is_empty():
		return _data_cache
	if not FileAccess.file_exists(M19_DATA_PATH):
		return {}
	var f := FileAccess.open(M19_DATA_PATH, FileAccess.READ)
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
	for k in ["m19_contracts", "m19_caravans_assisted", "m19_tx_count"]:
		var ks: String = str(k)
		if ks == "m19_tx_count":
			if not SSNEQuestSystem.objectives.has(ks):
				SSNEQuestSystem.objectives[ks] = 0
		else:
			if not SSNEQuestSystem.objectives.has(ks) or typeof(SSNEQuestSystem.objectives[ks]) != TYPE_DICTIONARY:
				SSNEQuestSystem.objectives[ks] = {}


static func _persist_progress(player_node: Node) -> void:
	if SSNEPlayerState == null:
		return
	var ppos: Vector2 = Vector2(960.0, 620.0)
	if player_node != null and is_instance_valid(player_node) and (player_node is Node2D):
		ppos = (player_node as Node2D).global_position
	SSNEPlayerState.save_game(ppos, "")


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


static func _style_btn(btn: Button, bg: Color, border: Color, font_sz: int = 13) -> void:
	btn.add_theme_stylebox_override("normal", SSNEM19EconomyRuntime._make_box(bg, border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("hover", SSNEM19EconomyRuntime._make_box(bg.lightened(0.14), border.lightened(0.14), 2, 10, 10, 6))
	btn.add_theme_stylebox_override("pressed", SSNEM19EconomyRuntime._make_box(bg.darkened(0.16), border, 2, 10, 10, 6))
	btn.add_theme_stylebox_override("disabled", SSNEM19EconomyRuntime._make_box(Color(0.12, 0.12, 0.13, 0.72), Color(0.36, 0.35, 0.32, 0.65), 1, 10, 10, 6))
	btn.add_theme_color_override("font_color", Color(0.99, 0.96, 0.89, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.60, 0.56, 0.90))
	btn.add_theme_font_size_override("font_size", font_sz)


static func _show_toast(toast: PanelContainer, toast_lbl: Label, msg: String) -> void:
	toast_lbl.text = msg
	toast.visible = true
	var tw := toast.create_tween()
	tw.tween_interval(3.4)
	tw.tween_callback(func() -> void:
		if is_instance_valid(toast):
			toast.visible = false
	)


static func _spawn_econ_prop(parent_node: Node, info: Dictionary, kind: String) -> Node2D:
	var root := Node2D.new()
	var pos_arr: Array = info.get("pos", [760, 620]) as Array
	root.global_position = Vector2(float(pos_arr[0]), float(pos_arr[1]))
	root.z_index = 2

	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(18):
		var a: float = TAU * float(i) / 18.0
		pts.append(Vector2(cos(a) * 28.0, sin(a) * 16.0))
	ring.polygon = pts
	ring.color = Color(0.96, 0.78, 0.32, 0.30) if kind == "merchant" else Color(0.84, 0.54, 0.28, 0.30)
	root.add_child(ring)

	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sp_path: String = str(info.get("sprite", ""))
	if sp_path != "" and ResourceLoader.exists(sp_path):
		sp.texture = load(sp_path)
		var sc: float = float(info.get("scale", 0.55))
		sp.scale = Vector2(sc, sc)
		sp.offset = Vector2(0, -24)
	root.add_child(sp)

	var lbl := Label.new()
	lbl.text = ("⚖ " if kind == "merchant" else "⚒ ") + str(info.get("name_fa", ""))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 0.98))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.04, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	lbl.position = Vector2(-115, -76)
	lbl.size = Vector2(230, 18)
	root.add_child(lbl)

	parent_node.add_child(root)
	return root


static func attach_to_scene(scene_root: Node, region_key: String, player_node: Node = null) -> void:
	if scene_root == null or scene_root.has_node("M19EconomyLayer"):
		return
	var data: Dictionary = SSNEM19EconomyRuntime._load_data()
	var regions_v: Variant = data.get("regions", {})
	if typeof(regions_v) != TYPE_DICTIONARY:
		return
	var regions: Dictionary = regions_v as Dictionary
	if not regions.has(region_key):
		return
	var reg: Dictionary = regions[region_key] as Dictionary
	SSNEM19EconomyRuntime._ensure_store()

	var layer := CanvasLayer.new()
	layer.name = "M19EconomyLayer"
	layer.layer = 60
	scene_root.add_child(layer)

	var ysort: Node = scene_root.get_node_or_null("YSort")
	if ysort == null:
		ysort = scene_root

	# Toast banner
	var toast := PanelContainer.new()
	toast.name = "M19Toast"
	toast.visible = false
	toast.layout_direction = Control.LAYOUT_DIRECTION_RTL
	toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast.offset_left = 180
	toast.offset_right = -230
	toast.offset_top = 74
	toast.offset_bottom = 130
	toast.add_theme_stylebox_override("panel", SSNEM19EconomyRuntime._make_box(Color(0.11, 0.09, 0.06, 0.96), Color(0.94, 0.76, 0.34, 0.96), 2, 12, 14, 8))
	layer.add_child(toast)

	var toast_lbl := Label.new()
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_lbl.add_theme_font_size_override("font_size", 14)
	toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76, 1.0))
	toast.add_child(toast_lbl)

	# Modal container
	var modal_overlay := ColorRect.new()
	modal_overlay.name = "M19ModalOverlay"
	modal_overlay.visible = false
	modal_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_overlay.color = Color(0.03, 0.03, 0.05, 0.80)
	layer.add_child(modal_overlay)

	var modal_panel := PanelContainer.new()
	modal_panel.layout_direction = Control.LAYOUT_DIRECTION_RTL
	modal_panel.set_anchors_preset(Control.PRESET_CENTER)
	modal_panel.offset_left = -435
	modal_panel.offset_top = -280
	modal_panel.offset_right = 435
	modal_panel.offset_bottom = 280
	modal_panel.add_theme_stylebox_override("panel", SSNEM19EconomyRuntime._make_box(Color(0.08, 0.07, 0.05, 0.98), Color(0.90, 0.72, 0.34, 0.96), 2, 14, 18, 14))
	modal_overlay.add_child(modal_panel)

	var modal_vb := VBoxContainer.new()
	modal_vb.add_theme_constant_override("separation", 10)
	modal_panel.add_child(modal_vb)

	# Top-right Economy / Trade / Workshop Button (cleanly below M18 button)
	var btn_econ := Button.new()
	btn_econ.name = "M19EconomyHubBtn"
	btn_econ.text = "⚖ بازار و کارگاه"
	btn_econ.layout_direction = Control.LAYOUT_DIRECTION_RTL
	btn_econ.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	btn_econ.offset_left = -212
	btn_econ.offset_top = 264
	btn_econ.offset_right = -16
	btn_econ.offset_bottom = 310
	SSNEM19EconomyRuntime._style_btn(btn_econ, Color(0.24, 0.17, 0.09, 0.95), Color(0.92, 0.74, 0.34, 0.96), 14)
	layer.add_child(btn_econ)

	# Context proximity prompt for merchant & workshop
	var btn_prompt := Button.new()
	btn_prompt.name = "M19ContextPromptBtn"
	btn_prompt.visible = false
	btn_prompt.layout_direction = Control.LAYOUT_DIRECTION_RTL
	btn_prompt.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	btn_prompt.offset_left = 250
	btn_prompt.offset_right = -330
	btn_prompt.offset_top = -182
	btn_prompt.offset_bottom = -134
	SSNEM19EconomyRuntime._style_btn(btn_prompt, Color(0.28, 0.19, 0.10, 0.96), Color(0.96, 0.80, 0.38, 0.96), 15)
	layer.add_child(btn_prompt)

	# Spawn in-world specialized merchant & craftsman workshop
	var merch_cfg: Dictionary = reg.get("merchant", {}) as Dictionary
	var work_cfg: Dictionary = reg.get("workshop", {}) as Dictionary
	var m_node: Node2D = SSNEM19EconomyRuntime._spawn_econ_prop(ysort, merch_cfg, "merchant")
	var w_node: Node2D = SSNEM19EconomyRuntime._spawn_econ_prop(ysort, work_cfg, "workshop")

	# Mutable session merchant state (limited stock & finite capital)
	var init_stock: Dictionary = {}
	var raw_stock: Dictionary = merch_cfg.get("stock", {}) as Dictionary
	for sk in raw_stock.keys():
		init_stock[str(sk)] = int(raw_stock[sk])

	var state: Dictionary = {
		"stock": init_stock,
		"capital": int(merch_cfg.get("capital", 250)),
		"masterwork_on": false,
		"pending_confirm": "",
	}

	var ctx: Dictionary = {
		"modal_overlay": modal_overlay,
		"modal_vb": modal_vb,
		"toast": toast,
		"toast_lbl": toast_lbl,
		"full_data": data,
		"reg": reg,
		"region_key": region_key,
		"player_node": player_node,
		"state": state,
	}

	btn_econ.pressed.connect(func() -> void:
		SSNEM19EconomyRuntime._open_economy_hub(ctx, 0)
	)

	var active_tab_ref: Dictionary = {"tab": 0}
	btn_prompt.pressed.connect(func() -> void:
		SSNEM19EconomyRuntime._open_economy_hub(ctx, int(active_tab_ref.get("tab", 0)))
	)

	var timer := Timer.new()
	timer.wait_time = 0.22
	timer.autostart = true
	layer.add_child(timer)
	timer.timeout.connect(func() -> void:
		if player_node == null or not is_instance_valid(player_node) or not (player_node is Node2D):
			btn_prompt.visible = false
			return
		var ppos: Vector2 = (player_node as Node2D).global_position
		var dm: float = ppos.distance_to(m_node.global_position) if is_instance_valid(m_node) else 9999.0
		var dw: float = ppos.distance_to(w_node.global_position) if is_instance_valid(w_node) else 9999.0
		if dm < 118.0 and dm <= dw:
			active_tab_ref["tab"] = 0
			btn_prompt.text = "⚖ معامله با %s" % str(merch_cfg.get("name_fa", "بازرگان منطقه"))
			btn_prompt.visible = not modal_overlay.visible
		elif dw < 118.0:
			active_tab_ref["tab"] = 1
			btn_prompt.text = "⚒ کارگاه: %s" % str(work_cfg.get("name_fa", "کارگاه محلی"))
			btn_prompt.visible = not modal_overlay.visible
		else:
			btn_prompt.visible = false
	)


static func _clear_modal(vb: VBoxContainer) -> void:
	for c in vb.get_children():
		c.queue_free()


static func _is_shortage_resolved(region_key: String, reg: Dictionary) -> bool:
	SSNEM19EconomyRuntime._ensure_store()
	var cnt_id: String = str((reg.get("supply_contract", {}) as Dictionary).get("id", ""))
	var cnt_map: Dictionary = SSNEQuestSystem.objectives["m19_contracts"] as Dictionary
	return cnt_id != "" and cnt_map.has(cnt_id)


static func _trade_rep() -> int:
	if SSNEPlayerState == null:
		return 0
	return int(SSNEPlayerState.faction_rep.get("FAC-MERCHANTS", SSNEPlayerState.faction_rep.get("FACTION-TRADE", 0)))


static func _open_economy_hub(ctx: Dictionary, tab_idx: int) -> void:
	SSNEM19EconomyRuntime._ensure_store()
	var overlay: ColorRect = ctx["modal_overlay"] as ColorRect
	var vb: VBoxContainer = ctx["modal_vb"] as VBoxContainer
	var toast: PanelContainer = ctx["toast"] as PanelContainer
	var toast_lbl: Label = ctx["toast_lbl"] as Label
	var full_data: Dictionary = ctx["full_data"] as Dictionary
	var reg: Dictionary = ctx["reg"] as Dictionary
	var region_key: String = str(ctx["region_key"])
	var state: Dictionary = ctx["state"] as Dictionary
	var shortage_resolved: bool = SSNEM19EconomyRuntime._is_shortage_resolved(region_key, reg)

	SSNEM19EconomyRuntime._clear_modal(vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var t := Label.new()
	var p_sig: int = SSNEPlayerState.siglos if SSNEPlayerState != null else 0
	t.text = "⚖ %s  |  سیگلوس شما: %d" % [str(reg.get("name_fa", "بازار منطقه")), p_sig]
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 16)
	t.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50, 1.0))
	hdr.add_child(t)

	var btn_close := Button.new()
	btn_close.text = "✕ بستن"
	SSNEM19EconomyRuntime._style_btn(btn_close, Color(0.28, 0.12, 0.10, 0.95), Color(0.85, 0.45, 0.36, 0.95), 13)
	btn_close.pressed.connect(func() -> void:
		state["pending_confirm"] = ""
		overlay.visible = false
	)
	hdr.add_child(btn_close)

	# Tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	vb.add_child(tabs)
	var tab_names: Array[String] = ["بازار و بازرگان", "کارگاه و تولید", "مقایسه و کاروان", "قرارداد تأمین"]
	for i in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_t: Color = Color(0.30, 0.22, 0.10, 0.98) if i == tab_idx else Color(0.14, 0.14, 0.16, 0.92)
		SSNEM19EconomyRuntime._style_btn(tb, bg_t, Color(0.88, 0.70, 0.34, 0.95), 12)
		var ti: int = i
		tb.pressed.connect(func() -> void:
			state["pending_confirm"] = ""
			SSNEM19EconomyRuntime._open_economy_hub(ctx, ti)
		)
		tabs.add_child(tb)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sc)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	sc.add_child(content)

	var rep: int = SSNEM19EconomyRuntime._trade_rep()

	if tab_idx == 0:
		var merch: Dictionary = reg.get("merchant", {}) as Dictionary
		var stock: Dictionary = state["stock"] as Dictionary
		var cap: int = int(state.get("capital", 250))

		var info_l := Label.new()
		info_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_l.add_theme_font_size_override("font_size", 13)
		info_l.add_theme_color_override("font_color", Color(0.95, 0.90, 0.78, 1.0))
		var sh_status: String = "وضعیت کمبود: ✓ برطرف شده" if shortage_resolved else ("کمبود فعال: " + str(reg.get("shortage_reason_fa", "")))
		info_l.text = "%s (%s)  |  سرمایه نقد بازرگان: %d سیگلوس\n%s" % [str(merch.get("name_fa", "")), str(merch.get("profession_fa", "")), cap, sh_status]
		content.add_child(info_l)

		# Buy section
		var buy_hdr := Label.new()
		buy_hdr.text = "── خرید از موجودی محدود بازرگان ──"
		buy_hdr.add_theme_font_size_override("font_size", 13)
		buy_hdr.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50, 1.0))
		content.add_child(buy_hdr)

		for iid_raw in stock.keys():
			var iid: String = str(iid_raw)
			var qty_avail: int = int(stock.get(iid, 0))
			var item_d: Dictionary = SSNEMerchantCatalog.get_item(iid)
			if item_d.is_empty():
				continue
			var buy_p: int = SSNEMerchantCatalog.get_m19_buy_price(iid, rep, region_key, reg, shortage_resolved)
			var tag: String = SSNEMerchantCatalog.get_regional_price_tag_fa(iid, reg, shortage_resolved)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			content.add_child(row)

			var rl := Label.new()
			rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rl.text = "%s (موجودی: %d) — %d سیگلوس [%s]" % [str(item_d.get("name_fa", iid)), qty_avail, buy_p, tag]
			rl.add_theme_font_size_override("font_size", 12)
			rl.add_theme_color_override("font_color", Color(0.94, 0.94, 0.90, 1.0))
			row.add_child(rl)

			var ckey: String = "BUY:" + iid
			var is_confirm: bool = str(state.get("pending_confirm", "")) == ckey
			var b_buy := Button.new()
			b_buy.text = "تأیید خرید (%d)" % buy_p if is_confirm else "خرید"
			b_buy.disabled = qty_avail <= 0 or SSNEPlayerState == null or SSNEPlayerState.siglos < buy_p
			b_buy.custom_minimum_size = Vector2(104, 34)
			SSNEM19EconomyRuntime._style_btn(b_buy, Color(0.28, 0.34, 0.14, 0.96) if is_confirm else Color(0.16, 0.26, 0.18, 0.95), Color(0.86, 0.78, 0.38, 0.95), 12)
			b_buy.pressed.connect(func() -> void:
				if SSNEPlayerState == null or int(stock.get(iid, 0)) <= 0 or SSNEPlayerState.siglos < buy_p:
					return
				if buy_p >= 40 and str(state.get("pending_confirm", "")) != ckey:
					state["pending_confirm"] = ckey
					SSNEM19EconomyRuntime._open_economy_hub(ctx, 0)
					return
				state["pending_confirm"] = ""
				SSNEPlayerState.siglos -= buy_p
				SSNEPlayerState.add_item(iid, 1)
				stock[iid] = int(stock.get(iid, 0)) - 1
				state["capital"] = int(state.get("capital", 250)) + buy_p
				SSNEQuestSystem.objectives["m19_tx_count"] = int(SSNEQuestSystem.objectives.get("m19_tx_count", 0)) + 1
				SSNEPlayerState.stats_changed.emit()
				SSNEM19EconomyRuntime._persist_progress(ctx["player_node"] as Node)
				if SSNEAudio != null:
					SSNEAudio.play_sfx("ui_click")
				SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "✓ خریداری شد: %s (-%d سیگلوس)" % [str(item_d.get("name_fa", iid)), buy_p])
				SSNEM19EconomyRuntime._open_economy_hub(ctx, 0)
			)
			row.add_child(b_buy)

		# Sell section
		var sell_hdr := Label.new()
		sell_hdr.text = "── فروش کالاهای کوله‌پشتی شما ──"
		sell_hdr.add_theme_font_size_override("font_size", 13)
		sell_hdr.add_theme_color_override("font_color", Color(0.68, 0.92, 0.76, 1.0))
		content.add_child(sell_hdr)

		var any_sell: bool = false
		if SSNEPlayerState != null:
			for inv_raw in SSNEPlayerState.inventory.keys():
				var inv_id: String = str(inv_raw)
				var have_q: int = int(SSNEPlayerState.inventory.get(inv_id, 0))
				if have_q <= 0 or SSNEMerchantCatalog.is_unique_narrative_artifact(inv_id):
					continue
				var s_item: Dictionary = SSNEMerchantCatalog.get_item(inv_id)
				if s_item.is_empty():
					continue
				any_sell = true
				var sell_p: int = SSNEMerchantCatalog.get_m19_sell_price(inv_id, rep, region_key, reg, shortage_resolved)
				var tag_s: String = SSNEMerchantCatalog.get_regional_price_tag_fa(inv_id, reg, shortage_resolved)

				var srow := HBoxContainer.new()
				srow.add_theme_constant_override("separation", 6)
				content.add_child(srow)

				var sl := Label.new()
				sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				sl.text = "%s (×%d) — فروش: %d سیگلوس [%s]" % [str(s_item.get("name_fa", inv_id)), have_q, sell_p, tag_s]
				sl.add_theme_font_size_override("font_size", 12)
				srow.add_child(sl)

				var b_sell := Button.new()
				b_sell.text = "فروش ۱"
				b_sell.disabled = int(state.get("capital", 0)) < sell_p
				b_sell.custom_minimum_size = Vector2(92, 34)
				SSNEM19EconomyRuntime._style_btn(b_sell, Color(0.24, 0.18, 0.10, 0.95), Color(0.84, 0.68, 0.34, 0.95), 12)
				b_sell.pressed.connect(func() -> void:
					if SSNEPlayerState == null or int(SSNEPlayerState.inventory.get(inv_id, 0)) <= 0:
						return
					if int(state.get("capital", 0)) < sell_p:
						SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "سرمایه نقد بازرگان برای این خرید کافی نیست.")
						return
					SSNEPlayerState.remove_item(inv_id, 1)
					SSNEPlayerState.add_siglos(sell_p)
					state["capital"] = int(state.get("capital", 0)) - sell_p
					stock[inv_id] = int(stock.get(inv_id, 0)) + 1
					SSNEQuestSystem.objectives["m19_tx_count"] = int(SSNEQuestSystem.objectives.get("m19_tx_count", 0)) + 1
					SSNEM19EconomyRuntime._persist_progress(ctx["player_node"] as Node)
					if SSNEAudio != null:
						SSNEAudio.play_sfx("ui_click")
					SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "✓ فروخته شد: %s (+%d سیگلوس)" % [str(s_item.get("name_fa", inv_id)), sell_p])
					SSNEM19EconomyRuntime._open_economy_hub(ctx, 0)
				)
				srow.add_child(b_sell)
		if not any_sell:
			var emp := Label.new()
			emp.text = "در حال حاضر کالای قابل فروشی در کوله‌پشتی ندارید."
			emp.add_theme_color_override("font_color", Color(0.76, 0.76, 0.72, 0.90))
			content.add_child(emp)

	elif tab_idx == 1:
		var work: Dictionary = reg.get("workshop", {}) as Dictionary
		var w_lbl := Label.new()
		w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		w_lbl.text = "⚒ %s — %s" % [str(work.get("name_fa", "")), str(work.get("craftsman_fa", ""))]
		w_lbl.add_theme_font_size_override("font_size", 14)
		w_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56, 1.0))
		content.add_child(w_lbl)

		# Masterwork toggle + Quick Repair
		var ctrl_row := HBoxContainer.new()
		ctrl_row.add_theme_constant_override("separation", 8)
		content.add_child(ctrl_row)

		var mw_on: bool = bool(state.get("masterwork_on", false))
		var ash_n: int = int(SSNEPlayerState.inventory.get("MAT-ASH-RESIN", 0)) if SSNEPlayerState != null else 0
		var btn_mw := Button.new()
		btn_mw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_mw.text = "★ کیفیت استادکار: فعال (صمغ خاکستر: %d)" % ash_n if mw_on else "☆ حالت استاندارد (کلیک برای استادکار | صمغ: %d)" % ash_n
		SSNEM19EconomyRuntime._style_btn(btn_mw, Color(0.32, 0.24, 0.08, 0.96) if mw_on else Color(0.16, 0.16, 0.20, 0.94), Color(0.94, 0.80, 0.36, 0.96), 12)
		btn_mw.pressed.connect(func() -> void:
			state["masterwork_on"] = not bool(state.get("masterwork_on", false))
			SSNEM19EconomyRuntime._open_economy_hub(ctx, 1)
		)
		ctrl_row.add_child(btn_mw)

		var btn_rep := Button.new()
		btn_rep.text = "🔧 مرمت کارگاهی (۱۲ سیگلوس)"
		SSNEM19EconomyRuntime._style_btn(btn_rep, Color(0.16, 0.24, 0.28, 0.95), Color(0.56, 0.82, 0.94, 0.95), 12)
		btn_rep.pressed.connect(func() -> void:
			if SSNEPlayerState == null or SSNEPlayerState.siglos < 12:
				SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "برای مرمت کارگاهی به ۱۲ سیگلوس نیاز است.")
				return
			SSNEPlayerState.siglos -= 12
			SSNEPlayerState.repair_all_equipped(50)
			SSNEPlayerState.stats_changed.emit()
			SSNEM19EconomyRuntime._persist_progress(ctx["player_node"] as Node)
			SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "✓ تمام تجهیزات شما ۵۰٪ در کارگاه مرمت شدند.")
			SSNEM19EconomyRuntime._open_economy_hub(ctx, 1)
		)
		ctrl_row.add_child(btn_rep)

		# Production Chains Overview
		var chains_v: Variant = full_data.get("production_chains", [])
		if typeof(chains_v) == TYPE_ARRAY:
			for ch_raw in (chains_v as Array):
				if typeof(ch_raw) != TYPE_DICTIONARY:
					continue
				var ch: Dictionary = ch_raw as Dictionary
				var chl := Label.new()
				chl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				chl.text = "• %s: %s" % [str(ch.get("title_fa", "")), str(ch.get("steps_fa", ""))]
				chl.add_theme_font_size_override("font_size", 12)
				chl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.82, 0.96))
				content.add_child(chl)

		# Featured + Chain Recipes
		var feat_v: Variant = work.get("featured_recipes", [])
		var rec_ids: Array[String] = []
		if typeof(feat_v) == TYPE_ARRAY:
			for fr in (feat_v as Array):
				rec_ids.append(str(fr))
		for extra_r in ["RCP-CLAY-PREP", "RCP-PERSIS-CERAMIC", "RCP-HIDE-TREAT", "RCP-REFINED-BRONZE", "RCP-ZAGROS-WARE", "RCP-ROYAL-SCROLL", "RCP-CARAVAN-PROVISIONS", "RCP-HERB-POULTICE"]:
			if not rec_ids.has(extra_r):
				rec_ids.append(extra_r)

		for rid in rec_ids:
			var r: Dictionary = SSNECraftingService.get_recipe(rid)
			if r.is_empty():
				continue
			var chk: Dictionary = SSNECraftingService.can_craft(rid)
			var ok_c: bool = bool(chk.get("ok", false))
			var inputs: Dictionary = r.get("inputs", {}) as Dictionary
			var req_parts: Array[String] = []
			for mk in inputs.keys():
				var mks: String = str(mk)
				var mn: String = str(SSNEMerchantCatalog.get_item(mks).get("name_fa", mks))
				var hv: int = int(SSNEPlayerState.inventory.get(mks, 0)) if SSNEPlayerState != null else 0
				req_parts.append("%s (%d/%d)" % [mn, hv, int(inputs[mk])])

			var rbtn := Button.new()
			rbtn.text = "%s  |  نیاز: %s  [%s]" % [str(r.get("name_fa", rid)), " + ".join(req_parts), str(chk.get("reason_fa", ""))]
			rbtn.custom_minimum_size = Vector2(0, 44)
			rbtn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			SSNEM19EconomyRuntime._style_btn(rbtn, Color(0.18, 0.28, 0.16, 0.96) if ok_c else Color(0.14, 0.13, 0.13, 0.85), Color(0.76, 0.88, 0.44, 0.95) if ok_c else Color(0.42, 0.38, 0.36, 0.72), 12)
			var r_copy: String = rid
			rbtn.pressed.connect(func() -> void:
				var res: Dictionary = SSNECraftingService.craft_recipe_with_quality(r_copy, bool(state.get("masterwork_on", false)))
				SSNEM19EconomyRuntime._persist_progress(ctx["player_node"] as Node)
				SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, str(res.get("reason_fa", "")))
				SSNEM19EconomyRuntime._open_economy_hub(ctx, 1)
			)
			content.add_child(rbtn)

	elif tab_idx == 2:
		# Caravan status & assistance
		var car: Dictionary = reg.get("caravan", {}) as Dictionary
		var cid: String = str(car.get("id", ""))
		var car_map: Dictionary = SSNEQuestSystem.objectives["m19_caravans_assisted"] as Dictionary
		var assisted: bool = car_map.has(cid)

		var clbl := Label.new()
		clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clbl.text = "🐪 %s\nمسیر: %s  |  محموله: %s\nخطر مسیر: %s" % [str(car.get("name_fa", "")), str(car.get("route_fa", "")), str(car.get("cargo_fa", "")), str(car.get("risk_fa", ""))]
		clbl.add_theme_font_size_override("font_size", 13)
		clbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.64, 1.0))
		content.add_child(clbl)

		if not assisted:
			var a_cost: int = int(car.get("assist_cost_siglos", 15))
			var b_car := Button.new()
			b_car.text = "🛡 پشتیبانی و اسکورت کاروان (%d سیگلوس ← تجدید کامل موجودی بازرگان + اعتبار)" % a_cost
			b_car.custom_minimum_size = Vector2(0, 44)
			SSNEM19EconomyRuntime._style_btn(b_car, Color(0.16, 0.28, 0.22, 0.96), Color(0.56, 0.88, 0.70, 0.95), 13)
			b_car.pressed.connect(func() -> void:
				if SSNEPlayerState == null or SSNEPlayerState.siglos < a_cost:
					SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "سیگلوس کافی برای پشتیبانی کاروان ندارید.")
					return
				SSNEPlayerState.siglos -= a_cost
				SSNEPlayerState.add_xp(int(car.get("assist_reward_xp", 60)))
				var cur_r: int = int(SSNEPlayerState.faction_rep.get("FAC-MERCHANTS", 0))
				SSNEPlayerState.faction_rep["FAC-MERCHANTS"] = cur_r + int(car.get("assist_reward_rep", 10))
				car_map[cid] = true
				# Restock local merchant stock & replenish capital
				var m_orig: Dictionary = (reg.get("merchant", {}) as Dictionary).get("stock", {}) as Dictionary
				var st_d: Dictionary = state["stock"] as Dictionary
				for sk in m_orig.keys():
					st_d[str(sk)] = int(m_orig[sk]) + 2
				state["capital"] = int(state.get("capital", 250)) + 120
				SSNEPlayerState.stats_changed.emit()
				SSNEM19EconomyRuntime._persist_progress(ctx["player_node"] as Node)
				if SSNEAudio != null:
					SSNEAudio.play_sfx("quest_complete")
				SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "✓ کاروان سالم رسید! موجودی و سرمایه بازرگان منطقه افزایش یافت.")
				SSNEM19EconomyRuntime._open_economy_hub(ctx, 2)
			)
			content.add_child(b_car)
		else:
			var done_c := Label.new()
			done_c.text = "✓ از این کاروان پشتیبانی کرده‌اید؛ تدارکات بازار محلی تقویت شده است."
			done_c.add_theme_color_override("font_color", Color(0.66, 0.92, 0.64, 1.0))
			content.add_child(done_c)

		# 7-Region Price Comparison Guide
		var cmp_hdr := Label.new()
		cmp_hdr.text = "── راهنمای سودآوری تجارت در ۷ منطقه (ارزان‌ترین خرید ← پرسودترین فروش) ──"
		cmp_hdr.add_theme_font_size_override("font_size", 13)
		cmp_hdr.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50, 1.0))
		content.add_child(cmp_hdr)

		var all_regs: Dictionary = full_data.get("regions", {}) as Dictionary
		for tid in COMPARE_TRADE_IDS:
			var t_item: Dictionary = SSNEMerchantCatalog.get_item(tid)
			if t_item.is_empty():
				continue
			var best_buy_p: int = 9999
			var best_buy_reg: String = ""
			var best_sell_p: int = 0
			var best_sell_reg: String = ""
			for rk in REGION_ORDER:
				if not all_regs.has(rk):
					continue
				var rd: Dictionary = all_regs[rk] as Dictionary
				var sh_res: bool = SSNEM19EconomyRuntime._is_shortage_resolved(rk, rd)
				var bp: int = SSNEMerchantCatalog.get_m19_buy_price(tid, rep, rk, rd, sh_res)
				var sp: int = SSNEMerchantCatalog.get_m19_sell_price(tid, rep, rk, rd, sh_res)
				if bp < best_buy_p:
					best_buy_p = bp
					best_buy_reg = str(rd.get("name_fa", rk)).split("—")[0].strip_edges()
				if sp > best_sell_p:
					best_sell_p = sp
					best_sell_reg = str(rd.get("name_fa", rk)).split("—")[0].strip_edges()
			var cl := Label.new()
			cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cl.text = "• %s: بهترین خرید در «%s» (%d) ← بهترین فروش در «%s» (%d)" % [str(t_item.get("name_fa", tid)), best_buy_reg, best_buy_p, best_sell_reg, best_sell_p]
			cl.add_theme_font_size_override("font_size", 12)
			cl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.86, 1.0))
			content.add_child(cl)

	elif tab_idx == 3:
		var cnt: Dictionary = reg.get("supply_contract", {}) as Dictionary
		var cid2: String = str(cnt.get("id", ""))
		var cnt_map: Dictionary = SSNEQuestSystem.objectives["m19_contracts"] as Dictionary
		var resolved_c: bool = cnt_map.has(cid2)

		var c_title := Label.new()
		c_title.text = "📜 " + str(cnt.get("title_fa", "قرارداد تأمین منطقه"))
		c_title.add_theme_font_size_override("font_size", 15)
		c_title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.54, 1.0))
		content.add_child(c_title)

		var c_desc := Label.new()
		c_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c_desc.text = str(cnt.get("desc_fa", ""))
		c_desc.add_theme_font_size_override("font_size", 14)
		content.add_child(c_desc)

		if not resolved_c:
			var req_i: String = str(cnt.get("req_item", ""))
			var req_q: int = int(cnt.get("req_qty", 1))
			var have_i: int = int(SSNEPlayerState.inventory.get(req_i, 0)) if SSNEPlayerState != null else 0
			var iname: String = str(SSNEMerchantCatalog.get_item(req_i).get("name_fa", req_i))

			var b_del := Button.new()
			b_del.text = "📦 تحویل مستقیم: %d عدد %s (موجودی شما: %d)" % [req_q, iname, have_i]
			b_del.disabled = have_i < req_q
			b_del.custom_minimum_size = Vector2(0, 48)
			SSNEM19EconomyRuntime._style_btn(b_del, Color(0.16, 0.30, 0.16, 0.96), Color(0.72, 0.90, 0.44, 0.96), 14)
			b_del.pressed.connect(func() -> void:
				if SSNEPlayerState == null or int(SSNEPlayerState.inventory.get(req_i, 0)) < req_q:
					return
				SSNEPlayerState.remove_item(req_i, req_q)
				cnt_map[cid2] = "DELIVERED"
				var rew: Dictionary = cnt.get("deliver_reward", {}) as Dictionary
				SSNEPlayerState.add_xp(int(rew.get("xp", 100)))
				SSNEPlayerState.add_siglos(int(rew.get("siglos", 50)))
				var fac: String = str(rew.get("faction", ""))
				if fac != "":
					SSNEPlayerState.faction_rep[fac] = int(SSNEPlayerState.faction_rep.get(fac, 0)) + int(rew.get("rep", 15))
				SSNEM19EconomyRuntime._persist_progress(ctx["player_node"] as Node)
				if SSNEAudio != null:
					SSNEAudio.play_sfx("quest_complete")
				SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "✓ قرارداد تأمین تحویل شد و کمبود منطقه برطرف گردید!")
				SSNEM19EconomyRuntime._open_economy_hub(ctx, 3)
			)
			content.add_child(b_del)

			var neg_cost: int = int(cnt.get("negotiate_cost_siglos", 25))
			var b_neg := Button.new()
			b_neg.text = str(cnt.get("negotiate_label_fa", "مذاکره و تأمین کاروانی"))
			b_neg.disabled = SSNEPlayerState == null or SSNEPlayerState.siglos < neg_cost
			b_neg.custom_minimum_size = Vector2(0, 48)
			SSNEM19EconomyRuntime._style_btn(b_neg, Color(0.18, 0.22, 0.30, 0.96), Color(0.56, 0.78, 0.92, 0.96), 14)
			b_neg.pressed.connect(func() -> void:
				if SSNEPlayerState == null or SSNEPlayerState.siglos < neg_cost:
					return
				SSNEPlayerState.siglos -= neg_cost
				cnt_map[cid2] = "NEGOTIATED"
				var rew2: Dictionary = cnt.get("negotiate_reward", {}) as Dictionary
				SSNEPlayerState.add_xp(int(rew2.get("xp", 80)))
				SSNEPlayerState.add_siglos(int(rew2.get("siglos", 15)))
				var fac2: String = str(rew2.get("faction", ""))
				if fac2 != "":
					SSNEPlayerState.faction_rep[fac2] = int(SSNEPlayerState.faction_rep.get(fac2, 0)) + int(rew2.get("rep", 14))
				SSNEPlayerState.stats_changed.emit()
				SSNEM19EconomyRuntime._persist_progress(ctx["player_node"] as Node)
				if SSNEAudio != null:
					SSNEAudio.play_sfx("quest_complete")
				SSNEM19EconomyRuntime._show_toast(toast, toast_lbl, "✓ با هماهنگی کاروانی، کمبود منطقه برطرف و قیمت‌ها تثبیت شد!")
				SSNEM19EconomyRuntime._open_economy_hub(ctx, 3)
			)
			content.add_child(b_neg)
		else:
			var done_l := Label.new()
			done_l.text = "✓ این قرارداد تأمین تکمیل شده و کمبود اقتصادی منطقه برطرف گردیده است."
			done_l.add_theme_color_override("font_color", Color(0.68, 0.92, 0.64, 1.0))
			content.add_child(done_l)

	overlay.visible = true
