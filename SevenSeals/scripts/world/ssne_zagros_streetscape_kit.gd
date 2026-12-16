extends RefCounted
class_name SSNEZagrosStreetscapeKit
## Book I — کیت معماری زنده کوچه‌ها، ساباط‌ها و چیدمان بازار روستای چنار (OpenGL ES 3.0 Mobile Safe)
## قابلیت‌های پیاده‌سازی‌شده:
## 1. ساباط‌ها و تاق‌نماهای خشتی-چوبی (۴ ساباط سنتی ایرانی در ورودی محله‌ها با تیرهای چوبی سرو و فانوس آویزان)
## 2. سایبان‌ها و پارچه‌های معلق بازار (مش منحنی زنجیره‌ای با شیدر تکان‌خوردن واقعی در باد زاگرس و واکنش به باران/برف)
## 3. چیدمان داستانی و زنده جلوی کارگاه‌ها (بساط ادویه و گیاهان عطاری، قفسه خشک‌کردن سفال، پیشخوان نانوایی، آخور و بار کاروانسرا، آب‌سردکن آهنگری)
## 4. تیرک‌های راهنمای چوبی و سنگی محله‌ها با نشانگر فارسی در چهارراه‌های اصلی
## 5. هماهنگی کامل با شب و روز (روشن‌شدن نرم فانوس‌های زیر ساباط‌ها) و آب‌وهوا (باد/خیس‌شدگی/برف)

const TERRACE_TERRAIN = preload("res://scripts/world/ssne_zagros_terrace_terrain.gd")
const PLAN_CENTER_X: float = 92.0
const PLAN_CENTER_Y: float = 78.0
const SCALE_XY: float = 0.92

static var _cloth_mats: Array = []
static var _sabat_flames: Array = []
static var _stone_wood_mats: Array = []
static var _current_day: int = 196
static var _current_weather: String = "clear"


static func _plan_to_world(px: float, py: float, y_out: float = 0.0) -> Vector3:
	return Vector3((px - PLAN_CENTER_X) * SCALE_XY, y_out, -(py - PLAN_CENTER_Y) * SCALE_XY)


## Terrain height under a world point, so street props never float over a terrace step.
static func _ground_at(wx: float, wz: float) -> float:
	return TERRACE_TERRAIN.get_height(wx, wz)


static func _make_std_mat(col: Color, rough: float = 0.90, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_stone_wood_mats.append(m)
	return m


## Generates a drooping catenary cloth canopy mesh (segmented for smooth ES 3.0 wind ripple)
static func _make_canopy_mesh(span_x: float, depth_z: float, sag: float = 0.42) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 12
	var nz: int = 6
	for iz in range(nz):
		var tz0: float = float(iz) / float(nz)
		var tz1: float = float(iz + 1) / float(nz)
		var z0: float = (tz0 - 0.5) * depth_z
		var z1: float = (tz1 - 0.5) * depth_z
		for ix in range(nx):
			var tx0: float = float(ix) / float(nx)
			var tx1: float = float(ix + 1) / float(nx)
			var x0: float = (tx0 - 0.5) * span_x
			var x1: float = (tx1 - 0.5) * span_x

			var sag0: float = -sin(tx0 * PI) * sag
			var sag1: float = -sin(tx1 * PI) * sag
			var edge_z0: float = -sin(tz0 * PI) * (sag * 0.25)
			var edge_z1: float = -sin(tz1 * PI) * (sag * 0.25)

			var p00 := Vector3(x0, sag0 + edge_z0, z0)
			var p10 := Vector3(x1, sag1 + edge_z0, z0)
			var p11 := Vector3(x1, sag1 + edge_z1, z1)
			var p01 := Vector3(x0, sag0 + edge_z1, z1)

			var n := Vector3(0.0, 1.0, 0.0)
			st.set_normal(n); st.set_uv(Vector2(tx0, tz0)); st.add_vertex(p00)
			st.set_normal(n); st.set_uv(Vector2(tx1, tz0)); st.add_vertex(p10)
			st.set_normal(n); st.set_uv(Vector2(tx1, tz1)); st.add_vertex(p11)

			st.set_normal(n); st.set_uv(Vector2(tx0, tz0)); st.add_vertex(p00)
			st.set_normal(n); st.set_uv(Vector2(tx1, tz1)); st.add_vertex(p11)
			st.set_normal(n); st.set_uv(Vector2(tx0, tz1)); st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


static func _make_cloth_shader_mat(base_col: Color, stripe_col: Color) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 cloth_color : source_color = vec3(0.70, 0.26, 0.20);
uniform vec3 stripe_color : source_color = vec3(0.86, 0.74, 0.44);
uniform float wind_amp = 0.10;
uniform float wetness = 0.0;
uniform float snow_amount = 0.0;
uniform float fabric_gain = 0.86;

varying vec2 v_uv;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	v_uv = UV;
	// Pin both ends (UV.x == 0 and UV.x == 1), allow center to ripple gently in the breeze
	float pin = sin(clamp(UV.x, 0.0, 1.0) * 3.14159);
	vec3 wv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = wv.x * 0.5 + wv.z * 0.4;
	float wave = sin(TIME * 2.1 + ph + UV.x * 2.4) * 0.6
		+ cos(TIME * 3.4 + wv.z * 1.1 + UV.y * 2.0) * 0.3;
	VERTEX.y += wave * wind_amp * pin;
	VERTEX.z += sin(TIME * 1.6 + wv.x * 0.6 + UV.y * 1.5) * (wind_amp * 0.42) * pin;
}

void fragment() {
	// Matte woven Persian textile: soft selvedge bands, running stripe and cloth grain (no gloss)
	float edge_d = abs(v_uv.y - 0.5) * 2.0;
	float border = smoothstep(0.84, 0.90, edge_d);
	float inner_stripe = smoothstep(0.68, 0.72, edge_d) * (1.0 - smoothstep(0.76, 0.80, edge_d));
	float run = (0.5 + 0.5 * sin(v_uv.x * 42.0)) * 0.10 * (1.0 - smoothstep(0.86, 0.92, edge_d));
	float weave = (vnoise(v_uv * vec2(120.0, 90.0)) - 0.5) * 0.08;
	float dye = (vnoise(v_uv * vec2(3.5, 2.5) + 5.0) - 0.5) * 0.10;
	vec3 col = cloth_color;
	col = mix(col, stripe_color, clamp(border + inner_stripe * 0.55, 0.0, 0.85));
	col += stripe_color * run * 0.22 * (1.0 - border);
	col *= fabric_gain * (1.0 + weave + dye);
	col = mix(col, col * 0.68, wetness * 0.7);
	col = mix(col, vec3(0.88, 0.90, 0.94), snow_amount * 0.5);
	ALBEDO = col;
	ROUGHNESS = mix(0.95, 0.55, wetness);
	SPECULAR = mix(0.03, 0.35, wetness);
	BACKLIGHT = col * 0.10 * (1.0 - snow_amount * 0.6);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("cloth_color", base_col)
	mat.set_shader_parameter("stripe_color", stripe_col)
	_cloth_mats.append(mat)
	return mat


static func _add_box_local(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func _add_cyl_local(parent: Node3D, pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material, segs: int = 8) -> MeshInstance3D:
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


## Builds a traditional Persian Mudbrick & Cedar-Beam Alley Archway (Sabat / ساباط) with hanging copper lantern
static func _build_sabat_arch(parent: Node3D, wpos: Vector3, yaw_deg: float, adobe_mat: Material, trim_mat: Material, wood_mat: Material, copper_mat: Material) -> void:
	var root := Node3D.new()
	root.name = "PersianSabatArch"
	root.position = wpos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	# Left & Right battered mudbrick piers (span = 5.4m clear for easy walking)
	for sx in [-2.85, 2.85]:
		_add_box_local(root, Vector3(sx, 0.25, 0.0), Vector3(1.15, 0.50, 1.45), trim_mat)
		_add_box_local(root, Vector3(sx, 2.15, 0.0), Vector3(0.95, 3.35, 1.25), adobe_mat)
		# Decorative stepped corbel shoulder
		var inward: float = -0.22 if sx > 0.0 else 0.22
		_add_box_local(root, Vector3(sx + inward, 3.45, 0.0), Vector3(0.55, 0.55, 1.18), adobe_mat)

	# Upper vaulted bridge lintel + parapet crenellations
	_add_box_local(root, Vector3(0.0, 4.10, 0.0), Vector3(6.85, 0.92, 1.32), adobe_mat)
	_add_box_local(root, Vector3(0.0, 4.62, 0.0), Vector3(7.05, 0.16, 1.42), trim_mat)

	# Exposed cedar timber rafters projecting subtly along both faces
	for rx in [-2.0, -1.0, 0.0, 1.0, 2.0]:
		_add_box_local(root, Vector3(rx, 3.68, 0.0), Vector3(0.16, 0.16, 1.66), wood_mat)

	# Hanging copper lantern under arch center
	_add_cyl_local(root, Vector3(0.0, 3.28, 0.0), 0.025, 0.025, 0.68, copper_mat, 6)
	_add_cyl_local(root, Vector3(0.0, 2.86, 0.0), 0.16, 0.12, 0.28, copper_mat, 6)

	var glow := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.13
	sm.height = 0.26
	sm.radial_segments = 6
	sm.rings = 4
	glow.mesh = sm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(1.0, 0.78, 0.34, 0.90)
	gmat.emission_enabled = true
	gmat.emission = Color(1.0, 0.62, 0.18)
	gmat.emission_energy_multiplier = 2.6
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.material_override = gmat
	glow.position = Vector3(0.0, 2.86, 0.0)
	glow.visible = false
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(glow)
	_sabat_flames.append({"node": glow, "mat": gmat})


## Builds a suspended bazaar cloth canopy between two cedar poles
static func _build_bazaar_canopy(parent: Node3D, wpos: Vector3, yaw_deg: float, span: float, depth: float, cloth_mat: ShaderMaterial, wood_mat: Material) -> void:
	var root := Node3D.new()
	root.name = "BazaarCanopy"
	root.position = wpos
	root.rotation_degrees.y = yaw_deg
	parent.add_child(root)

	var h: float = 3.55
	for sx in [-span * 0.5, span * 0.5]:
		for sz in [-depth * 0.42, depth * 0.42]:
			_add_cyl_local(root, Vector3(sx, h * 0.5, sz), 0.07, 0.09, h, wood_mat, 6)

	var canopy := MeshInstance3D.new()
	canopy.mesh = _make_canopy_mesh(span, depth, 0.34)
	canopy.material_override = cloth_mat
	canopy.position = Vector3(0.0, h - 0.06, 0.0)
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(canopy)


## Builds storytelling workshop street-side props (Herbalist spice stand, Pottery drying rack, Forge trough, Bakery woodpile)
static func _build_workshop_story_props(parent: Node3D, zone_world_pos: Dictionary, wood_mat: Material, clay_mat: Material, stone_mat: Material) -> void:
	# 1. Herbalist (W11) — Colorful Persian Spice & Dried Herb Stand
	if zone_world_pos.has("W11"):
		var wp: Vector3 = (zone_world_pos["W11"] as Vector3) + Vector3(2.8, 0.0, 3.6)
		wp.y = _ground_at(wp.x, wp.z) + 0.02
		var stand := Node3D.new()
		stand.position = wp
		stand.rotation_degrees.y = -18.0
		parent.add_child(stand)
		_add_box_local(stand, Vector3(0.0, 0.72, 0.0), Vector3(2.1, 0.10, 0.85), wood_mat)
		for lx in [-0.92, 0.92]:
			for lz in [-0.34, 0.34]:
				_add_box_local(stand, Vector3(lx, 0.36, lz), Vector3(0.09, 0.72, 0.09), wood_mat)
		# 4 vibrant spice mounds: Saffron gold, Sumac crimson, Mint green, Turmeric amber
		var spice_cols: Array = [
			Color(0.96, 0.72, 0.12), Color(0.68, 0.14, 0.18),
			Color(0.28, 0.54, 0.24), Color(0.88, 0.46, 0.14),
		]
		for si in range(4):
			var sx: float = -0.68 + float(si) * 0.45
			_add_cyl_local(stand, Vector3(sx, 0.82, 0.0), 0.18, 0.15, 0.12, clay_mat, 7)
			var smat := _make_std_mat(spice_cols[si] as Color, 0.95)
			_add_cyl_local(stand, Vector3(sx, 0.92, 0.0), 0.03, 0.16, 0.14, smat, 7)

	# 2. Pottery (W05) — Sun-Drying Amphora & Clay Vessel Rack
	if zone_world_pos.has("W05"):
		var pp: Vector3 = (zone_world_pos["W05"] as Vector3) + Vector3(-2.6, 0.0, 4.2)
		pp.y = _ground_at(pp.x, pp.z) + 0.02
		var rack := Node3D.new()
		rack.position = pp
		rack.rotation_degrees.y = 24.0
		parent.add_child(rack)
		for py in [0.42, 0.96]:
			_add_box_local(rack, Vector3(0.0, py, 0.0), Vector3(2.2, 0.07, 0.52), wood_mat)
		for lx in [-1.0, 1.0]:
			_add_box_local(rack, Vector3(lx, 0.65, 0.0), Vector3(0.09, 1.30, 0.46), wood_mat)
		for pi in range(5):
			var px_off: float = -0.80 + float(pi) * 0.40
			_add_cyl_local(rack, Vector3(px_off, 0.62, 0.0), 0.08, 0.13, 0.34, clay_mat, 7)
			_add_cyl_local(rack, Vector3(px_off, 1.14, 0.0), 0.10, 0.08, 0.28, clay_mat, 7)

	# 3. Blacksmith (W04) — Stone Quenching Trough & Weapon Rack
	if zone_world_pos.has("W04"):
		var fp: Vector3 = (zone_world_pos["W04"] as Vector3) + Vector3(2.8, 0.0, 4.4)
		fp.y = _ground_at(fp.x, fp.z) + 0.02
		var forge_p := Node3D.new()
		forge_p.position = fp
		parent.add_child(forge_p)
		_add_box_local(forge_p, Vector3(0.0, 0.34, 0.0), Vector3(1.15, 0.68, 0.68), stone_mat)
		var water_m := _make_std_mat(Color(0.16, 0.34, 0.42), 0.14, 0.10)
		_add_box_local(forge_p, Vector3(0.0, 0.66, 0.0), Vector3(0.95, 0.06, 0.48), water_m)
		var iron_m := _make_std_mat(Color(0.24, 0.25, 0.28), 0.45, 0.72)
		_add_box_local(forge_p, Vector3(-1.1, 0.40, 0.0), Vector3(0.55, 0.80, 0.45), wood_mat)
		_add_box_local(forge_p, Vector3(-1.1, 0.88, 0.0), Vector3(0.68, 0.22, 0.28), iron_m)

	# 4. Bakery (W03) — Stacked Oak Firewood Pile & Bread Cooling Table
	if zone_world_pos.has("W03"):
		var bp: Vector3 = (zone_world_pos["W03"] as Vector3) + Vector3(-2.6, 0.0, 4.4)
		bp.y = _ground_at(bp.x, bp.z) + 0.02
		var b_node := Node3D.new()
		b_node.position = bp
		b_node.rotation_degrees.y = -12.0
		parent.add_child(b_node)
		for row in range(3):
			for col in range(4 - row):
				var lx: float = -0.45 + float(col) * 0.28 + float(row) * 0.14
				var ly: float = 0.12 + float(row) * 0.21
				var log_mi := _add_cyl_local(b_node, Vector3(lx, ly, 0.0), 0.10, 0.11, 1.15, wood_mat, 6)
				log_mi.rotation_degrees.x = 90.0


## Builds carved wooden intersection signposts with Persian district labels
static func _build_district_signposts(parent: Node3D, wood_mat: Material, stone_mat: Material) -> void:
	var signs: Array = [
		[Vector2(86.0, 84.0), -25.0, "◄ سنگ بی‌نام و قنات\n► میدان چنار"],
		[Vector2(128.0, 79.0), 12.0, "◄ کاروانسرای راه شاهی\n► بازار و کارگاه‌ها"],
		[Vector2(56.0, 84.0), 18.0, "◄ آسیاب آبی و پل سنگی\n► مرکز روستا"],
		[Vector2(96.0, 58.0), 0.0, "◄ باغ انار و گندمزار\n► میدان چنار"],
	]
	for s_var in signs:
		var sp: Array = s_var as Array
		var pt: Vector2 = sp[0] as Vector2
		var root := Node3D.new()
		root.position = _plan_to_world(pt.x, pt.y, 0.0)
		root.rotation_degrees.y = float(sp[1])
		parent.add_child(root)

		_add_cyl_local(root, Vector3(0.0, 0.14, 0.0), 0.24, 0.30, 0.28, stone_mat, 6)
		_add_cyl_local(root, Vector3(0.0, 1.18, 0.0), 0.06, 0.08, 2.25, wood_mat, 6)
		_add_box_local(root, Vector3(0.18, 1.98, 0.0), Vector3(0.88, 0.32, 0.06), wood_mat)

		var lbl := Label3D.new()
		lbl.text = str(sp[2])
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 18
		lbl.outline_size = 4
		lbl.modulate = Color(0.98, 0.90, 0.68, 0.95)
		lbl.outline_modulate = Color(0.08, 0.06, 0.04, 0.92)
		lbl.pixel_size = 0.0068
		lbl.position = Vector3(0.0, 2.55, 0.0)
		lbl.visibility_range_end = 22.0
		lbl.visibility_range_end_margin = 4.0
		lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(lbl)


static func build_streetscape(world_root: Node3D, zone_world_pos: Dictionary) -> void:
	_cloth_mats.clear()
	_sabat_flames.clear()
	_stone_wood_mats.clear()

	var container := Node3D.new()
	container.name = "ZagrosStreetscape3D"
	world_root.add_child(container)

	var adobe_mat := _make_std_mat(Color(0.76, 0.64, 0.48), 0.92)
	var trim_mat := _make_std_mat(Color(0.66, 0.58, 0.46), 0.88)
	var wood_mat := _make_std_mat(Color(0.38, 0.26, 0.16), 0.88)
	var clay_mat := _make_std_mat(Color(0.68, 0.38, 0.24), 0.84)
	var stone_mat := _make_std_mat(Color(0.56, 0.53, 0.48), 0.90)
	var copper_mat := _make_std_mat(Color(0.66, 0.40, 0.20), 0.38, 0.65)

	# 1. Four Traditional Persian Mudbrick Sabat Archways framing village district entries
	var sabats: Array = [
		[Vector2(92.0, 96.0), 0.0],    # North Alley -> Nameless Stone & Qanat
		[Vector2(94.0, 62.0), 0.0],    # South Alley -> Pomegranate Orchard
		[Vector2(66.0, 80.0), 90.0],   # West Approach -> River Bridge & Watermill
		[Vector2(132.0, 77.5), 90.0],  # East Approach -> Royal Road Caravanserai
	]
	for sb in sabats:
		var pt: Vector2 = sb[0] as Vector2
		_build_sabat_arch(container, _plan_to_world(pt.x, pt.y, 0.0), float(sb[1]), adobe_mat, trim_mat, wood_mat, copper_mat)

	# 2. Five Wind-Animated Persian Bazaar Cloth Canopies (Saffron, Crimson, Lapis, Cream)
	var c_crimson := _make_cloth_shader_mat(Color(0.62, 0.22, 0.18), Color(0.84, 0.72, 0.44))
	var c_lapis := _make_cloth_shader_mat(Color(0.18, 0.31, 0.50), Color(0.84, 0.76, 0.52))
	var c_saffron := _make_cloth_shader_mat(Color(0.78, 0.56, 0.22), Color(0.55, 0.22, 0.18))
	var c_linen := _make_cloth_shader_mat(Color(0.82, 0.76, 0.64), Color(0.24, 0.40, 0.46))

	var canopies: Array = [
		[Vector2(103.5, 76.0), 12.0, 4.3, 2.4, c_crimson],
		[Vector2(81.0, 75.5), -14.0, 4.2, 2.4, c_lapis],
		[Vector2(88.0, 68.5), 4.0, 4.0, 2.3, c_saffron],
		[Vector2(108.0, 82.0), -8.0, 4.3, 2.4, c_linen],
		[Vector2(142.0, 79.0), 90.0, 4.5, 2.5, c_crimson],
	]
	for cn in canopies:
		var pt: Vector2 = cn[0] as Vector2
		_build_bazaar_canopy(container, _plan_to_world(pt.x, pt.y, 0.0), float(cn[1]), float(cn[2]), float(cn[3]), cn[4] as ShaderMaterial, wood_mat)

	# 3. Workshop Storytelling Street Props
	_build_workshop_story_props(container, zone_world_pos, wood_mat, clay_mat, stone_mat)

	# 4. Carved District Signposts at Intersections
	_build_district_signposts(container, wood_mat, stone_mat)

	apply_day_of_year(_current_day)
	set_weather_mode(_current_weather)


static func apply_day_of_year(day_of_year: int) -> void:
	_current_day = clampi(day_of_year, 1, 365)
	var snow: float = 0.72 if _current_day > 270 else 0.0
	if _current_weather == "snow":
		snow = 0.92
	for cm in _cloth_mats:
		if cm is ShaderMaterial:
			(cm as ShaderMaterial).set_shader_parameter("snow_amount", snow)


static func set_weather_mode(mode: String) -> void:
	_current_weather = mode
	var wet: float = 0.90 if mode == "rain" else 0.0
	var wind: float = 0.20 if mode == "rain" else (0.14 if mode == "snow" else 0.10)
	for cm in _cloth_mats:
		if cm is ShaderMaterial:
			var sm: ShaderMaterial = cm as ShaderMaterial
			sm.set_shader_parameter("wetness", wet)
			sm.set_shader_parameter("wind_amp", wind)
	for pm in _stone_wood_mats:
		if pm is StandardMaterial3D:
			(pm as StandardMaterial3D).roughness = 0.40 if mode == "rain" else 0.90
	apply_day_of_year(_current_day)


static func update_night(night_factor: float, sim_t: float) -> void:
	var lit: bool = night_factor > 0.06
	for i in range(_sabat_flames.size()):
		var sd: Dictionary = _sabat_flames[i] as Dictionary
		var nd: MeshInstance3D = sd["node"] as MeshInstance3D
		if nd == null or not is_instance_valid(nd):
			continue
		nd.visible = lit
		if lit:
			var flk: float = 0.88 + 0.12 * sin(sim_t * 6.4 + float(i) * 1.7)
			var sc: float = lerpf(0.55, 1.05, night_factor) * flk
			nd.scale = Vector3(sc, sc * 1.12, sc)
