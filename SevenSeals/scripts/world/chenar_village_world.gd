extends "res://scripts/world/ssne_3d_region_base.gd"
## Book I — روستای چنار (Chenar Village — Zagros Foothills, ~500 BCE)
## Complete Living 3D Zagros Settlement:
## - Dramatic 3D Zagros karst mountain ridge framing the North/NW horizon
## - 24 High-Detail Volumetric 3D Buildings, Workshops & Landmarks + Animated Waterwheel + Rising Smoke
## - 20 LIVING CHARACTERS (11 Named Story/Artisan Villagers + 9 Ambient Guards, Merchants, Porters & Townsfolk)
##   continuously patrolling, working, and speaking atmospheric Persian ambient lines
## - Interactive Workshop Stations (Drink Qanat Water, Fresh Bread, Forge, Pottery, Coppersmith, Herbalist, Watermill)
## - Wandering 3D Village Animals (Chickens & Shepherd Dog) + Circling Mountain Swallows
## - Live District Indicator + 6-District Quick-Tour Panel + 4-Phase Time-of-Day Controller.

const ARCH3D = preload("res://scripts/world/chenar_3d_arch_builder.gd")
const FX_KIT = preload("res://scripts/world/chenar_visual_fx_kit.gd")
const FLORA_KIT = preload("res://scripts/world/ssne_zagros_flora_kit.gd")
const PERSIAN_CAL = preload("res://scripts/world/ssne_persian_calendar.gd")
const SCROLL_MINIMAP = preload("res://scripts/world/ssne_scroll_minimap.gd")
const TERRAIN_KIT = preload("res://scripts/world/ssne_terrain_zoning_kit.gd")
const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const TERRACE_MASONRY = preload("res://scripts/world/ssne_zagros_terrace_masonry_kit.gd")
const LIVING_DETAILS_KIT = preload("res://scripts/world/ssne_zagros_living_details_kit.gd")
const ATMOSPHERE_POLISH_KIT = preload("res://scripts/world/ssne_zagros_atmosphere_polish_kit.gd")
const VILLAGE_DENSITY_KIT = preload("res://scripts/world/ssne_zagros_village_density_kit.gd")
const VILLAGE_LIFE_KIT = preload("res://scripts/world/ssne_zagros_village_life_kit.gd")
const LANDMARKS_STORY_KIT = preload("res://scripts/world/ssne_zagros_landmarks_and_story_kit.gd")
const ARCH_PRESENTATION_KIT = preload("res://scripts/world/ssne_zagros_arch_presentation_kit.gd")
const GROUND_DETAILS_KIT = preload("res://scripts/world/ssne_zagros_ground_details_kit.gd")
const STYLE_KIT = preload("res://scripts/world/ssne_zagros_style_kit.gd")
const IMMERSION_KIT = preload("res://scripts/world/ssne_zagros_immersion_kit.gd")
const STREETSCAPE_KIT = preload("res://scripts/world/ssne_zagros_streetscape_kit.gd")
const SOUNDSCAPE_KIT = preload("res://scripts/world/ssne_zagros_soundscape_kit.gd")
const LOWPOLY_RIG = preload("res://scripts/character/ssne_lowpoly_humanoid_rig.gd")
const SELF_SCENE: String = "res://scenes/world/chenar_village.tscn"
const PERSIS_SCENE: String = "res://scenes/world/persis_starting_settlement.tscn"
const MASTER_PLAN_V2: String = "res://data/book1/chenar_village/chenar_village_master_plan_v2.json"
const MASTER_PLAN_V1: String = "res://data/book1/chenar_village/chenar_village_master_plan.json"
const TEX_DIR: String = "res://assets/environments/chenar_village/textures/"

const PLAN_CENTER_X: float = 110.0
const PLAN_CENTER_Y: float = 90.0
const SCALE_XY: float = 1.0

## East entrance of Chenar village: gate, approach road and the steps up to the chenar square.
const EAST_GATE_PLAN: Vector2 = Vector2(206.0, 74.0)
const EAST_TERRACE_PLAN: Vector2 = Vector2(120.3, 90.0)
const EAST_TERRACE_RISE: float = 0.72
const EAST_ROAD_POINTS: Array = [
	Vector2(220.0, 74.0), Vector2(210.0, 74.0), Vector2(200.0, 74.0), Vector2(190.0, 74.0),
	Vector2(180.0, 74.0), Vector2(170.0, 74.4), Vector2(160.0, 74.8), Vector2(152.0, 76.2),
	Vector2(145.0, 78.4), Vector2(138.0, 81.0), Vector2(131.0, 84.4), Vector2(125.0, 87.4),
	Vector2(121.0, 89.4),
]

const VILLAGER_SPRITES: Dictionary = {
	"NPC-01": "res://assets/characters/chr_mehrayin_ast_b1_002.png",
	"NPC-02": "res://assets/characters/chr_azarbod_ast_b1_001.png",
	"NPC-03": "res://assets/characters/chr_porter_ast_b1_016.png",
	"NPC-04": "res://assets/characters/chr_water_farmer_ast_b1_011.png",
	"NPC-05": "res://assets/characters/chr_baker_ast_b1_017.png",
	"NPC-06": "res://assets/characters/chr_smith_ast_b1_019.png",
	"NPC-07": "res://assets/characters/chr_potter_ast_b1_018.png",
	"NPC-08": "res://assets/characters/chr_craftsperson_ast_b1_014.png",
	"NPC-09": "res://assets/characters/chr_weaver_ast_b1_020.png",
	"NPC-10": "res://assets/characters/chr_herding_family_ast_b1_021.png",
	"NPC-11": "res://assets/characters/chr_threeshadow_ast_b1_003.png",
}

const AMBIENT_BARKS_FA: Array = [
	"آب قنات امروز پربرکت و خنک است...",
	"نان تازه تنور آماده شد!",
	"کاروان جدیدی از راه شاهی رسیده است.",
	"سنگ بی‌نام بالای تپه دوباره گرم شده...",
	"الوارهای بلوط برای نجاری آماده است.",
	"باد زاگرس بوی انار و هیزم می‌آورد.",
	"آسیاب آبی امروز بی‌وقفه می‌چرخد!",
	"مراقب غریبه‌های دروازه شرقی باشید.",
]

const SOCIAL_PAIRS_FA: Array = [
	["نان تنور امروز عجب عطری دارد!", "آرد تازه آسیاب آبی است، نوش جان!"],
	["شنیدی سنگ بی‌نام دیشب گرم شده بود؟", "آذربد گفته امشب مراقب مظهر قنات باشید..."],
	["کاروان راه شاهی مس و پارچه آورده.", "پس بازار میدان چنار امروز شلوغ می‌شود!"],
	["هوای شب زاگرس امشب خنک‌تر است.", "خوب شد فانوس‌های مسی معابر روشن شدند."],
	["الوارهای بلوط از جنگل غرب رسید؟", "بله، نجار و آهنگر هر دو منتظرش بودند."],
]

const ARTISAN_IDS: Array = ["NPC-03", "NPC-05", "NPC-06", "NPC-07", "NPC-08", "NPC-09"]

const TIME_PHASES: Array = ["dawn", "midday", "afternoon", "night"]
const TIME_LABELS_FA: Dictionary = {
	"dawn": "سپیده‌دم",
	"midday": "نیمروز",
	"afternoon": "عصرگاه",
	"night": "شب‌هنگام",
}

var _plan_data: Dictionary = {}
var _zone_world_pos: Dictionary = {}
var _building_info: Dictionary = {}
var _tex_cache: Dictionary = {}
var _villager_agents: Array = []
var _animal_agents: Array = []
var _water_materials: Array = []
var _qanat_kerb_mat: StandardMaterial3D = null
var _animated_wheels: Array = []
var _smoke_puffs: Array = []
var _birds: Array = []
var _phase_index: int = 2
var _phase_btn: Button = null
var _season_btn: Button = null
var _calendar = null
var _scroll_minimap: Control = null
var _game_clock_minutes: float = 1005.0
var _current_district_fa: String = "میدان چنار کهن"
var _last_minimap_ppos: Vector3 = Vector3.ZERO
var _cached_player_yaw: float = 0.0
var _terrain_box: MeshInstance3D = null
var _weather_btn: Button = null
var _zoning_btn: Button = null
var _zoning_legend_panel: PanelContainer = null
var _weather_fx: CPUParticles3D = null
var _weather_idx: int = 0

var _sky_fill: DirectionalLight3D = null
var _night_fixtures: Array = []
var _night_factor: float = 0.0
var _target_night_factor: float = 0.0
var _fireflies_fx: CPUParticles3D = null
var _sunbeams: Array = []
var _hero_lantern: Dictionary = {}
var _char_shader_mats: Array = []
var _water_ripples: Array = []
var _harvest_cooldowns: Dictionary = {}
var _harvest_nodes: Dictionary = {}
var _mist_mats: Array = []
var _starfield: MultiMeshInstance3D = null
var _dust_motes_fx: CPUParticles3D = null
var _grass_shader_mats: Array = []
var _vignette_mat: ShaderMaterial = null
var _cinematic_focus_t: float = 0.0
var _cinematic_focus_timer: float = 0.0
var _cinematic_origin_pos: Vector3 = Vector3.ZERO
var _cullable_particles: Array = []
var _perf_tick: float = 0.0
var _light_budget_tick: float = 0.0
var _active_omni_set: Dictionary = {}
var _last_district_name: String = ""
var _district_lbl: Label = null
var _tour_panel: PanelContainer = null
var _sun_light: DirectionalLight3D = null
var _world_env: WorldEnvironment = null
var _player_dust: CPUParticles3D = null
var _last_player_pos: Vector3 = Vector3.ZERO


func _get_region_config() -> Dictionary:
	return {
		"region_key": "persis",
		"scene_path": SELF_SCENE,
		"title_fa": "روستای چنار — دامنه‌های زاگرس (۵۰۰ پ.م)",
		"lore_fa": "آبادی سه‌بعدی زنده چنار در پای کوهستان زاگرس: ۲۴ بنا و کارگاه یکتا، ۲۰ شخصیت زنده، ایستگاه‌های تعامل کارگاه‌ها، رشته‌کوه زاگرس و چرخه شبانه‌روز.",
		"music": "persis",
		"ambient": "settlement",
		"spawn_pos": Vector3(0.0, TERRACE_TERRAIN.get_height(0.0, 10.6) + 0.15, 10.6),
		"cam_bounds_x": Vector2(-108.0, 108.0),
		"cam_bounds_z": Vector2(-88.0, 88.0),
	}


func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	var wx: float = (px - PLAN_CENTER_X) * SCALE_XY
	var wz: float = -(py - PLAN_CENTER_Y) * SCALE_XY
	return Vector3(wx, TERRACE_TERRAIN.get_height(wx, wz) + y_out, wz)


func _load_tex_safe(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex == null:
		var abs_path: String = ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_tex_cache[res_path] = tex
	return tex


func _load_plan_json() -> Dictionary:
	for p in [MASTER_PLAN_V2, MASTER_PLAN_V1]:
		if FileAccess.file_exists(p):
			var txt: String = FileAccess.get_file_as_string(p)
			var parsed: Variant = JSON.parse_string(txt)
			if typeof(parsed) == TYPE_DICTIONARY:
				var d: Dictionary = parsed as Dictionary
				if d.has("villagers_daily_routines") or p == MASTER_PLAN_V1:
					return d
	return {}


func _make_tiled_material(tex_file: String, uv_scale: Vector2, roughness: float = 0.92, is_water: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var tex := _load_tex_safe(TEX_DIR + tex_file)
	if tex != null:
		mat.albedo_texture = tex
	else:
		mat.albedo_color = Color(0.22, 0.56, 0.68) if is_water else Color(0.66, 0.56, 0.42)
	mat.uv1_scale = Vector3(uv_scale.x, uv_scale.y, 1.0)
	mat.roughness = roughness
	mat.metallic = 0.08 if is_water else 0.0
	if is_water:
		mat.albedo_color = Color(0.84, 0.96, 1.0, 0.92)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_water_materials.append(mat)
	return mat


func _add_textured_plane(pos: Vector3, size: Vector2, mat: Material, y_layer: float, yaw_deg: float = 0.0, subdiv: Vector2i = Vector2i.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	if subdiv.x > 0:
		pm.subdivide_width = subdiv.x
	if subdiv.y > 0:
		pm.subdivide_depth = subdiv.y
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(pos.x, y_layer, pos.z)
	mi.rotation_degrees.y = yaw_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root.add_child(mi)
	return mi


func _get_qanat_kerb_mat() -> StandardMaterial3D:
	if _qanat_kerb_mat == null:
		_qanat_kerb_mat = StandardMaterial3D.new()
		_qanat_kerb_mat.albedo_color = Color(0.72, 0.65, 0.53)
		_qanat_kerb_mat.roughness = 0.86
	return _qanat_kerb_mat


func _add_ribbon_path(points: Array, width_m: float, mat: Material, y_layer: float, add_stone_banks: bool = false, is_water_subdiv: bool = false) -> void:
	if points.size() < 2:
		return
	var w_world: float = width_m * SCALE_XY
	var step_len: float = 1.4 if is_water_subdiv else 3.2
	# Break every segment into short pieces, so the ribbon follows the terraced terrain instead of
	# cutting straight through a slope or floating over a stair cut.
	for i in range(points.size() - 1):
		var p0: Array = points[i]
		var p1: Array = points[i + 1]
		var x0: float = float(p0[0])
		var y0: float = float(p0[1])
		var x1: float = float(p1[0])
		var y1: float = float(p1[1])
		var span: float = Vector2(x1 - x0, y1 - y0).length()
		if span < 0.2:
			continue
		var pieces: int = maxi(1, int(ceil(span / step_len)))
		var prev_water_y: float = -9999.0
		var prev_water_mid: Vector3 = Vector3.ZERO
		for k in range(pieces):
			var t0: float = float(k) / float(pieces)
			var t1: float = float(k + 1) / float(pieces)
			var a := _plan_to_world(lerpf(x0, x1, t0), lerpf(y0, y1, t0), 0.0)
			var b := _plan_to_world(lerpf(x0, x1, t1), lerpf(y0, y1, t1), 0.0)
			var mid := _plan_to_world(lerpf(x0, x1, (t0 + t1) * 0.5), lerpf(y0, y1, (t0 + t1) * 0.5), 0.0)
			var diff := b - a
			var flat_len: float = Vector2(diff.x, diff.z).length()
			if flat_len < 0.05:
				continue
			# Water runs into a terrace wall opening (culvert) instead of stretching over the drop.
			if is_water_subdiv and absf(diff.y) > 1.15:
				prev_water_y = -9999.0
				continue
			var yaw: float = rad_to_deg(atan2(diff.x, diff.z))
			var sub := Vector2i(4, maxi(2, int(flat_len * 1.2))) if is_water_subdiv else Vector2i.ZERO
			if is_water_subdiv:
				# Sunken stone-lined channel: gravel bed, low dressed kerbs and clear water between them.
				var wdir := Vector3(diff.x, 0.0, diff.z).normalized()
				var wperp := Vector3(-wdir.z, 0.0, wdir.x)
				# Small dressed-stone weir at each terrace step, so the channel never breaks into loose basins.
				var cur_water_y: float = mid.y + y_layer
				if prev_water_y > -9000.0 and absf(cur_water_y - prev_water_y) > 0.18:
					var step_mid: Vector3 = (prev_water_mid + mid) * 0.5
					var step_h: float = absf(cur_water_y - prev_water_y) + 0.26
					var riser := SSNE3DArchKit.add_box(_world_root, Vector3(step_mid.x, (prev_water_y + cur_water_y) * 0.5 - 0.04, step_mid.z), Vector3(w_world + 0.52, step_h, 0.30), "carved_limestone", false, yaw)
					riser.material_override = _get_qanat_kerb_mat()
				prev_water_y = cur_water_y
				prev_water_mid = mid
				SSNE3DArchKit.add_box(_world_root, mid + Vector3(0.0, y_layer - 0.10, 0.0), Vector3(w_world + 0.30, 0.16, flat_len + 0.12), "gravel_path", false, yaw)
				for side_w: float in [-1.0, 1.0]:
					var kbody := SSNE3DArchKit.add_box(_world_root, mid + wperp * (side_w * (w_world * 0.5 + 0.11)) + Vector3(0.0, y_layer - 0.02, 0.0), Vector3(0.22, 0.20, flat_len + 0.12), "carved_limestone", false, yaw)
					kbody.material_override = _get_qanat_kerb_mat()
					var kcap := SSNE3DArchKit.add_box(_world_root, mid + wperp * (side_w * (w_world * 0.5 + 0.11)) + Vector3(0.0, y_layer + 0.095, 0.0), Vector3(0.30, 0.06, flat_len + 0.14), "carved_limestone", false, yaw)
					kcap.material_override = _get_qanat_kerb_mat()
			_add_textured_plane(mid, Vector2(w_world, flat_len + 0.10), mat, mid.y + y_layer, yaw, sub)
			if add_stone_banks:
				var flat_dir := Vector3(diff.x, 0.0, diff.z).normalized()
				var perp := Vector3(-flat_dir.z, 0.0, flat_dir.x) * (w_world * 0.54)
				for side: float in [-1.0, 1.0]:
					SSNE3DArchKit.add_box(_world_root, mid + perp * side + Vector3(0.0, 0.14, 0.0), Vector3(0.30, 0.28, flat_len + 0.12), "carved_limestone", false, yaw)


func _build_region_geometry() -> void:
	_plan_data = _load_plan_json()

	# 1. Stage 1: 3D Terraced Zagros Heightmap Terrain (6 Elevation Tiers + Walkable Trimesh Collider)
	_terrain_box = TERRACE_TERRAIN.build_terraced_terrain(_world_root, null)

	# 1b. Natural 3-Layer Eroded Zagros Mountain Range & Foothills
	TERRACE_TERRAIN.build_natural_zagros_mountains(_world_root, _calendar.day_of_year if _calendar != null else 196)
	TERRACE_MASONRY.build_terrace_masonry(_world_root)

	# 2. Animated Water Material & Ground Accent Stones (All 8 ground zones & roads are now seamlessly blended by TERRAIN_KIT!)
	var water_mat := FX_KIT.make_stylized_water_material(false, 0.44)
	_water_materials.append(water_mat)

	SSNE3DArchKit.add_ground_wear_stones(_world_root, _plan_to_world(110.0, 90.0), 22, Vector2(15.0, 12.0), "carved_limestone", 307)
	SSNE3DArchKit.add_ground_wear_stones(_world_root, _plan_to_world(144.0, 92.0), 16, Vector2(11.0, 6.0), "gravel_path", 419)
	SSNE3DArchKit.build_garden_terrace(_world_root, _plan_to_world(112.0, 52.0), Vector2(9.5, 4.6))

	# 4. Water Systems with Dressed Stone Embankments
	var ws: Dictionary = _plan_data.get("water_systems", {})
	# Continuous terrain-conforming river + dense terraced infill houses & sabats (Fix Package 2)
	VILLAGE_DENSITY_KIT.build_village_density(_world_root, _rng)
	if ws.has("mill_race_canal"):
		_add_ribbon_path(ws["mill_race_canal"].get("points", []), 2.2, water_mat, ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false, true)
	var q_obj: Dictionary = ws.get("qanat_surface_channel", ws.get("qanat_channel", {}))
	if not q_obj.is_empty():
		# Clear turquoise channel water, so the stream reads as water, not dark paving.
		var qanat_mat := FX_KIT.make_stylized_water_material(false, 0.62)
		qanat_mat.set_shader_parameter("deep_color", Color(0.02, 0.20, 0.28, 0.985))
		qanat_mat.set_shader_parameter("shallow_color", Color(0.04, 0.32, 0.38, 0.975))
		qanat_mat.set_shader_parameter("foam_color", Color(0.76, 0.88, 0.90, 0.97))
		qanat_mat.set_shader_parameter("foam_width", 0.14)
		qanat_mat.set_shader_parameter("roughness_val", 0.30)
		qanat_mat.set_shader_parameter("fresnel_mix", 0.16)
		qanat_mat.set_shader_parameter("foam_mix", 0.55)
		_water_materials.append(qanat_mat)
		# The qanat feeds the raised pool of the chenar square; skip the stretch inside the pool,
		# so the ribbon never shows as a stray plane across the pool or the paving around it.
		var q_points: Array = q_obj.get("points", [])
		var q_run: Array = []
		var pool_c := Vector2(110.0, 90.0)
		for qi in range(q_points.size() - 1):
			var qa := Vector2(float(q_points[qi][0]), float(q_points[qi][1]))
			var qb := Vector2(float(q_points[qi + 1][0]), float(q_points[qi + 1][1]))
			var qab: Vector2 = qb - qa
			var qt: float = clampf((pool_c - qa).dot(qab) / maxf(0.0001, qab.length_squared()), 0.0, 1.0)
			if (qa + qab * qt).distance_to(pool_c) < 7.8:
				if q_run.size() >= 2:
					_add_ribbon_path(q_run, 1.8, qanat_mat, ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false, true)
				q_run = []
				continue
			if q_run.is_empty():
				q_run.append([qa.x, qa.y])
			q_run.append([qb.x, qb.y])
		if q_run.size() >= 2:
			_add_ribbon_path(q_run, 1.8, qanat_mat, ART_BIBLE.GROUND_LAYER_MOSAIC_Y, false, true)

	# 5. All 24 High-Detail Volumetric 3D Buildings, Workshops & Landmarks
	var buildings: Array = _plan_data.get("buildings_and_zones", [])
	for b_var in buildings:
		var b: Dictionary = b_var
		var bid: String = str(b.get("id", ""))
		var name_fa: String = str(b.get("name_fa", bid))
		var wpos := _plan_to_world(float(b.get("x", 92.0)), float(b.get("y", 78.0)), 0.0)
		_zone_world_pos[bid] = wpos
		_building_info[bid] = b

		ARCH3D.build_structure(_world_root, bid, wpos, name_fa, _fire_lights, _embers, _animated_wheels, _smoke_puffs, _water_materials, _night_fixtures)
		if bid == "L01":
			SSNE3DArchKit.build_contextual_beacon(_world_root, wpos + Vector3(0.0, 0.05, 3.4), ART_BIBLE.COL_PUZZLE_STATE, 1.05)

	_zone_world_pos["AGR-WHEAT"] = _plan_to_world(132.0, 24.0)
	_zone_world_pos["AGR-ORCHARD"] = _plan_to_world(112.0, 52.0)
	_zone_world_pos["AGR-PASTURE"] = _plan_to_world(188.0, 44.0)
	_zone_world_pos["FOREST"] = _plan_to_world(34.0, 152.0)

	# 5b. Bake & Apply 8-Zone Master-Plan Splatmap + Seasonal/Weather Terrain Material
	if _terrain_box != null:
		var mp_mat: ShaderMaterial = TERRAIN_KIT.build_masterplan_terrain_material(_plan_data, _zone_world_pos)
		_terrain_box.material_override = mp_mat

	# 6. Bridges from Exact Master Plan JSON Coordinates
	var bridges: Array = _plan_data.get("bridges", [])
	for br_var in bridges:
		var br: Dictionary = br_var
		var bpos := _plan_to_world(float(br.get("x", 39.0)), float(br.get("y", 86.0)), 0.0)
		var bang: float = float(br.get("angle", 0.0))
		if str(br.get("material", "")) == "limestone_arch" or str(br.get("id", "")) in ["BR-01", "BR-02"]:
			ARCH3D.build_stone_bridge(_world_root, bpos, bang)
		else:
			ARCH3D.build_wood_bridge(_world_root, bpos, bang)

	# 6b. East gate, paved approach road and the arrival steps onto the chenar square
	_build_east_gate_and_approach()

	# 6c. North stair axis dressing (lanterns, banners, jars on the new landings)
	_build_north_stair_decor()

	# 7. Terraced Retaining Walls, Street Lanterns, Bazaar Carpets, Banners, Well & Wheat Sheaves
	# Legacy v2 retaining walls removed (replaced by TERRACE_MASONRY v3)
	for amp in [
		[Vector2(85.6, 71.2), 18.0, 1.15],
		[Vector2(98.4, 71.4), -26.0, 1.12],
		[Vector2(86.2, 83.2), 42.0, 1.08],
		[Vector2(97.8, 83.0), -14.0, 1.10],
		[Vector2(104.2, 74.5), 115.0, 1.05],
		[Vector2(79.5, 74.0), -64.0, 1.05],
		[Vector2(122.0, 77.5), 32.0, 1.12],
		[Vector2(47.2, 85.0), -48.0, 1.08],
	]:
		ARCH3D.build_amphora_cluster(_world_root, _plan_to_world((amp[0] as Vector2).x, (amp[0] as Vector2).y), float(amp[1]), float(amp[2]))

	for lp in [Vector2(102, 96), Vector2(118, 96), Vector2(102, 84), Vector2(118, 84), Vector2(134, 88), Vector2(154, 88), Vector2(72, 90), Vector2(52, 90), Vector2(110, 76), Vector2(109.0, 115.0)]:
		ARCH3D.build_street_lantern(_world_root, _plan_to_world(lp.x, lp.y), _night_fixtures)
	_fireflies_fx = FX_KIT.add_night_fireflies(_world_root, _plan_to_world(110.0, 90.0, 1.4))
	FX_KIT.add_valley_mist_layers(_world_root, _mist_mats)
	_starfield = FX_KIT.add_night_starfield(_world_root, _rng)
	_dust_motes_fx = FX_KIT.add_sunlit_dust_motes(_world_root, _plan_to_world(110.0, 90.0, 2.8))
	for sb_spec in [
		[Vector2(92.0, 78.0), 1.8, 5.4, 18.0],
		[Vector2(102.0, 134.0), 1.6, 4.6, 17.0],
		[Vector2(42.0, 86.0), 1.5, 4.2, 16.0],
		[Vector2(156.0, 84.0), 1.8, 5.0, 18.0],
		[Vector2(88.0, 62.0), 1.4, 3.8, 15.0],
		[Vector2(112.0, 24.0), 2.0, 5.8, 17.0],
	]:
		FX_KIT.add_volumetric_sunbeam(_world_root, _plan_to_world((sb_spec[0] as Vector2).x, (sb_spec[0] as Vector2).y), float(sb_spec[1]), float(sb_spec[2]), float(sb_spec[3]), _sunbeams)

	ARCH3D.build_bazaar_carpet_display(_world_root, _plan_to_world(118.0, 86.0), -18.0)
	ARCH3D.build_bazaar_carpet_display(_world_root, _plan_to_world(102.0, 86.0), 14.0)
	ARCH3D.build_royal_banner_post(_world_root, _plan_to_world(134.0, 86.0), true)
	ARCH3D.build_royal_banner_post(_world_root, _plan_to_world(134.0, 96.0), false)
	ARCH3D.build_royal_banner_post(_world_root, _plan_to_world(104.0, 96.0), true)
	SSNE3DArchKit.build_stone_well(_world_root, _plan_to_world(122.0, 96.0))

	for ws_pt in [Vector2(124.0, 28.0), Vector2(138.0, 22.0), Vector2(146.0, 30.0)]:
		ARCH3D.build_wheat_sheaves_cluster(_world_root, _plan_to_world(ws_pt.x, ws_pt.y))

	for reed_pt in [Vector2(62.0, 112.0), Vector2(58.0, 78.0), Vector2(64.0, 46.0), Vector2(74.0, 24.0)]:
		ARCH3D.build_river_reeds(_world_root, _plan_to_world(reed_pt.x, reed_pt.y))

	# Stage 4 Hydro-Architecture: Glossy Wet Riverbank Stones, Stepping-Stone Ford & Pool Ripples
	for wr_pt in [Vector2(62.0, 134.0), Vector2(64.0, 104.0), Vector2(56.0, 74.0), Vector2(64.0, 48.0), Vector2(74.0, 24.0), Vector2(82.0, 10.0)]:
		ARCH3D.build_wet_riverbank_cluster(_world_root, _plan_to_world(wr_pt.x, wr_pt.y), _rng)
	ARCH3D.build_river_stepping_stones(_world_root, _plan_to_world(68.0, 36.0), -28.0)
	FX_KIT.add_water_ripple_ring(_world_root, _plan_to_world(110.0, 90.0, 1.18), 3.3, _water_ripples)
	FX_KIT.add_water_ripple_ring(_world_root, _plan_to_world(72.0, 110.0, 0.10), 2.4, _water_ripples)

	SSNE3DArchKit.build_caravan_cart(_world_root, _plan_to_world(126.0, 34.0), 16.0, false)
	SSNE3DArchKit.build_caravan_cart(_world_root, _plan_to_world(76.0, 90.0), -22.0, false)
	SSNE3DArchKit.build_caravan_cart(_world_root, _plan_to_world(156.0, 86.0), 8.0, false)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, _plan_to_world(116.0, 84.0), 18.0)
	SSNE3DArchKit.build_crate_amphora_cluster(_world_root, _plan_to_world(102.0, 94.0), -14.0)

	# 8. True 3D Native Zagros Nature, Circling Birds & Village Animals
	_populate_zagros_nature_3d()
	_populate_multimesh_vegetation()
	_spawn_circling_birds()
	_spawn_village_animals()
	add_perimeter_walls(112.0, 92.0)


## East approach: gatehouse on the map edge, stone road to the square, and steps up to the tree.
func _build_east_gate_and_approach() -> void:
	var road_mat := _make_tiled_material("tex_zagros_packed_road.png", Vector2(2.0, 6.0))
	var ribbon: Array = []
	for p_var in EAST_ROAD_POINTS:
		var p: Vector2 = p_var as Vector2
		ribbon.append([p.x, p.y])
	_add_ribbon_path(ribbon, 5.2, road_mat, 0.04, true)

	# Gatehouse: the model already opens along X, so the road runs straight through it.
	var gate_holder := Node3D.new()
	gate_holder.name = "EastGatehouse"
	gate_holder.position = _plan_to_world(EAST_GATE_PLAN.x, EAST_GATE_PLAN.y)
	_world_root.add_child(gate_holder)
	SSNE3DArchKit.build_east_gatehouse(gate_holder, _world_root, Vector3.ZERO, _fire_lights, _embers)

	# Low kerb walls on both sides of the gate close the village edge, so the gate reads as a doorway.
	for side: float in [-1.0, 1.0]:
		var wall_pos := _plan_to_world(EAST_GATE_PLAN.x, EAST_GATE_PLAN.y + side * 9.2)
		SSNE3DArchKit.add_box(_world_root, wall_pos + Vector3(0.0, 0.62, 0.0), Vector3(8.4, 1.24, 0.85), "carved_limestone", true)
		SSNE3DArchKit.add_box(_world_root, wall_pos + Vector3(0.0, 1.32, 0.0), Vector3(8.6, 0.16, 1.0), "limestone_plaza", false)

	# Raised stone terrace on the east rim of the square, with wide steps down to the road.
	var rise: float = EAST_TERRACE_RISE
	var terrace_pos := _plan_to_world(EAST_TERRACE_PLAN.x, EAST_TERRACE_PLAN.y)
	SSNE3DArchKit.add_box(_world_root, terrace_pos + Vector3(0.0, rise * 0.5, 0.0), Vector3(5.4, rise, 13.0), "limestone_plaza", true)

	var step_count: int = 5
	var step_run: float = 0.46
	var step_h: float = rise / float(step_count)
	var edge_plan_x: float = EAST_TERRACE_PLAN.x + 2.7
	for i in range(step_count):
		var step_center_x: float = edge_plan_x + step_run * (float(i) + 0.5)
		var step_pos := _plan_to_world(step_center_x, EAST_TERRACE_PLAN.y)
		var step_top: float = rise - step_h * float(i)
		SSNE3DArchKit.add_box(_world_root, step_pos + Vector3(0.0, step_top - step_h * 0.5, 0.0), Vector3(step_run + 0.06, step_h, 13.0), "carved_limestone", false)

	# One smooth ramp collider over the steps, so the player never catches on a step edge.
	# It starts 1.8 m before the first step and 0.35 m under the road, so its lip is already below ground.
	var foot := _plan_to_world(edge_plan_x + step_run * float(step_count) + 1.8, EAST_TERRACE_PLAN.y) + Vector3(0.0, -0.35, 0.0)
	var head := _plan_to_world(edge_plan_x, EAST_TERRACE_PLAN.y) + Vector3(0.0, rise, 0.0)
	_add_stair_ramp(foot, head, 13.0)

	# Two stone lamps and a banner post mark the gate from a distance.
	ARCH3D.build_street_lantern(_world_root, _plan_to_world(EAST_GATE_PLAN.x + 6.0, EAST_GATE_PLAN.y - 5.2), _night_fixtures)
	ARCH3D.build_street_lantern(_world_root, _plan_to_world(EAST_GATE_PLAN.x + 6.0, EAST_GATE_PLAN.y + 5.2), _night_fixtures)
	ARCH3D.build_royal_banner_post(_world_root, _plan_to_world(EAST_GATE_PLAN.x - 5.0, EAST_GATE_PLAN.y - 4.6), true)


## North stair axis dressing: copper lanterns on each landing, banners at the stair foot, clay jars on the way.
func _build_north_stair_decor() -> void:
	for lp in [
		Vector2(109.0, 99.4), Vector2(115.0, 99.4),
		Vector2(109.0, 119.6), Vector2(116.6, 119.8),
		Vector2(110.6, 130.2), Vector2(117.9, 131.4),
		Vector2(112.6, 146.4), Vector2(123.0, 146.6),
		Vector2(117.0, 158.8), Vector2(125.0, 158.8),
	]:
		ARCH3D.build_street_lantern(_world_root, _plan_to_world(lp.x, lp.y), _night_fixtures)
	ARCH3D.build_royal_banner_post(_world_root, _plan_to_world(108.0, 103.6), true)
	ARCH3D.build_royal_banner_post(_world_root, _plan_to_world(116.0, 103.6), false)
	ARCH3D.build_amphora_cluster(_world_root, _plan_to_world(115.4, 112.4), 24.0, 1.05)
	ARCH3D.build_amphora_cluster(_world_root, _plan_to_world(111.6, 135.6), -32.0, 1.0)
	ARCH3D.build_amphora_cluster(_world_root, _plan_to_world(121.7, 148.0), 12.0, 1.05)


## True when a plan point is within `margin` of a road from the master plan (e.g. the east approach road).
func _is_near_plan_road(px: float, py: float, road_id: String, margin: float) -> bool:
	for r_var in _plan_data.get("roads_and_alleys", []):
		var r: Dictionary = r_var as Dictionary
		if str(r.get("id", "")) != road_id:
			continue
		var pts: Array = r.get("points", [])
		var half: float = float(r.get("width_m", 3.0)) * 0.5 + margin
		var p := Vector2(px, py)
		for i in range(pts.size() - 1):
			var a := Vector2(float(pts[i][0]), float(pts[i][1]))
			var b := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var ab: Vector2 = b - a
			var t: float = clampf((p - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
			if p.distance_to(a + ab * t) < half:
				return true
	return false


## True when a plan point lies on or beside the north stair corridor (walkable, kept free of trees).
func _on_north_stair_corridor(px: float, py: float, margin: float = 2.0) -> bool:
	if py < 95.5 or py > 162.5:
		return false
	var ax: Vector3 = TERRACE_TERRAIN.north_stair_axis_at(py)
	return absf(px - ax.x) < ax.z * 0.5 + margin


## Inclined collider that lets a CharacterBody3D walk up a stair flight.
func _add_stair_ramp(bottom: Vector3, top: Vector3, width: float) -> void:
	var flat := Vector3(top.x - bottom.x, 0.0, top.z - bottom.z)
	var run: float = flat.length()
	if run < 0.2:
		return
	var rise: float = top.y - bottom.y
	var body := StaticBody3D.new()
	body.name = "StairRamp"
	var shape := CollisionShape3D.new()
	# A flat triangle ramp is more reliable than a rotated box, so the collider is built from two triangles.
	var across := Vector3(0.0, 0.0, width * 0.5)
	var b0: Vector3 = bottom - across + Vector3(0.0, -0.25, 0.0)
	var b1: Vector3 = bottom + across + Vector3(0.0, -0.25, 0.0)
	var t0: Vector3 = top - across
	var t1: Vector3 = top + across
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [b0, b1, t1, b0, t1, t0]:
		st.add_vertex(v)
	var ramp_mesh: ArrayMesh = st.commit()
	shape.shape = ramp_mesh.create_trimesh_shape()
	body.add_child(shape)
	_world_root.add_child(body)


func _populate_zagros_nature_3d() -> void:
	# Prewarm all 10 native Zagros species x 3 constant-silhouette LOD tiers (30 cached meshes)
	if _calendar == null:
		_calendar = PERSIAN_CAL.new()
	FLORA_KIT.prewarm_all()
	FLORA_KIT.apply_day_of_year(_calendar.day_of_year)
	TERRAIN_KIT.apply_day_of_year(_calendar.day_of_year)
	TERRACE_TERRAIN.apply_day_of_year(_calendar.day_of_year)
	GROUND_DETAILS_KIT.apply_day_of_year(_calendar.day_of_year)
	STYLE_KIT.apply_day_of_year(_calendar.day_of_year)
	IMMERSION_KIT.apply_day_of_year(_calendar.day_of_year)
	STREETSCAPE_KIT.apply_day_of_year(_calendar.day_of_year)
	SOUNDSCAPE_KIT.apply_day_of_year(_calendar.day_of_year)

	var placed_trees: Array[Vector3] = []
	var placed_shrubs: Array[Vector3] = []

	# 1) Curated Landmark Trees (authentic Persian Zagros ecological placement)
	var landmark_trees: Array = [
		# Ancient Chenar trees near riverbanks, plaza approaches & moist hollows
		["chenar", Vector2(38, 76), 1.12], ["chenar", Vector2(54, 42), 1.08],
		["chenar", Vector2(70, 26), 1.15], ["chenar", Vector2(88, 18), 1.10],
		["chenar", Vector2(68, 96), 1.06], ["chenar", Vector2(124, 98), 1.04],
		# Sacred Persian Cypress along formal entrances & caravanserai edges
		["sarv", Vector2(96, 134), 1.08], ["sarv", Vector2(114, 134), 1.12],
		["sarv", Vector2(76, 86), 1.04], ["sarv", Vector2(108, 86), 1.06],
		["sarv", Vector2(142, 86), 1.10], ["sarv", Vector2(142, 68), 1.05],
		# Ancient Pomegranate orchard trees near central gardens
		["anar", Vector2(86, 44), 1.05], ["anar", Vector2(98, 42), 1.10],
		["anar", Vector2(92, 52), 0.98], ["anar", Vector2(104, 48), 1.06],
		["anar", Vector2(76, 36), 1.02],
	]
	for lt in landmark_trees:
		var sp: String = str(lt[0])
		var pt: Vector2 = lt[1] as Vector2
		var wpos: Vector3 = _plan_to_world(pt.x, pt.y)
		FLORA_KIT.spawn_tree(_world_root, sp, wpos, float(lt[2]) * _rng.randf_range(0.94, 1.08))
		placed_trees.append(wpos)

	# 2) Ecological Random Scatter across the full Chenar Valley & Zagros Foothills
	var tree_target: int = 84
	var tree_attempts: int = 0
	while placed_trees.size() < tree_target and tree_attempts < 520:
		tree_attempts += 1
		var px: float = _rng.randf_range(12.0, 208.0)
		var py: float = _rng.randf_range(12.0, 168.0)
		var wpos: Vector3 = _plan_to_world(px, py)
		if not _is_flora_spot_valid(px, py, wpos, 6.4, placed_trees, 6.2):
			continue
		var sp: String = _pick_ecological_tree_species(px, py)
		var sc: float = _rng.randf_range(0.86, 1.24)
		FLORA_KIT.spawn_tree(_world_root, sp, wpos, sc)
		placed_trees.append(wpos)

	# 3) Ecological Random Scatter for all 5 Native Zagros Shrubs (~118 bushes with 3-tier LOD)
	var shrub_target: int = 156
	var shrub_attempts: int = 0
	while placed_shrubs.size() < shrub_target and shrub_attempts < 950:
		shrub_attempts += 1
		var px: float = _rng.randf_range(10.0, 208.0)
		var py: float = _rng.randf_range(10.0, 168.0)
		var wpos: Vector3 = _plan_to_world(px, py)
		if not _is_flora_spot_valid(px, py, wpos, 4.6, placed_shrubs, 2.5):
			continue
		var too_close_trunk: bool = false
		for tp in placed_trees:
			if Vector2(wpos.x - tp.x, wpos.z - tp.z).length() < 1.65:
				too_close_trunk = true
				break
		if too_close_trunk:
			continue
		var sh_sp: String = _pick_ecological_shrub_species(px, py)
		var sh_sc: float = _rng.randf_range(0.82, 1.28)
		FLORA_KIT.spawn_shrub(_world_root, sh_sp, wpos, sh_sc)
		placed_shrubs.append(wpos)

	# 4) Zagros Karst Boulders + 46 Scattered 3-Tier LOD Limestone Outcrops
	for rock in [Vector2(86, 138), Vector2(118, 138), Vector2(64, 128), Vector2(26, 62), Vector2(52, 22), Vector2(138, 20), Vector2(160, 96)]:
		SSNE3DArchKit.build_zagros_boulder(_world_root, _plan_to_world(rock.x, rock.y), _rng.randf_range(1.55, 2.25))
	var placed_rocks: Array[Vector3] = []
	var r_attempts: int = 0
	while placed_rocks.size() < 46 and r_attempts < 420:
		r_attempts += 1
		var rpx: float = _rng.randf_range(12.0, 174.0)
		var rpy: float = _rng.randf_range(12.0, 146.0)
		var rwpos: Vector3 = _plan_to_world(rpx, rpy)
		if not _is_flora_spot_valid(rpx, rpy, rwpos, 5.0, placed_rocks, 4.2):
			continue
		FLORA_KIT.spawn_limestone_outcrop(_world_root, rwpos, _rng.randf_range(0.72, 1.45))
		placed_rocks.append(rwpos)

	# (Stele braziers removed to prevent _night_fixtures Object/Dictionary mismatch)


func _is_flora_spot_valid(px: float, py: float, wpos: Vector3, bldg_dist: float, existing: Array[Vector3], min_spacing: float) -> bool:
	if not _is_clear_of_buildings(wpos, bldg_dist):
		return false
	# Keep central cobble plaza (92, 78) & Caravanserai courtyard (156, 84) open
	if Vector2(px - 110.0, py - 90.0).length() < 18.0:
		return false
	if Vector2(px - 144.0, py - 92.0).length() < 17.0:
		return false
	# Keep the east approach road (gate -> square) and the north stair axis clear of trees, shrubs and rocks
	if _is_near_plan_road(px, py, "RD-01", 1.6):
		return false
	if _on_north_stair_corridor(px, py, 2.2):
		return false
	if px > 130.4 and px < 138.0 and py > 128.6 and py < 152.6:
		return false
	if px > 168.8 and px < 177.2 and py > 123.6 and py < 147.6:
		return false
	# Keep main East-West village road corridor clear (around py=86..94)
	if absf(py - 90.0) < 5.0 and px > 32.0 and px < 192.0:
		return false
	# Keep winding river channel clear
	var river_x: float = TERRACE_TERRAIN.get_river_plan_x(py)
	if absf(px - river_x) < 4.8 and py > 16.0 and py < 122.0:
		return false
	for ep in existing:
		if Vector2(wpos.x - ep.x, wpos.z - ep.z).length() < min_spacing:
			return false
	return true


func _pick_ecological_tree_species(px: float, py: float) -> String:
	var r: float = _rng.randf()
	if px < 64.0 and py < 102.0:
		return "chenar" if r < 0.52 else ("baloot" if r < 0.80 else "anar")
	if px >= 74.0 and px <= 118.0 and py >= 30.0 and py <= 60.0:
		return "anar" if r < 0.55 else ("chenar" if r < 0.82 else "sarv")
	if py > 112.0 or px < 28.0 or px > 152.0:
		if r < 0.44: return "baloot"
		if r < 0.78: return "beneh"
		if r < 0.90: return "chenar"
		return "sarv"
	if r < 0.24: return "chenar"
	if r < 0.48: return "baloot"
	if r < 0.66: return "beneh"
	if r < 0.84: return "anar"
	return "sarv"


func _pick_ecological_shrub_species(px: float, py: float) -> String:
	var r: float = _rng.randf()
	if px < 62.0 and py < 106.0:
		return "nastaran" if r < 0.46 else ("zereshk" if r < 0.80 else "dermaneh")
	if px >= 72.0 and px <= 122.0 and py >= 28.0 and py <= 64.0:
		return "zereshk" if r < 0.42 else ("nastaran" if r < 0.78 else "badam")
	if py > 112.0 or px < 28.0 or px > 150.0:
		if r < 0.34: return "gavan"
		if r < 0.64: return "dermaneh"
		if r < 0.86: return "badam"
		return "zereshk"
	if r < 0.22: return "gavan"
	if r < 0.44: return "zereshk"
	if r < 0.64: return "badam"
	if r < 0.82: return "dermaneh"
	return "nastaran"


func _is_clear_of_buildings(wpos: Vector3, min_dist: float = 5.2) -> bool:
	for bpos_var in _zone_world_pos.values():
		var bp: Vector3 = bpos_var as Vector3
		if Vector2(wpos.x - bp.x, wpos.z - bp.z).length() < min_dist:
			return false
	return true


func _populate_multimesh_vegetation() -> void:
	# Replaced legacy spiky grass/wildflower billboards with pure 3D Constant-Silhouette Tessellation LOD vegetation
	GROUND_DETAILS_KIT.build_all_ground_details(_world_root, _zone_world_pos, _rng)


func _spawn_circling_birds() -> void:
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.14, 0.12, 0.10)
	for i in range(6):
		var b := Node3D.new()
		var wing := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.55, 0.05, 0.16)
		wing.mesh = bm
		wing.material_override = bmat
		b.add_child(wing)
		_world_root.add_child(b)
		_birds.append({
			"node": b,
			"center": Vector3(_rng.randf_range(-16.0, 16.0), _rng.randf_range(11.5, 15.5), _rng.randf_range(-14.0, 10.0)),
			"radius": _rng.randf_range(9.0, 18.0),
			"speed": _rng.randf_range(0.32, 0.55),
			"phase": float(i) * 1.1,
		})


func _spawn_village_animals() -> void:
	var w09: Vector3 = _zone_world_pos.get("W09", _plan_to_world(148.0, 52.0)) as Vector3
	var dog := ARCH3D.build_village_animal(_world_root, w09 + Vector3(0.0, 0.0, 4.8), true)
	_animal_agents.append({"node": dog, "anchor": w09 + Vector3(0.0, 0.0, 4.8), "target": w09 + Vector3(3.0, 0.0, 5.2), "speed": 2.4, "wait_t": 1.0, "is_dog": true})

	for cp in [Vector2(86, 70), Vector2(88, 68), Vector2(96, 66), Vector2(106, 48), Vector2(108, 46)]:
		var p3 := _plan_to_world(cp.x, cp.y)
		var ch := ARCH3D.build_village_animal(_world_root, p3, false)
		_animal_agents.append({"node": ch, "anchor": p3, "target": p3 + Vector3(1.5, 0.0, 1.0), "speed": 1.15, "wait_t": _rng.randf_range(0.5, 2.5), "is_dog": false})


func _resolve_schedule_pos(schedule_str: String, fallback_id: String) -> Vector3:
	for k in _zone_world_pos.keys():
		if schedule_str.begins_with(str(k)):
			var base: Vector3 = _zone_world_pos[k]
			return base + Vector3(_rng.randf_range(-3.8, 3.8), 0.04, _rng.randf_range(6.4, 8.8))
	if _zone_world_pos.has(fallback_id):
		return (_zone_world_pos[fallback_id] as Vector3) + Vector3(0.0, 0.04, 7.2)
	return Vector3(_rng.randf_range(-5.0, 5.0), 0.04, _rng.randf_range(3.5, 7.5))


func _register_living_agent(vid: String, vdata: Dictionary, start_pos: Vector3, patrol_pts: Array, tex_path: String, label_fa: String, b_col: Color) -> void:
	spawn_npc(start_pos, tex_path, label_fa, "villager:" + vid, b_col, 0.78)
	var holder_node: Node3D = _world_root.get_child(_world_root.get_child_count() - 1) as Node3D
	var inter_idx: int = player.interactables.size() - 1
	if holder_node == null:
		return
	var bark := Label3D.new()
	bark.text = ""
	bark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bark.no_depth_test = false
	bark.render_priority = 2
	bark.visibility_range_end = 14.0
	bark.visibility_range_end_margin = 3.0
	bark.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	bark.font_size = 20
	bark.outline_size = 5
	bark.modulate = Color(1.0, 0.96, 0.78, 0.95)
	bark.outline_modulate = Color(0.05, 0.04, 0.03, 0.92)
	bark.pixel_size = 0.0082
	bark.position = Vector3(0.0, 2.45, 0.0)
	holder_node.add_child(bark)

	FX_KIT.add_contact_shadow(holder_node, 0.48)
	var dust := FX_KIT.create_footstep_dust_emitter(holder_node, 6)
	var hand_lantern := FX_KIT.attach_villager_hand_lantern(holder_node)
	var spr: Sprite3D = null
	for ch in holder_node.get_children():
		if ch is Sprite3D:
			spr = ch as Sprite3D
			spr.visible = false
			break

	var v_palettes: Array = [
		{"tunic": Color(0.84, 0.76, 0.62), "cloak": Color(0.62, 0.24, 0.18), "trim": Color(0.88, 0.72, 0.34), "hood": false},
		{"tunic": Color(0.78, 0.68, 0.52), "cloak": Color(0.24, 0.38, 0.30), "trim": Color(0.82, 0.66, 0.32), "hood": true},
		{"tunic": Color(0.86, 0.80, 0.68), "cloak": Color(0.20, 0.30, 0.52), "trim": Color(0.86, 0.70, 0.36), "hood": false},
		{"tunic": Color(0.76, 0.56, 0.36), "cloak": Color(0.46, 0.24, 0.20), "trim": Color(0.90, 0.76, 0.40), "hood": true},
		{"tunic": Color(0.82, 0.74, 0.58), "cloak": Color(0.68, 0.46, 0.20), "trim": Color(0.92, 0.82, 0.48), "hood": false},
	]
	var p_idx: int = abs(vid.hash()) % v_palettes.size()
	var vp_cfg: Dictionary = v_palettes[p_idx]
	var lp_rig := LOWPOLY_RIG.new()
	lp_rig.name = "LowPolyVillager3D"
	var h_sc: float = _rng.randf_range(0.94, 1.03)
	lp_rig.scale = Vector3.ONE * h_sc
	holder_node.add_child(lp_rig)
	lp_rig.build_character({
		"skin": Color(0.80, 0.61, 0.46),
		"tunic": vp_cfg["tunic"],
		"cloak": vp_cfg["cloak"],
		"trim": vp_cfg["trim"],
		"boot": Color(0.34, 0.22, 0.15),
		"belt": Color(0.40, 0.24, 0.14),
		"hair": Color(0.20, 0.14, 0.10),
		"has_cloak": (p_idx % 2 == 0) or (vid in ["NPC-01", "NPC-02", "NPC-11"]),
		"has_hood": bool(vp_cfg["hood"]),
		"is_hero": false,
		"seed": 300 + p_idx * 37 + _villager_agents.size() * 13,
	})

	_villager_agents.append({
		"id": vid,
		"data": vdata,
		"holder": holder_node,
		"sprite": spr,
		"lp_rig": lp_rig,
		"yaw": _rng.randf_range(-PI, PI),
		"dust": dust,
		"hand_lantern": hand_lantern,
		"is_artisan": vid in ARTISAN_IDS,
		"bark": bark,
		"interact_idx": inter_idx,
		"anchor": start_pos,
		"target": start_pos,
		"patrol": patrol_pts,
		"patrol_i": 0,
		"wait_t": _rng.randf_range(0.8, 3.5),
		"bark_t": _rng.randf_range(4.0, 14.0),
		"bark_show_t": 0.0,
		"phase": _rng.randf_range(0.0, TAU),
		"speed": _rng.randf_range(1.75, 2.45),
	})


func _populate_region_entities() -> void:
	var villagers: Array = _plan_data.get("villagers_daily_routines", [])
	for v_var in villagers:
		var v: Dictionary = v_var
		var vid: String = str(v.get("id", ""))
		var name_fa: String = str(v.get("name_fa", vid))
		var role_fa: String = str(v.get("role_fa", ""))
		var home_id: String = str(v.get("home", "C01"))
		var tex_path: String = str(VILLAGER_SPRITES.get(vid, "res://assets/characters/chr_craftsperson_ast_b1_014.png"))
		var phase_key: String = str(TIME_PHASES[_phase_index])
		var start_pos := _resolve_schedule_pos(str(v.get(phase_key, home_id)), home_id)

		var b_col := ART_BIBLE.COL_FRIENDLY_NPC
		if vid in ["NPC-01", "NPC-02"]:
			b_col = ART_BIBLE.COL_QUEST_OBJECTIVE
		elif vid == "NPC-11":
			b_col = ART_BIBLE.COL_RARE_DISCOVERY

		_register_living_agent(vid, v, start_pos, [], tex_path, name_fa + "\n(" + role_fa + ")", b_col)

	var c01: Vector3 = _zone_world_pos.get("C01", Vector3.ZERO) as Vector3
	var c02: Vector3 = _zone_world_pos.get("C02", Vector3(36.0, 0.0, -3.0)) as Vector3
	var l01: Vector3 = _zone_world_pos.get("L01", Vector3(8.0, 0.0, -36.0)) as Vector3
	var w02: Vector3 = _zone_world_pos.get("W02", Vector3(-24.0, 0.0, -8.0)) as Vector3
	var w03: Vector3 = _zone_world_pos.get("W03", Vector3(-6.0, 0.0, 4.0)) as Vector3
	var w11: Vector3 = _zone_world_pos.get("W11", Vector3(10.0, 0.0, 4.0)) as Vector3
	var h02: Vector3 = _zone_world_pos.get("H02", Vector3(14.0, 0.0, -14.0)) as Vector3

	var ambient_roster: Array = [
		["AMB-01", "نگهبان دروازه چنار", "پاسبان کاروانسرا و راه شاهی", "res://assets/characters/chr_frontier_guard_ast_b1_012.png", [c02 + Vector3(-5.0, 0.04, 6.0), c02 + Vector3(5.0, 0.04, 6.0)]],
		["AMB-02", "محافظ کاروان", "نگهبان بارهای راه شاهی", "res://assets/characters/chr_caravan_guard_ast_b1_009.png", [c02 + Vector3(-3.0, 0.04, 8.0), c01 + Vector3(14.0, 0.04, 2.0)]],
		["AMB-03", "بازرگان غربی", "دادوستد مس و پارچه در بازار", "res://assets/characters/chr_west_merchant_ast_b1_013.png", [c01 + Vector3(6.5, 0.04, 4.0), w11 + Vector3(0.0, 0.04, 3.8), c02 + Vector3(-6.0, 0.04, 5.5)]],
		["AMB-04", "مسافر راه شاهی", "رهگذر تازه وارد از پارس", "res://assets/characters/chr_caravan_traveler_ast_b1_006.png", [c02 + Vector3(-4.0, 0.04, 6.5), c01 + Vector3(3.0, 0.04, 6.0)]],
		["AMB-05", "باربر آرد و گندم", "حمل بار بین آسیاب و نانوایی", "res://assets/characters/chr_porter_ast_b1_016.png", [w02 + Vector3(0.0, 0.04, 4.5), w03 + Vector3(0.0, 0.04, 4.5), c01 + Vector3(-6.0, 0.04, 3.0)]],
		["AMB-06", "بانوی عطار", "داروساز گیاهان کوهی زاگرس", "res://assets/characters/chr_healer_ast_b1_015.png", [w11 + Vector3(0.0, 0.04, 3.6), c01 + Vector3(5.0, 0.04, -4.5)]],
		["AMB-07", "دبیر جوان", "شاگرد بایگانی آذربد", "res://assets/characters/chr_court_scribe_ast_b1_010.png", [h02 + Vector3(0.0, 0.04, 4.5), l01 + Vector3(0.0, 0.04, 4.5)]],
		["AMB-08", "رهگذر روستا", "ساکن محله چنار", "res://assets/characters/chr_wanderer_ast_b1_004.png", [c01 + Vector3(-7.0, 0.04, 5.0), c01 + Vector3(7.0, 0.04, -5.0), c01 + Vector3(0.0, 0.04, 8.5)]],
		["AMB-09", "سفیدپوش قنات", "زائر سنگ بی‌نام و آب قنات", "res://assets/characters/chr_white_clad_ast_b1_005.png", [l01 + Vector3(-3.0, 0.04, 4.5), c01 + Vector3(0.0, 0.04, -6.5)]],
	]
	for amb in ambient_roster:
		var pts: Array = amb[4]
		var info := {"name_fa": amb[1], "role_fa": amb[2], "home": "C01", "dawn": amb[2], "midday": amb[2], "afternoon": amb[2], "night": amb[2]}
		_register_living_agent(str(amb[0]), info, pts[0] as Vector3, pts, str(amb[3]), str(amb[1]), ART_BIBLE.COL_INTERACTIVE)

	var stations: Array = [
		["C01", "station:C01", "نوشیدن از حوض قنات چنار (بازیابی نیرو)", Vector3(0.0, 0.05, 8.2)],
		["W02", "station:W02", "بازرسی چرخ‌آسیاب و نهر آب", Vector3(0.0, 0.05, 6.0)],
		["W03", "station:W03", "دریافت نان داغ تنور (+سلامتی)", Vector3(0.0, 0.05, 5.6)],
		["W04", "station:W04", "بررسی کوره آهنگری و تیز کردن سلاح", Vector3(0.0, 0.05, 5.6)],
		["W05", "station:W05", "بررسی کوره سفال و کوزه‌های رسی", Vector3(0.0, 0.05, 5.6)],
		["W06", "station:W06", "بررسی ظروف و فانوس‌های مسگری (W06)", Vector3(0.0, 0.05, 5.4)],
		["W11", "station:W11", "عطر گیاهان کوهی زاگرس (عطاری)", Vector3(0.0, 0.05, 4.4)],
	]
	for st in stations:
		var sid: String = str(st[0])
		if _zone_world_pos.has(sid):
			var spos: Vector3 = (_zone_world_pos[sid] as Vector3) + (st[3] as Vector3)
			player.interactables.append({"key": str(st[1]), "label": str(st[2]), "pos": spos, "radius": 3.4})

	var harvest_specs: Array = [
		["harvest:zereshk_1", "چیدن زرشک کوهی زاگرس", Vector2(78.0, 56.0), "zereshk"],
		["harvest:zereshk_2", "چیدن زرشک کوهی زاگرس", Vector2(114.0, 54.0), "zereshk"],
		["harvest:zereshk_3", "چیدن زرشک کوهی زاگرس", Vector2(132.0, 106.0), "zereshk"],
		["harvest:herb_1", "برداشت گل نسترن و گیاه دارویی", Vector2(46.0, 88.0), "nastaran"],
		["harvest:herb_2", "برداشت گیاه دارویی زاگرس", Vector2(58.0, 52.0), "nastaran"],
		["harvest:herb_3", "برداشت درمنه معطر کوهستان", Vector2(74.0, 118.0), "dermaneh"],
	]
	for hs in harvest_specs:
		var hkey: String = str(hs[0])
		var hpos: Vector3 = _plan_to_world((hs[2] as Vector2).x, (hs[2] as Vector2).y)
		var hnode: Node3D = FLORA_KIT.spawn_shrub(_world_root, str(hs[3]), hpos, 1.15)
		var gem := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.11
		gm.height = 0.22
		gm.radial_segments = 6
		gm.rings = 4
		gem.mesh = gm
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(0.98, 0.84, 0.30)
		gmat.emission_enabled = true
		gmat.emission = Color(0.95, 0.78, 0.24)
		gmat.emission_energy_multiplier = 2.0
		gem.material_override = gmat
		gem.position = Vector3(0.0, 1.48, 0.0)
		gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hnode.add_child(gem)
		_harvest_nodes[hkey] = {"node": hnode, "gem": gem, "pos": hpos, "is_zereshk": str(hs[3]) == "zereshk"}
		player.interactables.append({"key": hkey, "label": str(hs[1]), "pos": hpos, "radius": 2.9})

	if _zone_world_pos.has("L01"):
		spawn_portal_arch((_zone_world_pos["L01"] as Vector3) + Vector3(0.0, 0.0, 6.8), "inspect:L01", "بررسی سنگ بی‌نام و مظهر قنات", ART_BIBLE.COL_PUZZLE_STATE)
	if _zone_world_pos.has("C02"):
		spawn_portal_arch((_zone_world_pos["C02"] as Vector3) + Vector3(0.0, 0.0, 11.2), "portal:persis", "بازگشت به آبادی پارس (فصل ۱)", ART_BIBLE.COL_LANDMARK)

	register_npc_metadata("villager:NPC-01", "quest", "سرپرست آبادی و مأموریت‌ها")
	register_npc_metadata("villager:NPC-02", "quest", "دبیر بایگانی و مأموریت‌ها")
	register_npc_metadata("villager:NPC-03", "quest", "واسطه مرموز راه شاهی")
	register_npc_metadata("villager:NPC-11", "quest", "راوی کهن و مأموریت‌ها")
	register_npc_metadata("villager:AMB-03", "vendor", "فروشنده کاروان و تجهیزات", ["bag_leather_pouch", "bag_caravan_satchel", "cloak_lapis", "cloak_desert", "food_sangak", "potion_elixir", "boots_zagros", "gloves_leather"])
	register_npc_metadata("villager:NPC-06", "vendor", "آهنگر و فروشنده سلاح و زره", ["bronze_akinakes", "steel_shamshir", "sagaris_axe", "bronze_spear", "spara_lapis", "bronze_lamellar", "shoulders_bronze", "bracers_iron"])
	register_npc_metadata("villager:NPC-05", "vendor", "نانوای روستا و خوراکی", ["food_sangak", "food_kebab", "potion_elixir"])
	register_npc_metadata("villager:AMB-06", "vendor", "عطاری اکسیر و زیورآلات", ["potion_elixir", "necklace_lapis", "earring_amber", "earring_lapis", "food_sangak"])
	register_npc_metadata("villager:NPC-10", "vendor", "مسگر و فروشنده زیور و کیف", ["armband_gold", "belt_royal", "crown_bronze", "bag_leather_pouch"])

	_spawn_test_bandit_gang()


func _spawn_test_bandit_gang() -> void:
	var camp_center := Vector3(12.0, 0.05, 22.0)

	var fire_root := Node3D.new()
	fire_root.name = "BanditTestCampfire"
	fire_root.position = camp_center
	_world_root.add_child(fire_root)

	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.28, 0.25, 0.23)
	stone_mat.roughness = 0.92
	for si in range(7):
		var ang: float = float(si) * (TAU / 7.0)
		var st := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.32, 0.20, 0.28)
		st.mesh = sm
		st.position = Vector3(cos(ang) * 0.62, 0.10, sin(ang) * 0.62)
		st.rotation.y = ang
		st.material_override = stone_mat
		fire_root.add_child(st)

	var flame := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = 0.04
	fm.bottom_radius = 0.28
	fm.height = 0.65
	flame.mesh = fm
	flame.position = Vector3(0.0, 0.34, 0.0)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(1.0, 0.48, 0.12, 0.92)
	fmat.emission_enabled = true
	fmat.emission = Color(1.0, 0.38, 0.08)
	fmat.emission_energy_multiplier = 3.2
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.material_override = fmat
	fire_root.add_child(flame)

	var squad_defs: Array = [
		{
			"offset": Vector3(-2.1, 0.0, -1.7),
			"name_fa": "سپردار راهزن",
			"archetype": "sword_shield",
			"archetype_label": "شمشیر و سپر",
			"hp": 115, "dmg": 11, "spd": 3.7, "range": 2.35, "xp": 35, "siglos": 16,
			"loot": ["bronze_akinakes", "spara_crimson", "shoulders_bronze", "mat_iron_ore", "food_kebab"],
		},
		{
			"offset": Vector3(-2.4, 0.0, 1.8),
			"name_fa": "کماندار راهزن",
			"archetype": "archer",
			"archetype_label": "تیر و کمان",
			"hp": 85, "dmg": 9, "spd": 3.9, "range": 8.0, "xp": 32, "siglos": 15,
			"loot": ["mat_leather", "gloves_leather", "bracers_iron", "food_sangak", "boots_zagros"],
		},
		{
			"offset": Vector3(2.3, 0.0, 1.6),
			"name_fa": "جادوگر راهزن",
			"archetype": "mage",
			"archetype_label": "جادوگر",
			"hp": 80, "dmg": 12, "spd": 3.5, "range": 8.8, "xp": 38, "siglos": 18,
			"loot": ["potion_elixir", "necklace_lapis", "earring_lapis", "cloak_crimson", "earring_amber"],
		},
		{
			"offset": Vector3(1.9, 0.0, -1.8),
			"name_fa": "سرکرده راهزنان",
			"archetype": "bruiser",
			"archetype_label": "تبرزن خلافکار",
			"hp": 135, "dmg": 14, "spd": 3.8, "range": 2.50, "xp": 48, "siglos": 24,
			"loot": ["sagaris_axe", "belt_royal", "bag_leather_pouch", "boots_zagros", "armband_gold"],
		},
	]

	for sd_var in squad_defs:
		var sd: Dictionary = sd_var as Dictionary
		var en := SSNE3DEnemy.new()
		en.position = camp_center + (sd["offset"] as Vector3)
		en.enemy_name_fa = str(sd["name_fa"])
		en.enemy_archetype = str(sd["archetype"])
		en.archetype_label_fa = str(sd["archetype_label"])
		en.use_lowpoly_rig = true
		en.max_hp = int(sd["hp"])
		en.attack_damage = int(sd["dmg"])
		en.move_speed = float(sd["spd"])
		en.attack_range = float(sd["range"])
		en.aggro_radius = 6.5
		en.leash_radius = 16.0
		en.xp_reward = int(sd["xp"])
		en.siglos_reward = int(sd["siglos"])
		en.respawn_delay = 22.0
		en.loot_table = (sd["loot"] as Array).duplicate()
		_world_root.add_child(en)
		en.hit_camera_shake.connect(_add_camera_shake)
		en.enemy_defeated.connect(func(n: String, x: int, s: int) -> void:
			if hud != null:
				hud.show_feedback("%s شکست خورد! برای برداشتن غنیمت روی جسد لمس کنید (+%d XP)" % [n, x])
			_on_region_enemy_defeated(n, x, s)
		)


func _on_region_ready() -> void:
	_sun_light = get_node_or_null("ArtBibleKeyLight") as DirectionalLight3D
	_world_env = get_node_or_null("ArtBibleWorldEnvironment") as WorldEnvironment
	_sky_fill = FX_KIT.setup_architectural_lighting(self, _sun_light)
	if player != null:
		var rig := player.get_node_or_null("PaperDollRig3D") as Node3D
		if rig != null:
			rig.scale = Vector3.ONE * 0.68
			rig.position.y = 0.86
		_player_dust = FX_KIT.create_footstep_dust_emitter(player, 10)
		_hero_lantern = FX_KIT.attach_player_night_lantern(player)
		_last_player_pos = player.global_position
		for gm_var in _grass_shader_mats:
			if gm_var is ShaderMaterial:
				(gm_var as ShaderMaterial).set_shader_parameter("player_world_pos", player.global_position)
	_vignette_mat = FX_KIT.build_cinematic_vignette_overlay(self)
	FX_KIT.apply_sculptural_lowpoly_world_style(_world_root)
	_cullable_particles = FX_KIT.apply_android_lod_and_culling_pass(_world_root)
	STYLE_KIT.build_architectural_grounding(_world_root, _zone_world_pos)
	IMMERSION_KIT.build_immersion_systems(_world_root, _rng, _calendar.day_of_year if _calendar != null else 196)
	STREETSCAPE_KIT.build_streetscape(_world_root, _zone_world_pos)
	LIVING_DETAILS_KIT.build_living_details(_world_root, _zone_world_pos, _rng, _building_info)
	ARCH_PRESENTATION_KIT.build_presentation_arch_details(_world_root, _zone_world_pos, _building_info)
	ATMOSPHERE_POLISH_KIT.build_atmosphere_polish(_world_root, _zone_world_pos)
	VILLAGE_LIFE_KIT.build_village_life(_world_root)
	var story_pts: Dictionary = LANDMARKS_STORY_KIT.build_landmarks_and_story(_world_root)
	if player != null:
		if story_pts.has("overlook_pos"):
			player.interactables.append({"key": "story:overlook", "label": "تماشای چشم‌انداز دره پلکانی چنار", "pos": story_pts["overlook_pos"] as Vector3, "radius": 3.4})
		if story_pts.has("noticeboard_pos"):
			player.interactables.append({"key": "story:noticeboard", "label": "خواندن اعلانات و اخبار راه شاهی", "pos": story_pts["noticeboard_pos"] as Vector3, "radius": 3.2})
	SOUNDSCAPE_KIT.build_soundscape(_world_root, _calendar.day_of_year if _calendar != null else 196)
	if player != null:
		STYLE_KIT.apply_character_rim_style(player)
		STYLE_KIT.setup_seasonal_particles(player, _calendar.day_of_year if _calendar != null else 196)
	for ag_var in _villager_agents:
		var h_n: Node3D = (ag_var as Dictionary).get("holder", null) as Node3D
		if h_n != null:
			STYLE_KIT.apply_character_rim_style(h_n)
	_build_village_hud_overlay()
	_apply_time_phase(_phase_index)


func _build_village_hud_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 25
	add_child(layer)

	var hud_root := Control.new()
	hud_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud_root)

	_scroll_minimap = SCROLL_MINIMAP.new()
	hud_root.add_child(_scroll_minimap)
	_populate_scroll_minimap_cartography()

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.06, 0.88)
	sb.border_color = Color(0.76, 0.58, 0.30, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)

	var ctrl_toggle := Button.new()
	ctrl_toggle.text = "⚙ زمان، فصل و گشت ▾"
	ctrl_toggle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ctrl_toggle.offset_left = -224.0
	ctrl_toggle.offset_right = -16.0
	ctrl_toggle.offset_top = 316.0
	ctrl_toggle.offset_bottom = 344.0
	ctrl_toggle.add_theme_font_size_override("font_size", 11)
	hud_root.add_child(ctrl_toggle)

	var panel := PanelContainer.new()
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -246.0
	panel.offset_right = -12.0
	panel.offset_top = 348.0
	panel.offset_bottom = 568.0
	panel.add_theme_stylebox_override("panel", sb)
	hud_root.add_child(panel)
	ctrl_toggle.pressed.connect(func() -> void:
		panel.visible = not panel.visible
		if not panel.visible and _tour_panel != null:
			_tour_panel.visible = false
	)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	_district_lbl = Label.new()
	_district_lbl.text = "محله: میدان چنار کهن"
	_district_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_district_lbl.add_theme_font_size_override("font_size", 13)
	_district_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.54))
	vb.add_child(_district_lbl)

	_phase_btn = Button.new()
	_phase_btn.text = "چرخه زمان: نیمروز ☀"
	_phase_btn.pressed.connect(_on_cycle_time_pressed)
	vb.add_child(_phase_btn)

	_season_btn = Button.new()
	if _calendar == null:
		_calendar = PERSIAN_CAL.new()
	_season_btn.text = _calendar.get_compact_button_label_fa()
	_season_btn.tooltip_text = _calendar.get_formatted_date_fa()
	_season_btn.pressed.connect(_on_cycle_season_pressed)
	vb.add_child(_season_btn)

	var step_month_btn := Button.new()
	step_month_btn.text = "⏩ پیشروی ۱۵ روز (تغییر تدریجی ماه)"
	step_month_btn.pressed.connect(func() -> void:
		if _calendar == null:
			_calendar = PERSIAN_CAL.new()
		_calendar.advance_days(15)
		FLORA_KIT.apply_day_of_year(_calendar.day_of_year)
		TERRAIN_KIT.apply_day_of_year(_calendar.day_of_year)
		TERRACE_TERRAIN.apply_day_of_year(_calendar.day_of_year)
		GROUND_DETAILS_KIT.apply_day_of_year(_calendar.day_of_year)
		STYLE_KIT.apply_day_of_year(_calendar.day_of_year)
		IMMERSION_KIT.apply_day_of_year(_calendar.day_of_year)
		STREETSCAPE_KIT.apply_day_of_year(_calendar.day_of_year)
		SOUNDSCAPE_KIT.apply_day_of_year(_calendar.day_of_year)
		if _season_btn != null:
			_season_btn.text = _calendar.get_compact_button_label_fa()
			_season_btn.tooltip_text = _calendar.get_formatted_date_fa()
		if player != null:
			player.combat_feedback.emit(_calendar.get_formatted_date_fa())
	)
	vb.add_child(step_month_btn)

	_weather_btn = Button.new()
	_weather_btn.text = "☀ آب‌وهوا: صاف ↻"
	_weather_btn.pressed.connect(_on_cycle_weather_pressed)
	vb.add_child(_weather_btn)

	_zoning_btn = Button.new()
	_zoning_btn.text = "🎨 نمای زون‌بندی پلان: خاموش"
	_zoning_btn.pressed.connect(_on_toggle_zoning_view_pressed)
	vb.add_child(_zoning_btn)

	var tour_btn := Button.new()
	tour_btn.text = "نقشه و گشت سریع محله‌ها ▾"
	tour_btn.pressed.connect(func() -> void:
		if _tour_panel != null:
			_tour_panel.visible = not _tour_panel.visible
	)
	vb.add_child(tour_btn)

	_tour_panel = PanelContainer.new()
	_tour_panel.visible = false
	_tour_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_tour_panel.offset_left = -466.0
	_tour_panel.offset_right = -252.0
	_tour_panel.offset_top = 318.0
	_tour_panel.offset_bottom = 528.0
	_tour_panel.add_theme_stylebox_override("panel", sb)
	hud_root.add_child(_tour_panel)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 4)
	_tour_panel.add_child(tvb)

	var stops: Array = [
		["میدان چنار کهن (مرکز)", "C01", Vector3(0.0, 0.05, 10.6)],
		["سنگ بی‌نام و مظهر قنات (شمال)", "L01", Vector3(0.0, 0.05, 8.2)],
		["آسیاب آبی و پل سنگی (غرب)", "W02", Vector3(0.0, 0.05, 7.6)],
		["راسته آهنگری، نانوایی و سفال", "W04", Vector3(0.0, 0.05, 7.6)],
		["کاروانسرای راه شاهی (شرق)", "C02", Vector3(0.0, 0.05, 12.6)],
		["دامداری و مزارع گندم (جنوب)", "W09", Vector3(0.0, 0.05, 8.4)],
	]
	for st in stops:
		var b := Button.new()
		b.text = str(st[0])
		var zid: String = str(st[1])
		var off: Vector3 = st[2] as Vector3
		b.pressed.connect(func() -> void:
			if player != null and _zone_world_pos.has(zid):
				player.global_position = (_zone_world_pos[zid] as Vector3) + off
				_cinematic_focus_timer = 0.0
				_snap_camera_to_player(1.0)
				_tour_panel.visible = false
		)
		tvb.add_child(b)

	var eco_btn := Button.new()
	eco_btn.text = "چرخه اقتصاد و زنجیره تأمین روستا ✦"
	eco_btn.pressed.connect(func() -> void:
		_tour_panel.visible = false
		show_quest_dlg({}, "زنجیره اقتصاد زنده روستای چنار", "۱. گندمزار جنوب ◄ آسیاب آبی (W02) ◄ نانوایی تنور (W03)\n۲. جنگل بلوط غرب ◄ زغال‌سوزی (W01) ◄ آهنگری (W04) و مسگری (W06)\n۳. خاک رس رودخانه ◄ سفالگری (W05) ◄ الواح بایگانی آذربد (H02)\n۴. گیاهان زاگرس و پشم دامداری (W09) ◄ عطاری و بافندگی ◄ کاروانسرا (C02)")
	)
	tvb.add_child(eco_btn)

	_zoning_legend_panel = PanelContainer.new()
	_zoning_legend_panel.visible = false
	_zoning_legend_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_zoning_legend_panel.offset_left = 14.0
	_zoning_legend_panel.offset_right = 278.0
	_zoning_legend_panel.offset_top = 152.0
	_zoning_legend_panel.offset_bottom = 368.0
	_zoning_legend_panel.add_theme_stylebox_override("panel", sb)
	hud_root.add_child(_zoning_legend_panel)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 4)
	_zoning_legend_panel.add_child(lvb)

	var ltitle := Label.new()
	ltitle.text = "🗺 راهنمای زون‌بندی پلان روستای چنار"
	ltitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ltitle.add_theme_font_size_override("font_size", 12)
	ltitle.add_theme_color_override("font_color", Color(1.0, 0.88, 0.50))
	lvb.add_child(ltitle)

	for item_var in TERRAIN_KIT.ZONING_LEGEND_FA:
		var it: Array = item_var as Array
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		lvb.add_child(row)
		var sw := ColorRect.new()
		sw.color = it[1] as Color
		sw.custom_minimum_size = Vector2(14.0, 14.0)
		row.add_child(sw)
		var lbl := Label.new()
		lbl.text = str(it[0])
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", Color(0.94, 0.90, 0.82))
		row.add_child(lbl)


func _on_toggle_zoning_view_pressed() -> void:
	var nxt: bool = not TERRAIN_KIT.is_zoning_overlay()
	TERRAIN_KIT.set_zoning_overlay(nxt)
	if _zoning_btn != null:
		_zoning_btn.text = "🎨 نمای زون‌بندی پلان: روشن ✓" if nxt else "🎨 نمای زون‌بندی پلان: خاموش"
	if _zoning_legend_panel != null:
		_zoning_legend_panel.visible = nxt
	if player != null:
		player.combat_feedback.emit("🗺 نمای رنگ‌بندی زون‌ها و مسیرهای پلان فعال شد" if nxt else "🌿 بازگشت به بافت طبیعی پویا")


func _on_cycle_weather_pressed() -> void:
	var modes: Array = ["clear", "rain", "snow"]
	_weather_idx = (_weather_idx + 1) % modes.size()
	var wmode: String = str(modes[_weather_idx])
	TERRAIN_KIT.set_weather_mode(wmode)
	TERRACE_TERRAIN.set_weather_mode(wmode)
	TERRACE_MASONRY.set_weather_mode(wmode)
	ARCH_PRESENTATION_KIT.set_weather_mode(wmode)
	GROUND_DETAILS_KIT.set_weather_mode(wmode)
	IMMERSION_KIT.set_weather_mode(wmode)
	STREETSCAPE_KIT.set_weather_mode(wmode)
	SOUNDSCAPE_KIT.set_weather_mode(wmode)
	if _weather_btn != null:
		match wmode:
			"rain": _weather_btn.text = "🌧 آب‌وهوا: باران ↻"
			"snow": _weather_btn.text = "❄ آب‌وهوا: برف ↻"
			_:      _weather_btn.text = "☀ آب‌وهوا: صاف ↻"
	_update_weather_particles(wmode)
	if player != null:
		match wmode:
			"rain": player.combat_feedback.emit("🌧 باران در دره چنار آغاز شد (خیس‌شدن زمین و تشکیل گودال‌های آب)")
			"snow": player.combat_feedback.emit("❄ بارش برف روی دامنه‌های زاگرس و کوچه‌های روستا")
			_:      player.combat_feedback.emit("☀ هوای دره چنار صاف و آفتابی شد")


func _update_weather_particles(wmode: String) -> void:
	if _weather_fx != null and is_instance_valid(_weather_fx):
		_weather_fx.queue_free()
		_weather_fx = null
	if wmode == "clear" or player == null or not is_instance_valid(player):
		return
	var cp := CPUParticles3D.new()
	cp.name = "WeatherPrecipFX"
	cp.amount = 110 if wmode == "rain" else 80
	cp.lifetime = 1.2 if wmode == "rain" else 3.2
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cp.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	cp.direction = Vector3(0.08, -1.0, 0.04).normalized()
	cp.spread = 4.0 if wmode == "rain" else 18.0
	cp.gravity = Vector3(0.0, -24.0, 0.0) if wmode == "rain" else Vector3(0.4, -2.2, 0.2)
	cp.initial_velocity_min = 12.0 if wmode == "rain" else 1.2
	cp.initial_velocity_max = 16.0 if wmode == "rain" else 2.2
	var pm := BoxMesh.new()
	pm.size = Vector3(0.03, 0.55, 0.03) if wmode == "rain" else Vector3(0.11, 0.11, 0.11)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(0.76, 0.88, 0.98, 0.65) if wmode == "rain" else Color(0.96, 0.98, 1.0, 0.88)
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.material = pmat
	cp.mesh = pm
	cp.position = Vector3(0.0, 14.0, 0.0)
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player.add_child(cp)
	_weather_fx = cp


func _on_cycle_season_pressed() -> void:
	if _calendar == null:
		_calendar = PERSIAN_CAL.new()
	_calendar.jump_to_next_season()
	FLORA_KIT.apply_day_of_year(_calendar.day_of_year)
	TERRAIN_KIT.apply_day_of_year(_calendar.day_of_year)
	TERRACE_TERRAIN.apply_day_of_year(_calendar.day_of_year)
	GROUND_DETAILS_KIT.apply_day_of_year(_calendar.day_of_year)
	STYLE_KIT.apply_day_of_year(_calendar.day_of_year)
	IMMERSION_KIT.apply_day_of_year(_calendar.day_of_year)
	STREETSCAPE_KIT.apply_day_of_year(_calendar.day_of_year)
	SOUNDSCAPE_KIT.apply_day_of_year(_calendar.day_of_year)
	if _season_btn != null:
		_season_btn.text = _calendar.get_compact_button_label_fa()
		_season_btn.tooltip_text = _calendar.get_formatted_date_fa()
	if player != null:
		player.combat_feedback.emit(_calendar.get_formatted_date_fa())


func _on_cycle_time_pressed() -> void:
	_phase_index = (_phase_index + 1) % TIME_PHASES.size()
	if _phase_index == 0 and _calendar != null:
		_calendar.advance_days(1)
		FLORA_KIT.apply_day_of_year(_calendar.day_of_year)
		TERRAIN_KIT.apply_day_of_year(_calendar.day_of_year)
		TERRACE_TERRAIN.apply_day_of_year(_calendar.day_of_year)
		GROUND_DETAILS_KIT.apply_day_of_year(_calendar.day_of_year)
		STYLE_KIT.apply_day_of_year(_calendar.day_of_year)
		IMMERSION_KIT.apply_day_of_year(_calendar.day_of_year)
		STREETSCAPE_KIT.apply_day_of_year(_calendar.day_of_year)
		SOUNDSCAPE_KIT.apply_day_of_year(_calendar.day_of_year)
		if _season_btn != null:
			_season_btn.text = _calendar.get_compact_button_label_fa()
			_season_btn.tooltip_text = _calendar.get_formatted_date_fa()
	_apply_time_phase(_phase_index)


func _apply_time_phase(idx: int) -> void:
	var key: String = str(TIME_PHASES[idx])
	var label_fa: String = str(TIME_LABELS_FA.get(key, key))
	if _phase_btn != null:
		var gah_fa: String = _calendar.get_watch_of_day_fa(key) if _calendar != null else label_fa
		_phase_btn.text = "☀ " + gah_fa + " ↻"

	match key:
		"dawn":
			_target_night_factor = 0.42
			if _sun_light != null:
				_sun_light.light_color = Color(1.0, 0.78, 0.60)
				_sun_light.light_energy = 0.76
				_sun_light.shadow_opacity = 0.76
				_sun_light.rotation_degrees = Vector3(-24.0, 66.0, 0.0)
		"midday":
			_target_night_factor = 0.0
			if _sun_light != null:
				_sun_light.light_color = Color(1.0, 0.96, 0.86)
				_sun_light.light_energy = 0.90
				_sun_light.shadow_opacity = 0.70
				_sun_light.rotation_degrees = Vector3(-54.0, 32.0, 0.0)
		"afternoon":
			_target_night_factor = 0.56
			if _sun_light != null:
				_sun_light.light_color = Color(1.0, 0.70, 0.42)
				_sun_light.light_energy = 0.98
				_sun_light.shadow_opacity = 0.80
				_sun_light.rotation_degrees = Vector3(-26.0, -56.0, 0.0)
		"night":
			_target_night_factor = 1.0
			if _sun_light != null:
				_sun_light.light_color = Color(0.40, 0.54, 0.86)
				_sun_light.light_energy = 0.34
				_sun_light.shadow_opacity = 0.55
				_sun_light.rotation_degrees = Vector3(-42.0, -24.0, 0.0)

	FX_KIT.apply_atmosphere_phase(_world_env, _water_materials, key, _sky_fill)
	if _sky_fill != null and (key == "afternoon" or key == "dawn"):
		_sky_fill.light_energy = maxf(_sky_fill.light_energy, 0.58)
		_sky_fill.light_color = Color(0.76, 0.80, 0.92)
	FX_KIT.update_sunbeams_for_phase(_sunbeams, key)
	FX_KIT.update_hd2d_characters_for_phase(_char_shader_mats, key)
	FX_KIT.update_valley_mist_for_phase(_mist_mats, key)
	FX_KIT.update_vignette_for_phase(_vignette_mat, key)
	STYLE_KIT.apply_time_phase(_world_env, key)

	for ag_var in _villager_agents:
		var ag: Dictionary = ag_var
		if (ag["patrol"] as Array).is_empty():
			var v: Dictionary = ag["data"]
			var home_id: String = str(v.get("home", "C01"))
			var new_anchor := _resolve_schedule_pos(str(v.get(key, home_id)), home_id)
			ag["anchor"] = new_anchor
			ag["target"] = new_anchor


func _update_district_indicator() -> void:
	if player == null or _district_lbl == null:
		return
	var p := player.global_position
	var dname: String = "میدان چنار کهن"
	if p.z < -32.0:
		dname = "دامنه شمالی و سنگ بی‌نام"
	elif p.x > 36.0:
		dname = "دروازه شرقی و کاروانسرا"
	elif p.x < -28.0:
		dname = "کرانه رودخانه و آسیاب آبی"
	elif p.z > 28.0:
		dname = "باغستان، گندمزار و دامداری"
	elif p.x < -10.0 and p.z > 4.0:
		dname = "راسته کارگاه‌ها (آهنگری و سفال)"
	if dname != _last_district_name:
		_last_district_name = dname
		_district_lbl.text = "محله: " + dname
		_current_district_fa = _district_lbl.text.replace("محله: ", "")


func _update_night_lighting(delta: float) -> void:
	_night_factor = lerpf(_night_factor, _target_night_factor, minf(1.0, delta * 2.4))
	FX_KIT.update_night_window_material(_night_factor, _t)

	if _fireflies_fx != null and is_instance_valid(_fireflies_fx):
		_fireflies_fx.emitting = (_night_factor > 0.45)
	if _starfield != null and is_instance_valid(_starfield):
		_starfield.visible = (_night_factor > 0.60)
	if _dust_motes_fx != null and is_instance_valid(_dust_motes_fx):
		_dust_motes_fx.emitting = (_night_factor < 0.72)

	var is_lit: bool = _night_factor > 0.03
	var p_pos: Vector3 = player.global_position if player != null else Vector3.ZERO

	_light_budget_tick -= delta
	if not is_lit:
		if not _active_omni_set.is_empty():
			_active_omni_set.clear()
	elif _light_budget_tick <= 0.0:
		_light_budget_tick = 0.20
		var candidates: Array = []
		for i in range(_night_fixtures.size()):
			var entry: Variant = _night_fixtures[i]
			if not (entry is Dictionary):
				continue
			var fd: Dictionary = entry as Dictionary
			var l: OmniLight3D = fd.get("light", null) as OmniLight3D
			if l != null and is_instance_valid(l):
				var d2: float = l.global_position.distance_squared_to(p_pos)
				if d2 < 1600.0:
					candidates.append([d2, i])
		candidates.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		_active_omni_set.clear()
		for ci in range(mini(10, candidates.size())):
			_active_omni_set[int(candidates[ci][1])] = true

	for i in range(_night_fixtures.size()):
		var entry: Variant = _night_fixtures[i]
		if not (entry is Dictionary):
			continue
		var fd: Dictionary = entry as Dictionary
		var ph: float = float(fd.get("phase", float(i)))
		var flk: float = 0.86 + 0.14 * sin(_t * 6.8 + ph) * cos(_t * 3.9 + ph * 0.7)
		var eff: float = _night_factor * flk

		var flame: MeshInstance3D = fd.get("flame", null) as MeshInstance3D
		if flame != null and is_instance_valid(flame):
			flame.visible = is_lit
			if is_lit:
				var fs: float = lerpf(0.45, 1.0, _night_factor) * (0.90 + 0.16 * flk)
				flame.scale = Vector3(fs, fs * 1.15, fs)

		var halo: MeshInstance3D = fd.get("halo", null) as MeshInstance3D
		var hmat: StandardMaterial3D = fd.get("halo_mat", null) as StandardMaterial3D
		if halo != null and is_instance_valid(halo):
			halo.visible = is_lit
			if is_lit and hmat != null:
				hmat.albedo_color.a = clampf(0.44 * eff, 0.0, 0.55)
				var hs: float = 0.72 + 0.36 * eff
				halo.scale = Vector3(hs, hs, hs)

		var pool_mi: MeshInstance3D = fd.get("pool", null) as MeshInstance3D
		if pool_mi != null and is_instance_valid(pool_mi):
			pool_mi.visible = is_lit
			if is_lit and pool_mi.material_override is StandardMaterial3D:
				(pool_mi.material_override as StandardMaterial3D).albedo_color.a = clampf(0.28 * eff, 0.0, 0.34)

		var omni: OmniLight3D = fd.get("light", null) as OmniLight3D
		if omni != null and is_instance_valid(omni):
			var allow: bool = is_lit and _active_omni_set.has(i)
			omni.visible = allow
			if allow:
				omni.light_energy = float(fd.get("base_e", 1.6)) * eff
				var kt: float = clampf((flk - 0.72) / 0.28, 0.0, 1.0)
				omni.light_color = Color(1.0, 0.48, 0.14).lerp(Color(1.0, 0.74, 0.34), kt)

	if not _hero_lantern.is_empty():
		var hl_flk: float = 0.90 + 0.10 * sin(_t * 7.4)
		var hl_eff: float = _night_factor * hl_flk
		var hl_omni: OmniLight3D = _hero_lantern.get("light", null) as OmniLight3D
		var hl_halo: MeshInstance3D = _hero_lantern.get("halo", null) as MeshInstance3D
		var hl_hmat: StandardMaterial3D = _hero_lantern.get("halo_mat", null) as StandardMaterial3D
		var hl_pool: MeshInstance3D = _hero_lantern.get("pool", null) as MeshInstance3D
		if hl_omni != null and is_instance_valid(hl_omni):
			hl_omni.visible = is_lit
			hl_omni.light_energy = 2.05 * hl_eff
		if hl_halo != null and is_instance_valid(hl_halo):
			hl_halo.visible = is_lit
			if hl_hmat != null:
				hl_hmat.albedo_color.a = 0.32 * hl_eff
		if hl_pool != null and is_instance_valid(hl_pool):
			hl_pool.visible = is_lit
			if hl_pool.material_override is StandardMaterial3D:
				(hl_pool.material_override as StandardMaterial3D).albedo_color.a = 0.20 * hl_eff


func _process(delta: float) -> void:
	super._process(delta)
	if _cinematic_focus_timer > 0.0:
		_cinematic_focus_timer = maxf(0.0, _cinematic_focus_timer - delta)
		if _cinematic_focus_timer <= 0.0 and player != null:
			player.is_talking = false
		if player != null and player.global_position.distance_to(_cinematic_origin_pos) > 1.8:
			_cinematic_focus_timer = 0.0
	var target_focus: float = 1.0 if _cinematic_focus_timer > 0.0 else 0.0
	_cinematic_focus_t = lerpf(_cinematic_focus_t, target_focus, minf(1.0, delta * 3.8))
	if _vignette_mat != null:
		_vignette_mat.set_shader_parameter("focus_boost", _cinematic_focus_t * 0.24)

	set_cinematic_zoom_factor(_cinematic_focus_t)
	_perf_tick -= delta
	if _perf_tick <= 0.0:
		_perf_tick = 0.25
		_update_district_indicator()
		if player != null:
			var pp_cull := player.global_position
			for cp_var in _cullable_particles:
				var cp: CPUParticles3D = cp_var as CPUParticles3D
				if cp != null and is_instance_valid(cp):
					var near_cp: bool = cp.global_position.distance_squared_to(pp_cull) < 1764.0
					if cp.emitting != near_cp:
						cp.emitting = near_cp
	_update_night_lighting(delta)
	if player != null:
		IMMERSION_KIT.update(delta, player.global_position, _night_factor)
		STREETSCAPE_KIT.update_night(_night_factor, _t)
		SOUNDSCAPE_KIT.update(delta, player.global_position, _night_factor)
		LIVING_DETAILS_KIT.update(delta)
		ATMOSPHERE_POLISH_KIT.update(delta, _night_factor)
		VILLAGE_LIFE_KIT.update(delta)
		LANDMARKS_STORY_KIT.update(delta)
		ARCH_PRESENTATION_KIT.update_night(_night_factor, _t)

	if player != null:
		var p_move := Vector2(player.global_position.x - _last_player_pos.x, player.global_position.z - _last_player_pos.z).length()
		if _player_dust != null and is_instance_valid(_player_dust):
			_player_dust.emitting = (p_move > 0.012)
		if p_move > 0.004:
			for gm_var in _grass_shader_mats:
				if gm_var is ShaderMaterial:
					(gm_var as ShaderMaterial).set_shader_parameter("player_world_pos", player.global_position)
			GROUND_DETAILS_KIT.update_player_position(player.global_position)
		_last_player_pos = player.global_position

	for m_var in _water_materials:
		if m_var is StandardMaterial3D:
			(m_var as StandardMaterial3D).uv1_offset.y += delta * 0.26

	for w_var in _animated_wheels:
		var wheel: Node3D = w_var as Node3D
		if wheel != null and is_instance_valid(wheel):
			wheel.rotation.x += delta * 1.2

	for rp_var in _water_ripples:
		var rd: Dictionary = rp_var
		var ph: float = float(rd["phase"]) + delta * float(rd["speed"])
		if ph > 1.0:
			ph -= 1.0
		rd["phase"] = ph
		var rmi: MeshInstance3D = rd["mesh"] as MeshInstance3D
		var rmat: StandardMaterial3D = rd["mat"] as StandardMaterial3D
		if rmi != null and is_instance_valid(rmi):
			var sc: float = 0.25 + ph * 0.85
			rmi.scale = Vector3(sc, 1.0, sc)
		if rmat != null:
			rmat.albedo_color.a = sin(ph * PI) * 0.52

	for sm_var in _smoke_puffs:
		var sd: Dictionary = sm_var
		var ph: float = float(sd["phase"]) + delta * float(sd["speed"])
		if ph > 1.0:
			ph -= 1.0
		sd["phase"] = ph
		var mi: MeshInstance3D = sd["mesh"] as MeshInstance3D
		if mi != null and is_instance_valid(mi):
			var orig: Vector3 = sd["origin"] as Vector3
			mi.position = orig + Vector3(ph * 2.2 + sin(_t * 1.6 + ph * 6.0) * 0.22, ph * 3.6, ph * 0.9)
			var sc: float = 0.55 + ph * 1.45
			mi.scale = Vector3(sc, sc * 0.85, sc)

	for b_var in _birds:
		var bd: Dictionary = b_var
		var bn: Node3D = bd["node"] as Node3D
		if bn != null and is_instance_valid(bn):
			var ang: float = _t * float(bd["speed"]) + float(bd["phase"])
			var ctr: Vector3 = bd["center"] as Vector3
			var rad: float = float(bd["radius"])
			bn.position = ctr + Vector3(cos(ang) * rad, sin(ang * 2.0) * 0.8, sin(ang) * rad)
			bn.rotation.y = -ang

	for an_var in _animal_agents:
		var an: Dictionary = an_var
		var nd: Node3D = an["node"] as Node3D
		if nd == null or not is_instance_valid(nd):
			continue
		var tgt: Vector3 = an["target"] as Vector3
		var diff := Vector3(tgt.x - nd.position.x, 0.0, tgt.z - nd.position.z)
		if diff.length() > 0.25:
			nd.position += diff.normalized() * float(an["speed"]) * delta
			nd.position.y = TERRACE_TERRAIN.get_height(nd.position.x, nd.position.z)
			nd.rotation.y = atan2(diff.x, diff.z)
		else:
			an["wait_t"] = float(an["wait_t"]) - delta
			if float(an["wait_t"]) <= 0.0:
				var anch: Vector3 = an["anchor"] as Vector3
				var spread: float = 4.5 if bool(an["is_dog"]) else 2.4
				an["target"] = anch + Vector3(_rng.randf_range(-spread, spread), 0.0, _rng.randf_range(-spread, spread))
				an["wait_t"] = _rng.randf_range(1.2, 3.6)

	_update_scroll_minimap(delta)

	for ag_var in _villager_agents:
		var ag: Dictionary = ag_var
		var holder: Node3D = ag.get("holder", null) as Node3D
		if holder == null or not is_instance_valid(holder):
			continue

		var tgt: Vector3 = ag["target"] as Vector3
		var diff := Vector3(tgt.x - holder.position.x, 0.0, tgt.z - holder.position.z)
		var spr: Sprite3D = ag.get("sprite", null) as Sprite3D
		var dust: CPUParticles3D = ag.get("dust", null) as CPUParticles3D
		var ph_v: float = float(ag.get("phase", 0.0))
		var lp_v: Node3D = ag.get("lp_rig", null) as Node3D
		if diff.length() > 0.35:
			var dir_n := diff.normalized()
			holder.position += dir_n * float(ag["speed"]) * delta
			holder.position.y = TERRACE_TERRAIN.get_height(holder.position.x, holder.position.z) + 0.04
			if lp_v != null and is_instance_valid(lp_v):
				var tgt_y: float = atan2(-dir_n.x, -dir_n.z)
				ag["yaw"] = lerp_angle(float(ag.get("yaw", 0.0)), tgt_y, minf(1.0, delta * 9.0))
				lp_v.rotation.y = float(ag["yaw"])
				lp_v.update_pose(delta, "walk", 0.56, 0.0, _t + ph_v)
			if dust != null and is_instance_valid(dust):
				dust.emitting = true
			var idx: int = int(ag.get("interact_idx", -1))
			if player != null and idx >= 0 and idx < player.interactables.size():
				player.interactables[idx]["pos"] = holder.position
		else:
			holder.position.y = TERRACE_TERRAIN.get_height(holder.position.x, holder.position.z) + 0.04
			if lp_v != null and is_instance_valid(lp_v):
				var is_v_talking: bool = float(ag.get("bark_show_t", 0.0)) > 0.0
				var v_state: String = "talk" if is_v_talking else ("work" if (bool(ag.get("is_artisan", false)) and _night_factor < 0.65) else "idle")
				lp_v.update_pose(delta, v_state, 0.0, 0.0, _t + ph_v)
			if dust != null and is_instance_valid(dust):
				dust.emitting = false
			ag["wait_t"] = float(ag["wait_t"]) - delta
			if float(ag["wait_t"]) <= 0.0:
				var patrol: Array = ag["patrol"] as Array
				if patrol.size() > 1:
					var nxt: int = (int(ag["patrol_i"]) + 1) % patrol.size()
					ag["patrol_i"] = nxt
					ag["target"] = patrol[nxt] as Vector3
				else:
					var anch: Vector3 = ag["anchor"] as Vector3
					ag["target"] = anch + Vector3(_rng.randf_range(-4.2, 4.2), 0.04, _rng.randf_range(-3.2, 3.2))
				ag["wait_t"] = _rng.randf_range(2.8, 6.0)

		var bark_lbl: Label3D = ag.get("bark", null) as Label3D
		if bark_lbl != null:
			if float(ag["bark_show_t"]) > 0.0:
				ag["bark_show_t"] = float(ag["bark_show_t"]) - delta
				if float(ag["bark_show_t"]) <= 0.0:
					bark_lbl.text = ""
			else:
				ag["bark_t"] = float(ag["bark_t"]) - delta
				if float(ag["bark_t"]) <= 0.0:
					var paired: bool = false
					for other_var in _villager_agents:
						var oth: Dictionary = other_var
						if str(oth["id"]) == str(ag["id"]) or float(oth["bark_show_t"]) > 0.0:
							continue
						var oh: Node3D = oth.get("holder", null) as Node3D
						if oh != null and is_instance_valid(oh) and oh.position.distance_to(holder.position) < 6.5:
							var pair: Array = SOCIAL_PAIRS_FA[_rng.randi() % SOCIAL_PAIRS_FA.size()]
							bark_lbl.text = str(pair[0])
							ag["bark_show_t"] = 4.2
							ag["bark_t"] = _rng.randf_range(14.0, 26.0)
							var obark: Label3D = oth.get("bark", null) as Label3D
							if obark != null:
								obark.text = str(pair[1])
								oth["bark_show_t"] = 4.2
								oth["bark_t"] = _rng.randf_range(14.0, 26.0)
							var to_o: Vector3 = oh.position - holder.position
							if lp_v != null and is_instance_valid(lp_v):
								ag["yaw"] = atan2(-to_o.x, -to_o.z)
								lp_v.rotation.y = float(ag["yaw"])
							var olp: Node3D = oth.get("lp_rig", null) as Node3D
							if olp != null and is_instance_valid(olp):
								oth["yaw"] = atan2(to_o.x, to_o.z)
								olp.rotation.y = float(oth["yaw"])
							paired = true
							break
					if not paired:
						bark_lbl.text = str(AMBIENT_BARKS_FA[_rng.randi() % AMBIENT_BARKS_FA.size()])
						ag["bark_show_t"] = 3.8
						ag["bark_t"] = _rng.randf_range(12.0, 24.0)

		var hl_d: Dictionary = ag.get("hand_lantern", {})
		var hl_r: Node3D = hl_d.get("root", null) as Node3D
		if hl_r != null and is_instance_valid(hl_r):
			var show_hl: bool = _night_factor > 0.35
			hl_r.visible = show_hl
			if show_hl:
				var side_x: float = -0.40 if (spr != null and spr.flip_h) else 0.40
				hl_r.position.x = side_x
				hl_r.position.y = 0.88 + sin(_t * 5.2 + ph_v) * 0.04
				var hlm: StandardMaterial3D = hl_d.get("halo_mat", null) as StandardMaterial3D
				if hlm != null:
					hlm.albedo_color.a = clampf(0.42 * _night_factor * (0.88 + 0.12 * sin(_t * 7.2 + ph_v)), 0.0, 0.50)


func _trigger_cinematic_focus(duration: float = 5.5) -> void:
	_cinematic_focus_timer = duration
	if player != null:
		_cinematic_origin_pos = player.global_position
		player.is_talking = true


func _handle_region_interact(key: String) -> void:
	if key == "story:overlook":
		_trigger_cinematic_focus(6.5)
		show_quest_dlg({}, "چشم‌انداز دره پلکانی چنار (تراز EL-6)", "از این بلندا تمام شش پله سنگی روستا، بام-حیاط‌های کاهگلی، پیچ‌وخم رودخانه زاگرس و کاروان‌های راه شاهی زیر پای شماست. آب قنات از همین دامنه شمالی جان به تمام دره می‌بخشد.")
		return
	if key == "story:noticeboard":
		_trigger_cinematic_focus(5.5)
		show_quest_dlg({}, "تابلوی اعلانات میدان چنار", "• کاروان ادویه و ابریشم پارس بیرون دروازه شرقی اتراق کرده است.\n• استاد آهنگر (W04) به دنبال زغال بلوط تازه از کوره غربی است.\n• هشدار نگهبانان: شب‌ها از اردوگاه راهزنان جنوب شرقی دوری کنید!")
		return
	if key == "portal:persis":
		SSNESceneFlow.change_scene(PERSIS_SCENE)
		return
	if key == "inspect:L01":
		_trigger_cinematic_focus(6.0)
		if _zone_world_pos.has("L01"): FX_KIT.spawn_interact_burst(_world_root, _zone_world_pos["L01"] as Vector3, "lapis")
		var b: Dictionary = _building_info.get("L01", {})
		var spaces_arr: Array = b.get("rooms_and_spaces", [])
		var spaces_str := PackedStringArray()
		for s in spaces_arr:
			spaces_str.append(str(s))
		var body_txt := "مظهر قنات کهن و ستون سنگ سیاه بی‌نام در بلندای شمالی روستا.\n" + " • ".join(spaces_str)
		show_quest_dlg({}, "سنگ بی‌نام و مظهر قنات (L01)", body_txt)
		return
	if key == "station:C01":
		_trigger_cinematic_focus(5.0)
		if _zone_world_pos.has("C01"): FX_KIT.spawn_interact_burst(_world_root, _zone_world_pos["C01"] as Vector3, "water")
		if SSNEPlayerState != null and SSNEPlayerState.has_method("heal"):
			SSNEPlayerState.heal(30)
		show_quest_dlg({}, "حوض هشت‌ضلعی میدان چنار", "جرعه‌ای از آب خنک قنات زاگرس نوشیدید. چنار کهن قرن‌هاست سایه بر قلب آبادی انداخته است.")
		return
	if key == "station:W03":
		_trigger_cinematic_focus(5.0)
		if _zone_world_pos.has("W03"): FX_KIT.spawn_interact_burst(_world_root, _zone_world_pos["W03"] as Vector3, "steam")
		if SSNEPlayerState != null and SSNEPlayerState.has_method("heal"):
			SSNEPlayerState.heal(25)
		show_quest_dlg({}, "نانوایی سنتی چنار (W03)", "نان داغ تازه از تنور گلی بیرون آمده؛ بوی گندم آسیاب آبی سراسر میدان را پر کرده است.")
		return
	if key == "station:W02":
		_trigger_cinematic_focus(5.0)
		if _zone_world_pos.has("W02"): FX_KIT.spawn_interact_burst(_world_root, _zone_world_pos["W02"] as Vector3, "water")
		show_quest_dlg({}, "آسیاب آبی چنار (W02)", "چرخ چوبی بلوط با نیروی نهر پرفشار رودخانه می‌چرخد و گندم مزارع پلکانی جنوب را آرد می‌کند.")
		return
	if key == "station:W04":
		_trigger_cinematic_focus(5.0)
		if _zone_world_pos.has("W04"): FX_KIT.spawn_interact_burst(_world_root, _zone_world_pos["W04"] as Vector3, "sparks")
		show_quest_dlg({}, "آهنگری و کوره ذوب (W04)", "اخگرهای زغال بلوط در کوره می‌درخشد. استاد آهنگر تیغه‌های داس، نعل اسب و نیزه‌های نگهبانان دروازه را اینجا می‌کوبد.")
		return
	if key == "station:W05":
		_trigger_cinematic_focus(5.0)
		if _zone_world_pos.has("W05"): FX_KIT.spawn_interact_burst(_world_root, _zone_world_pos["W05"] as Vector3, "steam")
		show_quest_dlg({}, "سفالگری و کوره گلی (W05)", "کوزه‌های آب و الواح گلی خام بایگانی آذربد از خاک رس ساحل رودخانه اینجا شکل می‌گیرند و پخته می‌شوند.")
		return
	if key == "station:W06":
		_trigger_cinematic_focus(5.0)
		if _zone_world_pos.has("W06"): FX_KIT.spawn_interact_burst(_world_root, _zone_world_pos["W06"] as Vector3, "sparks")
		show_quest_dlg({}, "کارگاه مسگری چنار (W06)", "فانوس‌های مسی معابر، پیه‌سوزهای خانه‌ها و دیگ‌های چکش‌کاری‌شده روستا با مس زاگرس و زغال بلوط اینجا ساخته می‌شوند.")
		return
	if key == "station:W11":
		_trigger_cinematic_focus(5.0)
		if _zone_world_pos.has("W11"): FX_KIT.spawn_interact_burst(_world_root, _zone_world_pos["W11"] as Vector3, "herbs")
		show_quest_dlg({}, "عطاری گیاهان زاگرس (W11)", "آویشن کوهی، شیرین‌بیان، گل‌گاوزبان و عصاره انار برای مسافران راه شاهی و اهالی روستا آماده است.")
		return
	if key.begins_with("harvest:"):
		var now_s: float = float(Time.get_ticks_msec()) * 0.001
		var ready_at: float = float(_harvest_cooldowns.get(key, 0.0))
		if now_s < ready_at:
			var wait_s: int = int(ceil(ready_at - now_s))
			if player != null:
				player.combat_feedback.emit("این بوته تازه چیده شده (%d ثانیه تا رویش دوباره)" % wait_s)
			return
		_harvest_cooldowns[key] = now_s + 90.0
		var hinfo: Dictionary = _harvest_nodes.get(key, {}) as Dictionary
		var hpos: Vector3 = hinfo.get("pos", Vector3.ZERO) as Vector3
		var hgem: Node3D = hinfo.get("gem", null) as Node3D
		if hgem != null and is_instance_valid(hgem):
			hgem.visible = false
		FX_KIT.spawn_interact_burst(_world_root, hpos + Vector3(0.0, 0.8, 0.0), "herbs")
		if player != null:
			var is_z: bool = bool(hinfo.get("is_zereshk", false))
			var reward_item: String = "food_sangak" if is_z else "potion_elixir"
			player.add_bag_item(reward_item, 1)
			if SSNEPlayerState != null:
				if SSNEPlayerState.has_method("heal_hp"):
					SSNEPlayerState.call("heal_hp", 14.0)
				elif SSNEPlayerState.has_method("heal"):
					SSNEPlayerState.call("heal", 14.0)
				if SSNEPlayerState.has_method("add_xp"):
					SSNEPlayerState.call("add_xp", 18)
			player.combat_feedback.emit("🌿 برداشت موفق! (+۱۸ تجربه و ذخیره در کیف)")
		return
	if key.begins_with("villager:"):
		var vid := key.substr(9)
		var phase_key: String = str(TIME_PHASES[_phase_index])
		var phase_fa: String = str(TIME_LABELS_FA.get(phase_key, phase_key))
		for ag_var in _villager_agents:
			var ag: Dictionary = ag_var
			if str(ag["id"]) == vid:
				_trigger_cinematic_focus(5.5)
				var vh: Node3D = ag.get("holder", null) as Node3D
				var vlp: Node3D = ag.get("lp_rig", null) as Node3D
				if player != null and vh != null and is_instance_valid(vh) and vlp != null and is_instance_valid(vlp):
					var to_p: Vector3 = player.global_position - vh.position
					ag["yaw"] = atan2(-to_p.x, -to_p.z)
					vlp.rotation.y = float(ag["yaw"])
				var v: Dictionary = ag["data"]
				var name_fa := str(v.get("name_fa", vid))
				var role_fa := str(v.get("role_fa", ""))
				var act_now := str(v.get(phase_key, role_fa))
				var body_txt := "نقش: " + role_fa + "\nفعالیت در " + phase_fa + ": " + act_now
				show_quest_dlg({}, name_fa, body_txt)
				return


func _get_world_map_data(cfg: Dictionary) -> Dictionary:
	var c01: Vector3 = _zone_world_pos.get("C01", Vector3.ZERO) as Vector3
	var l01: Vector3 = _zone_world_pos.get("L01", Vector3(8.0, 0.0, -36.0)) as Vector3
	var c02: Vector3 = _zone_world_pos.get("C02", Vector3(36.0, 0.0, -3.0)) as Vector3
	var h02: Vector3 = _zone_world_pos.get("H02", Vector3(14.0, 0.0, -14.0)) as Vector3
	var w02: Vector3 = _zone_world_pos.get("W02", Vector3(-24.0, 0.0, -8.0)) as Vector3
	var w03: Vector3 = _zone_world_pos.get("W03", Vector3(-6.0, 0.0, 4.0)) as Vector3
	var w04: Vector3 = _zone_world_pos.get("W04", Vector3(-16.0, 0.0, 14.0)) as Vector3
	var w05: Vector3 = _zone_world_pos.get("W05", Vector3(-22.0, 0.0, 20.0)) as Vector3
	var w06: Vector3 = _zone_world_pos.get("W06", Vector3(16.0, 0.0, 12.0)) as Vector3
	var w11: Vector3 = _zone_world_pos.get("W11", Vector3(10.0, 0.0, 4.0)) as Vector3
	var forest: Vector3 = _zone_world_pos.get("FOREST", Vector3(-44.0, 0.0, -18.0)) as Vector3
	var wheat: Vector3 = _zone_world_pos.get("AGR-WHEAT", Vector3(8.0, 0.0, 38.0)) as Vector3

	var landmarks: Array = [
		{"id": "C01", "name_fa": "میدان چنار", "pos": c01, "color": Color(0.26, 0.78, 0.84, 1.0)},
		{"id": "L01", "name_fa": "سنگ بی‌نام و قنات", "pos": l01, "color": Color(0.96, 0.80, 0.36, 1.0)},
		{"id": "H02", "name_fa": "بایگانی آذربد", "pos": h02, "color": Color(0.92, 0.72, 0.38, 1.0)},
		{"id": "C02", "name_fa": "کاروانسرای راه شاهی", "pos": c02, "color": Color(0.84, 0.62, 0.32, 1.0)},
		{"id": "W02", "name_fa": "آسیاب آبی", "pos": w02, "color": Color(0.42, 0.72, 0.88, 1.0)},
		{"id": "W03", "name_fa": "نانوایی", "pos": w03, "color": Color(0.86, 0.64, 0.36, 1.0)},
		{"id": "W04", "name_fa": "آهنگری", "pos": w04, "color": Color(0.90, 0.48, 0.26, 1.0)},
		{"id": "W05", "name_fa": "سفالگری", "pos": w05, "color": Color(0.76, 0.56, 0.38, 1.0)},
		{"id": "W06", "name_fa": "مسگری", "pos": w06, "color": Color(0.82, 0.52, 0.28, 1.0)},
		{"id": "W11", "name_fa": "عطاری", "pos": w11, "color": Color(0.42, 0.82, 0.50, 1.0)},
		{"id": "FOREST", "name_fa": "جنگل بلوط", "pos": forest, "color": Color(0.32, 0.66, 0.36, 1.0)},
		{"id": "AGR-WHEAT", "name_fa": "گندمزار جنوب", "pos": wheat, "color": Color(0.86, 0.76, 0.36, 1.0)},
		{"id": "BANDIT-CAMP", "name_fa": "اردوگاه راهزنان (آزمون نبرد)", "pos": Vector3(12.0, 0.05, 22.0), "color": Color(0.96, 0.24, 0.20, 1.0)},
	]

	return {
		"region_title_fa": str(cfg.get("title_fa", "روستای چنار")),
		"world_half_x": float(cfg.get("world_half_x", 110.0)),
		"world_half_z": float(cfg.get("world_half_z", 90.0)),
		"landmarks": landmarks,
		"quest_zones": {
			"QST-B1-001_zone": l01,
			"QST-B1-001_radius": 16.0,
			"QST-B1-001_turnin": h02,
			"QST-B1-002_zone": (l01 + c02) * 0.5,
			"QST-B1-002_radius": 18.0,
			"QST-B1-002_turnin": h02,
			"QST-B1-003_zone": c02,
			"QST-B1-003_radius": 18.0,
			"QST-B1-003_turnin": c02 + Vector3(-2.0, 0.0, 6.0),
			"M15-MAIN-C1_zone": c01,
			"M15-MAIN-C1_radius": 15.0,
			"M15-MAIN-C1_turnin": h02,
		},
	}


func _populate_scroll_minimap_cartography() -> void:
	if _scroll_minimap == null:
		return
	var bldgs: Array = []
	for bid in _zone_world_pos.keys():
		var bp: Vector3 = _zone_world_pos[bid] as Vector3
		var k: String = str(bid)
		if k.begins_with("AGR-") or k == "FOREST":
			continue
		var is_plz: bool = (k == "C01" or k == "C02")
		var sz: Vector2 = Vector2(12.0, 10.0) if is_plz else Vector2(6.5, 5.5)
		bldgs.append({"pos": bp, "size": sz, "is_plaza": is_plz})

	var river: Array = [
		_plan_to_world(48.0, 178.0), _plan_to_world(56.0, 152.0),
		_plan_to_world(64.0, 126.0), _plan_to_world(62.0, 100.0),
		_plan_to_world(56.0, 74.0),  _plan_to_world(64.0, 48.0),
		_plan_to_world(74.0, 24.0),  _plan_to_world(84.0, 2.0),
	]
	var roads: Array = [
		[_plan_to_world(12.0, 98.0), _plan_to_world(60.0, 88.0)],
		[_plan_to_world(60.0, 88.0), _plan_to_world(110.0, 90.0)],
		[_plan_to_world(110.0, 90.0), _plan_to_world(144.0, 92.0)],
		[_plan_to_world(144.0, 92.0), _plan_to_world(216.0, 86.0)],
		[_plan_to_world(110.0, 90.0), _plan_to_world(120.0, 162.0)],
		[_plan_to_world(110.0, 90.0), _plan_to_world(128.0, 12.0)],
	]
	var trees: Array = [
		{"pos": _plan_to_world(38.0, 76.0), "is_cypress": false},
		{"pos": _plan_to_world(54.0, 42.0), "is_cypress": false},
		{"pos": _plan_to_world(70.0, 26.0), "is_cypress": false},
		{"pos": _plan_to_world(96.0, 134.0), "is_cypress": true},
		{"pos": _plan_to_world(114.0, 134.0), "is_cypress": true},
		{"pos": _plan_to_world(76.0, 86.0), "is_cypress": true},
		{"pos": _plan_to_world(108.0, 86.0), "is_cypress": true},
		{"pos": _plan_to_world(142.0, 86.0), "is_cypress": true},
		{"pos": _plan_to_world(30.0, 128.0), "is_cypress": false},
		{"pos": _plan_to_world(148.0, 114.0), "is_cypress": false},
	]
	_scroll_minimap.call("configure_static_map", bldgs, river, roads, trees)


func _update_scroll_minimap(delta: float) -> void:
	if _scroll_minimap == null or player == null or not is_instance_valid(player):
		return
	_game_clock_minutes = fposmod(_game_clock_minutes + delta * 0.25, 1440.0)
	var hh: int = int(floor(_game_clock_minutes / 60.0))
	var mm: int = int(_game_clock_minutes) % 60
	var clock_s: String = "%02d:%02d" % [hh, mm]

	var date_str: String = "🍂 ۱۶ مهر • " + clock_s
	if _calendar != null:
		var di: Dictionary = _calendar.get_date_info()
		date_str = "%s %d %s (%s) • %s" % [
			str(di["icon"]), int(di["day_of_month"]), str(di["month_fa"]), str(di["season_fa"]), clock_s
		]

	var loc_str: String = "📍 روستای چنار • " + _current_district_fa
	var cur_ppos: Vector3 = player.global_position
	var ly = player.get("_lowpoly_yaw")
	if ly != null:
		_cached_player_yaw = float(ly)
	else:
		var dp: Vector3 = cur_ppos - _last_minimap_ppos
		if Vector2(dp.x, dp.z).length() > 0.015:
			_cached_player_yaw = atan2(-dp.x, -dp.z)
	_last_minimap_ppos = cur_ppos
	var p_yaw: float = _cached_player_yaw

	var en_pts: Array = []
	for en in get_tree().get_nodes_in_group("ssne_enemies"):
		if en is Node3D and is_instance_valid(en):
			if en.get("hp") == null or int(en.get("hp")) > 0:
				en_pts.append((en as Node3D).global_position)

	var npc_pts: Array = []
	for ag_var in _villager_agents:
		var h: Node3D = (ag_var as Dictionary).get("holder", null) as Node3D
		if h != null and is_instance_valid(h):
			npc_pts.append(h.global_position)

	_scroll_minimap.call("update_live_state", player.global_position, p_yaw, date_str, loc_str, en_pts, npc_pts)
