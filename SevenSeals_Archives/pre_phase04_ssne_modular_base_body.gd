class_name SSNEModularBaseBody
extends Node3D
## Seven Seals — Phase 01: Modular 16-Direction Layered PNG Base Character Composer
## - Registers all 20 anatomical body components onto 11 seam-free composable Sprite3D layers
## - Loads 16-dir sheets (512x2048 = 4 frames x 16 directions) with NEAREST filter & real directional shadows
## - Exposes exact per-direction, per-frame attachment anchors for Phase 02+ modular equipment
## - Handles missing animations/assets safely and provides structured debug diagnostics

const ART_BIBLE = preload("res://scripts/world/ssne_art_bible.gd")
const DIR_RESOLVER = preload("res://scripts/character/ssne_direction_resolver.gd")

const MANIFEST_PATH: String = "res://data/book1/character_modular/base_body_manifest.json"
const ANCHORS_PATH: String = "res://data/book1/character_modular/hero_anchors_16dir.json"
const DRAW_ORDER_PATH: String = "res://data/book1/character_modular/layer_draw_order_16dir.json"

const SHADOW_CASTER_LAYERS: Dictionary = {
	"torso": true,
	"base_garment": true,
	"leg_l": true,
	"leg_r": true,
	"neck_head": true,
}

var _manifest: Dictionary = {}
var _anchors: Dictionary = {}
var _draw_order: Dictionary = {}
var _component_map: Dictionary = {} # 20 anatomical components -> 11 sprite layer IDs

var _layer_sprites: Dictionary = {} # layer_id -> Sprite3D
var _textures: Dictionary = {}      # anim_name -> { layer_id -> Texture2D }
var _missing_assets: Array[String] = []

var current_dir_idx: int = 0
var current_anim: String = "idle"
var current_frame: int = 0
var _pixel_size: float = 0.0228
var _base_garment_visible: bool = true
var _hair_visible: bool = true
var _external_draw_order_managed: bool = false


func _ready() -> void:
	_load_json_configs()
	_build_layer_stack()
	apply_pose(0, "idle", 0)


func _load_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		_missing_assets.append("MISSING_DATA: " + path)
		return {}
	var txt: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed as Dictionary
	_missing_assets.append("INVALID_JSON: " + path)
	return {}


func _load_json_configs() -> void:
	_manifest = _load_json_file(MANIFEST_PATH)
	_anchors = _load_json_file(ANCHORS_PATH)
	_draw_order = _load_json_file(DRAW_ORDER_PATH)
	_pixel_size = float(_manifest.get("pixel_size", ART_BIBLE.PLAYER_PIXEL_SIZE))
	_component_map = _draw_order.get("body_component_to_layer", {}) as Dictionary

	# Preload declared modular base sheets (idle & walk) safely
	var sheets: Array = _manifest.get("sheets", []) as Array
	for entry in sheets:
		var rec: Dictionary = entry as Dictionary
		var anim_name: String = str(rec.get("animation", "idle"))
		var lid: String = str(rec.get("layer_id", ""))
		var p: String = str(rec.get("path", ""))
		if lid.is_empty() or p.is_empty():
			continue
		if not _textures.has(anim_name):
			_textures[anim_name] = {}
		if ResourceLoader.exists(p):
			_textures[anim_name][lid] = load(p) as Texture2D
		else:
			_missing_assets.append("MISSING_SHEET: " + p)

	# Phase 03: Preload 24-frame locomotion atlases (run, sprint, dodge, roll, backstep, hit_reaction)
	var p3_atlases: Dictionary = _manifest.get("phase03_move_atlases", {}) as Dictionary
	if not p3_atlases.is_empty():
		_textures["phase03_move"] = {}
		for lid_k in p3_atlases.keys():
			var ap: String = str(p3_atlases[lid_k])
			if ResourceLoader.exists(ap):
				_textures["phase03_move"][str(lid_k)] = load(ap) as Texture2D
			else:
				_missing_assets.append("MISSING_ATLAS: " + ap)


func _build_layer_stack() -> void:
	var layer_ids: Array = _draw_order.get("layer_ids", []) as Array
	for lid_v in layer_ids:
		var lid: String = str(lid_v)
		var sp := Sprite3D.new()
		sp.name = "ModLayer_" + lid
		sp.hframes = 4
		sp.vframes = 16
		sp.pixel_size = _pixel_size
		# Foot pivot anchored strictly at y = 0.0 (128px tall, 4px bottom pad -> offset y = +60px)
		sp.centered = true
		sp.offset = Vector2(0.0, 60.0)
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.shaded = true
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if SHADOW_CASTER_LAYERS.has(lid) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)
		_layer_sprites[lid] = sp


func set_component_visible(component_or_layer: String, is_vis: bool) -> void:
	var lid: String = str(_component_map.get(component_or_layer, component_or_layer))
	if lid == "base_garment":
		_base_garment_visible = is_vis
	elif lid == "hair":
		_hair_visible = is_vis
	var sp: Sprite3D = _layer_sprites.get(lid, null) as Sprite3D
	if sp != null:
		sp.visible = is_vis



func get_layer_sprite(lid: String) -> Sprite3D:
	return _layer_sprites.get(lid, null) as Sprite3D


func get_pixel_size() -> float:
	return _pixel_size


func set_external_draw_order_managed(managed: bool) -> void:
	_external_draw_order_managed = managed


func get_registered_components() -> Array:
	return _component_map.keys()



func apply_pose_ex(dir_idx: int, anim_source: String, frame_col: int, target_hframes: int = 4, modulate_col: Color = Color(1, 1, 1, 1)) -> void:
	current_dir_idx = posmod(dir_idx, 16)
	var eff_anim: String = anim_source if _textures.has(anim_source) else "idle"
	var eff_hframes: int = target_hframes if eff_anim == anim_source else 4
	var eff_col: int = clampi(frame_col, 0, eff_hframes - 1) if eff_anim == anim_source else clampi(frame_col, 0, 3)
	current_anim = eff_anim
	current_frame = eff_col

	var anim_tex: Dictionary = _textures.get(eff_anim, {}) as Dictionary
	var dir_code: String = DIR_RESOLVER.dir_to_code(current_dir_idx)
	var order_map: Dictionary = _draw_order.get("order_by_direction", {}) as Dictionary
	var order_list: Array = order_map.get(dir_code, _draw_order.get("layer_ids", [])) as Array

	for idx in range(order_list.size()):
		var lid: String = str(order_list[idx])
		var sp: Sprite3D = _layer_sprites.get(lid, null) as Sprite3D
		if sp == null:
			continue
		var tex: Texture2D = anim_tex.get(lid, null) as Texture2D
		if tex != null:
			if sp.hframes != eff_hframes:
				sp.hframes = eff_hframes
			if sp.texture != tex:
				sp.texture = tex
			sp.frame_coords = Vector2i(eff_col, current_dir_idx)
		if lid == "base_garment":
			sp.visible = _base_garment_visible and (tex != null)
		elif lid == "hair":
			sp.visible = _hair_visible and (tex != null)
		else:
			sp.visible = (tex != null)
		if not _external_draw_order_managed:
			sp.render_priority = idx
			sp.position = Vector3(0.0, 0.0, float(idx) * 0.0018)
		sp.modulate = modulate_col


func apply_pose(dir_idx: int, anim_name: String, frame_idx: int, modulate_col: Color = Color(1, 1, 1, 1)) -> void:
	current_dir_idx = posmod(dir_idx, 16)
	var eff_anim: String = anim_name if _textures.has(anim_name) else "idle"
	current_anim = eff_anim
	current_frame = clampi(frame_idx, 0, 3)

	var anim_tex: Dictionary = _textures.get(eff_anim, {}) as Dictionary
	var dir_code: String = DIR_RESOLVER.dir_to_code(current_dir_idx)
	var order_map: Dictionary = _draw_order.get("order_by_direction", {}) as Dictionary
	var order_list: Array = order_map.get(dir_code, _draw_order.get("layer_ids", [])) as Array

	for idx in range(order_list.size()):
		var lid: String = str(order_list[idx])
		var sp: Sprite3D = _layer_sprites.get(lid, null) as Sprite3D
		if sp == null:
			continue
		var tex: Texture2D = anim_tex.get(lid, null) as Texture2D
		if tex != null:
			if sp.texture != tex:
				sp.texture = tex
			sp.frame_coords = Vector2i(current_frame, current_dir_idx)
		if lid == "base_garment":
			sp.visible = _base_garment_visible and (tex != null)
		elif lid == "hair":
			sp.visible = _hair_visible and (tex != null)
		else:
			sp.visible = (tex != null)
		if not _external_draw_order_managed:
			sp.render_priority = idx
			sp.position = Vector3(0.0, 0.0, float(idx) * 0.0018)
		sp.modulate = modulate_col


func get_anchor_px(anchor_name: String) -> Dictionary:
	var anims: Dictionary = _anchors.get("animations", {}) as Dictionary
	var dir_dict: Dictionary = anims.get(current_anim, {}) as Dictionary
	var dir_code: String = DIR_RESOLVER.dir_to_code(current_dir_idx)
	var frames: Array = dir_dict.get(dir_code, []) as Array
	if frames.is_empty():
		return {"x": 64, "y": 64, "depth": 0.0, "found": false}
	var f_dict: Dictionary = frames[clampi(current_frame, 0, frames.size() - 1)] as Dictionary
	if not f_dict.has(anchor_name):
		return {"x": 64, "y": 64, "depth": 0.0, "found": false}
	var rec: Dictionary = (f_dict[anchor_name] as Dictionary).duplicate()
	rec["found"] = true
	return rec


func get_anchor_local_offset_3d(anchor_name: String) -> Vector3:
	var a: Dictionary = get_anchor_px(anchor_name)
	var dx_px: float = float(a.get("x", 64)) - 64.0
	var dy_px: float = 124.0 - float(a.get("y", 124))
	return Vector3(dx_px * _pixel_size, dy_px * _pixel_size, float(a.get("depth", 0.0)) * 0.01)


func get_debug_report() -> Dictionary:
	return {
		"current_dir_code": DIR_RESOLVER.dir_to_code(current_dir_idx),
		"current_anim": current_anim,
		"current_frame": current_frame,
		"registered_components_count": _component_map.size(),
		"active_layers_count": _layer_sprites.size(),
		"loaded_animations": _textures.keys(),
		"pending_animations": _manifest.get("animations_pending_future_phases", []),
		"missing_assets": _missing_assets.duplicate(),
	}
