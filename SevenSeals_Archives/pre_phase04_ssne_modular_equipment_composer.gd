class_name SSNEModularEquipmentComposer
extends Node3D
## Seven Seals — Phase 02: Advanced Modular Sprite Composition & Equipment Rendering Engine
## - Extends Phase 01 SSNEModularBaseBody without duplicating base sprites or inventory state
## - Data-driven 38-slot architecture, 6 visual states (EQUIPPED/CARRIED/HELD/STORED/HIDDEN/REMOVED)
## - Deterministic 16-direction interleaved draw ordering & occlusion across 11 base + 18 equipment layers
## - Resource-cached Sprite3D pool optimized for Android Compatibility renderer (gl_compatibility)

const DIR_RESOLVER = preload("res://scripts/character/ssne_direction_resolver.gd")

const SLOTS_PATH: String = "res://data/book1/character_modular/equipment_slots_registry.json"
const ORDER_PATH: String = "res://data/book1/character_modular/equipment_layer_order_16dir.json"
const MANIFEST_PATH: String = "res://data/book1/character_modular/equipment_manifest.json"

const VALID_STATES: Array[String] = ["EQUIPPED", "CARRIED", "HELD", "STORED", "HIDDEN", "REMOVED"]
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
var _equip_sprites: Dictionary = {}  # layer_id -> Sprite3D
var _texture_cache: Dictionary = {}  # res_path -> Texture2D
var _missing_assets: Array[String] = []

# Authoritative modular visual state synced with SSNE3DPlayer.visual_gear / SSNEPlayerState
# slot_id -> { "item_id": String, "state": String, "tint": Color }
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


func register_equipment_item(item_id: String, item_def: Dictionary) -> void:
	if item_id.is_empty():
		return
	_items_db[item_id] = item_def.duplicate(true)


func equip_item(item_id: String, visual_state: String = "", tint_col: Color = Color(1, 1, 1, 1)) -> bool:
	if not _items_db.has(item_id):
		return false
	var def: Dictionary = _items_db[item_id] as Dictionary
	var slot_id: String = str(def.get("equipment_slot", ""))
	if slot_id.is_empty():
		return false

	# Resolve conflicting slots deterministically from equipment_slots_registry.json
	var slot_meta: Dictionary = _slots_reg.get(slot_id, {}) as Dictionary
	var conflicts: Array = slot_meta.get("conflicting_slots", []) as Array
	for conf_v in conflicts:
		var conf_slot: String = str(conf_v)
		if _active_slots.has(conf_slot):
			_active_slots.erase(conf_slot)

	var state_str: String = visual_state if VALID_STATES.has(visual_state) else str(def.get("default_visual_state", "EQUIPPED"))
	_active_slots[slot_id] = {
		"item_id": item_id,
		"state": state_str,
		"tint": tint_col,
	}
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
	_apply_base_body_occlusion_masks()


func set_item_visual_state(slot_id: String, new_state: String) -> bool:
	if not _active_slots.has(slot_id) or not VALID_STATES.has(new_state):
		return false
	var rec: Dictionary = _active_slots[slot_id] as Dictionary
	rec["state"] = new_state
	_active_slots[slot_id] = rec
	_apply_base_body_occlusion_masks()
	return true


func set_hide_helmet(hidden: bool) -> void:
	_hide_helmet = hidden
	if _active_slots.has("head_helmet"):
		set_item_visual_state("head_helmet", "HIDDEN" if hidden else "EQUIPPED")
	_apply_base_body_occlusion_masks()


func set_combat_stance(weapon_drawn: bool, shield_drawn: bool) -> void:
	_weapon_drawn = weapon_drawn
	_shield_drawn = shield_drawn
	if _active_slots.has("hand_main_weapon"):
		set_item_visual_state("hand_main_weapon", "HELD" if weapon_drawn else "CARRIED")
	if _active_slots.has("hand_shield"):
		set_item_visual_state("hand_shield", "HELD" if shield_drawn else "CARRIED")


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
	# Synchronizes authoritative SSNE3DPlayer.visual_gear without creating a second inventory source of truth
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
		if st in ["STORED", "HIDDEN", "REMOVED"]:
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


func apply_unified_pose(dir_idx: int, anim_name: String, frame_idx: int, modulate_col: Color = Color(1, 1, 1, 1)) -> void:
	apply_unified_pose_ex(dir_idx, anim_name, frame_idx, 4, modulate_col)


func apply_unified_pose_ex(dir_idx: int, anim_source: String, frame_col: int, target_hframes: int = 4, modulate_col: Color = Color(1, 1, 1, 1)) -> void:
	_current_dir_idx = posmod(dir_idx, 16)
	_current_anim = anim_source if anim_source in ["idle", "walk", "phase03_move"] else "idle"
	var eff_hframes: int = target_hframes if _current_anim == "phase03_move" else 4
	_current_frame = clampi(frame_col, 0, eff_hframes - 1)

	if _base_body != null and _base_body.has_method("apply_pose_ex"):
		_base_body.apply_pose_ex(_current_dir_idx, _current_anim, _current_frame, eff_hframes, modulate_col)
	elif _base_body != null and _base_body.has_method("apply_pose"):
		_base_body.apply_pose(_current_dir_idx, _current_anim, posmod(_current_frame, 4), modulate_col)

	# Resolve active equipment textures & per-layer tint/offset for the current visual states
	var active_layer_data: Dictionary = {}  # layer_id -> { "tex": Texture2D, "tint": Color, "offset_px": Vector2 }
	var dir_code: String = DIR_RESOLVER.dir_to_code(_current_dir_idx)

	for slot_id in _active_slots.keys():
		var rec: Dictionary = _active_slots[slot_id] as Dictionary
		var st: String = str(rec.get("state", "EQUIPPED"))
		if st in ["STORED", "HIDDEN", "REMOVED"]:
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

	# Hide inactive equipment layers first
	for lid in _equip_sprites.keys():
		if not active_layer_data.has(lid):
			(_equip_sprites[lid] as Sprite3D).visible = false

	# Deterministic unified draw order interleaving all 11 base layers + 18 equipment layers
	var order_map: Dictionary = _unified_order.get("order_by_direction", {}) as Dictionary
	var order_list: Array = order_map.get(dir_code, []) as Array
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


func get_debug_report() -> Dictionary:
	var dir_code: String = DIR_RESOLVER.dir_to_code(_current_dir_idx)
	var active_summary: Dictionary = {}
	for sid in _active_slots.keys():
		var r: Dictionary = _active_slots[sid] as Dictionary
		active_summary[sid] = "%s [%s]" % [str(r.get("item_id", "")), str(r.get("state", ""))]
	return {
		"phase": "PHASE_02",
		"current_dir_code": dir_code,
		"current_anim": _current_anim,
		"current_frame": _current_frame,
		"registered_slots_count": _slots_reg.size(),
		"registered_items_count": _items_db.size(),
		"active_slots": active_summary,
		"hide_helmet": _hide_helmet,
		"weapon_drawn": _weapon_drawn,
		"shield_drawn": _shield_drawn,
		"pooled_equip_sprites": _equip_sprites.size(),
		"cached_textures_count": _texture_cache.size(),
		"missing_assets": _missing_assets.duplicate(),
	}
