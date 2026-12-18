extends Node3D
class_name SSNELowPolyHumanoidRig
## ==============================================================================
## SEVEN SEALS — 26-JOINT ANATOMICAL HUMANOID RIG & BIOMECHANICAL ANIMATION ENGINE
## ==============================================================================
## Sculptural Persian Low-Poly aesthetic with complete human anatomical skeleton:
##   Axial Core (6): Pelvis -> SpineLower (Lumbar) -> SpineUpper (Thoracic)
##                   -> Chest -> Neck -> Head
##   Upper Limbs (12): Clavicle L/R (2-DOF) -> Shoulder L/R (3-DOF) ->
##                     Elbow L/R (1-DOF hinge) -> ForearmTwist L/R (1-DOF pronation) ->
##                     Wrist L/R (2-DOF) -> Fingers L/R (1-DOF grip/open-palm)
##   Lower Limbs (8):  Hip L/R (3-DOF) -> Knee L/R (1-DOF hinge) ->
##                     Ankle L/R (2-DOF) -> Toe/Forefoot L/R (1-DOF push-off)
## Biomechanical Procedural Engine:
##   - Anatomical ROM clamping (elbows/knees strictly 1-DOF hinges, clavicles 2-DOF)
##   - Separate Walk (double-support, pelvic Trendelenburg list, heel-strike/toe-off)
##     vs. Run (airborne bounce, forward lean, high knee drive, opposite arm pump)
##   - Expressive Talk body language (supinated open-palm gestures, nods, weight shifts)
##   - 3-Phase Martial Arts Kinetic Chain (Anticipation -> Hip-to-Wrist Strike -> Recovery)
##     for attack_1, attack_2, attack_3, active block, parry riposte, dodge, & seal_cast
## ==============================================================================

static var _sculptural_shader: Shader = null

var _is_built: bool = false
var _anim_t: float = 0.0
var _stride_phase: float = 0.0
var _prev_world_xz: Vector2 = Vector2.ZERO
var _has_world_xz: bool = false
var _smoothed_world_speed: float = 0.0
var _smoothed_run_blend: float = 0.0
var _state_time: float = 0.0
var _last_state_name: String = ""
var _hurt_flash: float = 0.0
var _palette: Dictionary = {}

# --- 26 ANATOMICAL HUMAN JOINTS ---
# Axial Core (6)
var _pelvis: Node3D = null
var _spine_lower: Node3D = null
var _spine_upper: Node3D = null
var _chest: Node3D = null
var _neck: Node3D = null
var _head: Node3D = null

# Upper Limbs L/R (12)
var _clav_l: Node3D = null
var _sh_l: Node3D = null
var _el_l: Node3D = null
var _fa_l: Node3D = null
var _wr_l: Node3D = null
var _fg_l: Node3D = null

var _clav_r: Node3D = null
var _sh_r: Node3D = null
var _el_r: Node3D = null
var _fa_r: Node3D = null
var _wr_r: Node3D = null
var _fg_r: Node3D = null

# Lower Limbs L/R (8)
var _hip_l: Node3D = null
var _kn_l: Node3D = null
var _an_l: Node3D = null
var _toe_l: Node3D = null

var _hip_r: Node3D = null
var _kn_r: Node3D = null
var _an_r: Node3D = null
var _toe_r: Node3D = null

# Dynamic Clothing & Equipment Sockets
var _skirt_front: Node3D = null
var _skirt_back: Node3D = null
var _cloak_holder: Node3D = null
var _cloak_seg1: Node3D = null
var _cloak_seg2: Node3D = null
var _cloak_seg3: Node3D = null

var _weapon_socket: Node3D = null
var _scabbard_root: Node3D = null
var _scabbard_socket: Node3D = null
var _back_scabbard_root: Node3D = null
var _back_scabbard_socket: Node3D = null
var _shield_socket: Node3D = null
var _shield_back_socket: Node3D = null
var _shield_equipped: bool = false
var _shield_drawn: bool = false
var _weapon_meshes: Dictionary = {}
var _shield_mesh: Node3D = null
var _armor_mesh: Node3D = null
var _hood_mesh: Node3D = null
var _headband_mesh: Node3D = null
var _current_weapon_type: String = "sword"
var _is_hero_rig: bool = false
var _weapon_drawn: bool = false
var _combat_sheathe_timer: float = 0.0
var _sheathe_anim_t: float = -1.0
var _draw_anim_t: float = -1.0
var _enemy_scan_accum: float = 0.0
var _in_combat_proximity: bool = false
var _blade_base_pt: Node3D = null
var _blade_tip_pt: Node3D = null
var _gs_blade_base_pt: Node3D = null
var _gs_blade_tip_pt: Node3D = null
var _slash_flash_light: OmniLight3D = null
var _slash_trail_inst: MeshInstance3D = null
var _slash_trail_im: ImmediateMesh = null
var _slash_trail_pts: Array = [] # Array of { "b": Vector3, "t": Vector3, "age": float, "heavy": bool }
const AUTO_SHEATHE_DELAY: float = 4.6
const SHEATHE_ANIM_DUR: float = 0.52
const DRAW_ANIM_DUR: float = 0.28
const SLASH_TRAIL_LIFE: float = 0.17


# ==============================================================================
# SCULPTURAL FLAT-FACETED PBR SHADER (ES 3.0 SAFE — / PI NORMALIZED)
# ==============================================================================
static func _get_sculptural_shader() -> Shader:
	if _sculptural_shader != null:
		return _sculptural_shader
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform float roughness_val : hint_range(0.2, 1.0) = 0.86;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 0.5) = 0.16;
uniform float facet_contrast : hint_range(0.0, 0.35) = 0.14;
uniform vec3 warm_rim_col : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 cool_shadow_tint : source_color = vec3(0.46, 0.44, 0.54);

varying vec3 v_col;
varying vec3 v_obj_n;

void vertex() {
	v_col = COLOR.rgb;
	v_obj_n = NORMAL;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	float up_grad = clamp(v_obj_n.y * 0.5 + 0.5, 0.0, 1.0);
	vec3 grad_col = mix(v_col * (1.0 - facet_contrast), v_col * (1.0 + facet_contrast * 0.45), up_grad);
	ALBEDO = clamp(grad_col, vec3(0.03), vec3(0.92));
	ROUGHNESS = roughness_val;
	METALLIC = metallic_val;
	SPECULAR = mix(0.22, 0.55, metallic_val);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrapped = clamp((ndl + 0.14) / 1.14, 0.0, 1.0);
	float stepped = mix(wrapped, smoothstep(0.08, 0.72, wrapped), 0.28);
	vec3 lit = ALBEDO * LIGHT_COLOR * ATTENUATION * stepped * 0.31831;
	vec3 shadow_fill = ALBEDO * cool_shadow_tint * (1.0 - stepped) * 0.06 * 0.31831;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.4);
	vec3 rim = warm_rim_col * fres * rim_strength * clamp(ndl * 0.5 + 0.5, 0.0, 1.0) * 0.31831;
	DIFFUSE_LIGHT += lit + shadow_fill + rim;
}
"""
	_sculptural_shader = sh
	return _sculptural_shader


static func _make_sculptural_mat(roughness: float = 0.86, metallic: float = 0.0, rim_str: float = 0.16) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _get_sculptural_shader()
	m.set_shader_parameter("roughness_val", roughness)
	m.set_shader_parameter("metallic_val", metallic)
	m.set_shader_parameter("rim_strength", rim_str)
	return m


# ==============================================================================
# PROCEDURAL FLAT-SHADED SCULPTED GEOMETRY GENERATORS
# ==============================================================================
static func _build_faceted_prism(
	sides: int,
	rx_bot: float, rz_bot: float,
	rx_top: float, rz_top: float,
	y_bot: float, y_top: float,
	base_col: Color,
	seed_val: int = 17,
	top_offset_z: float = 0.0
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var bot_ring: Array[Vector3] = []
	var top_ring: Array[Vector3] = []
	for i in range(sides):
		var ang: float = (TAU * float(i)) / float(sides) + PI / float(sides)
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		bot_ring.append(Vector3(ca * rx_bot, y_bot, sa * rz_bot))
		top_ring.append(Vector3(ca * rx_top, y_top, sa * rz_top + top_offset_z))

	var emit_tri := func(a: Vector3, b: Vector3, c: Vector3, shade_bias: float) -> void:
		var n: Vector3 = (b - a).cross(c - a).normalized()
		if n.length_squared() < 0.001:
			n = Vector3.UP
		var j: float = rng.randf_range(-0.055, 0.055) + shade_bias
		var col := Color(
			clampf(base_col.r + j, 0.03, 0.96),
			clampf(base_col.g + j * 0.95, 0.03, 0.96),
			clampf(base_col.b + j * 0.88, 0.03, 0.96),
			1.0
		)
		st.set_normal(n); st.set_color(col); st.add_vertex(a)
		st.set_normal(n); st.set_color(col); st.add_vertex(b)
		st.set_normal(n); st.set_color(col); st.add_vertex(c)

	for i in range(sides):
		var ni: int = (i + 1) % sides
		var b0 := bot_ring[i]
		var b1 := bot_ring[ni]
		var t0 := top_ring[i]
		var t1 := top_ring[ni]
		emit_tri.call(b0, t0, t1, 0.015)
		emit_tri.call(b0, t1, b1, -0.018)

	var top_c := Vector3(0.0, y_top + 0.012, top_offset_z)
	var bot_c := Vector3(0.0, y_bot - 0.010, 0.0)
	for i in range(sides):
		var ni: int = (i + 1) % sides
		emit_tri.call(top_c, top_ring[ni], top_ring[i], 0.045)
		emit_tri.call(bot_c, bot_ring[i], bot_ring[ni], -0.055)

	return st.commit()


static func _build_faceted_box(size: Vector3, center: Vector3, base_col: Color, seed_val: int = 31) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var p := [
		center + Vector3(-hx, -hy, -hz), center + Vector3( hx, -hy, -hz),
		center + Vector3( hx,  hy, -hz), center + Vector3(-hx,  hy, -hz),
		center + Vector3(-hx, -hy,  hz), center + Vector3( hx, -hy,  hz),
		center + Vector3( hx,  hy,  hz), center + Vector3(-hx,  hy,  hz),
	]
	var quads := [
		[0, 1, 2, 3, -0.02], [5, 4, 7, 6, 0.02],
		[4, 0, 3, 7, -0.01], [1, 5, 6, 2, 0.01],
		[3, 2, 6, 7, 0.05],  [4, 5, 1, 0, -0.05],
	]
	for q in quads:
		var a: Vector3 = p[q[0]]
		var b: Vector3 = p[q[1]]
		var c: Vector3 = p[q[2]]
		var d: Vector3 = p[q[3]]
		var bias: float = float(q[4])
		for tri in [[a, b, c], [a, c, d]]:
			var v0: Vector3 = tri[0]
			var v1: Vector3 = tri[1]
			var v2: Vector3 = tri[2]
			var n: Vector3 = (v1 - v0).cross(v2 - v0).normalized()
			var j: float = rng.randf_range(-0.045, 0.045) + bias
			var col := Color(
				clampf(base_col.r + j, 0.03, 0.96),
				clampf(base_col.g + j * 0.95, 0.03, 0.96),
				clampf(base_col.b + j * 0.90, 0.03, 0.96),
				1.0
			)
			st.set_normal(n); st.set_color(col); st.add_vertex(v0)
			st.set_normal(n); st.set_color(col); st.add_vertex(v1)
			st.set_normal(n); st.set_color(col); st.add_vertex(v2)
	return st.commit()


static func _build_cloak_segment(w_top: float, w_bot: float, seg_len: float, thickness: float, col_main: Color, col_trim: Color, has_trim: bool, seed_val: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	var cols_x: int = 4
	var top_pts: Array[Vector3] = []
	var bot_pts: Array[Vector3] = []
	for i in range(cols_x + 1):
		var u: float = float(i) / float(cols_x) - 0.5
		var arch_z: float = -absf(u) * 0.085
		var ripple_z: float = (0.025 if (i % 2 == 1) else -0.015)
		top_pts.append(Vector3(u * w_top, 0.0, arch_z + ripple_z * 0.5))
		bot_pts.append(Vector3(u * w_bot, -seg_len, arch_z + ripple_z + 0.02))

	var emit_face := func(a: Vector3, b: Vector3, c: Vector3, base_c: Color) -> void:
		var n: Vector3 = (b - a).cross(c - a).normalized()
		if n.length_squared() < 0.001:
			n = Vector3(0.0, 0.0, 1.0)
		var j: float = rng.randf_range(-0.04, 0.04)
		var col := Color(
			clampf(base_c.r + j, 0.02, 0.95),
			clampf(base_c.g + j, 0.02, 0.95),
			clampf(base_c.b + j, 0.02, 0.95),
			1.0
		)
		st.set_normal(n); st.set_color(col); st.add_vertex(a)
		st.set_normal(n); st.set_color(col); st.add_vertex(b)
		st.set_normal(n); st.set_color(col); st.add_vertex(c)

	var off := Vector3(0.0, 0.0, -thickness)
	for i in range(cols_x):
		var t0 := top_pts[i]
		var t1 := top_pts[i + 1]
		var b0 := bot_pts[i]
		var b1 := bot_pts[i + 1]
		var use_c: Color = col_trim if has_trim else col_main
		emit_face.call(t0, b0, b1, use_c)
		emit_face.call(t0, b1, t1, use_c.lightened(0.05))
		emit_face.call(t0 + off, b1 + off, b0 + off, use_c.darkened(0.22))
		emit_face.call(t0 + off, t1 + off, b1 + off, use_c.darkened(0.18))
	return st.commit()


func _add_part(parent: Node3D, part_name: String, mesh: ArrayMesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


# ==============================================================================
# BUILD 26-JOINT ANATOMICAL HUMANOID CHARACTER
# ==============================================================================
func build_character(cfg: Dictionary = {}) -> void:
	if _is_built:
		return
	_is_built = true
	set_meta("sculptural_glb", true)

	var skin_col: Color = cfg.get("skin", Color(0.84, 0.65, 0.50)) as Color
	var tunic_col: Color = cfg.get("tunic", Color(0.88, 0.82, 0.70)) as Color
	var cloak_col: Color = cfg.get("cloak", Color(0.16, 0.28, 0.56)) as Color
	var trim_col: Color = cfg.get("trim", Color(0.86, 0.68, 0.30)) as Color
	var boot_col: Color = cfg.get("boot", Color(0.38, 0.24, 0.16)) as Color
	var belt_col: Color = cfg.get("belt", Color(0.42, 0.25, 0.14)) as Color
	var hair_col: Color = cfg.get("hair", Color(0.24, 0.16, 0.12)) as Color
	var has_cloak: bool = bool(cfg.get("has_cloak", true))
	var has_hood: bool = bool(cfg.get("has_hood", false))
	var is_hero: bool = bool(cfg.get("is_hero", true))
	var seed_base: int = int(cfg.get("seed", 101))

	_palette = cfg.duplicate()

	var matte_mat := _make_sculptural_mat(0.86, 0.0, 0.20)
	var cloth_mat := _make_sculptural_mat(0.92, 0.0, 0.18)
	var metal_mat := _make_sculptural_mat(0.38, 0.68, 0.32)

	# 1. PELVIS / HIPS ROOT (Joint 1/26 — y = 0.92m for ~1.78m human height)
	_pelvis = Node3D.new()
	_pelvis.name = "Joint_Pelvis"
	_pelvis.position = Vector3(0.0, 0.92, 0.0)
	add_child(_pelvis)

	_add_part(_pelvis, "PelvisMesh", _build_faceted_prism(6, 0.155, 0.115, 0.165, 0.12, -0.07, 0.09, tunic_col.darkened(0.06), seed_base + 1), cloth_mat)
	_add_part(_pelvis, "BeltMesh", _build_faceted_prism(8, 0.175, 0.132, 0.172, 0.128, 0.04, 0.13, belt_col, seed_base + 2), matte_mat)
	_add_part(_pelvis, "BeltStrapCrossL", _build_faceted_box(Vector3(0.35, 0.038, 0.275), Vector3(0.0, 0.075, 0.0), belt_col.darkened(0.14), seed_base + 24), matte_mat, Vector3.ZERO, Vector3(0.0, 0.0, 12.0))
	_add_part(_pelvis, "BeltStrapCrossR", _build_faceted_box(Vector3(0.35, 0.034, 0.272), Vector3(0.0, 0.092, 0.0), belt_col.lightened(0.06), seed_base + 25), matte_mat, Vector3.ZERO, Vector3(0.0, 0.0, -10.0))
	_add_part(_pelvis, "BeltBuckle", _build_faceted_box(Vector3(0.065, 0.065, 0.03), Vector3(0.0, 0.085, -0.142), trim_col, seed_base + 3), metal_mat)

	if is_hero:
		var scab := _add_part(_pelvis, "HipScabbard", _build_faceted_prism(4, 0.036, 0.024, 0.018, 0.014, -0.34, 0.08, belt_col.darkened(0.12), seed_base + 23), matte_mat, Vector3(-0.18, 0.02, 0.02), Vector3(24.0, 0.0, -28.0))
		_add_part(scab, "ScabbardTip", _build_faceted_prism(4, 0.019, 0.015, 0.008, 0.008, -0.40, -0.33, trim_col, seed_base + 26), metal_mat)
		_add_part(scab, "SheathedGuard", _build_faceted_box(Vector3(0.11, 0.024, 0.036), Vector3(0.0, 0.09, 0.0), trim_col, seed_base + 27), metal_mat)
		_add_part(scab, "SheathedHilt", _build_faceted_prism(6, 0.018, 0.018, 0.022, 0.022, 0.10, 0.21, belt_col.darkened(0.18), seed_base + 28), matte_mat)
		_add_part(scab, "SheathedPommel", _build_faceted_box(Vector3(0.036, 0.028, 0.032), Vector3(0.0, 0.225, 0.0), trim_col, seed_base + 29), metal_mat)

	# Articulated Tunic Skirt Flaps
	_skirt_front = Node3D.new()
	_skirt_front.name = "SkirtFront"
	_skirt_front.position = Vector3(0.0, 0.04, -0.08)
	_pelvis.add_child(_skirt_front)
	_add_part(_skirt_front, "SkirtFrontMesh", _build_faceted_box(Vector3(0.28, 0.23, 0.045), Vector3(0.0, -0.115, -0.022), tunic_col, seed_base + 4), cloth_mat)

	_skirt_back = Node3D.new()
	_skirt_back.name = "SkirtBack"
	_skirt_back.position = Vector3(0.0, 0.04, 0.08)
	_pelvis.add_child(_skirt_back)
	_add_part(_skirt_back, "SkirtBackMesh", _build_faceted_box(Vector3(0.29, 0.24, 0.045), Vector3(0.0, -0.12, 0.022), tunic_col.darkened(0.04), seed_base + 5), cloth_mat)

	# 2-4. LUMBAR SPINE -> THORACIC SPINE -> CHEST (Joints 2, 3, 4 / 26)
	_spine_lower = Node3D.new()
	_spine_lower.name = "Joint_SpineLower"
	_spine_lower.position = Vector3(0.0, 0.09, 0.0)
	_pelvis.add_child(_spine_lower)
	_add_part(_spine_lower, "LumbarTorso", _build_faceted_prism(6, 0.158, 0.114, 0.172, 0.122, -0.02, 0.13, tunic_col.darkened(0.03), seed_base + 61), cloth_mat)

	_spine_upper = Node3D.new()
	_spine_upper.name = "Joint_SpineUpper"
	_spine_upper.position = Vector3(0.0, 0.11, 0.0)
	_spine_lower.add_child(_spine_upper)

	_chest = Node3D.new()
	_chest.name = "Joint_Chest"
	_chest.position = Vector3(0.0, 0.09, 0.0)
	_spine_upper.add_child(_chest)

	# Sculpted V-tapered upper chest tunic + crossed Persian linen lapels
	_add_part(_chest, "TorsoMesh", _build_faceted_prism(6, 0.172, 0.122, 0.215, 0.138, -0.08, 0.24, tunic_col, seed_base + 6), cloth_mat)
	_add_part(_chest, "TunicLapelL", _build_faceted_box(Vector3(0.055, 0.28, 0.032), Vector3(-0.055, 0.06, -0.132), tunic_col.darkened(0.09), seed_base + 21), cloth_mat, Vector3.ZERO, Vector3(0.0, 0.0, -24.0))
	_add_part(_chest, "TunicLapelR", _build_faceted_box(Vector3(0.055, 0.28, 0.032), Vector3(0.055, 0.06, -0.132), tunic_col.darkened(0.07), seed_base + 22), cloth_mat, Vector3.ZERO, Vector3(0.0, 0.0, 24.0))
	_armor_mesh = _add_part(_chest, "BronzeChestOverlay", _build_faceted_prism(6, 0.175, 0.128, 0.222, 0.145, -0.04, 0.22, Color(0.66, 0.50, 0.28), seed_base + 7), metal_mat)
	_armor_mesh.visible = false

	# Cloak Mantle + 3-Segment Dynamic Flowing Faceted Cape
	_cloak_holder = Node3D.new()
	_cloak_holder.name = "CloakRig"
	_cloak_holder.position = Vector3(0.0, 0.23, 0.02)
	_cloak_holder.visible = has_cloak
	_chest.add_child(_cloak_holder)

	_add_part(_cloak_holder, "CloakCollar", _build_faceted_prism(8, 0.245, 0.165, 0.16, 0.13, -0.08, 0.04, cloak_col, seed_base + 8), cloth_mat)
	_add_part(_cloak_holder, "CloakCollarTrim", _build_faceted_prism(8, 0.250, 0.170, 0.242, 0.164, -0.088, -0.064, trim_col, seed_base + 31), metal_mat)
	_add_part(_cloak_holder, "CloakClasp", _build_faceted_box(Vector3(0.062, 0.062, 0.042), Vector3(-0.11, -0.01, -0.158), trim_col, seed_base + 9), metal_mat, Vector3.ZERO, Vector3(0.0, 0.0, 45.0))

	_cloak_seg1 = Node3D.new()
	_cloak_seg1.name = "CloakSeg1"
	_cloak_seg1.position = Vector3(0.0, -0.02, 0.15)
	_cloak_holder.add_child(_cloak_seg1)
	_add_part(_cloak_seg1, "CloakMesh1", _build_cloak_segment(0.42, 0.50, 0.36, 0.028, cloak_col, trim_col, false, seed_base + 10), cloth_mat)

	_cloak_seg2 = Node3D.new()
	_cloak_seg2.name = "CloakSeg2"
	_cloak_seg2.position = Vector3(0.0, -0.35, 0.02)
	_cloak_seg1.add_child(_cloak_seg2)
	_add_part(_cloak_seg2, "CloakMesh2", _build_cloak_segment(0.50, 0.62, 0.38, 0.024, cloak_col.darkened(0.05), trim_col, false, seed_base + 11), cloth_mat)

	_cloak_seg3 = Node3D.new()
	_cloak_seg3.name = "CloakSeg3"
	_cloak_seg3.position = Vector3(0.0, -0.37, 0.02)
	_cloak_seg2.add_child(_cloak_seg3)
	_add_part(_cloak_seg3, "CloakMesh3", _build_cloak_segment(0.62, 0.72, 0.24, 0.022, cloak_col.darkened(0.09), trim_col, false, seed_base + 12), cloth_mat)
	_add_part(_cloak_seg3, "CloakHemTrim", _build_cloak_segment(0.71, 0.73, 0.045, 0.026, trim_col, trim_col, true, seed_base + 13), metal_mat, Vector3(0.0, -0.22, 0.0))

	# 5-6. NECK -> FACELESS SCULPTED HEAD (Joints 5, 6 / 26)
	_neck = Node3D.new()
	_neck.name = "Joint_Neck"
	_neck.position = Vector3(0.0, 0.25, 0.0)
	_chest.add_child(_neck)
	_add_part(_neck, "NeckMesh", _build_faceted_prism(6, 0.062, 0.062, 0.056, 0.056, 0.0, 0.09, skin_col.darkened(0.05), seed_base + 14), matte_mat)

	_head = Node3D.new()
	_head.name = "Joint_Head"
	_head.position = Vector3(0.0, 0.08, 0.0)
	_neck.add_child(_head)
	_add_part(_head, "HeadCranium", _build_faceted_prism(6, 0.088, 0.102, 0.105, 0.116, 0.02, 0.22, skin_col, seed_base + 15), matte_mat)
	_add_part(_head, "HeadChin", _build_faceted_prism(6, 0.052, 0.065, 0.088, 0.100, -0.02, 0.05, skin_col.darkened(0.04), seed_base + 16, -0.01), matte_mat)
	_add_part(_head, "HairCap", _build_faceted_prism(7, 0.112, 0.122, 0.085, 0.095, 0.14, 0.26, hair_col, seed_base + 17, 0.012), matte_mat)

	_headband_mesh = _add_part(_head, "LapisHeadband", _build_faceted_prism(8, 0.116, 0.124, 0.114, 0.122, 0.155, 0.198, cloak_col.lightened(0.10), seed_base + 18), cloth_mat)
	_add_part(_headband_mesh, "HeadbandGem", _build_faceted_box(Vector3(0.042, 0.042, 0.025), Vector3(0.0, 0.178, -0.124), trim_col, seed_base + 19), metal_mat, Vector3.ZERO, Vector3(0.0, 0.0, 45.0))

	_hood_mesh = _add_part(_head, "TravelerHood", _build_faceted_prism(7, 0.145, 0.155, 0.095, 0.125, -0.01, 0.29, cloak_col, seed_base + 20, 0.03), cloth_mat)
	_hood_mesh.visible = has_hood
	if has_hood:
		_headband_mesh.visible = false

	# 7-18. ARTICULATED UPPER LIMBS (Clavicle -> Shoulder -> Elbow -> ForearmTwist -> Wrist -> Fingers)
	var arm_l := _build_arm_chain(_chest, -1.0, skin_col, tunic_col, seed_base + 30, matte_mat, cloth_mat)
	_clav_l = arm_l["clavicle"] as Node3D
	_sh_l = arm_l["shoulder"] as Node3D
	_el_l = arm_l["elbow"] as Node3D
	_fa_l = arm_l["forearm"] as Node3D
	_wr_l = arm_l["wrist"] as Node3D
	_fg_l = arm_l["fingers"] as Node3D

	var arm_r := _build_arm_chain(_chest, 1.0, skin_col, tunic_col, seed_base + 40, matte_mat, cloth_mat)
	_clav_r = arm_r["clavicle"] as Node3D
	_sh_r = arm_r["shoulder"] as Node3D
	_el_r = arm_r["elbow"] as Node3D
	_fa_r = arm_r["forearm"] as Node3D
	_wr_r = arm_r["wrist"] as Node3D
	_fg_r = arm_r["fingers"] as Node3D

	# 19-26. ARTICULATED LOWER LIMBS (Hip -> Knee -> Ankle -> Toe/Forefoot)
	var leg_l := _build_leg_chain(_pelvis, -1.0, skin_col, boot_col, seed_base + 50, matte_mat)
	_hip_l = leg_l["hip"] as Node3D
	_kn_l = leg_l["knee"] as Node3D
	_an_l = leg_l["ankle"] as Node3D
	_toe_l = leg_l["toe"] as Node3D

	var leg_r := _build_leg_chain(_pelvis, 1.0, skin_col, boot_col, seed_base + 60, matte_mat)
	_hip_r = leg_r["hip"] as Node3D
	_kn_r = leg_r["knee"] as Node3D
	_an_r = leg_r["ankle"] as Node3D
	_toe_r = leg_r["toe"] as Node3D

	# WEAPON, LEFT-HIP SCABBARD & SHIELD SOCKETS
	_weapon_socket = Node3D.new()
	_weapon_socket.name = "WeaponSocket"
	_weapon_socket.position = Vector3(0.0, -0.056, -0.022)
	_wr_r.add_child(_weapon_socket)

	_scabbard_root = Node3D.new()
	_scabbard_root.name = "ScabbardHipLeft"
	_scabbard_root.position = Vector3(-0.175, 0.02, 0.02)
	_scabbard_root.rotation_degrees = Vector3(-44.0, -8.0, -10.0)
	_pelvis.add_child(_scabbard_root)

	_scabbard_socket = Node3D.new()
	_scabbard_socket.name = "ScabbardWeaponSocket"
	_scabbard_socket.position = Vector3(0.0, 0.10, 0.0)
	_scabbard_root.add_child(_scabbard_socket)

	# Diagonal Back Scabbard (for Two-Handed Greatsword, hilt rises over right shoulder)
	_back_scabbard_root = Node3D.new()
	_back_scabbard_root.name = "ScabbardBackDiagonal"
	_back_scabbard_root.position = Vector3(0.08, 0.22, 0.145)
	_back_scabbard_root.rotation_degrees = Vector3(6.0, 4.0, -34.0)
	_back_scabbard_root.visible = false
	_chest.add_child(_back_scabbard_root)

	_back_scabbard_socket = Node3D.new()
	_back_scabbard_socket.name = "BackScabbardWeaponSocket"
	_back_scabbard_socket.position = Vector3(0.0, 0.14, 0.0)
	_back_scabbard_root.add_child(_back_scabbard_socket)

	# Back-Slung Shield Socket (for Spara Shield stowed on upper back when 1H weapon is sheathed!)
	# SparaShield has thickness on X, height on Y, width on Z -> rotating Y = -90° faces the bronze boss cleanly outward (+Z)!
	_shield_back_socket = Node3D.new()
	_shield_back_socket.name = "ShieldBackSocket"
	_shield_back_socket.position = Vector3(-0.02, 0.15, 0.165)
	_shield_back_socket.rotation_degrees = Vector3(5.0, -90.0, -6.0)
	_chest.add_child(_shield_back_socket)

	_shield_socket = Node3D.new()
	_shield_socket.name = "ShieldSocket"
	_shield_socket.position = Vector3(-0.06, -0.08, 0.0)
	_fa_l.add_child(_shield_socket)

	_is_hero_rig = is_hero
	if is_hero:
		_build_hero_weapons_and_shield(metal_mat, matte_mat, cloak_col, trim_col)


func _build_arm_chain(chest_parent: Node3D, side: float, skin_col: Color, tunic_col: Color, seed_v: int, skin_mat: Material, cloth_mat: Material) -> Dictionary:
	var s_tag: String = "R" if side > 0.0 else "L"
	# 1. Clavicle (2-DOF shoulder girdle)
	var clav := Node3D.new()
	clav.name = "Joint_Clavicle_" + s_tag
	clav.position = Vector3(side * 0.09, 0.20, 0.0)
	chest_parent.add_child(clav)

	# 2. Shoulder (3-DOF glenohumeral ball-and-socket)
	var sh := Node3D.new()
	sh.name = "Joint_Shoulder_" + s_tag
	sh.position = Vector3(side * 0.155, -0.01, 0.0)
	clav.add_child(sh)

	# Rounded 8-sided deltoid cap & smooth tapered sleeve (no pointy shoulder triangles!)
	_add_part(sh, "ShoulderDeltoidCap", _build_faceted_prism(8, 0.076, 0.078, 0.058, 0.060, 0.005, 0.058, tunic_col.lightened(0.02), seed_v + 11), cloth_mat)
	_add_part(sh, "Sleeve", _build_faceted_prism(8, 0.068, 0.070, 0.078, 0.080, -0.14, 0.015, tunic_col, seed_v + 1), cloth_mat)
	_add_part(sh, "UpperArm", _build_faceted_prism(8, 0.054, 0.056, 0.064, 0.066, -0.295, -0.11, skin_col, seed_v + 2), skin_mat)

	# 3. Elbow (1-DOF anatomical hinge)
	var el := Node3D.new()
	el.name = "Joint_Elbow_" + s_tag
	el.position = Vector3(0.0, -0.29, 0.0)
	sh.add_child(el)
	_add_part(el, "ElbowJointCap", _build_faceted_prism(8, 0.051, 0.052, 0.052, 0.053, -0.036, 0.036, skin_col.darkened(0.08), seed_v + 3), skin_mat)

	# 4. Forearm Radioulnar Twist (1-DOF pronation/supination)
	var fa := Node3D.new()
	fa.name = "Joint_ForearmTwist_" + s_tag
	fa.position = Vector3(0.0, -0.02, 0.0)
	el.add_child(fa)
	_add_part(fa, "Forearm", _build_faceted_prism(8, 0.043, 0.045, 0.054, 0.056, -0.25, 0.0, skin_col.darkened(0.02), seed_v + 4), skin_mat)

	# 5. Wrist (2-DOF flexion/extension + deviation)
	var wr := Node3D.new()
	wr.name = "Joint_Wrist_" + s_tag
	wr.position = Vector3(0.0, -0.25, 0.0)
	fa.add_child(wr)
	_add_part(wr, "Palm", _build_faceted_box(Vector3(0.062, 0.072, 0.044), Vector3(0.0, -0.036, 0.0), skin_col.darkened(0.03), seed_v + 5), skin_mat)
	# Articulated thumb stub on inner edge
	_add_part(wr, "Thumb", _build_faceted_box(Vector3(0.024, 0.048, 0.026), Vector3(-side * 0.036, -0.040, -0.016), skin_col.darkened(0.05), seed_v + 6), skin_mat, Vector3.ZERO, Vector3(-18.0, 0.0, side * 24.0))

	# 6. Fingers Group (1-DOF curl: open palm for talk vs. fist for combat)
	var fg := Node3D.new()
	fg.name = "Joint_Fingers_" + s_tag
	fg.position = Vector3(0.0, -0.072, 0.0)
	wr.add_child(fg)
	_add_part(fg, "FingersBlock", _build_faceted_box(Vector3(0.058, 0.062, 0.032), Vector3(0.0, -0.031, 0.0), skin_col.darkened(0.04), seed_v + 7), skin_mat)

	return {"clavicle": clav, "shoulder": sh, "elbow": el, "forearm": fa, "wrist": wr, "fingers": fg}


func _build_leg_chain(pelvis_parent: Node3D, side: float, skin_col: Color, boot_col: Color, seed_v: int, mat: Material) -> Dictionary:
	var s_tag: String = "R" if side > 0.0 else "L"
	# 1. Hip (3-DOF acetabulofemoral ball-and-socket — +X flexion forward, -X extension back)
	var hip := Node3D.new()
	hip.name = "Joint_Hip_" + s_tag
	hip.position = Vector3(side * 0.108, -0.04, 0.0)
	pelvis_parent.add_child(hip)
	_add_part(hip, "HipSocketCap", _build_faceted_prism(8, 0.082, 0.084, 0.082, 0.084, -0.045, 0.045, skin_col.darkened(0.08), seed_v + 11), mat)
	# Anatomically sculpted quadriceps & hamstring taper
	_add_part(hip, "ThighUpper", _build_faceted_prism(8, 0.084, 0.092, 0.098, 0.104, -0.22, -0.01, skin_col, seed_v + 1), mat)
	_add_part(hip, "ThighLower", _build_faceted_prism(8, 0.070, 0.074, 0.084, 0.092, -0.415, -0.21, skin_col.darkened(0.03), seed_v + 12), mat)

	# 2. Knee (1-DOF anatomical hinge — STRICTLY -X flexion backward, NEVER +X!)
	var kn := Node3D.new()
	kn.name = "Joint_Knee_" + s_tag
	kn.position = Vector3(0.0, -0.41, 0.0)
	hip.add_child(kn)
	# Smooth 8-sided knee capsule eliminates visual crease/gap during deep -100° running flexion
	_add_part(kn, "KneeJointCap", _build_faceted_prism(8, 0.068, 0.070, 0.070, 0.072, -0.052, 0.048, skin_col.darkened(0.07), seed_v + 2), mat)
	_add_part(kn, "PatellaFacet", _build_faceted_box(Vector3(0.062, 0.062, 0.026), Vector3(0.0, 0.004, -0.060), skin_col.lightened(0.03), seed_v + 13), mat)
	# Anatomically contoured gastrocnemius calf + wrapped Persian leather boot shin
	_add_part(kn, "BootCalfUpper", _build_faceted_prism(8, 0.068, 0.078, 0.078, 0.084, -0.205, -0.045, boot_col, seed_v + 3), mat, Vector3(0.0, 0.0, 0.008))
	_add_part(kn, "BootShinLower", _build_faceted_prism(8, 0.052, 0.056, 0.068, 0.076, -0.395, -0.195, boot_col.darkened(0.05), seed_v + 14), mat)
	_add_part(kn, "BootWrapTop", _build_faceted_prism(8, 0.081, 0.085, 0.082, 0.086, -0.115, -0.052, boot_col.darkened(0.20), seed_v + 5), mat, Vector3(0.0, 0.0, 0.006))
	_add_part(kn, "BootWrapMid", _build_faceted_prism(8, 0.069, 0.074, 0.071, 0.076, -0.255, -0.205, boot_col.darkened(0.18), seed_v + 6), mat)

	# 3. Ankle (2-DOF talocrural + subtalar — +X dorsiflexion toes UP, -X plantarflexion toes DOWN)
	var an := Node3D.new()
	an.name = "Joint_Ankle_" + s_tag
	an.position = Vector3(0.0, -0.395, 0.0)
	kn.add_child(an)
	_add_part(an, "AnkleMalleolus", _build_faceted_prism(8, 0.056, 0.054, 0.054, 0.054, -0.026, 0.030, boot_col.darkened(0.14), seed_v + 15), mat)
	_add_part(an, "BootHeelMid", _build_faceted_box(Vector3(0.102, 0.074, 0.148), Vector3(0.0, -0.039, -0.012), boot_col.darkened(0.07), seed_v + 4), mat)
	_add_part(an, "BootHeelCounter", _build_faceted_box(Vector3(0.094, 0.052, 0.044), Vector3(0.0, -0.048, 0.052), boot_col.darkened(0.15), seed_v + 16), mat)

	# 4. Toe / Forefoot (1-DOF MTP hinge — +X dorsiflexion during Heel-Off / Push-Off!)
	var toe := Node3D.new()
	toe.name = "Joint_Toe_" + s_tag
	toe.position = Vector3(0.0, -0.060, -0.084)
	an.add_child(toe)
	_add_part(toe, "BootForefoot", _build_faceted_box(Vector3(0.098, 0.042, 0.102), Vector3(0.0, 0.008, -0.048), boot_col.darkened(0.03), seed_v + 7), mat)

	return {"hip": hip, "knee": kn, "ankle": an, "toe": toe}


func _build_hero_weapons_and_shield(metal_mat: Material, wood_mat: Material, cloak_col: Color, trim_col: Color) -> void:
	var bronze_col := Color(0.76, 0.60, 0.34)
	var steel_col := Color(0.78, 0.80, 0.84)
	var wood_col := Color(0.42, 0.26, 0.15)

	# Left-Hip Achaemenid Leather & Bronze Scabbard (always mounted on left belt)
	var leather_scab := Color(0.26, 0.15, 0.09)
	if _scabbard_root != null:
		_add_part(_scabbard_root, "ScabbardBody", _build_faceted_prism(6, 0.019, 0.030, 0.028, 0.044, -0.62, 0.0, leather_scab, 261), wood_mat)
		_add_part(_scabbard_root, "ScabbardLocket", _build_faceted_prism(6, 0.031, 0.047, 0.032, 0.049, -0.06, 0.012, trim_col, 262), metal_mat)
		_add_part(_scabbard_root, "ScabbardBand", _build_faceted_prism(6, 0.026, 0.040, 0.027, 0.041, -0.28, -0.24, trim_col.darkened(0.08), 263), metal_mat)
		_add_part(_scabbard_root, "ScabbardChape", _build_faceted_prism(6, 0.010, 0.015, 0.020, 0.031, -0.66, -0.58, trim_col, 264), metal_mat)
		_add_part(_scabbard_root, "ScabbardFrog", _build_faceted_box(Vector3(0.048, 0.085, 0.056), Vector3(0.022, -0.02, 0.0), leather_scab.darkened(0.18), 265), wood_mat)

	# Sword (Crafted Persian Akinakes: Pommel, Wrapped Grip, Winged Bronze Guard, Fullered Steel-Bronze Blade)
	var sw := Node3D.new()
	sw.name = "Weapon_sword"
	_add_part(sw, "Pommel", _build_faceted_prism(6, 0.026, 0.024, 0.032, 0.028, -0.115, -0.075, trim_col, 200), metal_mat)
	_add_part(sw, "Hilt", _build_faceted_prism(6, 0.020, 0.026, 0.021, 0.027, -0.078, 0.078, wood_col.darkened(0.15), 201), wood_mat)
	_add_part(sw, "GuardCore", _build_faceted_box(Vector3(0.044, 0.030, 0.142), Vector3(0.0, 0.090, 0.0), trim_col, 202), metal_mat)
	_add_part(sw, "GuardWingF", _build_faceted_box(Vector3(0.030, 0.024, 0.042), Vector3(0.0, 0.096, -0.078), trim_col.lightened(0.08), 204), metal_mat, Vector3.ZERO, Vector3(-18.0, 0.0, 0.0))
	_add_part(sw, "GuardWingB", _build_faceted_box(Vector3(0.030, 0.024, 0.042), Vector3(0.0, 0.096, 0.078), trim_col.lightened(0.08), 205), metal_mat, Vector3.ZERO, Vector3(18.0, 0.0, 0.0))
	# Double-edged blade aligned in YZ plane (sharp edges along -Z/+Z so slash arcs slice cleanly!)
	_add_part(sw, "BladeBase", _build_faceted_prism(4, 0.014, 0.038, 0.016, 0.044, 0.10, 0.42, steel_col.lerp(bronze_col, 0.25), 203), metal_mat)
	_add_part(sw, "BladeTip", _build_faceted_prism(4, 0.005, 0.007, 0.014, 0.038, 0.42, 0.72, steel_col.lightened(0.06), 206), metal_mat)
	_add_part(sw, "BladeFuller", _build_faceted_box(Vector3(0.020, 0.34, 0.014), Vector3(0.0, 0.29, 0.0), bronze_col.darkened(0.12), 207), metal_mat)
	# Blade base & tip anchors for 3D world-space crescent slash ribbon
	_blade_base_pt = Node3D.new()
	_blade_base_pt.name = "BladeBaseAnchor"
	_blade_base_pt.position = Vector3(0.0, 0.14, 0.0)
	sw.add_child(_blade_base_pt)
	_blade_tip_pt = Node3D.new()
	_blade_tip_pt.name = "BladeTipAnchor"
	_blade_tip_pt.position = Vector3(0.0, 0.72, 0.0)
	sw.add_child(_blade_tip_pt)

	# ES 3.0 Safe Procedural Slash Trail Ribbon (top_level world space, zero GPUParticles3D!)
	_slash_trail_im = ImmediateMesh.new()
	_slash_trail_inst = MeshInstance3D.new()
	_slash_trail_inst.name = "SwordSlashTrailRibbon"
	_slash_trail_inst.mesh = _slash_trail_im
	_slash_trail_inst.top_level = true
	_slash_trail_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tr_mat := StandardMaterial3D.new()
	tr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tr_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tr_mat.vertex_color_use_as_albedo = true
	tr_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_slash_trail_inst.material_override = tr_mat
	add_child(_slash_trail_inst)

	_weapon_socket.add_child(sw)
	_weapon_meshes["sword"] = sw
	_set_sword_drawn(false)

	# Diagonal Back Scabbard Geometry (broad leather sheath, gilded brass locket/bands/chape & baldric strap)
	if _back_scabbard_root != null:
		_add_part(_back_scabbard_root, "BackScabBody", _build_faceted_prism(6, 0.024, 0.044, 0.036, 0.064, -0.96, 0.02, leather_scab, 271), wood_mat)
		_add_part(_back_scabbard_root, "BackScabLocket", _build_faceted_prism(6, 0.040, 0.068, 0.042, 0.072, -0.07, 0.032, trim_col, 272), metal_mat)
		_add_part(_back_scabbard_root, "BackScabBand1", _build_faceted_prism(6, 0.035, 0.058, 0.036, 0.060, -0.34, -0.29, trim_col.darkened(0.08), 273), metal_mat)
		_add_part(_back_scabbard_root, "BackScabBand2", _build_faceted_prism(6, 0.030, 0.050, 0.031, 0.052, -0.64, -0.59, trim_col.darkened(0.08), 274), metal_mat)
		_add_part(_back_scabbard_root, "BackScabChape", _build_faceted_prism(6, 0.012, 0.020, 0.025, 0.044, -1.03, -0.92, trim_col, 275), metal_mat)
		_add_part(_back_scabbard_root, "BackScabStrap", _build_faceted_box(Vector3(0.055, 0.14, 0.035), Vector3(0.0, -0.18, -0.04), leather_scab.darkened(0.20), 276), wood_mat)

	# Two-Handed Royal Persian Greatsword (Long 2H Grip, Winged Gilded Crossguard, Broad Fullered Solar Blade)
	var gs := Node3D.new()
	gs.name = "Weapon_greatsword"
	_add_part(gs, "GSPommel", _build_faceted_prism(6, 0.034, 0.032, 0.042, 0.038, -0.265, -0.215, trim_col, 280), metal_mat)
	_add_part(gs, "GSHilt", _build_faceted_prism(6, 0.022, 0.029, 0.024, 0.031, -0.218, 0.095, wood_col.darkened(0.18), 281), wood_mat)
	_add_part(gs, "GSHiltRing", _build_faceted_prism(6, 0.028, 0.034, 0.028, 0.034, -0.08, -0.055, trim_col, 282), metal_mat)
	_add_part(gs, "GSGuardCore", _build_faceted_box(Vector3(0.056, 0.038, 0.235), Vector3(0.0, 0.112, 0.0), trim_col, 283), metal_mat)
	_add_part(gs, "GSGuardWingF", _build_faceted_box(Vector3(0.038, 0.030, 0.068), Vector3(0.0, 0.126, -0.128), trim_col.lightened(0.10), 284), metal_mat, Vector3.ZERO, Vector3(-22.0, 0.0, 0.0))
	_add_part(gs, "GSGuardWingB", _build_faceted_box(Vector3(0.038, 0.030, 0.068), Vector3(0.0, 0.126, 0.128), trim_col.lightened(0.10), 285), metal_mat, Vector3.ZERO, Vector3(22.0, 0.0, 0.0))
	_add_part(gs, "GSBladeBase", _build_faceted_prism(4, 0.018, 0.054, 0.021, 0.064, 0.125, 0.64, steel_col.lerp(bronze_col, 0.18), 286), metal_mat)
	_add_part(gs, "GSBladeTip", _build_faceted_prism(4, 0.006, 0.008, 0.018, 0.054, 0.64, 1.08, steel_col.lightened(0.10), 287), metal_mat)
	_add_part(gs, "GSBladeSolarFuller", _build_faceted_box(Vector3(0.026, 0.56, 0.018), Vector3(0.0, 0.42, 0.0), trim_col.lightened(0.14), 288), metal_mat)
	_gs_blade_base_pt = Node3D.new()
	_gs_blade_base_pt.name = "GSBladeBaseAnchor"
	_gs_blade_base_pt.position = Vector3(0.0, 0.16, 0.0)
	gs.add_child(_gs_blade_base_pt)
	_gs_blade_tip_pt = Node3D.new()
	_gs_blade_tip_pt.name = "GSBladeTipAnchor"
	_gs_blade_tip_pt.position = Vector3(0.0, 1.08, 0.0)
	gs.add_child(_gs_blade_tip_pt)
	# ES 3.0 Safe Warm Solar-Gold Strike Flash Light (only active during active 2H slash arcs!)
	_slash_flash_light = OmniLight3D.new()
	_slash_flash_light.name = "GreatswordSlashFlashLight"
	_slash_flash_light.position = Vector3(0.0, 0.66, 0.0)
	_slash_flash_light.light_color = Color(1.0, 0.80, 0.36)
	_slash_flash_light.omni_range = 3.4
	_slash_flash_light.light_energy = 0.0
	_slash_flash_light.shadow_enabled = false
	_slash_flash_light.visible = false
	gs.add_child(_slash_flash_light)
	gs.visible = false
	_weapon_socket.add_child(gs)
	_weapon_meshes["greatsword"] = gs

	# Spear (Arshtish)
	var sp := Node3D.new()
	sp.name = "Weapon_spear"
	_add_part(sp, "Shaft", _build_faceted_prism(6, 0.022, 0.022, 0.020, 0.020, -0.58, 0.95, wood_col, 211), wood_mat)
	_add_part(sp, "Tip", _build_faceted_prism(4, 0.042, 0.018, 0.005, 0.005, 0.94, 1.32, steel_col, 212), metal_mat)
	sp.rotation_degrees = Vector3(-68.0, 0.0, 0.0)
	sp.visible = false
	_weapon_socket.add_child(sp)
	_weapon_meshes["spear"] = sp

	# Axe (Sagaris)
	var ax := Node3D.new()
	ax.name = "Weapon_axe"
	_add_part(ax, "Handle", _build_faceted_prism(6, 0.024, 0.024, 0.022, 0.022, -0.10, 0.58, wood_col, 221), wood_mat)
	_add_part(ax, "AxeHead", _build_faceted_box(Vector3(0.24, 0.16, 0.035), Vector3(0.08, 0.50, 0.0), steel_col, 222), metal_mat)
	ax.rotation_degrees = Vector3(-76.0, 0.0, 0.0)
	ax.visible = false
	_weapon_socket.add_child(ax)
	_weapon_meshes["axe"] = ax

	# Mace (Gorz)
	var mc := Node3D.new()
	mc.name = "Weapon_mace"
	_add_part(mc, "Handle", _build_faceted_prism(6, 0.024, 0.024, 0.022, 0.022, -0.08, 0.50, wood_col, 231), wood_mat)
	_add_part(mc, "MaceHead", _build_faceted_prism(6, 0.095, 0.095, 0.075, 0.075, 0.46, 0.64, bronze_col, 232), metal_mat)
	mc.rotation_degrees = Vector3(-76.0, 0.0, 0.0)
	mc.visible = false
	_weapon_socket.add_child(mc)
	_weapon_meshes["mace"] = mc

	# Dagger
	var dg := Node3D.new()
	dg.name = "Weapon_dagger"
	_add_part(dg, "Hilt", _build_faceted_box(Vector3(0.028, 0.12, 0.028), Vector3(0.0, 0.0, 0.0), wood_col, 241), wood_mat)
	_add_part(dg, "Blade", _build_faceted_prism(4, 0.032, 0.012, 0.005, 0.005, 0.06, 0.38, steel_col, 242), metal_mat)
	dg.rotation_degrees = Vector3(-82.0, 0.0, 0.0)
	dg.visible = false
	_weapon_socket.add_child(dg)
	_weapon_meshes["dagger"] = dg

	# Faceted Lapis-and-Bronze Spara Shield
	_shield_mesh = _add_part(_shield_socket, "SparaShield", _build_faceted_box(Vector3(0.045, 0.56, 0.38), Vector3(-0.03, -0.08, -0.02), cloak_col.lightened(0.06), 251), wood_mat)
	_add_part(_shield_mesh, "ShieldBoss", _build_faceted_box(Vector3(0.055, 0.16, 0.16), Vector3(-0.02, -0.08, -0.02), trim_col, 252), metal_mat, Vector3.ZERO, Vector3(45.0, 0.0, 0.0))
	_set_shield_drawn(false, false)


func sync_visual_gear(visual_gear: Dictionary, weapon_type: String) -> void:
	if not _is_built:
		return
	_current_weapon_type = weapon_type
	var has_weapon: bool = not str(visual_gear.get("weapon", "")).is_empty()
	for wt in _weapon_meshes.keys():
		var wn: Node3D = _weapon_meshes[wt] as Node3D
		if wn != null:
			wn.visible = has_weapon and (str(wt) == weapon_type)
	_shield_equipped = not str(visual_gear.get("shield", "")).is_empty()
	if _shield_mesh != null:
		_shield_mesh.visible = _shield_equipped
	if _cloak_holder != null:
		_cloak_holder.visible = not str(visual_gear.get("accessory", "")).is_empty()
	if _headband_mesh != null and (_hood_mesh == null or not _hood_mesh.visible):
		_headband_mesh.visible = not str(visual_gear.get("head", "")).is_empty()
	if _armor_mesh != null:
		_armor_mesh.visible = not str(visual_gear.get("armor", "")).is_empty()
	if _scabbard_root != null:
		_scabbard_root.visible = has_weapon and (weapon_type == "sword")
	if _back_scabbard_root != null:
		_back_scabbard_root.visible = has_weapon and (weapon_type == "greatsword")
	_set_sword_drawn(_weapon_drawn, false)
	_set_shield_drawn(_weapon_drawn if (weapon_type == "sword") else (not weapon_type.is_empty()), false)


func _set_sword_drawn(drawn: bool, play_sfx: bool = false) -> void:
	var changed: bool = (_weapon_drawn != drawn)
	_weapon_drawn = drawn
	# 1H Sword <-> Left-Hip Scabbard
	var sw: Node3D = _weapon_meshes.get("sword", null) as Node3D
	if sw != null:
		if drawn:
			if _weapon_socket != null and sw.get_parent() != _weapon_socket:
				if sw.get_parent() != null:
					sw.get_parent().remove_child(sw)
				_weapon_socket.add_child(sw)
			sw.position = Vector3.ZERO
			sw.rotation_degrees = Vector3(-76.0, 0.0, 0.0)
		else:
			if _scabbard_socket != null and sw.get_parent() != _scabbard_socket:
				if sw.get_parent() != null:
					sw.get_parent().remove_child(sw)
				_scabbard_socket.add_child(sw)
			sw.position = Vector3.ZERO
			sw.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	# 2H Greatsword <-> Diagonal Back Scabbard
	var gs: Node3D = _weapon_meshes.get("greatsword", null) as Node3D
	if gs != null:
		if drawn:
			if _weapon_socket != null and gs.get_parent() != _weapon_socket:
				if gs.get_parent() != null:
					gs.get_parent().remove_child(gs)
				_weapon_socket.add_child(gs)
			gs.position = Vector3.ZERO
			gs.rotation_degrees = Vector3(-74.0, 0.0, 0.0)
		else:
			if _back_scabbard_socket != null and gs.get_parent() != _back_scabbard_socket:
				if gs.get_parent() != null:
					gs.get_parent().remove_child(gs)
				_back_scabbard_socket.add_child(gs)
			gs.position = Vector3.ZERO
			gs.rotation_degrees = Vector3(180.0, 0.0, 0.0)
	if play_sfx and changed and _is_hero_rig and SSNEAudio != null:
		if _current_weapon_type == "greatsword":
			SSNEAudio.play_sfx("draw_greatsword" if drawn else "sheathe_greatsword", -2.0, 1.0)


func _set_shield_drawn(drawn: bool, play_sfx: bool = false) -> void:
	var changed: bool = (_shield_drawn != drawn)
	_shield_drawn = drawn
	if _shield_mesh == null:
		return
	if drawn:
		if _shield_socket != null and _shield_mesh.get_parent() != _shield_socket:
			if _shield_mesh.get_parent() != null:
				_shield_mesh.get_parent().remove_child(_shield_mesh)
			_shield_socket.add_child(_shield_mesh)
		_shield_mesh.position = Vector3.ZERO
		_shield_mesh.rotation_degrees = Vector3.ZERO
	else:
		if _shield_back_socket != null and _shield_mesh.get_parent() != _shield_back_socket:
			if _shield_mesh.get_parent() != null:
				_shield_mesh.get_parent().remove_child(_shield_mesh)
			_shield_back_socket.add_child(_shield_mesh)
		_shield_mesh.position = Vector3.ZERO
		_shield_mesh.rotation_degrees = Vector3.ZERO
	if play_sfx and changed and _shield_equipped and _is_hero_rig and SSNEAudio != null:
		SSNEAudio.play_sfx("combat_foley", -6.0, 1.08 if drawn else 0.88)


func set_in_combat(active: bool) -> void:
	_in_combat_proximity = active
	if active and _weapon_drawn:
		_combat_sheathe_timer = maxf(_combat_sheathe_timer, AUTO_SHEATHE_DELAY)


func _poll_nearby_hostiles(delta: float) -> void:
	if not _is_hero_rig or not is_inside_tree():
		return
	_enemy_scan_accum += delta
	if _enemy_scan_accum < 0.25:
		return
	_enemy_scan_accum = 0.0
	var found: bool = false
	var my_pos: Vector3 = global_position
	for node in get_tree().get_nodes_in_group("enemies_3d"):
		if node is Node3D and is_instance_valid(node):
			if node.has_method("is_alive") and not bool(node.call("is_alive")):
				continue
			if my_pos.distance_squared_to((node as Node3D).global_position) <= 42.25: # 6.5m radius
				found = true
				break
	_in_combat_proximity = found


func _update_slash_trail(delta: float, emit_active: bool, is_heavy: bool) -> void:
	if _slash_trail_im == null or not is_inside_tree():
		return
	var is_gs: bool = (_current_weapon_type == "greatsword")
	var max_life: float = (SLASH_TRAIL_LIFE * 1.38) if is_gs else SLASH_TRAIL_LIFE
	# Age existing ribbon slices
	var kept: Array = []
	for s in _slash_trail_pts:
		var age: float = float(s["age"]) + delta
		if age < max_life:
			s["age"] = age
			kept.append(s)
	_slash_trail_pts = kept

	var b_node: Node3D = _gs_blade_base_pt if is_gs else _blade_base_pt
	var t_node: Node3D = _gs_blade_tip_pt if is_gs else _blade_tip_pt
	var active_sword_trail: bool = emit_active and _weapon_drawn and (_current_weapon_type == "sword" or is_gs)
	if active_sword_trail and b_node != null and t_node != null:
		var b_pos: Vector3 = b_node.global_position
		var t_pos: Vector3 = t_node.global_position
		if _slash_trail_pts.is_empty() or t_pos.distance_squared_to(_slash_trail_pts[_slash_trail_pts.size() - 1]["t"] as Vector3) > 0.0004:
			_slash_trail_pts.append({"b": b_pos, "t": t_pos, "age": 0.0, "heavy": is_heavy or is_gs, "gs": is_gs})
			if _slash_trail_pts.size() > (18 if is_gs else 14):
				_slash_trail_pts.pop_front()

	# ES 3.0 Safe Warm Solar-Gold Strike Flash Light for Two-Handed Greatsword
	if _slash_flash_light != null:
		var target_energy: float = (2.6 if is_heavy else 1.8) if (active_sword_trail and is_gs) else 0.0
		_slash_flash_light.light_energy = lerpf(_slash_flash_light.light_energy, target_energy, minf(1.0, delta * (24.0 if target_energy > 0.0 else 12.0)))
		_slash_flash_light.visible = (_slash_flash_light.light_energy > 0.05)

	_slash_trail_im.clear_surfaces()
	if _slash_trail_pts.size() < 2:
		return

	_slash_trail_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for s in _slash_trail_pts:
		var u: float = 1.0 - clampf(float(s["age"]) / max_life, 0.0, 1.0)
		var heavy: bool = bool(s["heavy"])
		var pt_gs: bool = bool(s.get("gs", false))
		var a_tip: float = u * u * (0.94 if pt_gs else (0.78 if heavy else 0.58))
		var a_base: float = a_tip * (0.34 if pt_gs else 0.18)
		var col_tip: Color = Color(1.0, 0.88, 0.44, a_tip) if pt_gs else (Color(1.0, 0.84, 0.42, a_tip) if heavy else Color(1.0, 0.94, 0.82, a_tip))
		var col_base: Color = Color(0.98, 0.54, 0.14, a_base) if pt_gs else (Color(0.95, 0.62, 0.22, a_base) if heavy else Color(0.86, 0.72, 0.52, a_base))
		_slash_trail_im.surface_set_color(col_base)
		_slash_trail_im.surface_add_vertex(s["b"] as Vector3)
		_slash_trail_im.surface_set_color(col_tip)
		_slash_trail_im.surface_add_vertex(s["t"] as Vector3)
	_slash_trail_im.surface_end()


func set_hurt_flash(val: float) -> void:
	_hurt_flash = clampf(val, 0.0, 1.0)


# ==============================================================================
# CLINICAL HUMAN GAIT KINEMATICS (PERRY / WINTER 8-PHASE CURVES & 3 FOOT ROCKERS)
# ==============================================================================
# Verified Godot 4 Right-Handed Coordinate Signs (-Z forward, -Y limb down):
#   Hip X:   +deg = Flexion (thigh forward -Z)  | -deg = Extension (thigh back +Z)
#   Knee X:  -deg = Flexion (shin bends BACK!)  | 0deg = Full Extension (NEVER +X!)
#   Ankle X: +deg = Dorsiflexion (toes UP +Y)   | -deg = Plantarflexion (toes DOWN)
#   Toe X:   +deg = MTP Dorsiflexion (ball-of-foot push-off bend UP)
#   Elbow X: +deg = Flexion (forearm bends FORWARD toward chest!)
# ==============================================================================
const WALK_HIP_X: Array = [
	[0.00, 28.0], [0.12, 22.0], [0.30, 0.0], [0.50, -14.5],
	[0.60, -5.0], [0.73, 16.5], [0.86, 31.0], [0.95, 29.5]
]
const WALK_KNEE_X: Array = [
	# Double-peak clinical knee flexion: 1st peak -17° shock absorption (12%), 2nd peak -62° swing clearance (73%)!
	[0.00, -4.0], [0.12, -17.0], [0.32, -5.0], [0.50, -6.5],
	[0.60, -38.0], [0.73, -62.0], [0.86, -26.0], [0.96, -3.5]
]
const WALK_ANKLE_X: Array = [
	# 3 Foot Rockers: Heel Rocker (-8° at 8%), Ankle Rocker (+11° at 48%), Forefoot Push-Off (-20° at 62%)!
	[0.00, 2.0], [0.08, -8.5], [0.28, 5.0], [0.48, 11.5],
	[0.62, -20.0], [0.74, -5.0], [0.86, 2.5], [0.96, 2.0]
]
const WALK_TOE_X: Array = [
	# Windlass MTP dorsiflexion during Heel-Off (45%) & Pre-Swing Push-Off (58%)
	[0.00, 4.0], [0.10, 0.0], [0.34, 0.0], [0.46, 22.0],
	[0.58, 46.0], [0.68, 8.0], [0.85, 2.0], [0.96, 4.0]
]
const WALK_HIP_Z: Array = [
	# Frontal plane hip adduction (+ in stance) / abduction (- in swing) for pelvic stability
	[0.00, 1.5], [0.15, 4.2], [0.45, 2.0], [0.62, -2.5], [0.78, -3.5], [0.95, 0.5]
]

# Running Gait Curves (0.0 -> 1.0: 36% Stance Spring / 64% Flight & High Heel-Kick Recovery)
const RUN_HIP_X: Array = [
	[0.00, 38.0], [0.18, 12.0], [0.36, -22.0], [0.56, 12.0], [0.80, 56.0], [0.94, 44.0]
]
const RUN_KNEE_X: Array = [
	# Pre-flexed strike (-18°), stance absorption (-44°), propulsion (-16°), athletic heel-kick (-104°)!
	[0.00, -18.0], [0.18, -44.0], [0.36, -16.0], [0.58, -104.0], [0.82, -46.0], [0.95, -20.0]
]
const RUN_ANKLE_X: Array = [
	[0.00, 5.0], [0.18, 18.0], [0.36, -26.0], [0.58, -22.0], [0.82, 2.0], [0.95, 5.0]
]
const RUN_TOE_X: Array = [
	[0.00, 6.0], [0.18, 2.0], [0.34, 50.0], [0.52, 10.0], [0.82, 4.0], [0.95, 6.0]
]


static func _clamp_vec(v: Vector3, mn: Vector3, mx: Vector3) -> Vector3:
	return Vector3(clampf(v.x, mn.x, mx.x), clampf(v.y, mn.y, mx.y), clampf(v.z, mn.z, mx.z))


static func _sample_cyclic_curve(t_norm: float, keys: Array) -> float:
	# Smooth periodic Catmull-Rom interpolation across clinical 0..1 gait keyframes
	var t: float = fposmod(t_norm, 1.0)
	var n: int = keys.size()
	var idx: int = n - 1
	for i in range(n):
		if float(keys[i][0]) <= t:
			idx = i
		else:
			break
	var i0: int = (idx - 1 + n) % n
	var i1: int = idx
	var i2: int = (idx + 1) % n
	var i3: int = (idx + 2) % n

	var t1: float = float(keys[i1][0])
	var t2: float = float(keys[i2][0])
	var span: float = (t2 - t1) if t2 > t1 else ((t2 + 1.0) - t1)
	var dt: float = (t - t1) if t >= t1 else ((t + 1.0) - t1)
	var u: float = clampf(dt / maxf(0.0001, span), 0.0, 1.0)

	var p0: float = float(keys[i0][1])
	var p1: float = float(keys[i1][1])
	var p2: float = float(keys[i2][1])
	var p3: float = float(keys[i3][1])
	var u2: float = u * u
	var u3: float = u2 * u
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * u +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3
	)


const LEG_THIGH_LEN: float = 0.41
const LEG_SHIN_LEN: float = 0.395
const LEG_HIP_Y_OFF: float = 0.04
const LEG_ANKLE_H: float = 0.076
const LEG_BALL_FWD: float = 0.084
const LEG_HEEL_BACK: float = 0.058

# Subtalar Inversion (+supination) / Eversion (-pronation) across gait cycle (Perry & Burnfield)
const WALK_SUBTALAR_Z: Array = [
	[0.00, 4.0], [0.12, -5.2], [0.32, -2.5], [0.50, 5.8],
	[0.62, 3.0], [0.80, 0.5], [0.95, 3.5]
]


static func _smoothstep01(e0: float, e1: float, x: float) -> float:
	var t: float = clampf((x - e0) / maxf(0.0001, e1 - e0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _solve_leg_2bone_ik(target_z: float, target_y: float) -> Vector2:
	# Analytical 2-Bone Sagittal Leg IK (Law of Cosines + Soft Knee-Extension Damping)
	# Character faces -Z, limbs hang -Y. Returns Vector2(hip_x_deg, knee_x_deg) with knee_x <= 0.
	var dist: float = sqrt(maxf(0.00001, target_z * target_z + target_y * target_y))
	var max_reach: float = (LEG_THIGH_LEN + LEG_SHIN_LEN) * 0.995
	var min_reach: float = absf(LEG_THIGH_LEN - LEG_SHIN_LEN) + 0.05
	var soft_start: float = (LEG_THIGH_LEN + LEG_SHIN_LEN) * 0.970
	if dist > soft_start:
		var span: float = max_reach - soft_start
		# Smooth asymptotic damping prevents knee pop near full extension
		dist = soft_start + span * (1.0 - exp(-(dist - soft_start) / maxf(0.0001, span)))
	dist = clampf(dist, min_reach, max_reach)

	var alpha: float = atan2(-target_z, -target_y)
	var cos_beta: float = clampf(
		(LEG_THIGH_LEN * LEG_THIGH_LEN + dist * dist - LEG_SHIN_LEN * LEG_SHIN_LEN) / (2.0 * LEG_THIGH_LEN * dist),
		-1.0, 1.0
	)
	var cos_gamma: float = clampf(
		(LEG_THIGH_LEN * LEG_THIGH_LEN + LEG_SHIN_LEN * LEG_SHIN_LEN - dist * dist) / (2.0 * LEG_THIGH_LEN * LEG_SHIN_LEN),
		-1.0, 1.0
	)
	var hip_deg: float = rad_to_deg(alpha + acos(cos_beta))
	var knee_deg: float = -rad_to_deg(PI - acos(cos_gamma))
	return Vector2(hip_deg, knee_deg)


static func _solve_biomechanical_leg(t_norm: float, pelv_y: float, is_run: bool, stride_amp: float, side: float) -> Dictionary:
	# Hybrid Stance-IK (Zero Foot-Sliding + 3 Foot Rockers) + Clinical Swing (Perry / Novacheck)
	var t: float = fposmod(t_norm, 1.0)
	var hip_world_y: float = pelv_y - LEG_HIP_Y_OFF

	# 1. Clinical FK Swing curves (always evaluated for seamless C1 boundary blending)
	var fk_hip_x: float
	var fk_kn_x: float
	var fk_an_x: float
	var fk_toe_x: float
	if is_run:
		fk_hip_x = _sample_cyclic_curve(t, RUN_HIP_X) * minf(1.12, stride_amp)
		fk_kn_x  = _sample_cyclic_curve(t, RUN_KNEE_X) * minf(1.08, stride_amp)
		fk_an_x  = _sample_cyclic_curve(t, RUN_ANKLE_X)
		fk_toe_x = _sample_cyclic_curve(t, RUN_TOE_X)
	else:
		fk_hip_x = _sample_cyclic_curve(t, WALK_HIP_X) * stride_amp
		fk_kn_x  = _sample_cyclic_curve(t, WALK_KNEE_X) * stride_amp
		fk_an_x  = _sample_cyclic_curve(t, WALK_ANKLE_X) * stride_amp
		fk_toe_x = _sample_cyclic_curve(t, WALK_TOE_X) * stride_amp

	# 2. Analytical Stance-Phase Ground-Lock IK (exact linear -Z ground sweep at y = 0.0!)
	var stance_end: float = 0.36 if is_run else 0.58
	var ik_weight: float = 0.0
	if t <= stance_end:
		ik_weight = 1.0
	elif t < stance_end + 0.08:
		ik_weight = 1.0 - _smoothstep01(stance_end, stance_end + 0.08, t)
	elif t > 0.94:
		ik_weight = _smoothstep01(0.94, 1.0, t)

	var out_hip_x: float = fk_hip_x
	var out_kn_x: float = fk_kn_x
	var out_an_x: float = fk_an_x
	var out_toe_x: float = fk_toe_x

	if ik_weight > 0.001:
		var t_st: float = clampf(t if t <= stance_end + 0.08 else 0.0, 0.0, stance_end)
		var u: float = clampf(t_st / stance_end, 0.0, 1.0)
		var contact_z: float
		var foot_pitch: float = 0.0
		var ankle_y: float = LEG_ANKLE_H
		var ankle_z: float
		var ik_toe_x: float = 0.0

		if is_run:
			# Running stance sweep: -0.24 -> +0.32m scaled by stride_amp
			contact_z = lerpf(-0.34, 0.38, u) * minf(1.12, stride_amp)
			if t_st < 0.06:
				var r1: float = _smoothstep01(0.0, 0.06, t_st)
				foot_pitch = 8.0 * (1.0 - r1)
				ankle_y = LEG_ANKLE_H + 0.010 * (1.0 - r1)
				ankle_z = contact_z
				ik_toe_x = 4.0 * (1.0 - r1)
			elif t_st < 0.22:
				foot_pitch = 0.0
				ankle_y = LEG_ANKLE_H
				ankle_z = contact_z
				ik_toe_x = 0.0
			else:
				var r3: float = _smoothstep01(0.22, stance_end, t_st)
				foot_pitch = -48.0 * r3
				var p_rad: float = deg_to_rad(-foot_pitch)
				ankle_y = LEG_ANKLE_H * cos(p_rad) + LEG_BALL_FWD * sin(p_rad)
				ankle_z = contact_z + LEG_BALL_FWD * (1.0 - cos(p_rad))
				ik_toe_x = -foot_pitch
		else:
			# Walking stance sweep: -0.27 -> +0.25m scaled by stride_amp (zero foot-sliding!)
			contact_z = lerpf(-0.30, 0.28, u) * stride_amp
			if t_st < 0.08:
				# 1st Rocker (Heel Rocker): controlled forefoot lowering from +16° heel strike
				var r1: float = _smoothstep01(0.0, 0.08, t_st)
				foot_pitch = 16.0 * (1.0 - r1) * stride_amp
				var p_rad: float = deg_to_rad(foot_pitch)
				ankle_y = LEG_ANKLE_H * cos(p_rad) + LEG_HEEL_BACK * sin(p_rad)
				ankle_z = contact_z + LEG_HEEL_BACK * (1.0 - cos(p_rad))
				ik_toe_x = 4.0 * (1.0 - r1)
			elif t_st < 0.42:
				# 2nd Rocker (Ankle Rocker): sole 100% flat on ground, tibia advances smoothly
				foot_pitch = 0.0
				ankle_y = LEG_ANKLE_H
				ankle_z = contact_z
				ik_toe_x = 0.0
			else:
				# 3rd Rocker (Forefoot Rocker + Windlass MTP toe-break): heel lifts, ball pinned to ground
				var r3: float = _smoothstep01(0.42, stance_end, t_st)
				foot_pitch = -44.0 * r3 * minf(1.05, stride_amp)
				var p_rad: float = deg_to_rad(-foot_pitch)
				ankle_y = LEG_ANKLE_H * cos(p_rad) + LEG_BALL_FWD * sin(p_rad)
				ankle_z = contact_z + LEG_BALL_FWD * (1.0 - cos(p_rad))
				ik_toe_x = -foot_pitch

		var ik_ang: Vector2 = _solve_leg_2bone_ik(ankle_z, ankle_y - hip_world_y)
		var ik_hip_x: float = ik_ang.x
		var ik_kn_x: float = ik_ang.y
		var ik_an_x: float = clampf(foot_pitch - (ik_hip_x + ik_kn_x), -36.0, 32.0)

		out_hip_x = lerpf(fk_hip_x, ik_hip_x, ik_weight)
		out_kn_x  = lerpf(fk_kn_x, ik_kn_x, ik_weight)
		out_an_x  = lerpf(fk_an_x, ik_an_x, ik_weight)
		out_toe_x = lerpf(fk_toe_x, ik_toe_x, ik_weight)

	# 3. Frontal-plane Hip Adduction/Abduction + Foot Progression Angle (FPA) + Subtalar Roll
	var hip_z: float = _sample_cyclic_curve(t, WALK_HIP_Z) * stride_amp * (-side)
	# Normal human FPA: ~8° external toe-out in walk, narrowing to ~4° in run (Right-Hand Rule: -side = outward!)
	var fpa_deg: float = -(4.0 if is_run else 8.0) * side
	# Coupled tibial/hip internal rotation during loading response, external during push-off
	var hip_y: float = fpa_deg - sin(t * TAU) * (2.2 if is_run else 3.2) * side
	# Subtalar inversion/eversion on ankle.z (lateral heel strike -> mid-stance pronation -> push-off supination)
	var subtalar_z: float = _sample_cyclic_curve(t, WALK_SUBTALAR_Z) * (0.75 if is_run else 1.0) * (-side)

	return {
		"hip": Vector3(out_hip_x, hip_y, hip_z),
		"knee": Vector3(out_kn_x, 0.0, 0.0),
		"ankle": Vector3(out_an_x, 0.0, subtalar_z - hip_z * 0.35),
		"toe": Vector3(out_toe_x, 0.0, 0.0),
	}


static func _compute_leg_reach_down(hip_x_deg: float, knee_x_deg: float, ankle_x_deg: float) -> float:
	# Exact sagittal-plane forward kinematics from Pelvis (hip offset -0.04) to sole of boot
	# Ensures planted stance foot stays grounded at y = 0.0 (zero floating, zero floor sink!)
	var th_rad: float = deg_to_rad(hip_x_deg)
	var sh_rad: float = deg_to_rad(hip_x_deg + knee_x_deg)
	var ft_rad: float = deg_to_rad(hip_x_deg + knee_x_deg + ankle_x_deg)
	var thigh_y: float = 0.41 * cos(th_rad)
	var shin_y: float = 0.395 * cos(sh_rad)
	# Foot sole vertical offset (heel vs forefoot lowest point)
	var heel_y: float = 0.076 * cos(ft_rad) + 0.058 * sin(ft_rad)
	var ball_y: float = 0.076 * cos(ft_rad) - 0.125 * sin(ft_rad)
	return 0.04 + thigh_y + shin_y + maxf(heel_y, ball_y)


# ==============================================================================
# BIOMECHANICAL 26-JOINT PROCEDURAL ANIMATION ENGINE
# ==============================================================================
func update_pose(delta: float, state_name: String, speed_ratio: float = 0.0, turn_lean: float = 0.0, wind_time: float = 0.0) -> void:
	if not _is_built:
		return
	_anim_t += delta
	if state_name != _last_state_name:
		_last_state_name = state_name
		_state_time = 0.0
	else:
		_state_time += delta

	var w_spd: float = clampf(speed_ratio, 0.0, 1.4)
	# Measure real world horizontal displacement to mathematically lock foot speed to ground (zero foot-sliding!)
	var step_dist: float = 0.0
	if is_inside_tree():
		var cur_xz := Vector2(global_position.x, global_position.z)
		if _has_world_xz:
			var raw_d: float = cur_xz.distance_to(_prev_world_xz)
			if raw_d < 0.65:
				step_dist = raw_d
		_prev_world_xz = cur_xz
		_has_world_xz = true
	var inst_speed: float = step_dist / maxf(0.001, delta)
	_smoothed_world_speed = lerpf(_smoothed_world_speed, inst_speed, minf(1.0, delta * 12.0))

	# Smooth walk <-> run blend factor (prevents sudden vertical CoM snap between walk and run!)
	var target_run_blend: float = 0.0
	if state_name == "run":
		target_run_blend = clampf((w_spd - 0.52) / 0.36, 0.25, 1.0)
	_smoothed_run_blend = lerpf(_smoothed_run_blend, target_run_blend, minf(1.0, delta * 9.0))

	# _stride_phase is normalized cycle progress (0..1 = 1 full 2-step gait cycle)
	if state_name == "run" or state_name == "walk":
		var is_running_state: bool = (state_name == "run")
		var active_amp: float = clampf(w_spd, 0.82, 1.22) if is_running_state else clampf(maxf(0.82, w_spd * 1.35), 0.82, 1.12)
		# Exact physical stride length (walk ~1.12m * amp, run ~2.30m * amp including flight phase)
		var eff_stride_len: float = lerpf(1.12 * active_amp, 2.35 * active_amp, _smoothed_run_blend)
		if step_dist > 0.0005:
			# Velocity-locked stride phase advance (clamped to natural human cadence bounds)
			var d_phase: float = clampf(step_dist / maxf(0.45, eff_stride_len), delta * 0.55, delta * 2.15)
			_stride_phase = fposmod(_stride_phase + d_phase, 1.0)
		else:
			# Stationary preview fallback cadence
			var fallback_hz: float = (1.28 + w_spd * 0.36) if is_running_state else (0.78 + w_spd * 0.40)
			_stride_phase = fposmod(_stride_phase + delta * fallback_hz, 1.0)
	elif state_name == "work":
		_stride_phase = fposmod(_stride_phase + delta * 0.85, 1.0)
	else:
		_stride_phase = fposmod(_stride_phase + delta * 0.25, 1.0)

	# --- AUTOMATIC SWORD DRAW & 4.6s AUTO-SHEATHE STATE MACHINE ---
	var is_sword_equipped: bool = (_current_weapon_type == "sword" or _current_weapon_type == "greatsword")
	var is_greatsword: bool = (_current_weapon_type == "greatsword")
	var is_combat_action: bool = state_name in ["attack_1", "attack_2", "attack_3", "block", "parry", "hurt", "dodge"]
	if is_sword_equipped:
		if is_combat_action:
			_combat_sheathe_timer = AUTO_SHEATHE_DELAY
			_sheathe_anim_t = -1.0
			if not _weapon_drawn:
				if state_name == "block":
					if _draw_anim_t < 0.0:
						_draw_anim_t = 0.0
				else:
					# Instant 0ms draw on attack/parry so strikes feel ultra-responsive!
					_draw_anim_t = -1.0
					_set_sword_drawn(true, true)
					if _shield_equipped:
						_set_shield_drawn(true, false)
		elif _weapon_drawn:
			_poll_nearby_hostiles(delta)
			if _in_combat_proximity and state_name != "talk":
				# Hostile enemy nearby -> keep sword drawn & ready until fight ends!
				_combat_sheathe_timer = AUTO_SHEATHE_DELAY
			else:
				# Count down auto-sheathe when out of combat (faster during dialogue)
				var decay_mult: float = 2.8 if state_name == "talk" else 1.0
				_combat_sheathe_timer = maxf(0.0, _combat_sheathe_timer - delta * decay_mult)
			if _combat_sheathe_timer <= 0.0 and _sheathe_anim_t < 0.0:
				_sheathe_anim_t = 0.0

		if _draw_anim_t >= 0.0:
			_draw_anim_t += delta
			if _draw_anim_t >= DRAW_ANIM_DUR * 0.40 and not _weapon_drawn:
				_set_sword_drawn(true, true)
			if _shield_equipped and _draw_anim_t >= DRAW_ANIM_DUR * 0.48 and not _shield_drawn:
				_set_shield_drawn(true, true)
			if _draw_anim_t >= DRAW_ANIM_DUR:
				_draw_anim_t = -1.0

		if _sheathe_anim_t >= 0.0:
			_sheathe_anim_t += delta
			if _sheathe_anim_t >= SHEATHE_ANIM_DUR * 0.46 and _weapon_drawn:
				_set_sword_drawn(false, true)
			if _shield_equipped and _sheathe_anim_t >= SHEATHE_ANIM_DUR * 0.56 and _shield_drawn:
				_set_shield_drawn(false, true)
			if _sheathe_anim_t >= SHEATHE_ANIM_DUR:
				_sheathe_anim_t = -1.0

	var sword_in_hand: bool = _weapon_drawn or (not is_sword_equipped)
	var is_2h_drawn: bool = is_greatsword and _weapon_drawn
	var has_weapon_active: bool = (not _current_weapon_type.is_empty()) and (not is_sword_equipped or _weapon_drawn)
	var shield_in_hand: bool = _shield_equipped and _shield_drawn and (not is_greatsword)
	var is_combat_snap: bool = state_name in ["attack_1", "attack_2", "attack_3", "parry", "dodge", "hurt"]
	var blend: float = minf(1.0, delta * (22.0 if is_combat_snap else 15.0))

	# Neutral anatomical pose (verified signs: Knee <= -2°, Elbow >= +2°)
	var pelv_pos := Vector3(0.0, 0.92, 0.0)
	var pelv_rot := Vector3.ZERO
	var sp_low_rot := Vector3.ZERO
	var sp_up_rot := Vector3.ZERO
	var chest_rot := Vector3.ZERO
	var neck_rot := Vector3.ZERO
	var head_rot := Vector3.ZERO

	var clav_l_rot := Vector3.ZERO
	var sh_l_rot := Vector3(3.0, 0.0, -10.0)
	var el_l_rot := Vector3(14.0, 0.0, 0.0)
	var fa_l_rot := Vector3.ZERO
	var wr_l_rot := Vector3.ZERO
	var fg_l_rot := Vector3(18.0, 0.0, 0.0)

	var clav_r_rot := Vector3.ZERO
	var sh_r_rot := Vector3(3.0, 0.0, 10.0)
	var el_r_rot := Vector3(16.0, 0.0, 0.0)
	var fa_r_rot := Vector3.ZERO
	var wr_r_rot := Vector3.ZERO
	var fg_r_rot := Vector3(22.0, 0.0, 0.0)

	var hip_l_rot := Vector3.ZERO
	var kn_l_rot := Vector3(-4.0, 0.0, 0.0)
	var an_l_rot := Vector3.ZERO
	var toe_l_rot := Vector3.ZERO

	var hip_r_rot := Vector3.ZERO
	var kn_r_rot := Vector3(-4.0, 0.0, 0.0)
	var an_r_rot := Vector3.ZERO
	var toe_r_rot := Vector3.ZERO

	var c1_x: float = 8.0 + sin(_anim_t * 2.1 + wind_time) * 3.5
	var c2_x: float = 5.0 + sin(_anim_t * 2.5 + wind_time - 0.8) * 4.5
	var c3_x: float = 4.0 + sin(_anim_t * 2.9 + wind_time - 1.6) * 5.5
	var c_sway_z: float = sin(_anim_t * 1.4 + wind_time) * 3.0 + turn_lean * 12.0

	match state_name:
		"idle":
			# ==================================================================
			# ATHLETIC CONTRAPPOSTO HERO IDLE (HEAD-TO-TOE BREATHING & STANCE)
			# ==================================================================
			var br: float = sin(_anim_t * 2.05)
			var br_chest: float = sin(_anim_t * 2.05 - 0.35)
			var shift: float = sin(_anim_t * 0.46)
			var gaze_y: float = sin(_anim_t * 0.52) * 6.5 + sin(_anim_t * 0.23) * 4.5
			var gaze_x: float = sin(_anim_t * 0.38) * 2.0

			pelv_pos = Vector3(shift * 0.018, 0.916 + br * 0.005, 0.0)
			pelv_rot = Vector3(-1.5, -5.0 + shift * 2.8, -2.0 - shift * 2.2)
			sp_low_rot = Vector3(1.0 + br * 0.9, 2.2 - shift * 1.5, 1.4 + shift * 1.5)
			sp_up_rot  = Vector3(0.8 + br_chest * 1.2, 2.5 - shift * 1.2, 0.8 + shift * 0.8)
			chest_rot  = Vector3(br_chest * 1.8, 1.8 + sin(_anim_t * 0.65) * 1.8, 0.0)
			neck_rot   = Vector3(-1.0 - br_chest * 1.0 + gaze_x * 0.4, gaze_y * 0.45, -shift * 1.0)
			head_rot   = Vector3(-0.8 - br * 0.8 + gaze_x * 0.6, gaze_y * 0.55, sin(_anim_t * 0.31) * 2.2)

			# Clavicles rise slightly on inhale (-Z = L up, +Z = R up); arms hang cleanly outside hips!
			clav_l_rot = Vector3(0.0, -1.5, -1.5 - br_chest * 2.6)
			clav_r_rot = Vector3(0.0,  1.5,  1.5 + br_chest * 2.6)

			if is_2h_drawn:
				# Two-Handed Greatsword Battle Guard (both hands firmly on the long hilt!)
				pelv_rot.y += 8.0
				sp_up_rot.y += 5.0
				head_rot.y -= 10.0
				clav_r_rot = Vector3(0.0, 6.0, 2.0)
				sh_r_rot = Vector3(24.0 - br * 1.4, 20.0, 14.0 + br * 1.0)
				el_r_rot = Vector3(54.0 + br_chest * 2.2, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, 12.0, 0.0)
				wr_r_rot = Vector3(-16.0 + br * 1.5, 0.0, 8.0)
				fg_r_rot = Vector3(90.0, 0.0, 0.0)
				clav_l_rot = Vector3(0.0, -10.0, -2.0)
				sh_l_rot = Vector3(32.0 + br * 1.4, -36.0, -4.0)
				el_l_rot = Vector3(64.0 + br_chest * 2.2, 0.0, 0.0)
				fa_l_rot = Vector3(0.0, 34.0, 0.0)
				wr_l_rot = Vector3(-8.0, 0.0, -6.0)
				fg_l_rot = Vector3(88.0, 0.0, 0.0)
			elif has_weapon_active:
				# Combat-Ready 1H Swordsman Guard Idle (bladed torso, poised sword, protective shield!)
				pelv_rot.y += 10.0
				sp_up_rot.y += 6.0
				head_rot.y -= 12.0
				clav_r_rot = Vector3(0.0, -4.0, 4.0 + br_chest * 2.0)
				sh_r_rot = Vector3(16.0 - br * 1.6, -12.0, 16.0 + br * 1.2)
				el_r_rot = Vector3(46.0 + br_chest * 2.6, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, -24.0, 0.0)
				wr_r_rot = Vector3(-22.0 + br * 2.0, 0.0, 8.0)
				fg_r_rot = Vector3(88.0, 0.0, 0.0)
				if shield_in_hand:
					clav_l_rot = Vector3(0.0, -6.0, -4.0 - br_chest * 2.0)
					sh_l_rot = Vector3(36.0 + br * 1.6, -26.0, -12.0)
					el_l_rot = Vector3(72.0 + br_chest * 2.4, 0.0, 0.0)
					fa_l_rot = Vector3(0.0, 34.0, 0.0)
					wr_l_rot = Vector3(-6.0, 0.0, -4.0)
					fg_l_rot = Vector3(86.0, 0.0, 0.0)
				else:
					sh_l_rot = Vector3(18.0 + br * 1.6, -14.0, -10.0)
					el_l_rot = Vector3(44.0 + br_chest * 2.2, 0.0, 0.0)
					fa_l_rot = Vector3(0.0, 20.0, 0.0)
					wr_l_rot = Vector3(-4.0, 0.0, 0.0)
					fg_l_rot = Vector3(44.0, 0.0, 0.0)
			else:
				# Peaceful Empty-Handed / Sheathed Idle (BOTH arms relaxed & open at sides!)
				sh_l_rot = Vector3(-1.5 + br * 1.4, 2.0, -5.8 - br * 1.0)
				el_l_rot = Vector3(13.0 + br_chest * 2.2, 0.0, 0.0)
				fa_l_rot = Vector3(0.0, 8.0, 0.0)
				wr_l_rot = Vector3(-3.0 + br * 1.6, 0.0, -2.0)
				fg_l_rot = Vector3(15.0, 0.0, 0.0)
				sh_r_rot = Vector3(-1.5 - br * 1.4, -2.0, 5.8 + br * 1.0)
				el_r_rot = Vector3(13.0 + br_chest * 2.2, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, -8.0, 0.0)
				wr_r_rot = Vector3(-3.0 + br * 1.6, 0.0, 2.0)
				fg_r_rot = Vector3(15.0, 0.0, 0.0)

			# Natural asymmetric contrapposto foot placement (toes slightly outward, knees softly unlocked)
			hip_l_rot = Vector3(5.5, 8.0, 1.5 - shift * 1.2)
			kn_l_rot  = Vector3(-6.0 - maxf(0.0, -shift) * 3.0, 0.0, 0.0)
			an_l_rot  = Vector3(0.5, 0.0, 0.0)
			toe_l_rot = Vector3(0.0, 0.0, 0.0)

			hip_r_rot = Vector3(-4.5, -11.0, -2.0 - shift * 1.2)
			kn_r_rot  = Vector3(-5.5 - maxf(0.0, shift) * 3.0, 0.0, 0.0)
			an_r_rot  = Vector3(9.5, 0.0, 0.0)
			toe_r_rot = Vector3(0.0, 0.0, 0.0)

		"jump_stand_prep":
			# Standing Jump Phase 1: Symmetrical countermovement crouch (loading vertical spring)
			pelv_pos = Vector3(0.0, 0.78, -0.02)
			pelv_rot = Vector3(12.0, 0.0, 0.0)
			sp_low_rot = Vector3(10.0, 0.0, 0.0)
			sp_up_rot = Vector3(8.0, 0.0, 0.0)
			chest_rot = Vector3(4.0, 0.0, 0.0)
			neck_rot = Vector3(-10.0, 0.0, 0.0)
			head_rot = Vector3(-8.0, 0.0, 0.0)
			clav_l_rot = Vector3(0.0, 4.0, 4.0)
			clav_r_rot = Vector3(0.0, -4.0, -4.0)
			sh_l_rot = Vector3(-34.0, -8.0, -14.0)
			el_l_rot = Vector3(38.0, 0.0, 0.0)
			sh_r_rot = Vector3(-34.0, 8.0, 14.0)
			el_r_rot = Vector3(38.0, 0.0, 0.0)
			hip_l_rot = Vector3(44.0, 6.0, 4.0)
			kn_l_rot = Vector3(-68.0, 0.0, 0.0)
			an_l_rot = Vector3(24.0, 0.0, 0.0)
			hip_r_rot = Vector3(44.0, -6.0, -4.0)
			kn_r_rot = Vector3(-68.0, 0.0, 0.0)
			an_r_rot = Vector3(24.0, 0.0, 0.0)
			c1_x = 18.0
			c2_x = 12.0
			c3_x = 8.0

		"jump_stand_up":
			# Standing Jump Phase 2: Explosive vertical lift, both arms driving upward
			pelv_pos = Vector3(0.0, 0.96, 0.0)
			pelv_rot = Vector3(-5.0, 0.0, 0.0)
			sp_low_rot = Vector3(-4.0, 0.0, 0.0)
			sp_up_rot = Vector3(-4.0, 0.0, 0.0)
			chest_rot = Vector3(-3.0, 0.0, 0.0)
			neck_rot = Vector3(4.0, 0.0, 0.0)
			head_rot = Vector3(4.0, 0.0, 0.0)
			clav_l_rot = Vector3(0.0, 0.0, -12.0)
			clav_r_rot = Vector3(0.0, 0.0, 12.0)
			sh_l_rot = Vector3(106.0, -10.0, -18.0)
			el_l_rot = Vector3(28.0, 0.0, 0.0)
			sh_r_rot = Vector3(106.0, 10.0, 18.0)
			el_r_rot = Vector3(28.0, 0.0, 0.0)
			hip_l_rot = Vector3(14.0, 4.0, 3.0)
			kn_l_rot = Vector3(-24.0, 0.0, 0.0)
			an_l_rot = Vector3(-22.0, 0.0, 0.0)
			hip_r_rot = Vector3(14.0, -4.0, -3.0)
			kn_r_rot = Vector3(-24.0, 0.0, 0.0)
			an_r_rot = Vector3(-22.0, 0.0, 0.0)
			c1_x = 10.0
			c2_x = 6.0
			c3_x = 4.0

		"jump_stand_apex":
			# Standing Jump Phase 3: Symmetrical athletic mid-air tuck at apex
			pelv_pos = Vector3(0.0, 0.94, 0.0)
			pelv_rot = Vector3(2.0, 0.0, 0.0)
			sp_low_rot = Vector3(3.0, 0.0, 0.0)
			sp_up_rot = Vector3(2.0, 0.0, 0.0)
			clav_l_rot = Vector3(0.0, 0.0, -8.0)
			clav_r_rot = Vector3(0.0, 0.0, 8.0)
			sh_l_rot = Vector3(68.0, -14.0, -28.0)
			el_l_rot = Vector3(44.0, 0.0, 0.0)
			sh_r_rot = Vector3(68.0, 14.0, 28.0)
			el_r_rot = Vector3(44.0, 0.0, 0.0)
			hip_l_rot = Vector3(34.0, 5.0, 4.0)
			kn_l_rot = Vector3(-52.0, 0.0, 0.0)
			an_l_rot = Vector3(-14.0, 0.0, 0.0)
			hip_r_rot = Vector3(34.0, -5.0, -4.0)
			kn_r_rot = Vector3(-52.0, 0.0, 0.0)
			an_r_rot = Vector3(-14.0, 0.0, 0.0)
			c1_x = 24.0
			c2_x = 18.0
			c3_x = 14.0

		"jump_stand_fall":
			# Standing Jump Phase 4: Symmetrical descent reaching feet for ground
			pelv_pos = Vector3(0.0, 0.92, 0.0)
			pelv_rot = Vector3(4.0, 0.0, 0.0)
			sp_low_rot = Vector3(4.0, 0.0, 0.0)
			sp_up_rot = Vector3(4.0, 0.0, 0.0)
			clav_l_rot = Vector3(0.0, 0.0, -10.0)
			clav_r_rot = Vector3(0.0, 0.0, 10.0)
			sh_l_rot = Vector3(54.0, -18.0, -34.0)
			el_l_rot = Vector3(36.0, 0.0, 0.0)
			sh_r_rot = Vector3(54.0, 18.0, 34.0)
			el_r_rot = Vector3(36.0, 0.0, 0.0)
			hip_l_rot = Vector3(16.0, 6.0, 5.0)
			kn_l_rot = Vector3(-22.0, 0.0, 0.0)
			an_l_rot = Vector3(-10.0, 0.0, 0.0)
			hip_r_rot = Vector3(16.0, -6.0, -5.0)
			kn_r_rot = Vector3(-22.0, 0.0, 0.0)
			an_r_rot = Vector3(-10.0, 0.0, 0.0)
			c1_x = 42.0
			c2_x = 34.0
			c3_x = 26.0

		"jump_stand_land":
			# Standing Jump Phase 5: Controlled two-foot shock absorption crouch
			pelv_pos = Vector3(0.0, 0.80, -0.01)
			pelv_rot = Vector3(10.0, 0.0, 0.0)
			sp_low_rot = Vector3(8.0, 0.0, 0.0)
			sp_up_rot = Vector3(6.0, 0.0, 0.0)
			neck_rot = Vector3(-8.0, 0.0, 0.0)
			head_rot = Vector3(-6.0, 0.0, 0.0)
			sh_l_rot = Vector3(24.0, -12.0, -22.0)
			el_l_rot = Vector3(42.0, 0.0, 0.0)
			sh_r_rot = Vector3(24.0, 12.0, 22.0)
			el_r_rot = Vector3(42.0, 0.0, 0.0)
			hip_l_rot = Vector3(38.0, 6.0, 4.0)
			kn_l_rot = Vector3(-58.0, 0.0, 0.0)
			an_l_rot = Vector3(20.0, 0.0, 0.0)
			hip_r_rot = Vector3(38.0, -6.0, -4.0)
			kn_r_rot = Vector3(-58.0, 0.0, 0.0)
			an_r_rot = Vector3(20.0, 0.0, 0.0)
			c1_x = 22.0
			c2_x = 16.0
			c3_x = 10.0

		"jump_run_up":
			# Running Jump Phase 1: Asymmetric single-leg forward vault (high lead knee, trailing push leg)
			pelv_pos = Vector3(0.0, 0.95, 0.03)
			pelv_rot = Vector3(8.0, -10.0, -3.0)
			sp_low_rot = Vector3(10.0, 8.0, 2.0)
			sp_up_rot = Vector3(8.0, 8.0, 2.0)
			chest_rot = Vector3(4.0, 4.0, 0.0)
			neck_rot = Vector3(-8.0, -6.0, 0.0)
			head_rot = Vector3(-6.0, -6.0, 0.0)
			sh_r_rot = Vector3(78.0, 10.0, 14.0)
			el_r_rot = Vector3(68.0, 0.0, 0.0)
			sh_l_rot = Vector3(-38.0, -8.0, -16.0)
			el_l_rot = Vector3(42.0, 0.0, 0.0)
			hip_l_rot = Vector3(62.0, 4.0, 2.0)
			kn_l_rot = Vector3(-78.0, 0.0, 0.0)
			an_l_rot = Vector3(-10.0, 0.0, 0.0)
			hip_r_rot = Vector3(-36.0, -4.0, -2.0)
			kn_r_rot = Vector3(-16.0, 0.0, 0.0)
			an_r_rot = Vector3(-28.0, 0.0, 0.0)
			c1_x = 38.0
			c2_x = 32.0
			c3_x = 26.0

		"jump_run_apex":
			# Running Jump Phase 2: Dynamic split-stride athletic hurdle at apex
			pelv_pos = Vector3(0.0, 0.94, 0.02)
			pelv_rot = Vector3(10.0, -6.0, -2.0)
			sp_low_rot = Vector3(8.0, 6.0, 1.0)
			sp_up_rot = Vector3(6.0, 6.0, 1.0)
			neck_rot = Vector3(-7.0, -4.0, 0.0)
			head_rot = Vector3(-5.0, -4.0, 0.0)
			sh_r_rot = Vector3(58.0, 14.0, 22.0)
			el_r_rot = Vector3(56.0, 0.0, 0.0)
			sh_l_rot = Vector3(-20.0, -12.0, -24.0)
			el_l_rot = Vector3(48.0, 0.0, 0.0)
			hip_l_rot = Vector3(48.0, 4.0, 3.0)
			kn_l_rot = Vector3(-58.0, 0.0, 0.0)
			an_l_rot = Vector3(-6.0, 0.0, 0.0)
			hip_r_rot = Vector3(-24.0, -4.0, -3.0)
			kn_r_rot = Vector3(-42.0, 0.0, 0.0)
			an_r_rot = Vector3(-18.0, 0.0, 0.0)
			c1_x = 44.0
			c2_x = 38.0
			c3_x = 30.0

		"jump_run_fall":
			# Running Jump Phase 3: Forward-reaching lead leg preparing for striding touchdown
			pelv_pos = Vector3(0.0, 0.92, 0.02)
			pelv_rot = Vector3(8.0, -4.0, 0.0)
			sp_low_rot = Vector3(8.0, 4.0, 0.0)
			sp_up_rot = Vector3(6.0, 4.0, 0.0)
			neck_rot = Vector3(-6.0, 0.0, 0.0)
			head_rot = Vector3(-4.0, 0.0, 0.0)
			sh_r_rot = Vector3(46.0, 18.0, 26.0)
			el_r_rot = Vector3(44.0, 0.0, 0.0)
			sh_l_rot = Vector3(12.0, -16.0, -26.0)
			el_l_rot = Vector3(38.0, 0.0, 0.0)
			hip_l_rot = Vector3(36.0, 4.0, 3.0)
			kn_l_rot = Vector3(-20.0, 0.0, 0.0)
			an_l_rot = Vector3(6.0, 0.0, 0.0)
			hip_r_rot = Vector3(-14.0, -4.0, -3.0)
			kn_r_rot = Vector3(-34.0, 0.0, 0.0)
			an_r_rot = Vector3(-14.0, 0.0, 0.0)
			c1_x = 50.0
			c2_x = 42.0
			c3_x = 34.0

		"jump_run_land":
			# Running Jump Phase 4: Forward-leaning stride recovery carrying momentum into run
			pelv_pos = Vector3(0.0, 0.83, 0.02)
			pelv_rot = Vector3(12.0, -6.0, 0.0)
			sp_low_rot = Vector3(10.0, 5.0, 0.0)
			sp_up_rot = Vector3(8.0, 5.0, 0.0)
			neck_rot = Vector3(-8.0, -4.0, 0.0)
			head_rot = Vector3(-6.0, -4.0, 0.0)
			sh_r_rot = Vector3(32.0, 10.0, 16.0)
			el_r_rot = Vector3(54.0, 0.0, 0.0)
			sh_l_rot = Vector3(-24.0, -10.0, -16.0)
			el_l_rot = Vector3(48.0, 0.0, 0.0)
			hip_l_rot = Vector3(36.0, 4.0, 3.0)
			kn_l_rot = Vector3(-48.0, 0.0, 0.0)
			an_l_rot = Vector3(14.0, 0.0, 0.0)
			hip_r_rot = Vector3(-18.0, -4.0, -3.0)
			kn_r_rot = Vector3(-32.0, 0.0, 0.0)
			an_r_rot = Vector3(-8.0, 0.0, 0.0)
			c1_x = 32.0
			c2_x = 24.0
			c3_x = 18.0

		"walk":
			# ==================================================================
			# FULL-BODY CLINICAL WALKING GAIT (ANKLE TO CROWN):
			#   - Analytical 2-Bone Stance IK + 3 Foot Rockers + Inverted-Pendulum CoM
			#   - 6 Determinants of Gait + Hip-Shoulder Counter-Tilt (Contrapposto)
			#   - Warrior Shield/Sword Arm Pendulum + Vestibulo-Ocular Head Stabilization
			# ==================================================================
			var tL: float = _stride_phase
			var tR: float = fposmod(_stride_phase + 0.5, 1.0)
			var amp: float = clampf(maxf(0.82, w_spd * 1.35), 0.82, 1.12)

			# Inverted-Pendulum Pelvis Height: 0.917m at mid-stance (0.25/0.75), 0.889m at double-support
			var walk_pelv_y: float = 0.903 - 0.014 * cos((tL - 0.04) * TAU * 2.0) * amp

			var leg_l: Dictionary = _solve_biomechanical_leg(tL, walk_pelv_y, false, amp, -1.0)
			var leg_r: Dictionary = _solve_biomechanical_leg(tR, walk_pelv_y, false, amp,  1.0)

			hip_l_rot = leg_l["hip"]
			kn_l_rot  = leg_l["knee"]
			an_l_rot  = leg_l["ankle"]
			toe_l_rot = leg_l["toe"]

			hip_r_rot = leg_r["hip"]
			kn_r_rot  = leg_r["knee"]
			an_r_rot  = leg_r["ankle"]
			toe_r_rot = leg_r["toe"]

			# Six Determinants of Gait + Smooth Banking Into Turns
			var s_cyc: float = sin(tL * TAU)
			var c_cyc: float = cos(tL * TAU)
			var head_bob: float = sin((tL - 0.08) * TAU * 2.0) # Delayed impact inertia nod
			var bank: float = clampf(turn_lean, -1.0, 1.0)

			pelv_pos = Vector3(-s_cyc * 0.025 * amp, walk_pelv_y, 0.0)
			pelv_rot = Vector3(
				-3.2 * amp + sin(tL * TAU * 2.0) * 1.3 * amp,
				-c_cyc * 4.5 * amp,
				s_cyc * 4.2 * amp + bank * 4.0
			)

			# Progressive Thoracolumbar Counter-Rotation & Hip-Shoulder Counter-Tilt
			sp_low_rot = Vector3(-1.4 * amp, c_cyc * 3.4 * amp, -s_cyc * 2.8 * amp + bank * 2.5)
			sp_up_rot  = Vector3(-1.0 * amp, c_cyc * 4.4 * amp, -s_cyc * 2.2 * amp + bank * 2.0)
			chest_rot  = Vector3(-0.6 * amp + sin(tL * TAU * 2.0) * 0.8, c_cyc * 4.2 * amp, -s_cyc * 1.0 * amp + bank * 1.5)

			# Vestibulo-Ocular Head Stabilization + Turn Gaze Anticipation (Head leads the turn!)
			neck_rot = Vector3(1.8 * amp + head_bob * 1.2 * amp, -c_cyc * 4.0 * amp - bank * 7.5, -bank * 3.0)
			head_rot = Vector3(1.8 * amp + head_bob * 1.6 * amp, -c_cyc * 3.8 * amp - bank * 9.5, -bank * 5.0)

			# 4-JOINT CASCADING ARM PENDULUM (Clavicle 0.00 -> Shoulder 0.02 -> Elbow 0.10 -> Wrist 0.16 lag)
			# Verified Right-Hand Rule: sh_l.z < 0 (OUTWARD L), sh_r.z > 0 (OUTWARD R) -> ZERO body/thigh clipping!
			var sh_sw_l: float = -cos((tL - 0.02) * TAU)
			var sh_sw_r: float =  cos((tL - 0.02) * TAU)
			var el_lag_l: float = -cos((tL - 0.10) * TAU)
			var el_lag_r: float =  cos((tL - 0.10) * TAU)
			var wr_lag_l: float = -cos((tL - 0.16) * TAU)
			var wr_lag_r: float =  cos((tL - 0.16) * TAU)

			# Clavicles: Protract forward with swinging arm (-Y for L, +Y for R) + counter-elevate opposing hip drop
			clav_l_rot = Vector3(0.0, -sh_sw_l * 5.5 * amp, -1.5 + s_cyc * 3.0 * amp)
			clav_r_rot = Vector3(0.0,  sh_sw_r * 6.0 * amp,  1.5 + s_cyc * 3.0 * amp)

			# ARM BIOMECHANICS IN WALK: 2H Greatsword vs 1H Combat March (+Shield) vs Empty-Handed Free Pendulum
			if is_2h_drawn:
				var sway_2h: float = sin(_stride_phase * TAU) * amp
				sh_r_rot = Vector3(20.0 + sway_2h * 7.0, 18.0 + sway_2h * 4.0, 14.0)
				el_r_rot = Vector3(50.0 + absf(sway_2h) * 6.0, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, 10.0, 0.0)
				wr_r_rot = Vector3(-18.0 + sway_2h * 4.0, 0.0, 8.0)
				fg_r_rot = Vector3(90.0, 0.0, 0.0)
				sh_l_rot = Vector3(28.0 + sway_2h * 7.0, -34.0 + sway_2h * 4.0, -4.0)
				el_l_rot = Vector3(60.0 + absf(sway_2h) * 6.0, 0.0, 0.0)
				fa_l_rot = Vector3(0.0, 34.0, 0.0)
				wr_l_rot = Vector3(-8.0, 0.0, -6.0)
				fg_l_rot = Vector3(88.0, 0.0, 0.0)
			elif has_weapon_active:
				# Armed Combat Walk: Controlled poised sword carry (no floppy pendulum!) + Shield braced across ribs!
				sh_r_rot = Vector3(10.0 + sh_sw_r * 7.5 * amp, -10.0 + sh_sw_r * 3.0 * amp, 13.5 + absf(s_cyc) * 1.5)
				el_r_rot = Vector3(40.0 + (el_lag_r * 0.5 + 0.5) * 9.0 * amp, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, -22.0 - el_lag_r * 3.5 * amp, 0.0)
				wr_r_rot = Vector3(-26.0 + wr_lag_r * 4.0 * amp, 0.0, 7.0)
				fg_r_rot = Vector3(88.0, 0.0, 0.0)
				if shield_in_hand:
					sh_l_rot = Vector3(28.0 + sh_sw_l * 5.5 * amp, -24.0, -10.5)
					el_l_rot = Vector3(66.0 + absf(s_cyc) * 6.0 * amp, 0.0, 0.0)
					fa_l_rot = Vector3(0.0, 32.0 + el_lag_l * 3.0 * amp, 0.0)
					wr_l_rot = Vector3(-6.0, 0.0, -4.0)
					fg_l_rot = Vector3(86.0, 0.0, 0.0)
				else:
					sh_l_rot = Vector3(14.0 + sh_sw_l * 11.5 * amp, -10.0 - sh_sw_l * 4.0 * amp, -9.5)
					el_l_rot = Vector3(42.0 + (el_lag_l * 0.5 + 0.5) * 14.0 * amp, 0.0, 0.0)
					fa_l_rot = Vector3(0.0, 18.0 + el_lag_l * 5.0 * amp, 0.0)
					wr_l_rot = Vector3(-4.0, 0.0, -2.5)
					fg_l_rot = Vector3(48.0, 0.0, 0.0)
			else:
				# Empty-Handed / Sheathed Peaceful Walk: Full symmetric natural arm pendulum & relaxed open hands!
				var abd_l: float = -5.6 - absf(s_cyc) * 2.2
				sh_l_rot = Vector3(-1.0 + sh_sw_l * 23.0 * amp, 2.0 - sh_sw_l * 6.0 * amp, abd_l)
				el_l_rot = Vector3(11.0 + (el_lag_l * 0.5 + 0.5) * 25.0 * amp, 0.0, 0.0)
				fa_l_rot = Vector3(0.0, 9.0 + el_lag_l * 9.0 * amp, 0.0)
				wr_l_rot = Vector3(-3.0 + wr_lag_l * 10.0 * amp, 0.0, -2.0)
				fg_l_rot = Vector3(16.0, 0.0, 0.0)
				var abd_r: float = 5.6 + absf(s_cyc) * 2.2
				sh_r_rot = Vector3(-1.0 + sh_sw_r * 23.0 * amp, -2.0 + sh_sw_r * 6.0 * amp, abd_r)
				el_r_rot = Vector3(11.0 + (el_lag_r * 0.5 + 0.5) * 25.0 * amp, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, -9.0 - el_lag_r * 9.0 * amp, 0.0)
				wr_r_rot = Vector3(-3.0 + wr_lag_r * 10.0 * amp, 0.0, 2.0)
				fg_r_rot = Vector3(16.0, 0.0, 0.0)

			c1_x = 10.0 + amp * 5.0 + sin(_anim_t * 3.8 + wind_time) * 2.5
			c2_x = 4.0 + amp * 3.0 + sin(_anim_t * 3.8 + wind_time - 0.9) * 3.5
			c3_x = 3.0 + amp * 2.5 + sin(_anim_t * 3.8 + wind_time - 1.8) * 4.5

		"run":
			# ==================================================================
			# FULL-BODY CLINICAL RUNNING GAIT (NOVACHECK 1998 + WARRIOR CARRY):
			#   - Spring-Mass CoM + 36% Stance IK + 64% Flight & Heel-Kick Recovery
			#   - Progressive S-Curve Spine Lean & Counter-Twist + Turn Banking
			#   - Compact Upright Shield Guard + Low Trailed Sword Pump + Head Gaze Lock
			# ==================================================================
			var tL: float = _stride_phase
			var tR: float = fposmod(_stride_phase + 0.5, 1.0)
			var amp: float = clampf(w_spd, 0.78, 1.22)
			var rb: float = _smoothed_run_blend

			var walk_y: float = 0.903 - 0.014 * cos((tL - 0.04) * TAU * 2.0) * minf(1.08, amp)
			var run_y: float  = 0.904 - 0.030 * cos((tL - 0.18) * TAU * 2.0) * minf(1.08, amp)
			var blended_pelv_y: float = lerpf(walk_y, run_y, rb)

			var wl_l: Dictionary = _solve_biomechanical_leg(tL, walk_y, false, minf(1.08, amp), -1.0)
			var wl_r: Dictionary = _solve_biomechanical_leg(tR, walk_y, false, minf(1.08, amp),  1.0)
			var rn_l: Dictionary = _solve_biomechanical_leg(tL, run_y,  true,  amp, -1.0)
			var rn_r: Dictionary = _solve_biomechanical_leg(tR, run_y,  true,  amp,  1.0)

			hip_l_rot = (wl_l["hip"] as Vector3).lerp(rn_l["hip"] as Vector3, rb)
			kn_l_rot  = (wl_l["knee"] as Vector3).lerp(rn_l["knee"] as Vector3, rb)
			an_l_rot  = (wl_l["ankle"] as Vector3).lerp(rn_l["ankle"] as Vector3, rb)
			toe_l_rot = (wl_l["toe"] as Vector3).lerp(rn_l["toe"] as Vector3, rb)

			hip_r_rot = (wl_r["hip"] as Vector3).lerp(rn_r["hip"] as Vector3, rb)
			kn_r_rot  = (wl_r["knee"] as Vector3).lerp(rn_r["knee"] as Vector3, rb)
			an_r_rot  = (wl_r["ankle"] as Vector3).lerp(rn_r["ankle"] as Vector3, rb)
			toe_r_rot = (wl_r["toe"] as Vector3).lerp(rn_r["toe"] as Vector3, rb)

			var c_cyc: float = cos(tL * TAU)
			var s_cyc: float = sin(tL * TAU)
			var head_bob: float = sin((tL - 0.08) * TAU * 2.0)
			var bank: float = clampf(turn_lean, -1.0, 1.0)

			# Pelvis + Progressive Athletic Forward Lean & Strong Turn Banking
			pelv_pos = Vector3(-s_cyc * lerpf(0.024, 0.016, rb), blended_pelv_y, 0.0)
			pelv_rot = Vector3(
				lerpf(-3.2, -6.5 * amp, rb),
				-c_cyc * lerpf(4.5, 8.5, rb),
				s_cyc * lerpf(4.2, 5.0, rb) + bank * lerpf(4.0, 9.0, rb)
			)
			sp_low_rot = Vector3(
				lerpf(-1.4, -4.5 * amp, rb),
				c_cyc * lerpf(3.4, 5.5, rb),
				-s_cyc * lerpf(2.8, 3.4, rb) + bank * lerpf(2.5, 5.5, rb)
			)
			sp_up_rot = Vector3(
				lerpf(-1.0, -4.0 * amp, rb),
				c_cyc * lerpf(4.4, 6.8, rb),
				-s_cyc * lerpf(2.2, 2.8, rb) + bank * lerpf(2.0, 4.0, rb)
			)
			chest_rot = Vector3(
				lerpf(-0.6, -2.5 * amp, rb) + sin(tL * TAU * 2.0) * 1.4 * rb,
				c_cyc * lerpf(4.2, 6.2, rb),
				-s_cyc * 1.2 + bank * lerpf(1.5, 3.0, rb)
			)

			# Vestibulo-Ocular Head Lock (Eyes stay level on horizon & anticipate turns!)
			neck_rot = Vector3(
				lerpf(1.8, 6.8 * amp, rb) + head_bob * lerpf(1.2, 2.0, rb),
				-c_cyc * lerpf(4.0, 6.5, rb) - bank * lerpf(7.5, 10.0, rb),
				-bank * lerpf(3.0, 7.5, rb)
			)
			head_rot = Vector3(
				lerpf(1.8, 7.2 * amp, rb) + head_bob * lerpf(1.6, 2.6, rb),
				-c_cyc * lerpf(3.8, 6.0, rb) - bank * lerpf(9.5, 13.0, rb),
				-bank * lerpf(5.0, 10.5, rb)
			)

			# 4-JOINT ATHLETIC RUNNING ARM DRIVE (Clavicle -> Shoulder -> Elbow -> Forearm -> Wrist)
			var r_sh_l: float = -cos((tL - 0.02) * TAU)
			var r_sh_r: float =  cos((tL - 0.02) * TAU)
			var r_el_l: float = -cos((tL - 0.08) * TAU)
			var r_el_r: float =  cos((tL - 0.08) * TAU)
			var r_wr_l: float = -cos((tL - 0.14) * TAU)
			var r_wr_r: float =  cos((tL - 0.14) * TAU)

			# Clavicles: Athletic shoulder girdle drive (-Y/+Y forward protraction, -Z/+Z upward elevation)
			clav_l_rot = Vector3(0.0, -r_sh_l * lerpf(5.5, 9.5, rb) * amp, -2.5 + s_cyc * 3.5 * rb)
			clav_r_rot = Vector3(0.0,  r_sh_r * lerpf(6.0, 10.0, rb) * amp,  2.5 + s_cyc * 3.5 * rb)

			# ARM BIOMECHANICS IN RUN: 2H Sprint vs 1H Battle-Charge (+Shield Brace) vs Empty-Handed Athletic Runner Pump
			if is_2h_drawn:
				var rsw: float = sin(_stride_phase * TAU) * amp
				sh_r_rot = Vector3(14.0 + rsw * 9.0, 16.0 + rsw * 5.0, 15.0)
				el_r_rot = Vector3(54.0 + absf(rsw) * 8.0, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, 8.0, 0.0)
				wr_r_rot = Vector3(-24.0 + rsw * 5.0, 0.0, 9.0)
				fg_r_rot = Vector3(90.0, 0.0, 0.0)
				sh_l_rot = Vector3(24.0 + rsw * 9.0, -32.0 + rsw * 5.0, -5.0)
				el_l_rot = Vector3(64.0 + absf(rsw) * 8.0, 0.0, 0.0)
				fa_l_rot = Vector3(0.0, 36.0, 0.0)
				wr_l_rot = Vector3(-10.0, 0.0, -6.0)
				fg_l_rot = Vector3(88.0, 0.0, 0.0)
			elif has_weapon_active:
				# Armed 1H Battle-Charge: Trailing-blade right carry + Shield-forward chest brace!
				var sh_r_x: float = lerpf(10.0 + r_sh_r * 7.5 * amp, -18.0 + r_sh_r * 10.5 * amp, rb)
				var el_r_x: float = lerpf(40.0 + (r_el_r * 0.5 + 0.5) * 9.0, 32.0 + (r_el_r * 0.5 + 0.5) * 11.0, rb)
				sh_r_rot = Vector3(sh_r_x, lerpf(-10.0, -16.0, rb) + r_sh_r * 3.5, lerpf(13.5, 19.0, rb))
				el_r_rot = Vector3(el_r_x, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, lerpf(-22.0, -28.0, rb) - r_el_r * 4.5, 0.0)
				wr_r_rot = Vector3(lerpf(-26.0, -40.0, rb) - maxf(0.0, r_wr_r) * 6.0, 0.0, lerpf(7.0, 10.5, rb))
				fg_r_rot = Vector3(90.0, 0.0, 0.0)
				if shield_in_hand:
					sh_l_rot = Vector3(lerpf(28.0, 40.0, rb) + r_sh_l * 6.0 * amp, lerpf(-24.0, -30.0, rb), lerpf(-10.5, -12.5, rb))
					el_l_rot = Vector3(lerpf(66.0, 82.0, rb) + absf(r_el_l) * 5.0, 0.0, 0.0)
					fa_l_rot = Vector3(0.0, lerpf(32.0, 38.0, rb), 0.0)
					wr_l_rot = Vector3(-6.0, 0.0, -4.0)
					fg_l_rot = Vector3(88.0, 0.0, 0.0)
				else:
					sh_l_rot = Vector3(lerpf(14.0, 8.0, rb) + r_sh_l * 24.0 * amp, lerpf(-10.0, -4.0, rb) - r_sh_l * 5.0, lerpf(-9.5, -11.0, rb))
					el_l_rot = Vector3(lerpf(42.0, 68.0, rb) + (r_el_l * 0.5 + 0.5) * 18.0, 0.0, 0.0)
					fa_l_rot = Vector3(0.0, lerpf(18.0, 22.0, rb) + r_el_l * 6.0, 0.0)
					wr_l_rot = Vector3(0.0, 0.0, -2.5)
					fg_l_rot = Vector3(58.0, 0.0, 0.0)
			else:
				# Empty-Handed / Sheathed Athletic Runner Sprint: Full symmetric high-elbow pump on BOTH arms!
				var sh_l_x: float = lerpf(-1.0 + r_sh_l * 23.0 * amp, 2.0 + r_sh_l * 38.0 * amp, rb)
				var el_l_x: float = lerpf(11.0 + (r_el_l * 0.5 + 0.5) * 25.0, 62.0 + (r_el_l * 0.5 + 0.5) * 26.0, rb)
				sh_l_rot = Vector3(sh_l_x, lerpf(2.0, -8.0, rb) - r_sh_l * 7.0, lerpf(-5.6, -8.5, rb))
				el_l_rot = Vector3(el_l_x, 0.0, 0.0)
				fa_l_rot = Vector3(0.0, lerpf(9.0, 18.0, rb) + r_el_l * 9.0, 0.0)
				wr_l_rot = Vector3(lerpf(-3.0, 4.0, rb) + r_wr_l * 7.0, 0.0, -2.0)
				fg_l_rot = Vector3(48.0, 0.0, 0.0)
				var sh_r_x: float = lerpf(-1.0 + r_sh_r * 23.0 * amp, 2.0 + r_sh_r * 38.0 * amp, rb)
				var el_r_x: float = lerpf(11.0 + (r_el_r * 0.5 + 0.5) * 25.0, 62.0 + (r_el_r * 0.5 + 0.5) * 26.0, rb)
				sh_r_rot = Vector3(sh_r_x, lerpf(-2.0, 8.0, rb) + r_sh_r * 7.0, lerpf(5.6, 8.5, rb))
				el_r_rot = Vector3(el_r_x, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, lerpf(-9.0, -18.0, rb) - r_el_r * 9.0, 0.0)
				wr_r_rot = Vector3(lerpf(-3.0, 4.0, rb) + r_wr_r * 7.0, 0.0, 2.0)
				fg_r_rot = Vector3(48.0, 0.0, 0.0)

			c1_x = 22.0 + amp * 8.0 + sin(_anim_t * 7.2 + wind_time) * 4.0
			c2_x = 6.0 + amp * 4.0 + sin(_anim_t * 7.2 + wind_time - 0.9) * 5.5
			c3_x = 4.0 + amp * 3.0 + sin(_anim_t * 7.2 + wind_time - 1.8) * 6.5

		"talk":
			var g1: float = sin(_anim_t * 2.7)
			var g2: float = sin(_anim_t * 4.3 + 1.1)
			var g3: float = sin(_anim_t * 1.15)
			var beat: float = maxf(0.0, sin(_anim_t * 3.4))

			pelv_pos = Vector3(g3 * 0.025, 0.912 + absf(g1) * 0.008, 0.0)
			pelv_rot = Vector3(0.0, g3 * 5.0, -g3 * 3.0)
			sp_low_rot = Vector3(-3.0 - beat * 2.5, -g3 * 3.5, g3 * 2.0)
			sp_up_rot = Vector3(-2.5, g1 * 4.0, g3 * 1.5)
			chest_rot = Vector3(-2.0 + beat * 2.0, g1 * 4.5, 0.0)
			neck_rot = Vector3(2.0 + g2 * 5.5, g1 * 4.0, g3 * 3.5)
			head_rot = Vector3(3.0 + g2 * 7.5, g1 * 7.0, g3 * 5.5)

			clav_r_rot = Vector3(0.0, 4.0 + beat * 5.0, -4.0 - beat * 5.0)
			sh_r_rot = Vector3(38.0 + g1 * 18.0, 12.0 + g2 * 10.0, -16.0 - beat * 12.0)
			el_r_rot = Vector3(76.0 + g2 * 18.0, 0.0, 0.0)
			fa_r_rot = Vector3(0.0, 58.0 + g1 * 16.0, 0.0)
			wr_r_rot = Vector3(-14.0 - g2 * 16.0, 0.0, -8.0)
			fg_r_rot = Vector3(8.0 + beat * 10.0, 0.0, 0.0)

			clav_l_rot = Vector3(0.0, -2.0 + maxf(0.0, -g1) * 4.0, 3.0 + maxf(0.0, -g1) * 4.0)
			sh_l_rot = Vector3(26.0 - g1 * 14.0, -10.0 - g3 * 8.0, 14.0 + maxf(0.0, -g1) * 10.0)
			el_l_rot = Vector3(68.0 - g1 * 16.0, 0.0, 0.0)
			fa_l_rot = Vector3(0.0, -52.0 - g2 * 14.0, 0.0)
			wr_l_rot = Vector3(-10.0 + g1 * 12.0, 0.0, 8.0)
			fg_l_rot = Vector3(10.0, 0.0, 0.0)

			hip_l_rot = Vector3(4.0, -8.0, -4.0); kn_l_rot = Vector3(-8.0, 0.0, 0.0); an_l_rot = Vector3(4.0, 0.0, 0.0)
			hip_r_rot = Vector3(-4.0, 10.0, 4.0); kn_r_rot = Vector3(-9.0, 0.0, 0.0); an_r_rot = Vector3(5.0, 0.0, 0.0)

		"attack_1":
			# FOREHAND DIAGONAL SWORD CLEAVE (High-Right -> Low-Left, Edge-Aligned Kinetic Chain)
			var p: float = clampf(_state_time / 0.44, 0.0, 1.0)
			if p < 0.26:
				var k: float = p / 0.26
				pelv_pos = Vector3(0.0, 0.90 - k * 0.055, 0.0)
				pelv_rot = Vector3(-6.0 * k, -28.0 * k, 0.0)
				sp_low_rot = Vector3(-4.0 * k, -14.0 * k, 0.0)
				sp_up_rot = Vector3(4.0 * k, -18.0 * k, 0.0)
				chest_rot = Vector3(6.0 * k, -14.0 * k, 0.0)
				head_rot = Vector3(0.0, 48.0 * k, 0.0)
				clav_r_rot = Vector3(0.0, -14.0 * k, 14.0 * k)
				sh_r_rot = Vector3(114.0 * k, -22.0 * k, 34.0 * k)
				el_r_rot = Vector3(62.0 * k, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, -24.0 * k, 0.0)
				wr_r_rot = Vector3(-28.0 * k, 0.0, 14.0 * k)
				fg_r_rot = Vector3(88.0, 0.0, 0.0)
				sh_l_rot = Vector3(44.0 * k, -18.0 * k, -22.0 * k); el_l_rot = Vector3(68.0 * k, 0.0, 0.0); fa_l_rot = Vector3(0.0, 28.0 * k, 0.0)
				hip_l_rot = Vector3(24.0 * k, 8.0, -4.0); kn_l_rot = Vector3(-28.0 * k, 0.0, 0.0); an_l_rot = Vector3(8.0 * k, 0.0, 0.0)
				hip_r_rot = Vector3(-22.0 * k, -10.0, 4.0); kn_r_rot = Vector3(-22.0 * k, 0.0, 0.0); toe_r_rot = Vector3(24.0 * k, 0.0, 0.0)
				c1_x = 18.0; c_sway_z = -18.0 * k
			elif p < 0.62:
				var k: float = (p - 0.26) / 0.36
				var ease_k: float = 1.0 - pow(1.0 - k, 3.0)
				pelv_pos = Vector3(0.0, 0.845, -0.06 * ease_k)
				pelv_rot = Vector3(-10.0, lerpf(-28.0, 26.0, ease_k), 4.0)
				sp_low_rot = Vector3(-8.0, lerpf(-14.0, 16.0, ease_k), 0.0)
				sp_up_rot = Vector3(-6.0, lerpf(-18.0, 22.0, ease_k), 0.0)
				chest_rot = Vector3(-4.0, lerpf(-14.0, 18.0, ease_k), 0.0)
				head_rot = Vector3(8.0, lerpf(48.0, -34.0, ease_k), 0.0)
				clav_r_rot = Vector3(0.0, lerpf(-14.0, 16.0, ease_k), lerpf(14.0, -4.0, ease_k))
				sh_r_rot = Vector3(lerpf(114.0, 18.0, ease_k), lerpf(-22.0, 46.0, ease_k), lerpf(34.0, 14.0, ease_k))
				el_r_rot = Vector3(lerpf(62.0, 14.0, ease_k), 0.0, 0.0)
				fa_r_rot = Vector3(0.0, lerpf(-24.0, 48.0, ease_k), 0.0)
				wr_r_rot = Vector3(lerpf(-28.0, 36.0, ease_k), 0.0, lerpf(14.0, -12.0, ease_k))
				fg_r_rot = Vector3(90.0, 0.0, 0.0)
				sh_l_rot = Vector3(-16.0 * ease_k, 14.0 * ease_k, -28.0); el_l_rot = Vector3(52.0, 0.0, 0.0); fa_l_rot = Vector3(0.0, 22.0, 0.0)
				hip_l_rot = Vector3(34.0, 8.0, -4.0); kn_l_rot = Vector3(-38.0, 0.0, 0.0); an_l_rot = Vector3(12.0, 0.0, 0.0)
				hip_r_rot = Vector3(-28.0, -12.0, 4.0); kn_r_rot = Vector3(-22.0, 0.0, 0.0); toe_r_rot = Vector3(36.0, 0.0, 0.0)
				c1_x = 30.0; c2_x = 14.0; c_sway_z = 24.0 * ease_k
			else:
				var k: float = (p - 0.62) / 0.38
				pelv_pos = Vector3(0.0, lerpf(0.845, 0.905, k), 0.0)
				pelv_rot = Vector3(-6.0 * (1.0 - k), 22.0 * (1.0 - k), 0.0)
				sp_up_rot = Vector3(-4.0 * (1.0 - k), 16.0 * (1.0 - k), 0.0)
				sh_r_rot = Vector3(lerpf(18.0, 14.0, k), lerpf(42.0, -6.0, k), 14.0)
				el_r_rot = Vector3(lerpf(16.0, 38.0, k), 0.0, 0.0)
				wr_r_rot = Vector3(lerpf(30.0, -18.0, k), 0.0, 6.0)
				fg_r_rot = Vector3(84.0, 0.0, 0.0)
				sh_l_rot = Vector3(24.0, -14.0, -12.0); el_l_rot = Vector3(52.0, 0.0, 0.0); fa_l_rot = Vector3(0.0, 26.0, 0.0)
				hip_l_rot = Vector3(18.0 * (1.0 - k), 6.0, -3.0); kn_l_rot = Vector3(-18.0, 0.0, 0.0)
				hip_r_rot = Vector3(-16.0 * (1.0 - k), -8.0, 3.0); kn_r_rot = Vector3(-16.0, 0.0, 0.0)
				c1_x = 18.0; c2_x = 8.0

		"attack_2":
			# BACKHAND RISING SWORD SLASH (Low-Left -> High-Right, Clean Outward Extension)
			var p: float = clampf(_state_time / 0.44, 0.0, 1.0)
			if p < 0.24:
				var k: float = p / 0.24
				pelv_pos = Vector3(0.0, 0.855, 0.0)
				pelv_rot = Vector3(-8.0, 26.0 * k, 0.0)
				sp_low_rot = Vector3(-6.0, 16.0 * k, 0.0)
				sp_up_rot = Vector3(-4.0, 22.0 * k, 0.0)
				head_rot = Vector3(4.0, -46.0 * k, 0.0)
				clav_r_rot = Vector3(0.0, 16.0 * k, -4.0)
				sh_r_rot = Vector3(52.0 * k, 54.0 * k, -10.0)
				el_r_rot = Vector3(76.0 * k, 0.0, 0.0)
				fa_r_rot = Vector3(0.0, 58.0 * k, 0.0)
				wr_r_rot = Vector3(-18.0 * k, 0.0, 0.0)
				fg_r_rot = Vector3(88.0, 0.0, 0.0)
				sh_l_rot = Vector3(24.0, -14.0, -20.0); el_l_rot = Vector3(60.0, 0.0, 0.0)
				hip_l_rot = Vector3(-18.0 * k, 8.0, -4.0); kn_l_rot = Vector3(-24.0 * k, 0.0, 0.0)
				hip_r_rot = Vector3(26.0 * k, -8.0, 4.0); kn_r_rot = Vector3(-30.0 * k, 0.0, 0.0); an_r_rot = Vector3(8.0 * k, 0.0, 0.0)
				c1_x = 22.0; c_sway_z = 16.0 * k
			elif p < 0.64:
				var k: float = (p - 0.24) / 0.40
				var ease_k: float = 1.0 - pow(1.0 - k, 3.0)
				pelv_pos = Vector3(0.0, 0.845, -0.05 * ease_k)
				pelv_rot = Vector3(-10.0, lerpf(26.0, -28.0, ease_k), -4.0)
				sp_low_rot = Vector3(-6.0, lerpf(16.0, -18.0, ease_k), 0.0)
				sp_up_rot = Vector3(-4.0, lerpf(22.0, -24.0, ease_k), 0.0)
				chest_rot = Vector3(-2.0, lerpf(12.0, -18.0, ease_k), 0.0)
				head_rot = Vector3(8.0, lerpf(-46.0, 38.0, ease_k), 0.0)
				clav_r_rot = Vector3(0.0, lerpf(16.0, -16.0, ease_k), 8.0 * ease_k)
				sh_r_rot = Vector3(62.0, lerpf(54.0, -42.0, ease_k), lerpf(-10.0, 52.0, ease_k))
				el_r_rot = Vector3(lerpf(76.0, 12.0, ease_k), 0.0, 0.0)
				fa_r_rot = Vector3(0.0, lerpf(58.0, -42.0, ease_k), 0.0)
				wr_r_rot = Vector3(lerpf(-18.0, 28.0, ease_k), 0.0, 14.0 * ease_k)
				fg_r_rot = Vector3(90.0, 0.0, 0.0)
				sh_l_rot = Vector3(32.0, -18.0, -26.0); el_l_rot = Vector3(62.0, 0.0, 0.0); fa_l_rot = Vector3(0.0, 26.0, 0.0)
				hip_l_rot = Vector3(-24.0, 10.0, -4.0); kn_l_rot = Vector3(-22.0, 0.0, 0.0); toe_l_rot = Vector3(30.0, 0.0, 0.0)
				hip_r_rot = Vector3(32.0, -10.0, 4.0); kn_r_rot = Vector3(-34.0, 0.0, 0.0); an_r_rot = Vector3(10.0, 0.0, 0.0)
				c1_x = 32.0; c2_x = 14.0; c_sway_z = -24.0 * ease_k
			else:
				var k: float = (p - 0.64) / 0.36
				pelv_pos = Vector3(0.0, lerpf(0.845, 0.905, k), 0.0)
				pelv_rot = Vector3(-6.0 * (1.0 - k), -20.0 * (1.0 - k), 0.0)
				sh_r_rot = Vector3(lerpf(56.0, 14.0, k), -24.0 * (1.0 - k), lerpf(46.0, 14.0, k))
				el_r_rot = Vector3(lerpf(16.0, 38.0, k), 0.0, 0.0)
				wr_r_rot = Vector3(lerpf(22.0, -18.0, k), 0.0, 6.0)
				fg_r_rot = Vector3(84.0, 0.0, 0.0)
				c1_x = 18.0; c2_x = 8.0

		"attack_3":
			# HEAVY STEPPING OVERHEAD FINISHER (High Chamber -> Crushing Downward Cleave)
			var p: float = clampf(_state_time / 0.52, 0.0, 1.0)
			if p < 0.32:
				var k: float = p / 0.32
				pelv_pos = Vector3(0.0, 0.92 - k * 0.04, 0.04 * k)
				pelv_rot = Vector3(6.0 * k, -14.0 * k, 0.0)
				sp_low_rot = Vector3(8.0 * k, -8.0 * k, 0.0)
				sp_up_rot = Vector3(10.0 * k, -8.0 * k, 0.0)
				chest_rot = Vector3(8.0 * k, 0.0, 0.0)
				head_rot = Vector3(-10.0 * k, 14.0 * k, 0.0)
				clav_r_rot = Vector3(0.0, -8.0 * k, 16.0 * k)
				clav_l_rot = Vector3(0.0, 8.0 * k, -12.0 * k)
				sh_r_rot = Vector3(152.0 * k, -8.0 * k, 18.0 * k)
				el_r_rot = Vector3(52.0 * k, 0.0, 0.0)
				wr_r_rot = Vector3(-34.0 * k, 0.0, 0.0)
				fg_r_rot = Vector3(90.0, 0.0, 0.0)
				sh_l_rot = Vector3(96.0 * k, -16.0 * k, -18.0 * k); el_l_rot = Vector3(58.0 * k, 0.0, 0.0)
				hip_l_rot = Vector3(20.0 * k, 6.0, -4.0); kn_l_rot = Vector3(-26.0 * k, 0.0, 0.0)
				hip_r_rot = Vector3(-22.0 * k, -8.0, 4.0); kn_r_rot = Vector3(-26.0 * k, 0.0, 0.0)
				c1_x = 16.0
			elif p < 0.66:
				var k: float = (p - 0.32) / 0.34
				var ease_k: float = 1.0 - pow(1.0 - k, 3.0)
				pelv_pos = Vector3(0.0, lerpf(0.88, 0.77, ease_k), -0.10 * ease_k)
				pelv_rot = Vector3(lerpf(6.0, -18.0, ease_k), 12.0 * ease_k, 0.0)
				sp_low_rot = Vector3(lerpf(8.0, -16.0, ease_k), 8.0 * ease_k, 0.0)
				sp_up_rot = Vector3(lerpf(10.0, -14.0, ease_k), 10.0 * ease_k, 0.0)
				head_rot = Vector3(18.0 * ease_k, -12.0 * ease_k, 0.0)
				clav_r_rot = Vector3(0.0, 14.0 * ease_k, -6.0 * ease_k)
				sh_r_rot = Vector3(lerpf(152.0, 14.0, ease_k), 14.0 * ease_k, 14.0)
				el_r_rot = Vector3(lerpf(52.0, 10.0, ease_k), 0.0, 0.0)
				wr_r_rot = Vector3(lerpf(-34.0, 42.0, ease_k), 0.0, 0.0)
				fg_r_rot = Vector3(92.0, 0.0, 0.0)
				sh_l_rot = Vector3(-24.0 * ease_k, 14.0, -26.0); el_l_rot = Vector3(48.0, 0.0, 0.0)
				hip_l_rot = Vector3(46.0 * ease_k, 6.0, -4.0); kn_l_rot = Vector3(-54.0 * ease_k, 0.0, 0.0); an_l_rot = Vector3(16.0 * ease_k, 0.0, 0.0)
				hip_r_rot = Vector3(-40.0 * ease_k, -8.0, 4.0); kn_r_rot = Vector3(-26.0, 0.0, 0.0); toe_r_rot = Vector3(44.0 * ease_k, 0.0, 0.0)
				c1_x = 36.0; c2_x = 18.0; c3_x = 10.0
			else:
				var k: float = (p - 0.66) / 0.34
				pelv_pos = Vector3(0.0, lerpf(0.77, 0.905, k), -0.10 * (1.0 - k))
				pelv_rot = Vector3(-18.0 * (1.0 - k), 12.0 * (1.0 - k), 0.0)
				sp_low_rot = Vector3(-14.0 * (1.0 - k), 0.0, 0.0)
				sh_r_rot = Vector3(14.0, 10.0 * (1.0 - k), 14.0)
				el_r_rot = Vector3(lerpf(14.0, 38.0, k), 0.0, 0.0)
				wr_r_rot = Vector3(lerpf(34.0, -18.0, k), 0.0, 6.0)
				fg_r_rot = Vector3(84.0, 0.0, 0.0)
				c1_x = 20.0; c2_x = 10.0

		"block":
			# ACTIVE SHIELD WALL + COUNTER-READY SWORD CHAMBER
			var br: float = sin(_anim_t * 3.2)
			pelv_pos = Vector3(0.0, 0.84 + br * 0.008, 0.0)
			pelv_rot = Vector3(-8.0, 22.0, 0.0)
			sp_low_rot = Vector3(-6.0, 8.0, 0.0)
			sp_up_rot = Vector3(-4.0, 8.0, 0.0)
			chest_rot = Vector3(-2.0, 6.0, 0.0)
			neck_rot = Vector3(6.0, -16.0, 0.0)
			head_rot = Vector3(6.0, -22.0, 0.0)
			clav_l_rot = Vector3(0.0, -10.0, -6.0)
			sh_l_rot = Vector3(68.0, -36.0, -12.0); el_l_rot = Vector3(78.0, 0.0, 0.0); fa_l_rot = Vector3(0.0, 42.0, 0.0); fg_l_rot = Vector3(85.0, 0.0, 0.0)
			clav_r_rot = Vector3(0.0, -8.0, 6.0)
			sh_r_rot = Vector3(26.0, -18.0, 24.0); el_r_rot = Vector3(66.0, 0.0, 0.0); fa_r_rot = Vector3(0.0, -18.0, 0.0); wr_r_rot = Vector3(-16.0, 0.0, 8.0); fg_r_rot = Vector3(88.0, 0.0, 0.0)
			hip_l_rot = Vector3(28.0, 10.0, -6.0); kn_l_rot = Vector3(-34.0, 0.0, 0.0); an_l_rot = Vector3(12.0, 0.0, 0.0)
			hip_r_rot = Vector3(-22.0, -14.0, 6.0); kn_r_rot = Vector3(-28.0, 0.0, 0.0); toe_r_rot = Vector3(20.0, 0.0, 0.0)
			c1_x = 16.0; c2_x = 8.0

		"parry":
			# EXPLOSIVE SHIELD DEFLECT + SWORD RIPOSTE CHAMBER
			var p: float = clampf(_state_time / 0.34, 0.0, 1.0)
			var snap: float = sin(p * PI)
			pelv_pos = Vector3(0.0, 0.85, -0.04 * snap)
			pelv_rot = Vector3(-8.0, lerpf(22.0, -16.0, snap), 0.0)
			sp_up_rot = Vector3(-4.0, lerpf(16.0, -20.0, snap), 0.0)
			head_rot = Vector3(4.0, lerpf(-22.0, 16.0, snap), 0.0)
			clav_l_rot = Vector3(0.0, lerpf(-10.0, 12.0, snap), -10.0 * snap)
			sh_l_rot = Vector3(lerpf(68.0, 92.0, snap), lerpf(-36.0, 32.0, snap), lerpf(-12.0, -38.0, snap))
			el_l_rot = Vector3(lerpf(78.0, 26.0, snap), 0.0, 0.0)
			fa_l_rot = Vector3(0.0, lerpf(42.0, 12.0, snap), 0.0)
			clav_r_rot = Vector3(0.0, -14.0 * snap, 10.0 * snap)
			sh_r_rot = Vector3(lerpf(26.0, 82.0, snap), -26.0 * snap, 28.0); el_r_rot = Vector3(72.0, 0.0, 0.0)
			wr_r_rot = Vector3(-22.0 * snap, 0.0, 10.0); fg_r_rot = Vector3(90.0, 0.0, 0.0)
			hip_l_rot = Vector3(30.0, 8.0, -6.0); kn_l_rot = Vector3(-34.0, 0.0, 0.0)
			hip_r_rot = Vector3(-26.0, -12.0, 6.0); kn_r_rot = Vector3(-24.0, 0.0, 0.0)
			c1_x = 26.0; c2_x = 12.0; c_sway_z = -22.0 * snap

		"dodge":
			pelv_pos = Vector3(0.0, 0.70, 0.0)
			pelv_rot = Vector3(-22.0, 0.0, turn_lean * 12.0)
			sp_low_rot = Vector3(-16.0, 0.0, 0.0)
			sp_up_rot = Vector3(-12.0, 0.0, 0.0)
			neck_rot = Vector3(16.0, 0.0, 0.0); head_rot = Vector3(18.0, 0.0, 0.0)
			clav_l_rot = Vector3(0.0, -10.0, 6.0); clav_r_rot = Vector3(0.0, -10.0, -6.0)
			sh_l_rot = Vector3(-44.0, 0.0, 22.0); el_l_rot = Vector3(52.0, 0.0, 0.0)
			sh_r_rot = Vector3(-44.0, 0.0, -22.0); el_r_rot = Vector3(52.0, 0.0, 0.0)
			fg_l_rot = Vector3(75.0, 0.0, 0.0); fg_r_rot = Vector3(75.0, 0.0, 0.0)
			hip_l_rot = Vector3(52.0, 0.0, -4.0); kn_l_rot = Vector3(-74.0, 0.0, 0.0); an_l_rot = Vector3(18.0, 0.0, 0.0)
			hip_r_rot = Vector3(-36.0, 0.0, 4.0); kn_r_rot = Vector3(-54.0, 0.0, 0.0); toe_r_rot = Vector3(42.0, 0.0, 0.0)
			c1_x = 58.0; c2_x = 34.0; c3_x = 22.0

		"faravahar":
			# Holding the golden covenant ring high above the head
			var rg: float = sin(_anim_t * 1.9) * 1.4
			pelv_pos = Vector3(0.0, 0.925, 0.0)
			pelv_rot = Vector3(-2.0, -4.0, -1.5)
			sp_low_rot = Vector3(-3.0 + rg * 0.4, 5.0, 0.0)
			sp_up_rot = Vector3(-4.0 + rg * 0.4, 5.0, 0.0)
			chest_rot = Vector3(-3.0 + rg * 0.3, 4.0, 0.0)
			neck_rot = Vector3(-10.0, -4.0, 0.0); head_rot = Vector3(-20.0 + rg, -6.0, 0.0)
			clav_r_rot = Vector3(0.0, 6.0, 22.0)
			sh_r_rot = Vector3(170.0 + rg * 0.6, -6.0, -8.0); el_r_rot = Vector3(10.0, 0.0, 0.0)
			fa_r_rot = Vector3(0.0, 16.0, 0.0); wr_r_rot = Vector3(-14.0, 0.0, 0.0)
			fg_r_rot = Vector3(18.0 + rg * 2.0, 0.0, 0.0)
			sh_l_rot = Vector3(6.0, 0.0, -16.0); el_l_rot = Vector3(24.0, 0.0, 0.0)
			fg_l_rot = Vector3(30.0, 0.0, 0.0)
			kn_l_rot = Vector3(-6.0, 0.0, 0.0); kn_r_rot = Vector3(-6.0, 0.0, 0.0)
			c1_x = 14.0; c2_x = 10.0; c3_x = 8.0

		"seven_lines_slam":
			# Dropping to one knee and driving the weapon into the earth to draw the seven lines
			var sl_b: float = sin(_anim_t * 2.6) * 1.2
			pelv_pos = Vector3(0.0, 0.82, 0.03)
			pelv_rot = Vector3(-14.0, 4.0, 0.0)
			sp_low_rot = Vector3(-10.0, 0.0, 0.0); sp_up_rot = Vector3(-8.0, 0.0, 0.0)
			chest_rot = Vector3(8.0, 2.0, 0.0)
			neck_rot = Vector3(10.0, 0.0, 0.0); head_rot = Vector3(16.0, 0.0, 0.0)
			clav_r_rot = Vector3(0.0, -6.0, -10.0)
			sh_r_rot = Vector3(30.0 + sl_b, -14.0, -18.0); el_r_rot = Vector3(20.0, 0.0, 0.0)
			wr_r_rot = Vector3(24.0, 0.0, 0.0); fg_r_rot = Vector3(72.0, 0.0, 0.0)
			sh_l_rot = Vector3(38.0, 24.0, 26.0); el_l_rot = Vector3(42.0, 0.0, 0.0)
			fg_l_rot = Vector3(60.0, 0.0, 0.0)
			hip_l_rot = Vector3(52.0, 8.0, -6.0); kn_l_rot = Vector3(-82.0, 0.0, 0.0); an_l_rot = Vector3(18.0, 0.0, 0.0)
			hip_r_rot = Vector3(-34.0, -8.0, 4.0); kn_r_rot = Vector3(-64.0, 0.0, 0.0); toe_r_rot = Vector3(40.0, 0.0, 0.0)
			c1_x = 30.0; c2_x = 16.0; c_sway_z = 8.0

		"execute":
			# Two-handed overhead execution: raise the weapon high, then drive it down into the target
			var ep: float = clampf(_state_time / 0.62, 0.0, 1.0)
			var w_up: float = 0.0
			var w_dn: float = 0.0
			if ep < 0.36:
				w_up = ep / 0.36
				w_up = w_up * w_up * (3.0 - 2.0 * w_up)
			elif ep < 0.62:
				var k_dn: float = (ep - 0.36) / 0.26
				k_dn = k_dn * k_dn
				w_up = 1.0 - k_dn
				w_dn = k_dn
			else:
				w_dn = 1.0 - clampf((ep - 0.62) / 0.38, 0.0, 1.0)
			pelv_pos = Vector3(0.0, 0.92 - 0.03 * w_up - 0.13 * w_dn, 0.0)
			pelv_rot = Vector3(-8.0 * w_up - 22.0 * w_dn, -4.0 * w_up + 4.0 * w_dn, 0.0)
			sp_low_rot = Vector3(-14.0 * w_up + 24.0 * w_dn, 0.0, 0.0)
			sp_up_rot = Vector3(-12.0 * w_up + 20.0 * w_dn, 0.0, 0.0)
			chest_rot = Vector3(-6.0 * w_up + 12.0 * w_dn, 0.0, 0.0)
			neck_rot = Vector3(-8.0 * w_up + 6.0 * w_dn, 0.0, 0.0)
			head_rot = Vector3(-16.0 * w_up + 16.0 * w_dn, 0.0, 0.0)
			clav_r_rot = Vector3(0.0, 6.0 * w_up, 20.0 * w_up - 6.0 * w_dn)
			clav_l_rot = Vector3(0.0, -6.0 * w_up, -20.0 * w_up + 6.0 * w_dn)
			sh_r_rot = Vector3(3.0 + 160.0 * w_up + 40.0 * w_dn, -4.0 * w_up + 0.0 * w_dn, 10.0 - 32.0 * w_up - 22.0 * w_dn)
			el_r_rot = Vector3(16.0 - 2.0 * w_up + 10.0 * w_dn, 0.0, 0.0)
			fa_r_rot = Vector3(0.0, 46.0 * w_up, 0.0)
			wr_r_rot = Vector3(-22.0 * w_up + 34.0 * w_dn, 0.0, 0.0)
			fg_r_rot = Vector3(22.0 - 10.0 * w_up + 52.0 * w_dn, 0.0, 0.0)
			sh_l_rot = Vector3(3.0 + 154.0 * w_up + 46.0 * w_dn, 4.0 * w_up, -10.0 + 32.0 * w_up + 22.0 * w_dn)
			el_l_rot = Vector3(14.0 + 4.0 * w_up + 20.0 * w_dn, 0.0, 0.0)
			fa_l_rot = Vector3(0.0, -46.0 * w_up, 0.0)
			wr_l_rot = Vector3(-22.0 * w_up + 24.0 * w_dn, 0.0, 0.0)
			fg_l_rot = Vector3(18.0 - 8.0 * w_up + 46.0 * w_dn, 0.0, 0.0)
			hip_l_rot = Vector3(6.0 * w_up + 46.0 * w_dn, 6.0 * w_dn, -4.0 * w_dn)
			kn_l_rot = Vector3(-4.0 - 10.0 * w_up - 66.0 * w_dn, 0.0, 0.0)
			an_l_rot = Vector3(16.0 * w_dn, 0.0, 0.0)
			hip_r_rot = Vector3(6.0 * w_up - 30.0 * w_dn, -6.0 * w_dn, 4.0 * w_dn)
			kn_r_rot = Vector3(-4.0 - 10.0 * w_up - 48.0 * w_dn, 0.0, 0.0)
			toe_r_rot = Vector3(36.0 * w_dn, 0.0, 0.0)
			c1_x = 12.0 + 26.0 * w_dn; c2_x = 8.0 + 16.0 * w_dn; c3_x = 6.0 + 12.0 * w_dn; c_sway_z = 8.0 * w_dn

		"seal_cast":
			var p: float = clampf(_state_time / 0.55, 0.0, 1.0)
			if p < 0.42:
				var k: float = p / 0.42
				pelv_pos = Vector3(0.0, 0.87, 0.0)
				sp_low_rot = Vector3(-8.0 * k, 0.0, 0.0)
				sh_l_rot = Vector3(52.0 * k, -24.0 * k, 12.0); el_l_rot = Vector3(92.0 * k, 0.0, 0.0)
				sh_r_rot = Vector3(52.0 * k, 24.0 * k, -12.0); el_r_rot = Vector3(92.0 * k, 0.0, 0.0)
				fa_l_rot = Vector3(0.0, -42.0 * k, 0.0); fa_r_rot = Vector3(0.0, 42.0 * k, 0.0)
				fg_l_rot = Vector3(12.0, 0.0, 0.0); fg_r_rot = Vector3(12.0, 0.0, 0.0)
				kn_l_rot = Vector3(-18.0 * k, 0.0, 0.0); kn_r_rot = Vector3(-18.0 * k, 0.0, 0.0)
				c1_x = 20.0
			else:
				var k: float = clampf((p - 0.42) / 0.38, 0.0, 1.0)
				pelv_pos = Vector3(0.0, 0.93, 0.0)
				sp_low_rot = Vector3(6.0 * k, 0.0, 0.0); sp_up_rot = Vector3(8.0 * k, 0.0, 0.0); chest_rot = Vector3(6.0 * k, 0.0, 0.0)
				head_rot = Vector3(-14.0 * k, 0.0, 0.0)
				clav_l_rot = Vector3(0.0, 10.0 * k, 14.0 * k); clav_r_rot = Vector3(0.0, -10.0 * k, -14.0 * k)
				sh_l_rot = Vector3(124.0 * k, 24.0 * k, 34.0 * k); el_l_rot = Vector3(18.0, 0.0, 0.0)
				sh_r_rot = Vector3(124.0 * k, -24.0 * k, -34.0 * k); el_r_rot = Vector3(18.0, 0.0, 0.0)
				fa_l_rot = Vector3(0.0, -64.0 * k, 0.0); fa_r_rot = Vector3(0.0, 64.0 * k, 0.0)
				wr_l_rot = Vector3(-24.0 * k, 0.0, 0.0); wr_r_rot = Vector3(-24.0 * k, 0.0, 0.0)
				fg_l_rot = Vector3(4.0, 0.0, 0.0); fg_r_rot = Vector3(4.0, 0.0, 0.0)
				c1_x = 38.0; c2_x = 24.0

		"hurt":
			pelv_pos = Vector3(0.0, 0.87, 0.05)
			pelv_rot = Vector3(10.0, 0.0, 0.0)
			sp_low_rot = Vector3(12.0, 0.0, 0.0); sp_up_rot = Vector3(14.0, 0.0, 0.0)
			neck_rot = Vector3(12.0, 0.0, 0.0); head_rot = Vector3(16.0, 0.0, 0.0)
			sh_l_rot = Vector3(18.0, 0.0, 36.0); el_l_rot = Vector3(42.0, 0.0, 0.0)
			sh_r_rot = Vector3(18.0, 0.0, -36.0); el_r_rot = Vector3(42.0, 0.0, 0.0)
			kn_l_rot = Vector3(-18.0, 0.0, 0.0); kn_r_rot = Vector3(-18.0, 0.0, 0.0)
			c1_x = 26.0

		"death":
			pelv_pos = Vector3(0.0, 0.24, 0.0)
			pelv_rot = Vector3(-86.0, 0.0, 0.0)
			sh_l_rot = Vector3(20.0, 0.0, 42.0); el_l_rot = Vector3(24.0, 0.0, 0.0)
			sh_r_rot = Vector3(20.0, 0.0, -42.0); el_r_rot = Vector3(24.0, 0.0, 0.0)
			kn_l_rot = Vector3(-14.0, 0.0, 0.0); kn_r_rot = Vector3(-20.0, 0.0, 0.0)

		"work":
			var wp: float = sin(_stride_phase * TAU)
			pelv_pos = Vector3(0.0, 0.90 - absf(wp) * 0.018, 0.0)
			sp_low_rot = Vector3(-8.0 - wp * 4.0, wp * 4.0, 0.0)
			sp_up_rot = Vector3(-6.0 - wp * 3.0, wp * 5.0, 0.0)
			head_rot = Vector3(14.0, 0.0, 0.0)
			clav_r_rot = Vector3(0.0, wp * 6.0, -wp * 6.0)
			sh_r_rot = Vector3(62.0 - wp * 36.0, -8.0, -14.0)
			el_r_rot = Vector3(52.0 + wp * 26.0, 0.0, 0.0)
			wr_r_rot = Vector3(wp * 24.0, 0.0, 0.0)
			fg_r_rot = Vector3(80.0, 0.0, 0.0)
			sh_l_rot = Vector3(38.0, 12.0, 14.0); el_l_rot = Vector3(54.0, 0.0, 0.0)

	# --- TWO-HANDED GREATSWORD LEFT-HAND LOWER-HILT COUPLING (ATTACKS, BLOCK & PARRY) ---
	if is_2h_drawn:
		if state_name == "attack_1":
			var p1: float = clampf(_state_time / 0.44, 0.0, 1.0)
			if p1 < 0.26:
				var k1: float = p1 / 0.26
				sh_l_rot = Vector3(lerpf(32.0, 98.0, k1), lerpf(-34.0, -48.0, k1), lerpf(-4.0, 8.0, k1))
				el_l_rot = Vector3(lerpf(64.0, 74.0, k1), 0.0, 0.0)
				fa_l_rot = Vector3(0.0, 32.0, 0.0); fg_l_rot = Vector3(90.0, 0.0, 0.0)
			elif p1 < 0.62:
				var ek1: float = 1.0 - pow(1.0 - (p1 - 0.26) / 0.36, 3.0)
				sh_l_rot = Vector3(lerpf(98.0, 26.0, ek1), lerpf(-48.0, 14.0, ek1), lerpf(8.0, -14.0, ek1))
				el_l_rot = Vector3(lerpf(74.0, 28.0, ek1), 0.0, 0.0)
				fa_l_rot = Vector3(0.0, 38.0, 0.0); fg_l_rot = Vector3(90.0, 0.0, 0.0)
			else:
				var k1r: float = (p1 - 0.62) / 0.38
				sh_l_rot = Vector3(lerpf(26.0, 32.0, k1r), lerpf(14.0, -34.0, k1r), lerpf(-14.0, -4.0, k1r))
				el_l_rot = Vector3(lerpf(28.0, 64.0, k1r), 0.0, 0.0); fg_l_rot = Vector3(88.0, 0.0, 0.0)
		elif state_name == "attack_2":
			var p2: float = clampf(_state_time / 0.44, 0.0, 1.0)
			if p2 < 0.24:
				var k2: float = p2 / 0.24
				sh_l_rot = Vector3(lerpf(32.0, 44.0, k2), lerpf(-34.0, 24.0, k2), -14.0)
				el_l_rot = Vector3(72.0, 0.0, 0.0); fg_l_rot = Vector3(90.0, 0.0, 0.0)
			elif p2 < 0.64:
				var ek2: float = 1.0 - pow(1.0 - (p2 - 0.24) / 0.40, 3.0)
				sh_l_rot = Vector3(lerpf(44.0, 64.0, ek2), lerpf(24.0, -54.0, ek2), lerpf(-14.0, 12.0, ek2))
				el_l_rot = Vector3(lerpf(72.0, 34.0, ek2), 0.0, 0.0); fg_l_rot = Vector3(90.0, 0.0, 0.0)
			else:
				var k2r: float = (p2 - 0.64) / 0.36
				sh_l_rot = Vector3(lerpf(64.0, 32.0, k2r), lerpf(-54.0, -34.0, k2r), lerpf(12.0, -4.0, k2r))
				el_l_rot = Vector3(lerpf(34.0, 64.0, k2r), 0.0, 0.0); fg_l_rot = Vector3(88.0, 0.0, 0.0)
		elif state_name == "attack_3":
			var p3: float = clampf(_state_time / 0.52, 0.0, 1.0)
			if p3 < 0.32:
				var k3: float = p3 / 0.32
				sh_l_rot = Vector3(lerpf(32.0, 146.0, k3), lerpf(-34.0, -24.0, k3), lerpf(-4.0, -10.0, k3))
				el_l_rot = Vector3(lerpf(64.0, 56.0, k3), 0.0, 0.0); fg_l_rot = Vector3(92.0, 0.0, 0.0)
			elif p3 < 0.66:
				var ek3: float = 1.0 - pow(1.0 - (p3 - 0.32) / 0.34, 3.0)
				sh_l_rot = Vector3(lerpf(146.0, 22.0, ek3), lerpf(-24.0, -28.0, ek3), -8.0)
				el_l_rot = Vector3(lerpf(56.0, 26.0, ek3), 0.0, 0.0); fg_l_rot = Vector3(92.0, 0.0, 0.0)
			else:
				var k3r: float = (p3 - 0.66) / 0.34
				sh_l_rot = Vector3(lerpf(22.0, 32.0, k3r), -32.0, -4.0)
				el_l_rot = Vector3(lerpf(26.0, 64.0, k3r), 0.0, 0.0); fg_l_rot = Vector3(88.0, 0.0, 0.0)
		elif state_name == "block":
			# Two-Handed Diagonal Blade Guard across chest (no shield!)
			sh_r_rot = Vector3(64.0, 26.0, 18.0); el_r_rot = Vector3(72.0, 0.0, 0.0); wr_r_rot = Vector3(-18.0, 0.0, 14.0); fg_r_rot = Vector3(92.0, 0.0, 0.0)
			sh_l_rot = Vector3(56.0, -34.0, -8.0); el_l_rot = Vector3(78.0, 0.0, 0.0); fa_l_rot = Vector3(0.0, 36.0, 0.0); fg_l_rot = Vector3(90.0, 0.0, 0.0)
		elif state_name == "parry":
			var pp: float = sin(clampf(_state_time / 0.34, 0.0, 1.0) * PI)
			sh_r_rot = Vector3(lerpf(64.0, 96.0, pp), lerpf(26.0, -24.0, pp), lerpf(18.0, 34.0, pp)); el_r_rot = Vector3(lerpf(72.0, 28.0, pp), 0.0, 0.0)
			sh_l_rot = Vector3(lerpf(56.0, 82.0, pp), lerpf(-34.0, -42.0, pp), -8.0); el_l_rot = Vector3(lerpf(78.0, 38.0, pp), 0.0, 0.0); fg_l_rot = Vector3(92.0, 0.0, 0.0)

	# --- UPPER-BODY RIGHT-ARM DRAW / AUTO-SHEATHE OVERLAY (WORKS EVEN WHILE WALKING/RUNNING!) ---
	if _sheathe_anim_t >= 0.0:
		var sp: float = clampf(_sheathe_anim_t / SHEATHE_ANIM_DUR, 0.0, 1.0)
		var w_ov: float = sin(sp * PI) # Smooth 0 -> 1 -> 0 weight across reach -> insert -> release
		var reach_clav := Vector3(0.0, -10.0, 16.0) if is_greatsword else Vector3(0.0, 14.0, -4.0)
		var reach_sh := Vector3(148.0, -18.0, 22.0) if is_greatsword else Vector3(36.0, 44.0, -14.0)
		var reach_el := Vector3(114.0, 0.0, 0.0) if is_greatsword else Vector3(72.0, 0.0, 0.0)
		var reach_fa := Vector3(0.0, -34.0, 0.0) if is_greatsword else Vector3(0.0, 46.0, 0.0)
		var reach_wr := Vector3(-24.0, 0.0, 12.0) if is_greatsword else Vector3(-18.0, 0.0, 10.0)
		clav_r_rot = clav_r_rot.lerp(reach_clav, w_ov)
		sh_r_rot   = sh_r_rot.lerp(reach_sh, w_ov)
		el_r_rot   = el_r_rot.lerp(reach_el, w_ov)
		fa_r_rot   = fa_r_rot.lerp(reach_fa, w_ov)
		wr_r_rot   = wr_r_rot.lerp(reach_wr, w_ov)
		fg_r_rot   = fg_r_rot.lerp(Vector3(78.0 if sp < 0.52 else 22.0, 0.0, 0.0), w_ov)
		if _shield_equipped and (not is_greatsword):
			# Choreographed Over-the-Left-Shoulder Shield Back-Stow (staggered slightly after sword click!)
			var w_sh_l: float = sin(clampf((sp - 0.06) / 0.94, 0.0, 1.0) * PI)
			clav_l_rot = clav_l_rot.lerp(Vector3(0.0, 10.0, -16.0), w_sh_l)
			sh_l_rot   = sh_l_rot.lerp(Vector3(138.0, 20.0, -26.0), w_sh_l)
			el_l_rot   = el_l_rot.lerp(Vector3(104.0, 0.0, 0.0), w_sh_l)
			fa_l_rot   = fa_l_rot.lerp(Vector3(0.0, 38.0, 0.0), w_sh_l)
			wr_l_rot   = wr_l_rot.lerp(Vector3(-14.0, 0.0, -8.0), w_sh_l)
			fg_l_rot   = fg_l_rot.lerp(Vector3(82.0 if sp < 0.58 else 18.0, 0.0, 0.0), w_sh_l)
			chest_rot.y = lerpf(chest_rot.y, chest_rot.y + 10.0 - w_sh_l * 14.0, maxf(w_ov, w_sh_l) * 0.65)
			head_rot.y  = lerpf(head_rot.y, head_rot.y + 8.0, w_ov * 0.45)
		elif not is_greatsword:
			# Left hand subtly steadies the left-hip scabbard mouth as the blade slides home!
			sh_l_rot = sh_l_rot.lerp(Vector3(-8.0, 14.0, -8.0), w_ov * 0.65)
			el_l_rot = el_l_rot.lerp(Vector3(34.0, 0.0, 0.0), w_ov * 0.65)
			chest_rot.y = lerpf(chest_rot.y, chest_rot.y + 12.0, w_ov * 0.7)
			head_rot.y  = lerpf(head_rot.y, head_rot.y + 10.0, w_ov * 0.5)
		else:
			chest_rot.y = lerpf(chest_rot.y, chest_rot.y - 12.0, w_ov * 0.65)
			head_rot.y  = lerpf(head_rot.y, head_rot.y - 10.0, w_ov * 0.45)
	elif _draw_anim_t >= 0.0:
		var dp: float = clampf(_draw_anim_t / DRAW_ANIM_DUR, 0.0, 1.0)
		var w_ov: float = sin(dp * PI)
		clav_r_rot = clav_r_rot.lerp(Vector3(0.0, -10.0, 16.0) if is_greatsword else Vector3(0.0, 14.0, -4.0), w_ov)
		sh_r_rot   = sh_r_rot.lerp(Vector3(148.0, -18.0, 22.0) if is_greatsword else Vector3(38.0, 46.0, -14.0), w_ov)
		el_r_rot   = el_r_rot.lerp(Vector3(114.0, 0.0, 0.0) if is_greatsword else Vector3(74.0, 0.0, 0.0), w_ov)
		fa_r_rot   = fa_r_rot.lerp(Vector3(0.0, -34.0, 0.0) if is_greatsword else Vector3(0.0, 44.0, 0.0), w_ov)
		wr_r_rot   = wr_r_rot.lerp(Vector3(-24.0, 0.0, 12.0) if is_greatsword else Vector3(-16.0, 0.0, 10.0), w_ov)
		fg_r_rot   = Vector3(90.0, 0.0, 0.0)
		if _shield_equipped and (not is_greatsword):
			# Reach up over left shoulder to unsling Spara Shield forward into combat guard!
			var w_dr_l: float = sin(clampf((dp - 0.05) / 0.95, 0.0, 1.0) * PI)
			clav_l_rot = clav_l_rot.lerp(Vector3(0.0, 10.0, -16.0), w_dr_l)
			sh_l_rot   = sh_l_rot.lerp(Vector3(136.0, 18.0, -24.0), w_dr_l)
			el_l_rot   = el_l_rot.lerp(Vector3(102.0, 0.0, 0.0), w_dr_l)
			fa_l_rot   = fa_l_rot.lerp(Vector3(0.0, 36.0, 0.0), w_dr_l)
			fg_l_rot   = Vector3(86.0, 0.0, 0.0)

	# --- STRICT REAL HUMAN ANATOMICAL JOINT ROM LIMITS (VERIFIED RIGHT-HAND SIGNS!) ---
	sp_low_rot = _clamp_vec(sp_low_rot, Vector3(-32.0, -28.0, -18.0), Vector3(24.0, 28.0, 18.0))
	sp_up_rot  = _clamp_vec(sp_up_rot,  Vector3(-28.0, -32.0, -16.0), Vector3(22.0, 32.0, 16.0))
	chest_rot  = _clamp_vec(chest_rot,  Vector3(-18.0, -24.0, -12.0), Vector3(18.0, 24.0, 12.0))
	neck_rot   = _clamp_vec(neck_rot,   Vector3(-26.0, -38.0, -20.0), Vector3(28.0, 38.0, 20.0))
	head_rot   = _clamp_vec(head_rot,   Vector3(-32.0, -52.0, -26.0), Vector3(32.0, 52.0, 26.0))

	# Clavicles: strictly 2-DOF
	clav_l_rot = Vector3(0.0, clampf(clav_l_rot.y, -18.0, 18.0), clampf(clav_l_rot.z, -22.0, 12.0))
	clav_r_rot = Vector3(0.0, clampf(clav_r_rot.y, -18.0, 18.0), clampf(clav_r_rot.z, -12.0, 22.0))

	# Elbows: strictly 1-DOF hinge (+2° straight to +142° forward bend — NEVER bends backward!)
	el_l_rot = Vector3(clampf(el_l_rot.x, 2.0, 142.0), 0.0, 0.0)
	el_r_rot = Vector3(clampf(el_r_rot.x, 2.0, 142.0), 0.0, 0.0)

	# Forearms: strictly 1-DOF radioulnar pronation/supination (Y)
	fa_l_rot = Vector3(0.0, clampf(fa_l_rot.y, -85.0, 85.0), 0.0)
	fa_r_rot = Vector3(0.0, clampf(fa_r_rot.y, -85.0, 85.0), 0.0)

	# Wrists: 2-DOF & Fingers: 1-DOF curl (+X curls inward)
	wr_l_rot = Vector3(clampf(wr_l_rot.x, -60.0, 60.0), 0.0, clampf(wr_l_rot.z, -28.0, 28.0))
	wr_r_rot = Vector3(clampf(wr_r_rot.x, -60.0, 60.0), 0.0, clampf(wr_r_rot.z, -28.0, 28.0))
	fg_l_rot = Vector3(clampf(fg_l_rot.x, 0.0, 92.0), 0.0, 0.0)
	fg_r_rot = Vector3(clampf(fg_r_rot.x, 0.0, 92.0), 0.0, 0.0)

	# Hips: 3-DOF (-28° extension to +120° flexion)
	hip_l_rot = _clamp_vec(hip_l_rot, Vector3(-32.0, -35.0, -30.0), Vector3(120.0, 35.0, 20.0))
	hip_r_rot = _clamp_vec(hip_r_rot, Vector3(-32.0, -35.0, -20.0), Vector3(120.0, 35.0, 30.0))

	# Knees: strictly 1-DOF hinge (-142° max backward bend to -2° straight — NEVER bends forward!)
	kn_l_rot = Vector3(clampf(kn_l_rot.x, -142.0, -2.0), 0.0, 0.0)
	kn_r_rot = Vector3(clampf(kn_r_rot.x, -142.0, -2.0), 0.0, 0.0)

	# Ankles: 2-DOF (-42° plantarflexion to +28° dorsiflexion) & Toes: 1-DOF MTP (+X push-off)
	an_l_rot  = Vector3(clampf(an_l_rot.x, -42.0, 28.0), 0.0, clampf(an_l_rot.z, -16.0, 16.0))
	an_r_rot  = Vector3(clampf(an_r_rot.x, -42.0, 28.0), 0.0, clampf(an_r_rot.z, -16.0, 16.0))
	toe_l_rot = Vector3(clampf(toe_l_rot.x, -10.0, 56.0), 0.0, 0.0)
	toe_r_rot = Vector3(clampf(toe_r_rot.x, -10.0, 56.0), 0.0, 0.0)

	# --- SMOOTHLY INTERPOLATE ALL 26 ANATOMICAL JOINTS ---
	_pelvis.position = _pelvis.position.lerp(pelv_pos, blend)
	_pelvis.rotation_degrees = _pelvis.rotation_degrees.lerp(pelv_rot, blend)
	_spine_lower.rotation_degrees = _spine_lower.rotation_degrees.lerp(sp_low_rot, blend)
	_spine_upper.rotation_degrees = _spine_upper.rotation_degrees.lerp(sp_up_rot, blend)
	_chest.rotation_degrees = _chest.rotation_degrees.lerp(chest_rot, blend)
	_neck.rotation_degrees = _neck.rotation_degrees.lerp(neck_rot, blend)
	_head.rotation_degrees = _head.rotation_degrees.lerp(head_rot, blend)

	_clav_l.rotation_degrees = _clav_l.rotation_degrees.lerp(clav_l_rot, blend)
	_sh_l.rotation_degrees = _sh_l.rotation_degrees.lerp(sh_l_rot, blend)
	_el_l.rotation_degrees = _el_l.rotation_degrees.lerp(el_l_rot, blend)
	_fa_l.rotation_degrees = _fa_l.rotation_degrees.lerp(fa_l_rot, blend)
	_wr_l.rotation_degrees = _wr_l.rotation_degrees.lerp(wr_l_rot, blend)
	_fg_l.rotation_degrees = _fg_l.rotation_degrees.lerp(fg_l_rot, blend)

	_clav_r.rotation_degrees = _clav_r.rotation_degrees.lerp(clav_r_rot, blend)
	_sh_r.rotation_degrees = _sh_r.rotation_degrees.lerp(sh_r_rot, blend)
	_el_r.rotation_degrees = _el_r.rotation_degrees.lerp(el_r_rot, blend)
	_fa_r.rotation_degrees = _fa_r.rotation_degrees.lerp(fa_r_rot, blend)
	_wr_r.rotation_degrees = _wr_r.rotation_degrees.lerp(wr_r_rot, blend)
	_fg_r.rotation_degrees = _fg_r.rotation_degrees.lerp(fg_r_rot, blend)

	_hip_l.rotation_degrees = _hip_l.rotation_degrees.lerp(hip_l_rot, blend)
	_kn_l.rotation_degrees = _kn_l.rotation_degrees.lerp(kn_l_rot, blend)
	_an_l.rotation_degrees = _an_l.rotation_degrees.lerp(an_l_rot, blend)
	_toe_l.rotation_degrees = _toe_l.rotation_degrees.lerp(toe_l_rot, blend)

	_hip_r.rotation_degrees = _hip_r.rotation_degrees.lerp(hip_r_rot, blend)
	_kn_r.rotation_degrees = _kn_r.rotation_degrees.lerp(kn_r_rot, blend)
	_an_r.rotation_degrees = _an_r.rotation_degrees.lerp(an_r_rot, blend)
	_toe_r.rotation_degrees = _toe_r.rotation_degrees.lerp(toe_r_rot, blend)

	# Dynamic tunic flaps (push forward when front thigh flexes +X)
	var max_fwd_leg: float = maxf(maxf(0.0, hip_l_rot.x), maxf(0.0, hip_r_rot.x))
	var max_bck_leg: float = maxf(maxf(0.0, -hip_l_rot.x), maxf(0.0, -hip_r_rot.x))
	_skirt_front.rotation_degrees.x = lerpf(_skirt_front.rotation_degrees.x, max_fwd_leg * 0.85, blend)
	_skirt_back.rotation_degrees.x = lerpf(_skirt_back.rotation_degrees.x, -max_bck_leg * 0.78, blend)

	# Dynamic 3-segment flowing faceted cloak (trailing BACKWARD along +Z via negative X rotation!)
	if _cloak_seg1 != null:
		_cloak_seg1.rotation_degrees.x = lerpf(_cloak_seg1.rotation_degrees.x, -c1_x, blend * 0.82)
		_cloak_seg1.rotation_degrees.z = lerpf(_cloak_seg1.rotation_degrees.z, c_sway_z * 0.45, blend * 0.72)
	if _cloak_seg2 != null:
		_cloak_seg2.rotation_degrees.x = lerpf(_cloak_seg2.rotation_degrees.x, -c2_x, blend * 0.68)
		_cloak_seg2.rotation_degrees.z = lerpf(_cloak_seg2.rotation_degrees.z, c_sway_z * 0.65, blend * 0.58)
	if _cloak_seg3 != null:
		_cloak_seg3.rotation_degrees.x = lerpf(_cloak_seg3.rotation_degrees.x, -c3_x, blend * 0.55)
		_cloak_seg3.rotation_degrees.z = lerpf(_cloak_seg3.rotation_degrees.z, c_sway_z * 0.85, blend * 0.48)

	# Dynamic Left-Hip Scabbard Pendulum Physics (subtly sways with left hip stride; lighter when empty!)
	if _scabbard_root != null:
		var scab_bounce: float = 1.25 if _weapon_drawn else 0.85
		var hip_l_sw: float = clampf(_hip_l.rotation_degrees.x, -30.0, 45.0)
		var tgt_scab_x: float = -44.0 + hip_l_sw * 0.18 * scab_bounce
		var tgt_scab_z: float = -10.0 - absf(hip_l_sw) * 0.10 * scab_bounce - turn_lean * 4.5
		_scabbard_root.rotation_degrees.x = lerpf(_scabbard_root.rotation_degrees.x, tgt_scab_x, minf(1.0, delta * 10.0))
		_scabbard_root.rotation_degrees.z = lerpf(_scabbard_root.rotation_degrees.z, tgt_scab_z, minf(1.0, delta * 10.0))

	# Update 3D World-Space Sword Slash Trail Ribbon during active strike windows
	var trail_emit: bool = false
	var trail_heavy: bool = false
	if state_name == "attack_1" and _state_time >= 0.10 and _state_time <= 0.30:
		trail_emit = true
	elif state_name == "attack_2" and _state_time >= 0.10 and _state_time <= 0.30:
		trail_emit = true
	elif state_name == "attack_3" and _state_time >= 0.15 and _state_time <= 0.38:
		trail_emit = true
		trail_heavy = true
	elif state_name == "parry" and _state_time >= 0.04 and _state_time <= 0.20:
		trail_emit = true
	_update_slash_trail(delta, trail_emit, trail_heavy)
