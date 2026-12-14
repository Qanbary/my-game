class_name SSNELongPressTooltip
extends PanelContainer
## Seven Seals — Universal Long-Press Floating Inspector Tooltip (ES 3.0 Safe)
## - Shows a compact, styled Basalt/Bronze/Lapis tooltip card beside any pressed item, slot, ability, or HUD icon
## - Auto-flips left/right/vertical to stay 100% inside the Android viewport

const TOOLTIP_MAX_W: float = 276.0
const MARGIN_PAD: float = 10.0

var _icon_rect: TextureRect = null
var _title_lbl: Label = null
var _sub_lbl: Label = null
var _stats_lbl: Label = null
var _lore_lbl: Label = null
var _hint_lbl: Label = null
var _sep1: ColorRect = null
var _icon_cache: Dictionary = {}


func _ready() -> void:
	name = "SSNELongPressTooltip"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 260
	top_level = true
	custom_minimum_size = Vector2(236.0, 0.0)
	_build_ui()


func _make_box(border_col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.052, 0.048, 0.064, 0.97)
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.62)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return sb


func _build_ui() -> void:
	add_theme_stylebox_override("panel", _make_box(Color(0.86, 0.68, 0.28, 0.98)))

	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 6)
	m.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var txt_vb := VBoxContainer.new()
	txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_vb.add_theme_constant_override("separation", 2)
	hdr.add_child(txt_vb)

	_title_lbl = Label.new()
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.custom_minimum_size = Vector2(165.0, 0.0)
	_title_lbl.add_theme_font_size_override("font_size", 14)
	_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.52))
	txt_vb.add_child(_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_lbl.add_theme_font_size_override("font_size", 11)
	_sub_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.88))
	txt_vb.add_child(_sub_lbl)

	_icon_rect = TextureRect.new()
	_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon_rect.custom_minimum_size = Vector2(40, 40)
	_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(_icon_rect)

	_sep1 = ColorRect.new()
	_sep1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sep1.custom_minimum_size = Vector2(0, 1)
	_sep1.color = Color(0.86, 0.68, 0.28, 0.35)
	vb.add_child(_sep1)

	_stats_lbl = Label.new()
	_stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats_lbl.custom_minimum_size = Vector2(212.0, 0.0)
	_stats_lbl.add_theme_font_size_override("font_size", 12)
	_stats_lbl.add_theme_color_override("font_color", Color(0.56, 0.96, 0.68))
	vb.add_child(_stats_lbl)

	_lore_lbl = Label.new()
	_lore_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lore_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lore_lbl.custom_minimum_size = Vector2(212.0, 0.0)
	_lore_lbl.add_theme_font_size_override("font_size", 11)
	_lore_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.74))
	vb.add_child(_lore_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.custom_minimum_size = Vector2(212.0, 0.0)
	_hint_lbl.add_theme_font_size_override("font_size", 10)
	_hint_lbl.add_theme_color_override("font_color", Color(0.96, 0.80, 0.38))
	vb.add_child(_hint_lbl)


func _load_icon_safe(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _icon_cache.has(path):
		return _icon_cache[path] as Texture2D
	var full: String = path if path.begins_with("res://") else (SSNEItemCatalog.ICON_DIR + path)
	var tex: Texture2D = null
	if ResourceLoader.exists(full):
		tex = load(full) as Texture2D
	if tex == null:
		var abs_p: String = ProjectSettings.globalize_path(full)
		if FileAccess.file_exists(abs_p):
			var img := Image.load_from_file(abs_p)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	_icon_cache[path] = tex
	return tex


func show_item_tooltip(item_id: String, anchor_rect: Rect2, qty: int = 1, extra_hint: String = "") -> void:
	if item_id == "siglos_coins":
		var bullets: Array = ["💰 مقدار: %d سکه سیگلوس" % qty]
		show_info_tooltip(
			"سکه سیگلوس هخامنشی",
			"ارز رسمی پارس",
			bullets,
			"برای خرید تجهیزات، خوراکی، اکسیر و کیف‌های اضافه از فروشندگان روستای چنار کاربرد دارد.",
			anchor_rect,
			Color(1.0, 0.82, 0.26, 0.98),
			"res://assets/icons/items/item_armband_gold.png",
			extra_hint
		)
		return

	var meta: Dictionary = SSNEItemCatalog.get_item(item_id)
	if meta.is_empty():
		hide_tooltip()
		return

	var name_fa: String = str(meta.get("name_fa", item_id))
	if qty > 1:
		name_fa += "  (×%d)" % qty
	var rarity: String = str(meta.get("rarity", "معمولی"))
	var rcol: Color = SSNEItemCatalog.get_rarity_color(rarity)
	var slot_s: String = str(meta.get("slot", ""))
	var slot_fa: String = SSNEItemCatalog.get_slot_label_fa(slot_s)
	var wtype: String = str(meta.get("weapon_type", ""))
	var sub_parts: Array = [rarity]
	if not slot_fa.is_empty():
		sub_parts.append(slot_fa)
	if not wtype.is_empty():
		sub_parts.append(SSNEItemCatalog.get_weapon_type_label_fa(wtype))
	if bool(meta.get("two_handed", false)):
		sub_parts.append("دو‌دستی")

	var stats_lines: Array = []
	var dmg: int = int(meta.get("dmg", 0))
	var def_v: int = int(meta.get("def", 0))
	var hp_b: int = int(meta.get("hp_bonus", 0))
	var crit_b: float = float(meta.get("crit_bonus", 0.0))
	var spd_m: float = float(meta.get("speed_mult", 0.0))
	var reach_v: float = float(meta.get("reach", 0.0))
	var blk_c: float = float(meta.get("block_chance", 0.0))
	var bag_slots: int = int(meta.get("bonus_slots", 0))
	var heal_hp: int = int(meta.get("heal_hp", 0))
	var rest_res: int = int(meta.get("restore_res", 0))

	if dmg != 0:
		stats_lines.append("⚔ قدرت حمله: +%d" % dmg)
	if def_v != 0:
		stats_lines.append("🛡 دفاع و زره: +%d" % def_v)
	if hp_b != 0:
		stats_lines.append("❤ جان بیشینه: +%d" % hp_b)
	if crit_b > 0.001:
		stats_lines.append("🎯 شانس ضربه بحرانی: +%d%%" % int(round(crit_b * 100.0)))
	if blk_c > 0.001:
		stats_lines.append("🔰 شانس دفاع/پاری: +%d%%" % int(round(blk_c * 100.0)))
	if spd_m > 0.01:
		stats_lines.append("⚡ ضریب سرعت: %.2f×" % spd_m)
	if reach_v > 0.01:
		stats_lines.append("📏 برد سلاح: %.1f متر" % reach_v)
	if bag_slots > 0:
		stats_lines.append("🎒 افزایش ظرفیت کوله: +%d اسلات" % bag_slots)
	if heal_hp > 0:
		stats_lines.append("💚 بازیابی جان: +%d" % heal_hp)
	if rest_res > 0:
		stats_lines.append("🔥 بازیابی خشم/انرژی: +%d" % rest_res)

	var lore_s: String = str(meta.get("lore_fa", ""))
	var icon_p: String = str(meta.get("icon", ""))
	show_info_tooltip(name_fa, " • ".join(sub_parts), stats_lines, lore_s, anchor_rect, rcol, icon_p, extra_hint)


func show_info_tooltip(title_fa: String, subtitle_fa: String, bullets: Array, desc_fa: String, anchor_rect: Rect2, accent_col: Color = Color(0.86, 0.68, 0.28, 0.98), icon_path: String = "", extra_hint: String = "") -> void:
	add_theme_stylebox_override("panel", _make_box(accent_col))
	if _sep1 != null:
		_sep1.color = Color(accent_col.r, accent_col.g, accent_col.b, 0.40)

	if _title_lbl != null:
		_title_lbl.text = title_fa
		_title_lbl.add_theme_color_override("font_color", accent_col.lerp(Color(1.0, 0.96, 0.88), 0.32))
	if _sub_lbl != null:
		_sub_lbl.text = subtitle_fa
		_sub_lbl.visible = not subtitle_fa.is_empty()
	if _icon_rect != null:
		var tex: Texture2D = _load_icon_safe(icon_path)
		_icon_rect.texture = tex
		_icon_rect.visible = (tex != null)

	if _stats_lbl != null:
		var joined := "\n".join(bullets)
		_stats_lbl.text = joined
		_stats_lbl.visible = not bullets.is_empty()

	if _lore_lbl != null:
		_lore_lbl.text = desc_fa
		_lore_lbl.visible = not desc_fa.is_empty()

	if _hint_lbl != null:
		_hint_lbl.text = extra_hint
		_hint_lbl.visible = not extra_hint.is_empty()

	visible = true
	reset_size()
	_position_near_rect(anchor_rect)
	call_deferred("_position_near_rect", anchor_rect)


func _position_near_rect(anchor_rect: Rect2) -> void:
	if not visible:
		return
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size
	if vp_sz.x < 100.0 or vp_sz.y < 100.0:
		return
	var tip_sz: Vector2 = get_combined_minimum_size()
	tip_sz.x = clampf(maxf(tip_sz.x, 236.0), 236.0, minf(TOOLTIP_MAX_W, vp_sz.x - 24.0))
	size = tip_sz

	# Prefer side with more horizontal space (left or right of the pressed element)
	var space_left: float = anchor_rect.position.x - MARGIN_PAD
	var space_right: float = vp_sz.x - (anchor_rect.position.x + anchor_rect.size.x) - MARGIN_PAD
	var tx: float = 0.0
	if space_left >= tip_sz.x + 8.0 and space_left >= space_right:
		tx = anchor_rect.position.x - tip_sz.x - 10.0
	elif space_right >= tip_sz.x + 8.0:
		tx = anchor_rect.position.x + anchor_rect.size.x + 10.0
	else:
		tx = anchor_rect.position.x + (anchor_rect.size.x - tip_sz.x) * 0.5

	var ty: float = anchor_rect.position.y + (anchor_rect.size.y - tip_sz.y) * 0.5
	# If placed horizontally overlapping (narrow side), move above or below anchor
	if tx < anchor_rect.position.x + anchor_rect.size.x and tx + tip_sz.x > anchor_rect.position.x:
		if anchor_rect.position.y - tip_sz.y - 10.0 >= MARGIN_PAD:
			ty = anchor_rect.position.y - tip_sz.y - 10.0
		else:
			ty = anchor_rect.position.y + anchor_rect.size.y + 10.0

	tx = clampf(tx, MARGIN_PAD, maxf(MARGIN_PAD, vp_sz.x - tip_sz.x - MARGIN_PAD))
	ty = clampf(ty, MARGIN_PAD, maxf(MARGIN_PAD, vp_sz.y - tip_sz.y - MARGIN_PAD))
	global_position = Vector2(tx, ty)


func hide_tooltip() -> void:
	visible = false
