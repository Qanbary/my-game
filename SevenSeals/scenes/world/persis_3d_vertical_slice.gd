extends Node3D
## ==============================================================================
## SEVEN SEALS — BOOK I: PERSIS 3D VERTICAL SLICE (V2 QUALITY RECONSTRUCTION)
## ==============================================================================
## Stylized Low-Poly 3D Isometric RPG — Visual Quality Benchmark (~500 BCE)
## Completely isolated from production persis_starting_settlement.tscn & SSNE3DPlayer.
## V2 Reconstruction Upgrades:
##  1. Character Reconstruction: Heroic 26-joint SSNELowPolyHumanoidRig + V2 sculpted
##     facial readability (brow, nose, Achaemenid beard/hair) + beveled lamellar armor,
##     double-tier pauldrons & distinct Drawn/Sheathed weapon states.
##  2. Environment Reconstruction: Foreground (Qanat, arched stone bridge, reeds,
##     pomegranates), Middle-ground (Persis Hypostyle Archive Hall, Courtyard Market &
##     Kahgel Residence, East Achaemenid Garden Wall & Arched Gate, worn stone transitions),
##     Background (layered Zagros/Persis limestone mountain ridge on North/NW horizon).
##  3. Balanced Lighting & Color: Corrected orange/yellow overexposure -> crisp warm-neutral
##     Persian daylight + cool sky fill + ACES tonemap, readable shadows & clear figure-ground contrast.
##  4. Camera & Equipment Inspection: Refined 3/4 Isometric camera (32 deg FOV + Ortho A/B)
##     plus smooth Equipment Inspection close-up framing when inspecting gear.
##  5. Clean Persian RTL Mobile HUD + Compact Persis Vertical Slice Mini-Map.
## ==============================================================================

const HUMANOID_RIG = preload("res://scripts/character/ssne_lowpoly_humanoid_rig.gd")
const MODULAR_EQUIP = preload("res://scripts/character/ssne_3d_modular_equipment.gd")
const ARCH_PRES = preload("res://scripts/world/ssne_zagros_arch_presentation_kit.gd")
const FLORA_KIT = preload("res://scripts/world/ssne_zagros_flora_kit.gd")

# --- Refined Isometric Three-Quarter Camera Standard ---
const ISO_PITCH_DEG: float = -36.5
const ISO_YAW_DEG: float = 30.0
const ISO_DEFAULT_DIST: float = 17.5
const ISO_MIN_DIST: float = 13.0
const ISO_MAX_DIST: float = 24.0
const ISO_FOV_DEG: float = 32.0
const ISO_ORTHO_SIZE: float = 13.0

# --- Smooth Locomotion Physics ---
const WALK_SPEED: float = 3.2
const RUN_SPEED: float = 6.2
const SPRINT_SPEED: float = 8.4
const ACCEL_RATE: float = 14.0
const DECEL_RATE: float = 12.0
const TURN_SPEED: float = 9.5

var _world_root: Node3D = null
var _camera: Camera3D = null
var _sun_light: DirectionalLight3D = null
var _sky_fill: DirectionalLight3D = null
var _cam_dist: float = ISO_DEFAULT_DIST
var _cam_ortho: bool = false
var _inspect_cam_active: bool = false
var _inspect_blend: float = 0.0
var _cam_target_pos: Vector3 = Vector3.ZERO
var _cam_lookahead: Vector3 = Vector3.ZERO

# Player Character & Modular Equipment
var _player_body: CharacterBody3D = null
var _player_rig: Node3D = null
var _player_equip: SSNE3DModularEquipment = null
var _player_yaw: float = 0.0
var _player_turn_lean: float = 0.0
var _player_state: String = "idle"
var _action_timer: float = 0.0
var _combo_step: int = 0
var _sprint_mode: bool = true

# NPC (Master Scribe Azarbod)
var _npc_root: Node3D = null
var _npc_rig: Node3D = null
var _npc_talk_timer: float = 0.0
var _npc_prompt_lbl: Label3D = null

# Animated Props
var _brazier_flames: Array = []
var _brazier_lights: Array = []
var _sim_t: float = 0.0

# Mobile Touch & UI
var _touch_move_vec: Vector2 = Vector2.ZERO
var _joy_touch_idx: int = -1
var _joy_origin: Vector2 = Vector2.ZERO
var _joy_bg: Panel = null
var _joy_knob: Panel = null
var _feedback_lbl: Label = null
var _feedback_t: float = 0.0
var _dlg_panel: PanelContainer = null
var _dlg_body: Label = null
var _equip_panel: PanelContainer = null
var _cam_mode_btn: Button = null
var _gait_btn: Button = null
var _draw_btn: Button = null
var _minimap_player_dot: ColorRect = null


func _ready() -> void:
	_world_root = Node3D.new()
	_world_root.name = "PersisVerticalSliceWorld3D"
	add_child(_world_root)

	_setup_lighting_and_atmosphere()
	_build_persis_ground_and_qanat()
	_build_achaemenid_archive_hall(Vector3(0.0, 0.0, -11.5))
	_build_market_residence(Vector3(-12.5, 0.0, 2.5))
	_build_east_garden_wall_and_gate(Vector3(12.8, 0.0, -2.5))
	_build_background_zagros_ridge()
	_build_courtyard_props_and_flora()
	_spawn_3d_player(Vector3(0.0, 0.05, 5.2))
	_spawn_3d_npc(Vector3(4.6, 0.05, -2.2))
	_setup_isometric_camera()
	_build_vertical_slice_hud()
	_show_feedback("برش عمودی سه‌بعدی پارس (نسخه بازسازی‌شده) آماده است")


# ==============================================================================
# 1. BALANCED PERSIAN DAYLIGHT & ATMOSPHERE (Zero Orange Overexposure)
# ==============================================================================
func _setup_lighting_and_atmosphere() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.56, 0.70, 0.84, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.57, 0.65, 1.0)
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.00
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.80, 0.78, 1.0)
	env.fog_density = 0.0036
	env.glow_enabled = true
	env.glow_intensity = 0.16
	env.glow_bloom = 0.05

	var we := WorldEnvironment.new()
	we.name = "PersisVSWorldEnvironment"
	we.environment = env
	add_child(we)

	# Warm-neutral Persian daylight key sun (eliminates heavy orange washout)
	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "PersisKeySun"
	_sun_light.rotation_degrees = Vector3(-38.0, -40.0, 0.0)
	_sun_light.light_color = Color(1.0, 0.94, 0.84)
	_sun_light.light_energy = 1.08
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun_light.directional_shadow_max_distance = 58.0
	_sun_light.shadow_bias = 0.05
	_sun_light.shadow_normal_bias = 1.15
	_sun_light.shadow_blur = 1.10
	add_child(_sun_light)

	# Opposing Cool Sky Fill (clean figure-ground separation, readable shadow detail)
	_sky_fill = DirectionalLight3D.new()
	_sky_fill.name = "PersisSkyFill"
	_sky_fill.rotation_degrees = Vector3(-30.0, 140.0, 0.0)
	_sky_fill.light_color = Color(0.66, 0.78, 0.96)
	_sky_fill.light_energy = 0.48
	_sky_fill.shadow_enabled = false
	add_child(_sky_fill)


# ==============================================================================
# 2. PERSIAN GROUND TRANSITIONS, COURTYARD & ANIMATED QANAT + BRIDGE
# ==============================================================================
func _make_mat(col: Color, rough: float = 0.88, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, with_collider: bool = false, yaw_deg: float = 0.0, pitch_deg: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
	parent.add_child(mi)
	if with_collider:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = sz
		cs.shape = bx
		sb.position = pos
		sb.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)
		sb.add_child(cs)
		parent.add_child(sb)
	return mi


func _add_cyl(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, segs: int = 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _make_qanat_water_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_col : source_color = vec3(0.12, 0.44, 0.50);
uniform vec3 shallow_col : source_color = vec3(0.24, 0.64, 0.70);
uniform vec3 foam_col : source_color = vec3(0.92, 0.96, 0.98);

void fragment() {
	float edge = abs(UV.y - 0.5) * 2.0;
	float flow = UV.x * 16.0 - TIME * 1.4;
	float w = sin(flow + sin(UV.y * 10.0) * 1.2) * 0.5 + 0.5;
	vec3 col = mix(deep_col, shallow_col, smoothstep(0.25, 0.92, edge) * 0.6 + w * 0.25);
	float foam = smoothstep(0.76, 0.96, edge) * (0.55 + 0.45 * w);
	col = mix(col, foam_col, foam);
	ALBEDO = col;
	ALPHA = 0.90;
	ROUGHNESS = 0.12;
	SPECULAR = 0.78;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func _build_persis_ground_and_qanat() -> void:
	var earth_mat := ARCH_PRES.make_kahgel_shader(Color(0.72, 0.62, 0.48), 0.08)
	var plaza_mat := ARCH_PRES.make_stone_plinth_shader()
	var kerb_mat := _make_mat(Color(0.80, 0.75, 0.66), 0.84)
	var wear_stone := _make_mat(Color(0.70, 0.64, 0.54), 0.90)
	var mosaic_mat := _make_mat(Color(0.20, 0.36, 0.56), 0.76)
	var gold_inlay := _make_mat(Color(0.82, 0.68, 0.34), 0.54, 0.35)
	var water_mat := _make_qanat_water_shader()

	# 1. Sun-baked Persis compacted-earth base (walkable floor collider)
	var ground := _add_box(_world_root, Vector3(0.0, -0.5, 0.0), Vector3(110.0, 1.0, 96.0), earth_mat, true)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2. Central Dressed Limestone Courtyard + Carved Stone Kerbs
	var plaza := _add_box(_world_root, Vector3(0.0, 0.015, 0.5), Vector3(17.5, 0.05, 16.5), plaza_mat, false)
	plaza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_box(_world_root, Vector3(0.0, 0.05, 8.85), Vector3(18.1, 0.12, 0.45), kerb_mat)
	_add_box(_world_root, Vector3(-8.85, 0.05, 0.5), Vector3(0.45, 0.12, 16.9), kerb_mat)
	_add_box(_world_root, Vector3(8.85, 0.05, 0.5), Vector3(0.45, 0.12, 16.9), kerb_mat)

	# Natural stepping-stone transitions from plaza to Market (West) and Garden Gate (East)
	var step_stones: Array[Vector3] = [
		Vector3(-9.8, 0.025, 3.2), Vector3(-10.8, 0.025, 4.0), Vector3(-9.6, 0.025, 5.2),
		Vector3(9.8, 0.025, -1.8), Vector3(11.0, 0.025, -2.4), Vector3(10.2, 0.025, 4.4),
		Vector3(0.0, 0.025, 14.0), Vector3(1.1, 0.025, 15.1), Vector3(-1.2, 0.025, 15.4),
	]
	for sp: Vector3 in step_stones:
		_add_box(_world_root, sp, Vector3(1.15, 0.04, 0.85), wear_stone, false, 12.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 3. Ceremonial Achaemenid Processional Runner leading North to the Archive Hall
	_add_box(_world_root, Vector3(0.0, 0.042, -1.6), Vector3(3.6, 0.03, 11.4), kerb_mat, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_box(_world_root, Vector3(0.0, 0.058, -1.6), Vector3(2.2, 0.02, 10.6), mosaic_mat, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_box(_world_root, Vector3(-1.25, 0.062, -1.6), Vector3(0.14, 0.02, 10.8), gold_inlay, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_box(_world_root, Vector3(1.25, 0.062, -1.6), Vector3(0.14, 0.02, 10.8), gold_inlay, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4. Foreground Sunken Stone-Lined Qanat Waterway + Arched Limestone Footbridge
	_add_box(_world_root, Vector3(0.0, 0.04, 11.2), Vector3(54.0, 0.06, 2.4), water_mat, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_box(_world_root, Vector3(0.0, 0.18, 9.85), Vector3(54.0, 0.36, 0.48), kerb_mat)
	_add_box(_world_root, Vector3(0.0, 0.18, 12.55), Vector3(54.0, 0.36, 0.48), kerb_mat)

	# Arched Limestone Footbridge over the Qanat at x = 0.0
	_add_box(_world_root, Vector3(0.0, 0.22, 11.2), Vector3(3.8, 0.24, 3.6), kerb_mat, true)
	for side: float in [-1.0, 1.0]:
		_add_box(_world_root, Vector3(side * 1.75, 0.56, 11.2), Vector3(0.32, 0.58, 3.5), kerb_mat, true)
		_add_box(_world_root, Vector3(side * 1.75, 0.90, 11.2), Vector3(0.40, 0.12, 3.65), plaza_mat)

	# Perimeter invisible collision bounds
	_add_box(_world_root, Vector3(0.0, 2.5, -18.5), Vector3(48.0, 5.0, 1.0), kerb_mat, true).visible = false
	_add_box(_world_root, Vector3(0.0, 2.5, 17.5), Vector3(48.0, 5.0, 1.0), kerb_mat, true).visible = false
	_add_box(_world_root, Vector3(-21.5, 2.5, 0.0), Vector3(1.0, 5.0, 40.0), kerb_mat, true).visible = false
	_add_box(_world_root, Vector3(21.5, 2.5, 0.0), Vector3(1.0, 5.0, 40.0), kerb_mat, true).visible = false


# ==============================================================================
# 3. MIDDLE-GROUND: PERSIS HYPOSTYLE ARCHIVE HALL (Achaemenid Monumental)
# ==============================================================================
func _build_achaemenid_archive_hall(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "AchaemenidArchiveHall3D"
	root.position = origin
	_world_root.add_child(root)

	var stone_plinth := ARCH_PRES.make_stone_plinth_shader()
	var limestone := _make_mat(Color(0.84, 0.79, 0.69), 0.82)
	var kahgel := ARCH_PRES.make_kahgel_shader(Color(0.80, 0.70, 0.55), 0.14)
	var lapis := _make_mat(Color(0.16, 0.34, 0.58), 0.48)
	var gold := _make_mat(Color(0.86, 0.70, 0.32), 0.36, 0.64)
	var timber := ARCH_PRES.make_timber_shader(Color(0.36, 0.24, 0.14))
	var orosi := ARCH_PRES.make_orosi_window_shader()

	# Grounded Stepped Limestone Platform
	_add_box(root, Vector3(0.0, -0.35, 0.0), Vector3(15.2, 1.50, 9.8), stone_plinth, true)
	_add_box(root, Vector3(0.0, 0.52, 0.2), Vector3(14.2, 0.32, 9.0), limestone)
	_add_box(root, Vector3(0.0, 0.14, 5.15), Vector3(5.0, 0.28, 0.95), limestone, true)
	_add_box(root, Vector3(0.0, 0.38, 4.65), Vector3(4.5, 0.26, 0.75), limestone, true)

	# Main Inner Sanctuary Hall Volume
	_add_box(root, Vector3(0.0, 3.05, -1.2), Vector3(11.8, 4.8, 5.8), kahgel, true)
	# Lapis-Lazuli Glazed Entablature Frieze + Gold Rosette Moulding
	_add_box(root, Vector3(0.0, 5.55, 0.2), Vector3(13.6, 0.65, 8.6), lapis)
	_add_box(root, Vector3(0.0, 5.95, 0.2), Vector3(13.9, 0.18, 8.9), gold)
	_add_box(root, Vector3(0.0, 6.22, 0.2), Vector3(13.4, 0.38, 8.4), limestone)

	# Stepped Persepolis Merlons along the front cornice
	for mi: int in range(9):
		var mx: float = lerpf(-5.8, 5.8, float(mi) / 8.0)
		_add_box(root, Vector3(mx, 6.56, 4.28), Vector3(0.68, 0.34, 0.24), limestone)
		_add_box(root, Vector3(mx, 6.82, 4.28), Vector3(0.42, 0.26, 0.22), limestone)
		_add_box(root, Vector3(mx, 7.02, 4.28), Vector3(0.18, 0.18, 0.20), gold)

	# 4 Monumental Fluted Achaemenid Portico Columns with Bull-Horn Capitals
	for cx: float in [-5.2, -2.1, 2.1, 5.2]:
		_add_box(root, Vector3(cx, 0.84, 3.65), Vector3(0.98, 0.32, 0.98), limestone)
		_add_cyl(root, Vector3(cx, 1.12, 3.65), 0.38, 0.44, 0.28, limestone, 10)
		_add_cyl(root, Vector3(cx, 3.10, 3.65), 0.26, 0.30, 3.72, limestone, 12)
		_add_box(root, Vector3(cx, 5.06, 3.65), Vector3(0.88, 0.28, 0.62), gold)
		_add_box(root, Vector3(cx, 5.26, 3.65), Vector3(1.22, 0.22, 0.56), limestone)

	# Recessed Monumental Double Oak Portal & Flanking Orosi Lattice Windows
	_add_box(root, Vector3(0.0, 2.25, 1.76), Vector3(2.5, 3.15, 0.24), timber)
	_add_box(root, Vector3(0.0, 3.92, 1.82), Vector3(3.2, 0.36, 0.38), gold)
	for wx: float in [-3.6, 3.6]:
		_add_box(root, Vector3(wx, 2.65, 1.74), Vector3(1.25, 1.55, 0.16), timber)
		_add_box(root, Vector3(wx, 2.65, 1.80), Vector3(1.02, 1.32, 0.06), orosi)

	# Twin Bronze Fire Braziers flanking the stairs
	for bx: float in [-3.1, 3.1]:
		_build_bronze_brazier(root, Vector3(bx, 0.68, 4.35))


func _build_bronze_brazier(parent: Node3D, pos: Vector3) -> void:
	var bronze := _make_mat(Color(0.58, 0.42, 0.24), 0.42, 0.68)
	var flame_m := _make_mat(Color(1.0, 0.58, 0.18), 0.3)
	flame_m.emission_enabled = true
	flame_m.emission = Color(1.0, 0.48, 0.12)
	flame_m.emission_energy_multiplier = 2.2
	flame_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var broot := Node3D.new()
	broot.position = pos
	parent.add_child(broot)
	_add_cyl(broot, Vector3(0.0, 0.45, 0.0), 0.16, 0.24, 0.90, bronze, 8)
	_add_cyl(broot, Vector3(0.0, 0.96, 0.0), 0.42, 0.22, 0.26, bronze, 8)
	var fl := _add_cyl(broot, Vector3(0.0, 1.24, 0.0), 0.04, 0.22, 0.42, flame_m, 6)
	fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brazier_flames.append(fl)

	var l := OmniLight3D.new()
	l.position = Vector3(0.0, 1.45, 0.0)
	l.light_color = Color(1.0, 0.70, 0.36)
	l.light_energy = 0.85
	l.omni_range = 5.8
	l.shadow_enabled = false
	broot.add_child(l)
	_brazier_lights.append(l)


# ==============================================================================
# 4. MIDDLE-GROUND: MARKET & MUDBRICK RESIDENCE + EAST GARDEN WALL & GATE
# ==============================================================================
func _build_market_residence(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "PersisMarketResidence3D"
	root.position = origin
	root.rotation_degrees.y = 14.0
	_world_root.add_child(root)

	var stone_plinth := ARCH_PRES.make_stone_plinth_shader()
	var kahgel := ARCH_PRES.make_kahgel_shader(Color(0.82, 0.71, 0.54), 0.14)
	var timber := ARCH_PRES.make_timber_shader(Color(0.38, 0.25, 0.15))
	var orosi := ARCH_PRES.make_orosi_window_shader()
	var crimson := _make_mat(Color(0.64, 0.20, 0.16), 0.88)
	var saffron := _make_mat(Color(0.84, 0.62, 0.20), 0.86)
	var lapis := _make_mat(Color(0.18, 0.34, 0.56), 0.86)
	var clay := _make_mat(Color(0.72, 0.42, 0.26), 0.84)

	_add_box(root, Vector3(0.0, -0.5, 0.0), Vector3(8.6, 1.6, 6.8), stone_plinth, true)
	_add_box(root, Vector3(0.0, 2.05, 0.0), Vector3(8.2, 3.8, 6.4), kahgel, true)
	_add_box(root, Vector3(-1.4, 4.65, -0.8), Vector3(4.6, 1.8, 4.2), kahgel)

	# Roof Parapets, Projecting Oak Beams, Rain-Spouts & Chimney
	_add_box(root, Vector3(0.0, 4.18, 3.06), Vector3(8.2, 0.48, 0.28), kahgel)
	_add_box(root, Vector3(0.0, 4.18, -3.06), Vector3(8.2, 0.48, 0.28), kahgel)
	for bi: int in range(6):
		var bx: float = lerpf(-3.4, 3.4, float(bi) / 5.0)
		_add_box(root, Vector3(bx, 3.76, 3.42), Vector3(0.14, 0.14, 0.56), timber)
	for nx: float in [-2.6, 2.6]:
		_add_box(root, Vector3(nx, 4.08, 3.55), Vector3(0.18, 0.12, 0.92), timber, 0.0, 8.0)
	_add_box(root, Vector3(2.4, 4.55, -1.6), Vector3(0.74, 1.15, 0.74), kahgel)
	_add_cyl(root, Vector3(2.4, 5.26, -1.6), 0.18, 0.22, 0.34, clay, 7)

	# Timber Veranda + Draped Kilim + Door & Orosi Windows
	_add_box(root, Vector3(0.0, 3.78, 4.15), Vector3(8.0, 0.18, 2.1), timber)
	for cx: float in [-3.6, -1.2, 1.2, 3.6]:
		_add_cyl(root, Vector3(cx, 1.95, 4.95), 0.11, 0.13, 3.7, timber, 6)
	_add_box(root, Vector3(0.0, 0.98, 4.95), Vector3(7.4, 0.10, 0.10), timber)
	_add_box(root, Vector3(-2.2, 0.55, 5.02), Vector3(1.35, 0.92, 0.06), crimson)
	_add_box(root, Vector3(0.0, 1.25, 3.24), Vector3(1.25, 2.25, 0.14), timber)
	for wx: float in [-2.4, 2.4]:
		_add_box(root, Vector3(wx, 2.35, 3.24), Vector3(1.05, 1.22, 0.12), timber)
		_add_box(root, Vector3(wx, 2.35, 3.29), Vector3(0.84, 1.00, 0.05), orosi)

	# Attached Bazaar Stall
	var stall := Node3D.new()
	stall.position = Vector3(5.6, 0.0, 1.6)
	stall.rotation_degrees.y = 76.0
	root.add_child(stall)
	for px: float in [-1.5, 1.5]:
		for pz: float in [-1.0, 1.0]:
			var ph: float = 2.55 if pz < 0.0 else 2.20
			_add_cyl(stall, Vector3(px, ph * 0.5, pz), 0.055, 0.065, ph, timber, 6)
	_add_box(stall, Vector3(-0.78, 2.40, 0.0), Vector3(1.65, 0.08, 2.45), saffron, 0.0, 10.0)
	_add_box(stall, Vector3(0.78, 2.40, 0.0), Vector3(1.65, 0.08, 2.45), lapis, 0.0, 10.0)
	_add_box(stall, Vector3(0.0, 0.84, 0.35), Vector3(2.95, 0.10, 0.98), timber, true)
	for ci: int in range(3):
		var gx: float = -0.92 + float(ci) * 0.92
		var gcol := crimson if ci == 0 else (saffron if ci == 1 else _make_mat(Color(0.30, 0.54, 0.22), 0.84))
		_add_box(stall, Vector3(gx, 0.98, 0.35), Vector3(0.74, 0.22, 0.68), timber)
		_add_box(stall, Vector3(gx, 1.12, 0.35), Vector3(0.62, 0.14, 0.58), gcol)


## East Achaemenid Garden Wall & Arched Courtyard Gate (balances East composition)
func _build_east_garden_wall_and_gate(origin: Vector3) -> void:
	var root := Node3D.new()
	root.name = "EastGardenWallGate3D"
	root.position = origin
	root.rotation_degrees.y = -12.0
	_world_root.add_child(root)

	var stone_plinth := ARCH_PRES.make_stone_plinth_shader()
	var kahgel := ARCH_PRES.make_kahgel_shader(Color(0.80, 0.70, 0.54), 0.14)
	var limestone := _make_mat(Color(0.82, 0.77, 0.67), 0.84)
	var timber := ARCH_PRES.make_timber_shader(Color(0.36, 0.24, 0.14))

	# Flanking Mudbrick Courtyard Walls on Dry-Stone Plinths
	for wz: float in [-4.4, 4.4]:
		_add_box(root, Vector3(0.0, 0.35, wz), Vector3(0.95, 1.1, 5.2), stone_plinth, true)
		_add_box(root, Vector3(0.0, 1.75, wz), Vector3(0.76, 1.9, 5.0), kahgel, true)
		_add_box(root, Vector3(0.0, 2.78, wz), Vector3(0.92, 0.18, 5.2), limestone)

	# Central Arched Gatehouse Piers & Timber Lintel
	for gz: float in [-1.75, 1.75]:
		_add_box(root, Vector3(0.0, 1.85, gz), Vector3(1.15, 3.8, 0.95), limestone, true)
	_add_box(root, Vector3(0.0, 3.65, 0.0), Vector3(1.30, 0.68, 4.65), kahgel)
	_add_box(root, Vector3(0.0, 3.18, 0.0), Vector3(1.12, 0.22, 3.4), timber)
	_add_box(root, Vector3(0.0, 4.12, 0.0), Vector3(1.42, 0.22, 4.85), limestone)


# ==============================================================================
# 5. BACKGROUND: LAYERED ZAGROS / PERSIS LIMESTONE MOUNTAIN RIDGE
# ==============================================================================
func _build_background_zagros_ridge() -> void:
	var ridge_root := Node3D.new()
	ridge_root.name = "BackgroundPersisRidge3D"
	_world_root.add_child(ridge_root)

	var near_rock := _make_mat(Color(0.62, 0.56, 0.48), 0.94)
	var far_rock := _make_mat(Color(0.56, 0.57, 0.60), 0.96)

	# Stylized sculpted low-poly limestone peaks framing the North/NW horizon
	var peaks: Array = [
		[Vector3(-34.0, 5.5, -36.0), 16.0, 14.0, near_rock],
		[Vector3(-14.0, 7.5, -42.0), 20.0, 18.0, far_rock],
		[Vector3(10.0, 6.8, -40.0), 18.0, 16.5, near_rock],
		[Vector3(32.0, 8.2, -44.0), 22.0, 19.5, far_rock],
		[Vector3(-42.0, 4.5, -14.0), 14.0, 11.5, near_rock],
	]
	for pk_var in peaks:
		var pk: Array = pk_var as Array
		var m := _add_cyl(ridge_root, pk[0] as Vector3, float(pk[1]) * 0.22, float(pk[1]), float(pk[2]), pk[3] as Material, 6)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ==============================================================================
# 6. FOREGROUND & COURTYARD PROPS + NATIVE PERSIAN FLORA
# ==============================================================================
func _build_courtyard_props_and_flora() -> void:
	FLORA_KIT.prewarm_all()
	FLORA_KIT.apply_day_of_year(160) # Balanced late-summer / early-autumn Persis greenery

	var tree_specs: Array = [
		["sarv", Vector3(-9.4, 0.0, -9.8), 1.12],
		["sarv", Vector3(9.4, 0.0, -9.8), 1.14],
		["sarv", Vector3(-11.6, 0.0, -7.2), 0.98],
		["sarv", Vector3(11.6, 0.0, -7.2), 1.02],
		["chenar", Vector3(11.8, 0.0, 6.8), 1.16],
		["anar", Vector3(-8.8, 0.0, 14.2), 1.06],
		["anar", Vector3(7.4, 0.0, 14.4), 1.04],
		["baloot", Vector3(16.2, 0.0, -1.8), 1.08],
	]
	for ts_var in tree_specs:
		var ts: Array = ts_var as Array
		FLORA_KIT.spawn_tree(_world_root, str(ts[0]), ts[1] as Vector3, float(ts[2]))

	var shrub_specs: Array = [
		["zereshk", Vector3(-5.8, 0.0, 13.8), 1.10],
		["nastaran", Vector3(5.2, 0.0, 13.6), 1.08],
		["dermaneh", Vector3(11.2, 0.0, 2.2), 1.12],
		["gavan", Vector3(14.6, 0.0, -6.4), 1.05],
		["zereshk", Vector3(-14.6, 0.0, -5.2), 1.02],
	]
	for ss_var in shrub_specs:
		var ss: Array = ss_var as Array
		FLORA_KIT.spawn_shrub(_world_root, str(ss[0]), ss[1] as Vector3, float(ss[2]))

	var rock_pts: Array[Vector3] = [Vector3(14.0, 0.0, 9.2), Vector3(-13.8, 0.0, 13.2), Vector3(13.2, 0.0, -11.4)]
	for rpos_var: Vector3 in rock_pts:
		FLORA_KIT.spawn_limestone_outcrop(_world_root, rpos_var, 1.18)

	# Courtyard Stone Well + Terracotta Amphorae Cluster
	var stone_m := _make_mat(Color(0.76, 0.71, 0.60), 0.86)
	var clay_m := _make_mat(Color(0.72, 0.44, 0.26), 0.82)
	var well := Node3D.new()
	well.position = Vector3(6.8, 0.0, 5.4)
	_world_root.add_child(well)
	_add_cyl(well, Vector3(0.0, 0.45, 0.0), 0.92, 0.98, 0.90, stone_m, 8)
	_add_cyl(well, Vector3(0.0, 0.92, 0.0), 0.98, 0.98, 0.14, stone_m, 8)
	for ai: int in range(3):
		var a_off := Vector3(1.4 + float(ai) * 0.42, 0.34, -0.35 + float(ai % 2) * 0.48)
		_add_cyl(well, a_off, 0.14, 0.22, 0.68, clay_m, 7)


# ==============================================================================
# 7. RECONSTRUCTED 3D PLAYER & 3D NPC (AZARBOD)
# ==============================================================================
func _spawn_3d_player(spawn_pos: Vector3) -> void:
	_player_body = CharacterBody3D.new()
	_player_body.name = "PersisVSPlayer3D"
	_player_body.position = spawn_pos
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.72
	cs.shape = cap
	cs.position = Vector3(0.0, 0.86, 0.0)
	_player_body.add_child(cs)
	_world_root.add_child(_player_body)

	_player_rig = HUMANOID_RIG.new()
	_player_rig.name = "HeroRig3D"
	_player_body.add_child(_player_rig)
	var hero_skin := Color(0.84, 0.65, 0.50)
	var hero_hair := Color(0.18, 0.13, 0.10)
	_player_rig.call("build_character", {
		"skin": hero_skin,
		"tunic": Color(0.88, 0.83, 0.72),
		"cloak": Color(0.16, 0.32, 0.58),
		"trim": Color(0.88, 0.72, 0.32),
		"boot": Color(0.34, 0.21, 0.13),
		"belt": Color(0.40, 0.24, 0.14),
		"hair": hero_hair,
		"has_cloak": true,
		"has_hood": false,
		"is_hero": true,
		"seed": 101,
	})

	_player_equip = MODULAR_EQUIP.new()
	_player_equip.attach_to_rig(_player_rig)
	_player_equip.apply_facial_and_silhouette_polish(hero_skin, hero_hair, true, 0.85)
	if not _player_equip.sync_from_player_state(self):
		_player_equip.equip_slot("weapon", "bronze_akinakes")
		_player_equip.equip_slot("shield", "spara_lapis")
		_player_equip.equip_slot("cloak", "cloak_lapis")
		_player_equip.equip_slot("chest_armor", "bronze_lamellar")
		_player_equip.equip_slot("shoulders", "shoulders_bronze")
		_player_equip.equip_slot("belt_accessory", "bag_leather_pouch")


func _spawn_3d_npc(pos: Vector3) -> void:
	_npc_root = Node3D.new()
	_npc_root.name = "NPC_Azarbod_3D"
	_npc_root.position = pos
	_world_root.add_child(_npc_root)

	_npc_rig = HUMANOID_RIG.new()
	_npc_rig.name = "AzarbodRig3D"
	_npc_rig.rotation_degrees.y = -28.0
	_npc_root.add_child(_npc_rig)
	var npc_skin := Color(0.80, 0.62, 0.48)
	var npc_hair := Color(0.58, 0.56, 0.54)
	_npc_rig.call("build_character", {
		"skin": npc_skin,
		"tunic": Color(0.84, 0.77, 0.62),
		"cloak": Color(0.56, 0.20, 0.18),
		"trim": Color(0.88, 0.72, 0.34),
		"boot": Color(0.32, 0.20, 0.14),
		"belt": Color(0.38, 0.22, 0.14),
		"hair": npc_hair,
		"has_cloak": true,
		"has_hood": true,
		"is_hero": false,
		"seed": 404,
	})

	var npc_equip := MODULAR_EQUIP.new()
	npc_equip.attach_to_rig(_npc_rig)
	npc_equip.apply_facial_and_silhouette_polish(npc_skin, npc_hair, true, 1.35)
	npc_equip.equip_slot("belt_accessory", "scribe_pouch")
	npc_equip.equip_slot("utility_tool", "brass_lantern")

	_npc_prompt_lbl = Label3D.new()
	_npc_prompt_lbl.text = "آذربد — دبیر بایگانی پارس"
	_npc_prompt_lbl.position = Vector3(0.0, 2.25, 0.0)
	_npc_prompt_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_npc_prompt_lbl.font_size = 20
	_npc_prompt_lbl.outline_size = 5
	_npc_prompt_lbl.modulate = Color(1.0, 0.94, 0.74, 0.95)
	_npc_prompt_lbl.outline_modulate = Color(0.06, 0.04, 0.03, 0.95)
	_npc_prompt_lbl.pixel_size = 0.0075
	_npc_root.add_child(_npc_prompt_lbl)


# ==============================================================================
# 8. REFINED ISOMETRIC CAMERA + EQUIPMENT INSPECTION CLOSE-UP FRAMING
# ==============================================================================
func _setup_isometric_camera() -> void:
	_camera = Camera3D.new()
	_camera.name = "PersisIsometricCamera3D"
	_camera.near = 0.4
	_camera.far = 220.0
	add_child(_camera)
	_camera.current = true
	_apply_camera_projection()
	if _player_body != null:
		_cam_target_pos = _player_body.global_position
		_update_isometric_camera(1.0, true)


func _apply_camera_projection() -> void:
	if _camera == null:
		return
	if _cam_ortho and not _inspect_cam_active:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = ISO_ORTHO_SIZE
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		var vp_sz: Vector2 = get_viewport().get_visible_rect().size
		_camera.fov = ISO_FOV_DEG if (vp_sz.x >= vp_sz.y) else (ISO_FOV_DEG + 6.0)


func _update_isometric_camera(delta: float, snap: bool = false) -> void:
	if _camera == null or _player_body == null:
		return
	var target_blend: float = 1.0 if _inspect_cam_active else 0.0
	_inspect_blend = 1.0 if (snap and _inspect_cam_active) else lerpf(_inspect_blend, target_blend, minf(1.0, delta * 5.5))

	var vel_xz := Vector3(_player_body.velocity.x, 0.0, _player_body.velocity.z)
	var desired_la: Vector3 = (vel_xz * 0.20).limit_length(1.6) * (1.0 - _inspect_blend)
	var la_w: float = 1.0 if snap else (1.0 - exp(-4.5 * delta))
	_cam_lookahead = _cam_lookahead.lerp(desired_la, la_w)

	var desired_target: Vector3 = _player_body.global_position + _cam_lookahead
	desired_target.x = clampf(desired_target.x, -16.5, 16.5)
	desired_target.z = clampf(desired_target.z, -12.5, 13.5)

	var follow_w: float = 1.0 if snap else (1.0 - exp(-8.5 * delta))
	_cam_target_pos = _cam_target_pos.lerp(desired_target, follow_w)

	# Blend smoothly between gameplay 3/4 isometric framing and close-up Equipment Inspection framing
	var cur_dist: float = lerpf(_cam_dist, 4.6, _inspect_blend)
	var cur_pitch_deg: float = lerpf(ISO_PITCH_DEG, -14.0, _inspect_blend)
	var cur_focus_y: float = lerpf(0.90, 1.08, _inspect_blend)
	var yaw_r: float = deg_to_rad(ISO_YAW_DEG)
	var pitch_r: float = deg_to_rad(-cur_pitch_deg)
	var horiz_d: float = cur_dist * cos(pitch_r)
	var vert_y: float = cur_dist * sin(pitch_r)
	var offset := Vector3(sin(yaw_r) * horiz_d, vert_y, cos(yaw_r) * horiz_d)

	var focus_pt: Vector3 = _cam_target_pos + Vector3(0.0, cur_focus_y, 0.0)
	_camera.global_position = focus_pt + offset
	_camera.look_at(focus_pt, Vector3.UP)


# ==============================================================================
# 9. INPUT, LOCOMOTION & ANIMATION LOOP
# ==============================================================================
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_cam_dist = clampf(_cam_dist - 1.2, ISO_MIN_DIST, ISO_MAX_DIST)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				_cam_dist = clampf(_cam_dist + 1.2, ISO_MIN_DIST, ISO_MAX_DIST)
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc: int = (event as InputEventKey).keycode
		if kc == KEY_SPACE or kc == KEY_J:
			_trigger_attack()
		elif kc == KEY_K:
			_trigger_block()
		elif kc == KEY_L:
			_trigger_dodge()
		elif kc == KEY_E:
			_trigger_interact()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var vp: Vector2 = get_viewport().get_visible_rect().size
		if st.pressed and _joy_touch_idx == -1 and st.position.x < vp.x * 0.42 and st.position.y > vp.y * 0.42:
			_joy_touch_idx = st.index
			_joy_origin = st.position
			if _joy_bg != null:
				_joy_bg.position = _joy_origin - Vector2(54.0, 54.0)
				_joy_bg.visible = true
		elif not st.pressed and st.index == _joy_touch_idx:
			_joy_touch_idx = -1
			_touch_move_vec = Vector2.ZERO
			if _joy_bg != null:
				_joy_bg.visible = false
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if sd.index == _joy_touch_idx:
			var d: Vector2 = sd.position - _joy_origin
			var max_r: float = 54.0
			if d.length() > max_r:
				d = d.normalized() * max_r
			_touch_move_vec = d / max_r
			if _joy_knob != null:
				_joy_knob.position = Vector2(36.0, 36.0) + d


func _trigger_attack() -> void:
	_combo_step = (_combo_step % 3) + 1
	_player_state = "attack_%d" % _combo_step
	_action_timer = 0.46 if _combo_step < 3 else 0.54


func _trigger_block() -> void:
	_player_state = "block"
	_action_timer = 0.65


func _trigger_dodge() -> void:
	_player_state = "dodge"
	_action_timer = 0.40


func _trigger_interact() -> void:
	if _player_body == null or _npc_root == null:
		return
	var dist: float = _player_body.global_position.distance_to(_npc_root.global_position)
	if dist <= 4.2:
		_npc_talk_timer = 5.0
		_player_state = "talk"
		_action_timer = 2.2
		if _dlg_panel != null and _dlg_body != null:
			_dlg_body.text = "آذربد (دبیر بایگانی پارس):\n«این نسخه بازسازی‌شده برش عمودی پارس است: نورپردازی متعادل بدون اشباع نارنجی، نمای سه‌لایه با افق کوهستان زاگرس، چهره و زره بازطراحی‌شده و نمای بررسی نزدیک تجهیزات.»"
			_dlg_panel.visible = true
	else:
		_show_feedback("برای گفتگو به آذربد (کنار تالار بایگانی) نزدیک‌تر شوید")


func _get_move_input() -> Vector2:
	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	var combined: Vector2 = kb + _touch_move_vec
	if combined.length() > 1.0:
		combined = combined.normalized()
	return combined


func _physics_process(delta: float) -> void:
	if _player_body == null or _player_rig == null:
		return
	var inp: Vector2 = _get_move_input()
	var is_sprinting: bool = _sprint_mode or Input.is_key_pressed(KEY_SHIFT)
	var max_spd: float = (SPRINT_SPEED if Input.is_key_pressed(KEY_SHIFT) else RUN_SPEED) if is_sprinting else WALK_SPEED

	var yaw_r: float = deg_to_rad(ISO_YAW_DEG)
	var cam_right := Vector3(cos(yaw_r), 0.0, -sin(yaw_r))
	var cam_fwd := Vector3(-sin(yaw_r), 0.0, -cos(yaw_r))
	var move_dir: Vector3 = cam_right * inp.x - cam_fwd * inp.y
	if move_dir.length() > 0.01:
		move_dir = move_dir.normalized()

	var target_vel: Vector3 = move_dir * (max_spd * inp.length())
	if _action_timer > 0.0:
		_action_timer = maxf(0.0, _action_timer - delta)
		if _player_state == "dodge":
			var fwd_d := Vector3(-sin(_player_yaw), 0.0, -cos(_player_yaw))
			target_vel = fwd_d * 8.2
		else:
			target_vel *= 0.20

	var accel: float = ACCEL_RATE if inp.length() > 0.05 else DECEL_RATE
	_player_body.velocity.x = lerpf(_player_body.velocity.x, target_vel.x, minf(1.0, delta * accel))
	_player_body.velocity.z = lerpf(_player_body.velocity.z, target_vel.z, minf(1.0, delta * accel))
	if not _player_body.is_on_floor():
		_player_body.velocity.y -= 24.0 * delta
	else:
		_player_body.velocity.y = 0.0
	_player_body.move_and_slide()

	var h_speed: float = Vector2(_player_body.velocity.x, _player_body.velocity.z).length()
	if move_dir.length() > 0.08:
		var tgt_yaw: float = atan2(-move_dir.x, -move_dir.z)
		var yaw_diff: float = wrapf(tgt_yaw - _player_yaw, -PI, PI)
		_player_turn_lean = lerpf(_player_turn_lean, clampf(yaw_diff * 1.4, -1.0, 1.0), minf(1.0, delta * 8.0))
		_player_yaw = lerp_angle(_player_yaw, tgt_yaw, minf(1.0, delta * TURN_SPEED))
	else:
		_player_turn_lean = lerpf(_player_turn_lean, 0.0, minf(1.0, delta * 8.0))
	_player_rig.rotation.y = _player_yaw

	var anim_state: String = _player_state
	if _action_timer <= 0.0:
		if h_speed < 0.25:
			anim_state = "idle"
		elif h_speed < 4.2:
			anim_state = "walk"
		else:
			anim_state = "run"
		_player_state = anim_state

	var speed_ratio: float = clampf(h_speed / RUN_SPEED, 0.0, 1.35)
	_player_rig.call("update_pose", delta, anim_state, speed_ratio, _player_turn_lean, _sim_t)


func _process(delta: float) -> void:
	_sim_t += delta
	_update_isometric_camera(delta, false)

	# Update live mini-map player marker
	if _minimap_player_dot != null and _player_body != null:
		var nx: float = clampf((_player_body.global_position.x + 22.0) / 44.0, 0.05, 0.95)
		var nz: float = clampf((_player_body.global_position.z + 18.0) / 36.0, 0.05, 0.95)
		_minimap_player_dot.position = Vector2(nx * 112.0 - 4.0, nz * 92.0 - 4.0)

	if _npc_rig != null and _npc_root != null and _player_body != null:
		var to_p: Vector3 = _player_body.global_position - _npc_root.global_position
		var dist: float = Vector2(to_p.x, to_p.z).length()
		if dist < 5.5:
			var npc_tgt_yaw: float = atan2(-to_p.x, -to_p.z)
			_npc_rig.rotation.y = lerp_angle(_npc_rig.rotation.y, npc_tgt_yaw, minf(1.0, delta * 5.0))
		if _npc_talk_timer > 0.0:
			_npc_talk_timer = maxf(0.0, _npc_talk_timer - delta)
			_npc_rig.call("update_pose", delta, "talk", 0.0, 0.0, _sim_t)
		else:
			_npc_rig.call("update_pose", delta, "idle", 0.0, 0.0, _sim_t)

	for i: int in range(_brazier_flames.size()):
		var fl: MeshInstance3D = _brazier_flames[i] as MeshInstance3D
		if fl != null and is_instance_valid(fl):
			var f_sc: float = 0.90 + 0.14 * sin(_sim_t * 8.0 + float(i) * 1.9)
			fl.scale = Vector3(f_sc, f_sc * 1.10, f_sc)
	for i: int in range(_brazier_lights.size()):
		var l: OmniLight3D = _brazier_lights[i] as OmniLight3D
		if l != null and is_instance_valid(l):
			l.light_energy = 0.80 + 0.16 * sin(_sim_t * 7.2 + float(i) * 2.1)

	if _feedback_t > 0.0:
		_feedback_t = maxf(0.0, _feedback_t - delta)
		if _feedback_t <= 0.0 and _feedback_lbl != null:
			_feedback_lbl.visible = false


# ==============================================================================
# 10. CLEAN PERSIAN RTL MOBILE HUD + COMPACT MINI-MAP + EQUIPMENT INSPECTOR
# ==============================================================================
func _show_feedback(msg: String) -> void:
	if _feedback_lbl != null:
		_feedback_lbl.text = msg
		_feedback_lbl.visible = true
		_feedback_t = 3.8


func _build_vertical_slice_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)

	var root := Control.new()
	root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.07, 0.84)
	sb.border_color = Color(0.80, 0.66, 0.36, 0.88)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)

	# Compact Top-Left Tactical Mini-Map (Clear Landmark Hierarchy)
	var map_panel := PanelContainer.new()
	map_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	map_panel.offset_left = 14.0
	map_panel.offset_right = 142.0
	map_panel.offset_top = 12.0
	map_panel.offset_bottom = 126.0
	map_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(map_panel)

	var map_canvas := Control.new()
	map_canvas.custom_minimum_size = Vector2(112.0, 92.0)
	map_panel.add_child(map_canvas)

	# Qanat blue strip, Hall landmark, Market landmark, Azarbod NPC dot, Player dot
	var q_bar := ColorRect.new()
	q_bar.color = Color(0.22, 0.58, 0.66, 0.85)
	q_bar.position = Vector2(4.0, 74.0)
	q_bar.size = Vector2(104.0, 8.0)
	map_canvas.add_child(q_bar)

	var hall_r := ColorRect.new()
	hall_r.color = Color(0.86, 0.72, 0.34, 0.90)
	hall_r.position = Vector2(38.0, 12.0)
	hall_r.size = Vector2(36.0, 18.0)
	map_canvas.add_child(hall_r)

	var mkt_r := ColorRect.new()
	mkt_r.color = Color(0.74, 0.44, 0.28, 0.90)
	mkt_r.position = Vector2(12.0, 44.0)
	mkt_r.size = Vector2(22.0, 18.0)
	map_canvas.add_child(mkt_r)

	var npc_d := ColorRect.new()
	npc_d.color = Color(0.32, 0.88, 0.50, 1.0)
	npc_d.position = Vector2(66.0, 38.0)
	npc_d.size = Vector2(7.0, 7.0)
	map_canvas.add_child(npc_d)

	_minimap_player_dot = ColorRect.new()
	_minimap_player_dot.color = Color(1.0, 0.96, 0.72, 1.0)
	_minimap_player_dot.position = Vector2(54.0, 56.0)
	_minimap_player_dot.size = Vector2(8.0, 8.0)
	map_canvas.add_child(_minimap_player_dot)

	var map_lbl := Label.new()
	map_lbl.text = "پارس • تالار و بازار"
	map_lbl.position = Vector2(4.0, 82.0)
	map_lbl.size = Vector2(104.0, 16.0)
	map_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_lbl.add_theme_font_size_override("font_size", 10)
	map_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.66))
	map_canvas.add_child(map_lbl)

	# Collapsible Equipment Inspector & Camera Toggle (Top-Right)
	var toggle_btn := Button.new()
	toggle_btn.text = "🛡 بررسی تجهیزات و دوربین ▾"
	toggle_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toggle_btn.offset_left = -234.0
	toggle_btn.offset_right = -14.0
	toggle_btn.offset_top = 12.0
	toggle_btn.offset_bottom = 44.0
	toggle_btn.add_theme_font_size_override("font_size", 12)
	root.add_child(toggle_btn)

	_equip_panel = PanelContainer.new()
	_equip_panel.visible = false
	_equip_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_equip_panel.offset_left = -246.0
	_equip_panel.offset_right = -14.0
	_equip_panel.offset_top = 50.0
	_equip_panel.offset_bottom = 426.0
	_equip_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_equip_panel)
	toggle_btn.pressed.connect(func() -> void:
		_equip_panel.visible = not _equip_panel.visible
		_inspect_cam_active = _equip_panel.visible
		_apply_camera_projection()
	)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_equip_panel.add_child(vb)

	var eq_buttons: Array = [
		["کلاه‌خود برنزی هخامنشی", "helmet", "helmet_achaemenid"],
		["زره سینه پولکی", "chest_armor", "bronze_lamellar"],
		["زره‌های شانه", "shoulders", "shoulders_bronze"],
		["شنل لاجوردی", "cloak", "cloak_lapis"],
		["کوله‌پشتی کاروان", "backpack", "caravan_pack"],
		["کمان و تیردان پشت", "bow_quiver", "persian_bow_quiver"],
		["سپر اسپارا", "shield", "spara_lapis"],
		["تغییر سلاح (شمشیر / دودستی / تبر)", "weapon_cycle", ""],
	]
	for eb_var in eq_buttons:
		var eb: Array = eb_var as Array
		var b := Button.new()
		b.text = str(eb[0])
		b.add_theme_font_size_override("font_size", 11)
		var skey: String = str(eb[1])
		var iid: String = str(eb[2])
		b.pressed.connect(func() -> void: _on_toggle_equipment_slot(skey, iid, str(eb[0])))
		vb.add_child(b)

	_draw_btn = Button.new()
	_draw_btn.text = "⚔ وضعیت سلاح: در غلاف (کلیک برای کشیدن)"
	_draw_btn.add_theme_font_size_override("font_size", 11)
	_draw_btn.pressed.connect(func() -> void:
		if _player_equip != null:
			var nxt: bool = not _player_equip.is_weapon_drawn()
			_player_equip.set_weapon_drawn(nxt)
			_draw_btn.text = "⚔ وضعیت سلاح: در دست" if nxt else "⚔ وضعیت سلاح: در غلاف"
	)
	vb.add_child(_draw_btn)

	_cam_mode_btn = Button.new()
	_cam_mode_btn.text = "📷 دوربین: ایزومتریک پرسپکتیو ↻"
	_cam_mode_btn.add_theme_font_size_override("font_size", 11)
	_cam_mode_btn.pressed.connect(func() -> void:
		_cam_ortho = not _cam_ortho
		_apply_camera_projection()
		_cam_mode_btn.text = "📷 دوربین: ایزومتریک اورتوگرافیک ↻" if _cam_ortho else "📷 دوربین: ایزومتریک پرسپکتیو ↻"
	)
	vb.add_child(_cam_mode_btn)

	_gait_btn = Button.new()
	_gait_btn.text = "🏃 حالت حرکت: دویدن"
	_gait_btn.add_theme_font_size_override("font_size", 11)
	_gait_btn.pressed.connect(func() -> void:
		_sprint_mode = not _sprint_mode
		_gait_btn.text = "🏃 حالت حرکت: دویدن" if _sprint_mode else "🚶 حالت حرکت: پیاده‌روی"
	)
	vb.add_child(_gait_btn)

	# Bottom-Right Action Controls
	var act_box := HBoxContainer.new()
	act_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act_box.offset_left = -334.0
	act_box.offset_right = -16.0
	act_box.offset_top = -72.0
	act_box.offset_bottom = -18.0
	act_box.add_theme_constant_override("separation", 8)
	root.add_child(act_box)

	var act_defs: Array = [["💬 تعامل", Callable(self, "_trigger_interact")], ["⚡ جاخالی", Callable(self, "_trigger_dodge")], ["🛡 دفاع", Callable(self, "_trigger_block")], ["⚔ ضربه", Callable(self, "_trigger_attack")]]
	for act_var in act_defs:
		var ab := Button.new()
		ab.text = str((act_var as Array)[0])
		ab.custom_minimum_size = Vector2(72.0, 48.0)
		ab.pressed.connect((act_var as Array)[1] as Callable)
		act_box.add_child(ab)

	_joy_bg = Panel.new()
	_joy_bg.visible = false
	_joy_bg.size = Vector2(108.0, 108.0)
	_joy_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_joy_bg)
	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(36.0, 36.0)
	_joy_knob.position = Vector2(36.0, 36.0)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_bg.add_child(_joy_knob)

	_feedback_lbl = Label.new()
	_feedback_lbl.visible = false
	_feedback_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_feedback_lbl.offset_left = -240.0
	_feedback_lbl.offset_right = 240.0
	_feedback_lbl.offset_top = -114.0
	_feedback_lbl.offset_bottom = -84.0
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.add_theme_font_size_override("font_size", 13)
	_feedback_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	root.add_child(_feedback_lbl)

	_dlg_panel = PanelContainer.new()
	_dlg_panel.visible = false
	_dlg_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_dlg_panel.offset_left = -260.0
	_dlg_panel.offset_right = 260.0
	_dlg_panel.offset_top = -220.0
	_dlg_panel.offset_bottom = -96.0
	_dlg_panel.add_theme_stylebox_override("panel", sb)
	root.add_child(_dlg_panel)

	var dvb := VBoxContainer.new()
	_dlg_panel.add_child(dvb)
	_dlg_body = Label.new()
	_dlg_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dlg_body.add_theme_font_size_override("font_size", 12)
	dvb.add_child(_dlg_body)
	var close_btn := Button.new()
	close_btn.text = "بستن"
	close_btn.pressed.connect(func() -> void: _dlg_panel.visible = false)
	dvb.add_child(close_btn)


func _on_toggle_equipment_slot(slot_key: String, item_id: String, label_fa: String) -> void:
	if _player_equip == null:
		return
	if slot_key == "weapon_cycle":
		var cur_w: String = str(_player_equip.get_equipped_ids().get("weapon", ""))
		if cur_w == "bronze_akinakes":
			_player_equip.equip_slot("weapon", "steel_shamshir")
			_show_feedback("سلاح تغییر کرد: شمشیر دودستی (غلاف پشت)")
		elif cur_w == "steel_shamshir":
			_player_equip.equip_slot("weapon", "sagaris_axe")
			_show_feedback("سلاح تغییر کرد: تبر ساگاریس")
		else:
			_player_equip.equip_slot("weapon", "bronze_akinakes")
			_show_feedback("سلاح تغییر کرد: شمشیر آکیناکس (غلاف کمری)")
		return
	var cur: Dictionary = _player_equip.get_equipped_ids()
	if cur.has(slot_key):
		_player_equip.unequip_slot(slot_key)
		_show_feedback("جدا شد: " + label_fa)
	else:
		_player_equip.equip_slot(slot_key, item_id)
		_show_feedback("متصل شد: " + label_fa)
