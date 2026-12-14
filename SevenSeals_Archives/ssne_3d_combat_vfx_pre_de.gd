class_name SSNE3DCombatVFX
extends RefCounted
const ART_BIBLE = preload("res://scripts/world/ssne_art_bible.gd")
## Seven Seals — Master Visual Reset: Combat Feedback & Seven Seals Visual Language Engine
## - Distinct restrained visual identities for all 7 Seals (Memory, Oath, Fire, Blood, Wisdom, Shadow, Fate)
## - Readable combat feedback: Hit Burst, Parry Steel Flash, Dodge Afterimage, Status Effect Pulses
##   (Bleeding, Poison, Burning, Stagger, Armor Break), Floating Damage & Loot Beams.
## - Mobile-safe gl_compatibility (OpenGL ES 3.0) with controlled particle counts.


static func spawn_hit_burst(parent: Node3D, pos: Vector3, color: Color = Color(0.94, 0.18, 0.14, 1.0), light_energy: float = 2.6) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fx := Node3D.new()
	fx.position = pos
	parent.add_child(fx)

	var flash := OmniLight3D.new()
	flash.light_color = color
	flash.light_energy = light_energy
	flash.omni_range = 6.0
	flash.omni_attenuation = 1.65
	flash.shadow_enabled = false
	fx.add_child(flash)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "light_energy", 0.0, 0.20)

	var smat := StandardMaterial3D.new()
	smat.albedo_color = color
	smat.emission_enabled = true
	smat.emission = color
	smat.emission_energy_multiplier = 3.0
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for _i in range(6):
		var sp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz: float = rng.randf_range(0.07, 0.14)
		bm.size = Vector3(sz, sz, sz)
		sp.mesh = bm
		sp.material_override = smat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(sp)
		var dir := Vector3(rng.randf_range(-1.3, 1.3), rng.randf_range(0.5, 1.8), rng.randf_range(-1.3, 1.3))
		tw.tween_property(sp, "position", dir, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(sp, "scale", Vector3(0.02, 0.02, 0.02), 0.24)

	tw.chain().tween_callback(fx.queue_free)


static func spawn_parry_flash(parent: Node3D, pos: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var col: Color = ART_BIBLE.STATUS_COLORS.get("parry", Color(0.96, 0.92, 0.72)) as Color
	spawn_hit_burst(parent, pos, col, 3.4)
	spawn_floating_damage(parent, pos + Vector3(0.0, 0.35, 0.0), "دفاع کامل!", col, true)


static func spawn_dodge_afterimage(parent: Node3D, pos: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var col: Color = ART_BIBLE.STATUS_COLORS.get("dodge", Color(0.56, 0.78, 0.86)) as Color
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.45
	tm.outer_radius = 0.68
	tm.rings = 14
	tm.ring_segments = 6
	ring.mesh = tm
	ring.position = Vector3(pos.x, pos.y + 0.10, pos.z)
	ring.scale = Vector3(0.7, 0.12, 0.7)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(col.r, col.g, col.b, 0.65)
	rmat.emission_enabled = true
	rmat.emission = col
	rmat.emission_energy_multiplier = 1.8
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ring)

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(1.55, 0.08, 1.55), 0.26).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.26)
	tw.chain().tween_callback(ring.queue_free)


static func spawn_status_pulse(parent: Node3D, pos: Vector3, status_key: String, label_fa: String = "") -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var col: Color = ART_BIBLE.STATUS_COLORS.get(status_key, ART_BIBLE.COL_DAMAGE_DANGER) as Color
	spawn_hit_burst(parent, pos + Vector3(0.0, 0.9, 0.0), col, 1.8)
	if not label_fa.is_empty():
		spawn_floating_damage(parent, pos, label_fa, col, false)


static func spawn_floating_damage(parent: Node3D, pos: Vector3, text: String, color: Color = Color(1.0, 0.88, 0.46), is_crit: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos + Vector3(0.0, 1.85, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 40 if is_crit else 28
	lbl.outline_size = 8
	lbl.modulate = color
	lbl.outline_modulate = Color(0.03, 0.02, 0.03, 1.0)
	lbl.pixel_size = 0.0092 if is_crit else 0.0078
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + (1.35 if is_crit else 1.05), 0.68).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.68).set_delay(0.18)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.68).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)


# Backward-compatible entry point (defaults to Fire Seal)
static func spawn_seal_shockwave(parent: Node3D, pos: Vector3, radius: float = 5.2) -> void:
	spawn_seal_effect(parent, pos, "fire", radius)


# Distinct Ancient Visual Language for each of the Seven Seals (Memory, Oath, Fire, Blood, Wisdom, Shadow, Fate)
static func spawn_seal_effect(parent: Node3D, pos: Vector3, seal_key: String = "fire", radius: float = 5.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var spec: Dictionary = ART_BIBLE.get_seal_spec(seal_key)
	var p_col: Color = spec.get("primary", Color(0.98, 0.44, 0.12, 0.92)) as Color
	var s_col: Color = spec.get("secondary", Color(1.0, 0.82, 0.34, 0.85)) as Color
	var dur: float = float(spec.get("duration", 0.50))
	var p_style: String = str(spec.get("particle_style", "spiraling_embers"))

	var fx := Node3D.new()
	fx.position = Vector3(pos.x, pos.y + 0.12, pos.z)
	parent.add_child(fx)

	# 1. Primary Inscribed Ground Ring (Octagonal for Oath/Shadow, Smooth Concentric for Memory/Wisdom/Fire)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.80
	tm.outer_radius = 1.02
	tm.rings = 8 if (seal_key == "oath" or seal_key == "shadow") else 18
	tm.ring_segments = 8
	ring.mesh = tm
	ring.scale = Vector3(0.35, 0.14, 0.35)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = p_col
	rmat.emission_enabled = true
	rmat.emission = Color(p_col.r, p_col.g, p_col.b)
	rmat.emission_energy_multiplier = 3.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring)

	# 2. Secondary Counter-Pulse Ring (restrained ancient geometry)
	var ring2 := MeshInstance3D.new()
	ring2.mesh = tm
	ring2.scale = Vector3(0.20, 0.12, 0.20)
	var r2mat := StandardMaterial3D.new()
	r2mat.albedo_color = s_col
	r2mat.emission_enabled = true
	r2mat.emission = Color(s_col.r, s_col.g, s_col.b)
	r2mat.emission_energy_multiplier = 2.4
	r2mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r2mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring2.material_override = r2mat
	ring2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring2)

	# 3. Dynamic Controlled Light Flash
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.5, 0.0)
	light.light_color = Color(p_col.r, p_col.g, p_col.b)
	light.light_energy = 4.2
	light.omni_range = 12.5
	light.omni_attenuation = 1.45
	light.shadow_enabled = false
	fx.add_child(light)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 0.08, radius), dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(rmat, "albedo_color:a", 0.0, dur)
	tw.tween_property(ring2, "scale", Vector3(radius * 0.68, 0.08, radius * 0.68), dur * 0.92).set_ease(Tween.EASE_OUT)
	tw.tween_property(r2mat, "albedo_color:a", 0.0, dur * 0.92)
	tw.tween_property(light, "light_energy", 0.0, dur)

	# 4. Motif-Specific Restrained Particles (8 crisp pixel shards)
	var emat := StandardMaterial3D.new()
	emat.albedo_color = s_col
	emat.emission_enabled = true
	emat.emission = Color(s_col.r, s_col.g, s_col.b)
	emat.emission_energy_multiplier = 3.2
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(8):
		var ang: float = (float(i) / 8.0) * TAU
		var em := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.28 if p_style == "locking_pillars" else 0.12, 0.11)
		em.mesh = bm
		em.material_override = emat
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(em)

		var start_p := Vector3.ZERO
		var end_p := Vector3(cos(ang) * radius * 0.78, 1.45, sin(ang) * radius * 0.78)
		if p_style == "inward_crimson_wisps" or p_style == "converging_threads":
			start_p = Vector3(cos(ang) * radius * 0.70, 0.4, sin(ang) * radius * 0.70)
			end_p = Vector3(0.0, 1.8, 0.0)
		elif p_style == "locking_pillars":
			start_p = Vector3(cos(ang) * radius * 0.55, 0.1, sin(ang) * radius * 0.55)
			end_p = Vector3(cos(ang) * radius * 0.55, 2.2, sin(ang) * radius * 0.55)
		elif p_style == "ground_smoke_tendrils":
			end_p = Vector3(cos(ang) * radius * 0.85, 0.35, sin(ang) * radius * 0.85)
		em.position = start_p
		tw.tween_property(em, "position", end_p, dur).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(em, "scale", Vector3(0.02, 0.02, 0.02), dur)

	tw.chain().tween_callback(fx.queue_free)


static func spawn_loot_drop(parent: Node3D, pos: Vector3, siglos: int = 0, _xp: int = 0, is_rare: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	spawn_loot_beam(parent, pos, is_rare)
	if siglos > 0:
		spawn_floating_damage(parent, pos + Vector3(0.0, 0.35, 0.0), "+%d سکه" % siglos, ART_BIBLE.COL_LANDMARK, false)


static func spawn_loot_beam(parent: Node3D, pos: Vector3, is_rare: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var col: Color = ART_BIBLE.COL_RARE_DISCOVERY if is_rare else ART_BIBLE.COL_LANDMARK
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.22
	cm.height = 4.2
	cm.radial_segments = 8
	beam.mesh = cm
	beam.position = Vector3(pos.x, pos.y + 2.1, pos.z)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(col.r, col.g, col.b, 0.52)
	bmat.emission_enabled = true
	bmat.emission = col
	bmat.emission_energy_multiplier = 2.6
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = bmat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(beam)

	var tw := beam.create_tween()
	tw.set_parallel(true)
	tw.tween_property(beam, "scale", Vector3(0.3, 1.15, 0.3), 1.4).set_delay(0.8)
	tw.tween_property(bmat, "albedo_color:a", 0.0, 1.4).set_delay(0.8)
	tw.chain().tween_callback(beam.queue_free)
