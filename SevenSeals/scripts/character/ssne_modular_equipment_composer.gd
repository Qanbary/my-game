class_name SSNEModularEquipmentComposer
extends Node3D
## Seven Seals — Phase 02 + 03 + 04 + 05: Advanced Modular Sprite Composition & Equipment Rendering Engine
## - Extends Phase 01 SSNEModularBaseBody without duplicating base sprites or inventory state
## - Supports idle/walk (512x2048), phase03_move (3072x2048), phase04_dress (4096x2048),
##   phase05_combat_a (4096x2048), and phase05_combat_b (4096x2048)
## - Pooled HeldInteractionProp (Phase 04) + Pooled CombatOverlayProp (Phase 05: Bow/Arrow, 7 Seals, Tool, Slash Arc)
## - Enforces sheath occupancy (empty sheath when sword drawn, occupied hilt when sheathed) & shield back/hand exclusion

const DIR_RESOLVER = preload("res://scripts/character/ssne_direction_resolver.gd")

const SLOTS_PATH: String = "res://data/book1/character_modular/equipment_slots_registry.json"
const ORDER_PATH: String = "res://data/book1/character_modular/equipment_layer_order_16dir.json"
const MANIFEST_PATH: String = "res://data/book1/character_modular/equipment_manifest.json"
const HELD_PROPS_PATH: String = "res://assets/characters/modular/equipment/pilot/pilot_held_props_phase04.png"
const COMBAT_PROPS_PATH: String = "res://assets/characters/modular/equipment/pilot/pilot_combat_props_phase05.png"

const VALID_STATES: Array[String] = [
	"IN_INVENTORY", "IN_HAND", "BEING_EQUIPPED", "EQUIPPED",
	"BEING_REMOVED", "BEING_STORED", "CARRIED", "HELD", "HIDDEN", "REMOVED",
]
const NON_WORN_STATES: Array[String] = [
	"IN_INVENTORY", "IN_HAND", "BEING_EQUIPPED", "BEING_STORED", "STORED", "HIDDEN", "REMOVED",
]
const SUPPORTED_ANIM_SOURCES: Array[String] = [
	"idle", "walk", "phase03_move", "phase04_dress", "phase05_combat_a", "phase05_combat_b",
]
const SHADOW_EQUIP_LAYERS: Dictionary = {
	"tunic": true,
	"cloak_back": true,
	"back_pack": true,
	"helmet": true,
}

var _base_body: Node3D = null
var _slots_reg: Dictionary = {}
var _unified_order: Dictionary = {}
var _manifest: Dictionary = {}
var _items_db: Dictionary = {}
var _legacy_bridge: Dictionary = {}

# Pooled Sprite3D nodes (allocated once at initialization — zero per-frame node allocation)
var _equip_sprites: Dictionary = {}
var _held_prop_sprite: Sprite3D = null
var _held_prop_active: bool = false
var _held_prop_col: int = 0
var _held_prop_anchor: String = "hand_r"
var _held_prop_tint: Color = Color(1, 1, 1, 1)

var _combat_prop_sprite: Sprite3D = null
var _combat_prop_active: bool = false
var _combat_prop_col: int = 0
var _combat_prop_anchor: String = "hand_r"
var _combat_prop_tint: Color = Color(1, 1, 1, 1)

var _texture_cache: Dictionary = {}
var _missing_assets: Array[String] = []

var _active_slots: Dictionary = {}
var _hide_helmet: bool = false
var _weapon_drawn: bool = true
var _shield_drawn: bool = true
var _pixel_size: float = 0.0228
var _current_dir_idx: int = 0
var _current_anim: String = "idle"
var _current_frame: int = 0


func bind_base_body(base_body: Node3D) -> void:
	_base_body = base_body
	if _base_body != null and _base_body.has_method("get_pixel_size"):
		_pixel_size = float(_base_body.get_pixel_size())
	if _base_body != null and _base_body.has_method("set_external_draw_order_managed"):
		_base_body.set_external_draw_order_managed(true)


func _ready() -> void:
	_load_registries()
	_build_equipment_sprite_pool()


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_missing_assets.append("MISSING_DATA: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary:
		return parsed as Dictionary
	_missing_assets.append("INVALID_JSON: " + path)
	return {}


func _load_registries() -> void:
	_slots_reg = _load_json(SLOTS_PATH).get("slots", {}) as Dictionary
	_unified_order = _load_json(ORDER_PATH)
	_manifest = _load_json(MANIFEST_PATH)
	_items_db = (_manifest.get("items", {}) as Dictionary).duplicate(true)
	_legacy_bridge = (_manifest.get("legacy_catalog_bridge", {}) as Dictionary).duplicate(true)


func _make_pooled_overlay(node_name: String, hframes_cnt: int, is_unshaded: bool = false) -> Sprite3D:
	var sp := Sprite3D.new()
	sp.name = node_name
	sp.hframes = hframes_cnt
	sp.vframes = 1
	sp.pixel_size = _pixel_size
	sp.centered = true
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.shaded = not is_unshaded
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sp.visible = false
	add_child(sp)
	return sp


func _build_equipment_sprite_pool() -> void:
	var eq_layers: Array = _unified_order.get("equipment_layers", []) as Array
	for lid_v in eq_layers:
		var lid: String = str(lid_v)
		if _equip_sprites.has(lid):
			continue
		var sp := Sprite3D.new()
		sp.name = "EquipLayer_" + lid
		sp.hframes = 4
		sp.vframes = 16
		sp.pixel_size = _pixel_size
		sp.centered = true
		sp.offset = Vector2(0.0, 60.0)
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.shaded = true
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if SHADOW_EQUIP_LAYERS.has(lid) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.visible = false
		add_child(sp)
		_equip_sprites[lid] = sp

	if _held_prop_sprite == null:
		_held_prop_sprite = _make_pooled_overlay("HeldInteractionProp", 12, false)
	if _combat_prop_sprite == null:
		_combat_prop_sprite = _make_pooled_overlay("CombatOverlayProp", 12, true)


func _get_cached_texture(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _texture_cache.has(res_path):
		return _texture_cache[res_path] as Texture2D
	if ResourceLoader.exists(res_path):
		var tex: Texture2D = load(res_path) as Texture2D
		_texture_cache[res_path] = tex
		return tex
	var tag: String = "MISSING_TEX: " + res_path
	if not _missing_assets.has(tag):
		_missing_assets.append(tag)
	_texture_cache[res_path] = null
	return null


func show_held_interaction_prop(prop_col: int, anchor_name: String = "hand_r", tint_col: Color = Color(1, 1, 1, 1)) -> void:
	_held_prop_active = true
	_held_prop_col = clampi(prop_col, 0, 11)
	_held_prop_anchor = anchor_name
	_held_prop_tint = tint_col


func hide_held_interaction_prop() -> void:
	_held_prop_active = false
	if _held_prop_sprite != null:
		_held_prop_sprite.visible = false


func show_combat_overlay(prop_col: int, anchor_name: String = "hand_r", tint_col: Color = Color(1, 1, 1, 1)) -> void:
	_combat_prop_active = true
	_combat_prop_col = clampi(prop_col, 0, 11)
	_combat_prop_anchor = anchor_name
	_combat_prop_tint = tint_col


func hide_combat_overlay() -> void:
	_combat_prop_active = false
	if _combat_prop_sprite != null:
		_combat_prop_sprite.visible = false


func get_active_slots_snapshot() -> Dictionary:
	return _active_slots.duplicate(true)


func restore_active_slots_snapshot(snap: Dictionary) -> void:
	_active_slots = snap.duplicate(true)
	_apply_base_body_occlusion_masks()


func get_item_slot(item_id: String) -> String:
	if _items_db.has(item_id):
		return str((_items_db[item_id] as Dictionary).get("equipment_slot", ""))
	if _legacy_bridge.has(item_id):
		var pid: String = str((_legacy_bridge[item_id] as Dictionary).get("pilot_item_id", ""))
		if _items_db.has(pid):
			return str((_items_db[pid] as Dictionary).get("equipment_slot", ""))
	return ""


func register_equipment_item(item_id: String, item_def: Dictionary) -> void:
	if item_id.is_empty():
		return
	_items_db[item_id] = item_def.duplicate(true)


func equip_item(item_id: String, visual_state: String = "", tint_col: Color = Color(1, 1, 1, 1)) -> bool:
	var resolved_id: String = item_id
	if not _items_db.has(resolved_id) and _legacy_bridge.has(item_id):
		resolved_id = str((_legacy_bridge[item_id] as Dictionary).get("pilot_item_id", ""))
	if not _items_db.has(resolved_id):
		return false
	var def: Dictionary = _items_db[resolved_id] as Dictionary
	var slot_id: String = str(def.get("equipment_slot", ""))
	if slot_id.is_empty():
		return false

	var slot_meta: Dictionary = _slots_reg.get(slot_id, {}) as Dictionary
	var conflicts: Array = slot_meta.get("conflicting_slots", []) as Array
	for conf_v in conflicts:
		var conf_slot: String = str(conf_v)
		if _active_slots.has(conf_slot):
			_active_slots.erase(conf_slot)

	var state_str: String = visual_state if VALID_STATES.has(visual_state) else str(def.get("default_visual_state", "EQUIPPED"))
	_active_slots[slot_id] = {
		"item_id": resolved_id,
		"state": state_str,
		"tint": tint_col,
	}
	if slot_id == "hand_main_weapon":
		_weapon_drawn = (state_str == "HELD")
	elif slot_id == "hand_shield":
		_shield_drawn = (state_str == "HELD")
	_apply_base_body_occlusion_masks()
	return true


func unequip_slot(slot_id: String) -> String:
	if not _active_slots.has(slot_id):
		return ""
	var prev_id: String = str((_active_slots[slot_id] as Dictionary).get("item_id", ""))
	_active_slots.erase(slot_id)
	_apply_base_body_occlusion_masks()
	return prev_id


func clear_all_equipment() -> void:
	_active_slots.clear()
	hide_held_interaction_prop()
	hide_combat_overlay()
	_apply_base_body_occlusion_masks()


func set_item_visual_state(slot_id: String, new_state: String) -> bool:
	if not _active_slots.has(slot_id) or not VALID_STATES.has(new_state):
		return false
	var rec: Dictionary = _active_slots[slot_id] as Dictionary
	rec["state"] = new_state
	_active_slots[slot_id] = rec
	if slot_id == "hand_main_weapon":
		_weapon_drawn = (new_state == "HELD")
	elif slot_id == "hand_shield":
		_shield_drawn = (new_state == "HELD")
	_apply_base_body_occlusion_masks()
	return true


func set_weapon_drawn(drawn: bool) -> void:
	_weapon_drawn = drawn
	if _active_slots.has("hand_main_weapon"):
		set_item_visual_state("hand_main_weapon", "HELD" if drawn else "CARRIED")


func set_shield_drawn(drawn: bool) -> void:
	_shield_drawn = drawn
	if _active_slots.has("hand_shield"):
		set_item_visual_state("hand_shield", "HELD" if drawn else "CARRIED")


func is_weapon_drawn() -> bool:
	return _weapon_drawn


func is_shield_drawn() -> bool:
	return _shield_drawn


func set_hide_helmet(hidden: bool) -> void:
	_hide_helmet = hidden
	if _active_slots.has("head_helmet"):
		set_item_visual_state("head_helmet", "HIDDEN" if hidden else "EQUIPPED")
	_apply_base_body_occlusion_masks()


func set_combat_stance(weapon_drawn: bool, shield_drawn: bool) -> void:
	set_weapon_drawn(weapon_drawn)
	set_shield_drawn(shield_drawn)


func equip_pilot_showcase_set(combat_stance: bool = true) -> void:
	clear_all_equipment()
	equip_item("pilot_tunic_achaemenid", "EQUIPPED")
	equip_item("pilot_trousers_persian", "EQUIPPED")
	equip_item("pilot_helmet_bronze", "HIDDEN" if _hide_helmet else "EQUIPPED")
	equip_item("pilot_gloves_leather", "EQUIPPED")
	equip_item("pilot_boots_leather", "EQUIPPED")
	equip_item("pilot_belt_bronze", "EQUIPPED")
	equip_item("pilot_pouch_belt", "EQUIPPED")
	equip_item("pilot_backpack_traveler", "CARRIED")
	equip_item("pilot_sheath_akinakes", "CARRIED")
	equip_item("pilot_sword_akinakes", "HELD" if combat_stance else "CARRIED")
	equip_item("pilot_shield_spara", "HELD" if combat_stance else "CARRIED")
	equip_item("pilot_cloak_lapis", "EQUIPPED")
	_weapon_drawn = combat_stance
	_shield_drawn = combat_stance


func sync_from_legacy_visual_gear(legacy_gear: Dictionary, keep_extended_accessories: bool = true) -> void:
	var bridged_slots: Array[String] = ["hand_main_weapon", "torso_tunic", "hand_shield", "head_helmet", "torso_cloak"]
	if not keep_extended_accessories:
		_active_slots.clear()
	else:
		for s in bridged_slots:
			_active_slots.erase(s)

	var has_sheathed_weapon: bool = false
	for legacy_slot in legacy_gear.keys():
		var item_id: String = str(legacy_gear.get(legacy_slot, ""))
		if item_id.is_empty():
			continue
		var tint_col := Color(1, 1, 1, 1)
		var cat_info: Dictionary = SSNEItemCatalog.get_item(item_id)
		if not cat_info.is_empty() and cat_info.has("tint"):
			tint_col = cat_info["tint"] as Color

		if _items_db.has(item_id):
			equip_item(item_id, "", tint_col)
		elif _legacy_bridge.has(item_id):
			var br: Dictionary = _legacy_bridge[item_id] as Dictionary
			var pid: String = str(br.get("pilot_item_id", ""))
			var st: String = ""
			if pid == "pilot_sword_akinakes":
				st = "HELD" if _weapon_drawn else "CARRIED"
			elif pid == "pilot_shield_spara":
				st = "HELD" if _shield_drawn else "CARRIED"
			elif pid == "pilot_helmet_bronze" and _hide_helmet:
				st = "HIDDEN"
			equip_item(pid, st, tint_col)
			var comp: String = str(br.get("auto_companion", ""))
			if not comp.is_empty():
				equip_item(comp, "CARRIED", Color(1, 1, 1, 1))
				has_sheathed_weapon = true

	if not has_sheathed_weapon and str(legacy_gear.get("weapon", "")).is_empty() and not keep_extended_accessories:
		_active_slots.erase("waist_sheath")

	_apply_base_body_occlusion_masks()


func _apply_base_body_occlusion_masks() -> void:
	if _base_body == null or not _base_body.has_method("set_component_visible"):
		return
	var hide_base_garment: bool = false
	var hide_hair: bool = false
	for slot_id in _active_slots.keys():
		var rec: Dictionary = _active_slots[slot_id] as Dictionary
		var st: String = str(rec.get("state", "EQUIPPED"))
		if NON_WORN_STATES.has(st):
			continue
		var iid: String = str(rec.get("item_id", ""))
		var def: Dictionary = _items_db.get(iid, {}) as Dictionary
		var occ: Dictionary = def.get("occlusion", {}) as Dictionary
		if bool(occ.get("hides_base_garment", false)):
			hide_base_garment = true
		if bool(occ.get("hides_hair", false)):
			hide_hair = true

	_base_body.set_component_visible("base_garment", not hide_base_garment)
	_base_body.set_component_visible("hair", not hide_hair)


func _position_overlay_sprite(sp: Sprite3D, is_active: bool, tex_path: String, col_idx: int, anchor_name: String, tint_col: Color, modulate_col: Color, max_prio: int) -> void:
	if sp == null:
		return
	if not is_active:
		sp.visible = false
		return
	var ptex: Texture2D = _get_cached_texture(tex_path)
	if ptex == null:
		sp.visible = false
		return
	if sp.texture != ptex:
		sp.texture = ptex
	sp.frame_coords = Vector2i(col_idx, 0)
	var anchor_3d := Vector3(0.0, 1.35, 0.0)
	if _base_body != null and _base_body.has_method("get_anchor_local_offset_3d"):
		anchor_3d = _base_body.get_anchor_local_offset_3d(anchor_name) as Vector3
	var is_back_facing: bool = _current_dir_idx in [6, 7, 8, 9, 10]
	var prop_prio: int = 2 if is_back_facing else (max_prio + 2)
	sp.position = Vector3(anchor_3d.x, anchor_3d.y, float(prop_prio) * 0.0014)
	sp.render_priority = prop_prio
	sp.modulate = Color(tint_col.r * modulate_col.r, tint_col.g * modulate_col.g, tint_col.b * modulate_col.b, 1.0)
	sp.visible = true


func apply_unified_pose(dir_idx: int, anim_name: String, frame_idx: int, modulate_col: Color = Color(1, 1, 1, 1)) -> void:
	apply_unified_pose_ex(dir_idx, anim_name, frame_idx, 4, modulate_col)


func apply_unified_pose_ex(dir_idx: int, anim_source: String, frame_col: int, target_hframes: int = 4, modulate_col: Color = Color(1, 1, 1, 1)) -> void:
	_current_dir_idx = posmod(dir_idx, 16)
	_current_anim = anim_source if SUPPORTED_ANIM_SOURCES.has(anim_source) else "idle"
	var eff_hframes: int = target_hframes if _current_anim in ["phase03_move", "phase04_dress", "phase05_combat_a", "phase05_combat_b"] else 4
	_current_frame = clampi(frame_col, 0, eff_hframes - 1)

	if _base_body != null and _base_body.has_method("apply_pose_ex"):
		_base_body.apply_pose_ex(_current_dir_idx, _current_anim, _current_frame, eff_hframes, modulate_col)
	elif _base_body != null and _base_body.has_method("apply_pose"):
		_base_body.apply_pose(_current_dir_idx, _current_anim, posmod(_current_frame, 4), modulate_col)

	var active_layer_data: Dictionary = {}
	var dir_code: String = DIR_RESOLVER.dir_to_code(_current_dir_idx)

	for slot_id in _active_slots.keys():
		var rec: Dictionary = _active_slots[slot_id] as Dictionary
		var st: String = str(rec.get("state", "EQUIPPED"))
		if NON_WORN_STATES.has(st):
			continue
		var iid: String = str(rec.get("item_id", ""))
		var def: Dictionary = _items_db.get(iid, {}) as Dictionary
		var lbs: Dictionary = def.get("layers_by_state", {}) as Dictionary
		var state_layers: Dictionary = lbs.get(st, lbs.get("EQUIPPED", {})) as Dictionary
		var item_tint: Color = rec.get("tint", Color(1, 1, 1, 1)) as Color
		var dir_offs: Dictionary = def.get("directional_offsets_px", {}) as Dictionary
		var off_arr: Array = dir_offs.get(dir_code, [0.0, 0.0]) as Array
		var off_px := Vector2(float(off_arr[0]), float(off_arr[1])) if off_arr.size() >= 2 else Vector2.ZERO

		for lid_v in state_layers.keys():
			var lid: String = str(lid_v)
			var anim_map: Dictionary = state_layers[lid] as Dictionary
			var tex_path: String = str(anim_map.get(_current_anim, anim_map.get("idle", "")))
			var tex: Texture2D = _get_cached_texture(tex_path)
			if tex != null:
				active_layer_data[lid] = {"tex": tex, "tint": item_tint, "offset_px": off_px}

	for lid in _equip_sprites.keys():
		if not active_layer_data.has(lid):
			(_equip_sprites[lid] as Sprite3D).visible = false

	var order_map: Dictionary = _unified_order.get("order_by_direction", {}) as Dictionary
	var order_list: Array = order_map.get(dir_code, []) as Array
	var max_prio: int = order_list.size()
	for idx in range(order_list.size()):
		var lid: String = str(order_list[idx])
		var z_depth: float = float(idx) * 0.0014

		if _base_body != null and _base_body.has_method("get_layer_sprite"):
			var bsp: Sprite3D = _base_body.get_layer_sprite(lid) as Sprite3D
			if bsp != null:
				bsp.render_priority = idx
				bsp.position = Vector3(0.0, 0.0, z_depth)
				continue

		if _equip_sprites.has(lid) and active_layer_data.has(lid):
			var esp: Sprite3D = _equip_sprites[lid] as Sprite3D
			var ld: Dictionary = active_layer_data[lid] as Dictionary
			var tex: Texture2D = ld["tex"] as Texture2D
			var itint: Color = ld["tint"] as Color
			var off_px: Vector2 = ld["offset_px"] as Vector2
			if esp.hframes != eff_hframes:
				esp.hframes = eff_hframes
			if esp.texture != tex:
				esp.texture = tex
			esp.frame_coords = Vector2i(_current_frame, _current_dir_idx)
			esp.visible = true
			esp.render_priority = idx
			esp.position = Vector3(off_px.x * _pixel_size, -off_px.y * _pixel_size, z_depth)
			esp.modulate = Color(itint.r * modulate_col.r, itint.g * modulate_col.g, itint.b * modulate_col.b, 1.0)

	_position_overlay_sprite(_held_prop_sprite, _held_prop_active, HELD_PROPS_PATH, _held_prop_col, _held_prop_anchor, _held_prop_tint, modulate_col, max_prio)
	_position_overlay_sprite(_combat_prop_sprite, _combat_prop_active, COMBAT_PROPS_PATH, _combat_prop_col, _combat_prop_anchor, _combat_prop_tint, modulate_col, max_prio + 1)


func get_debug_report() -> Dictionary:
	var dir_code: String = DIR_RESOLVER.dir_to_code(_current_dir_idx)
	var active_summary: Dictionary = {}
	for sid in _active_slots.keys():
		var r: Dictionary = _active_slots[sid] as Dictionary
		active_summary[sid] = "%s [%s]" % [str(r.get("item_id", "")), str(r.get("state", ""))]
	return {
		"phase": "PHASE_05",
		"current_dir_code": dir_code,
		"current_anim": _current_anim,
		"current_frame": _current_frame,
		"registered_slots_count": _slots_reg.size(),
		"registered_items_count": _items_db.size(),
		"active_slots": active_summary,
		"held_prop_active": _held_prop_active,
		"combat_prop_active": _combat_prop_active,
		"hide_helmet": _hide_helmet,
		"weapon_drawn": _weapon_drawn,
		"shield_drawn": _shield_drawn,
		"pooled_equip_sprites": _equip_sprites.size(),
		"cached_textures_count": _texture_cache.size(),
		"missing_assets": _missing_assets.duplicate(),
	}
