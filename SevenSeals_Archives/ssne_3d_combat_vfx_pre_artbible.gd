class_name SSNE3DCombatVFX
extends RefCounted
## Seven Seals — Phase 3: 3D Diablo Combat VFX, Dynamic Light Flashes, Floating Damage & Loot Beams
## Mobile-safe gl_compatibility (OpenGL ES 3.0) procedural 3D VFX with zero external shader compilation stalls.


static func spawn_hit_burst(parent: Node3D, pos: Vector3, color: Color = Color(1.0, 0.45, 0.16), light_energy: float = 3.2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fx := Node3D.new()
	fx.position = pos
	parent.add_child(fx)

	# Dynamic Combat Flash OmniLight3D
	var flash := OmniLight3D.new()
	flash.light_color = color
	flash.light_energy = light_energy
	flash.omni_range = 6.5
	flash.omni_attenuation = 1.6
	flash.shadow_enabled = false
	fx.add_child(flash)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(flash, "light_energy", 0.0, 0.22)

	# 7 crisp 3D pixel-art spark cubes bursting outward
	var smat := StandardMaterial3D.new()
	smat.albedo_color = color
	smat.emission_enabled = true
	smat.emission = color
	smat.emission_energy_multiplier = 3.6
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for _i in range(7):
		var sp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz: float = rng.randf_range(0.08, 0.16)
		bm.size = Vector3(sz, sz, sz)
		sp.mesh = bm
		sp.material_override = smat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(sp)
		var dir := Vector3(rng.randf_range(-1.4, 1.4), rng.randf_range(0.6, 2.0), rng.randf_range(-1.4, 1.4))
		tw.tween_property(sp, "position", dir, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(sp, "scale", Vector3(0.02, 0.02, 0.02), 0.26)

	tw.chain().tween_callback(fx.queue_free)


static func spawn_floating_damage(parent: Node3D, pos: Vector3, text: String, color: Color = Color(1.0, 0.88, 0.42), is_crit: bool = false) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.position = pos + Vector3(0.0, 1.85, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 42 if is_crit else 30
	lbl.outline_size = 8
	lbl.modulate = color
	lbl.outline_modulate = Color(0.03, 0.02, 0.03, 1.0)
	lbl.pixel_size = 0.0095 if is_crit else 0.0080
	parent.add_child(lbl)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + (1.45 if is_crit else 1.10), 0.72).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.72).set_delay(0.20)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.72).set_delay(0.20)
	tw.chain().tween_callback(lbl.queue_free)


static func spawn_seal_shockwave(parent: Node3D, pos: Vector3, radius: float = 5.2) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var fx := Node3D.new()
	fx.position = Vector3(pos.x, pos.y + 0.12, pos.z)
	parent.add_child(fx)

	# 1. Expanding Ancient Seal Ring (TorusMesh)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.76
	tm.outer_radius = 1.02
	tm.rings = 18
	tm.ring_segments = 10
	ring.mesh = tm
	ring.scale = Vector3(0.4, 0.16, 0.4)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.98, 0.74, 0.28, 0.92)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.54, 0.14)
	rmat.emission_energy_multiplier = 4.2
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = rmat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(ring)

	# 2. Inner Lapis-Gold Light Pillar
	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.95
	cm.height = 5.0
	cm.radial_segments = 12
	pillar.mesh = cm
	pillar.position = Vector3(0.0, 2.4, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.32, 0.62, 0.96, 0.58)
	pmat.emission_enabled = true
	pmat.emission = Color(0.42, 0.72, 1.0)
	pmat.emission_energy_multiplier = 3.2
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pillar.material_override = pmat
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.add_child(pillar)

	# 3. High-energy Dynamic Seal OmniLight3D Flash
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 1.6, 0.0)
	light.light_color = Color(1.0, 0.72, 0.32)
	light.light_energy = 5.4
	light.omni_range = 14.0
	light.omni_attenuation = 1.35
	light.shadow_enabled = false
	fx.add_child(light)

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(radius, 0.10, radius), 0.44).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(rmat, "albedo_color:a", 0.0, 0.44)
	tw.tween_property(pillar, "scale", Vector3(2.2, 1.25, 2.2), 0.38).set_ease(Tween.EASE_OUT)
	tw.tween_property(pmat, "albedo_color:a", 0.0, 0.40)
	tw.tween_property(light, "light_energy", 0.0, 0.52)

	# 4. 10 Spiraling Seal Rune Embers
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color(1.0, 0.84, 0.36)
	emat.emission_enabled = true
	emat.emission = Color(1.0, 0.64, 0.18)
	emat.emission_energy_multiplier = 4.0
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(10):
		var ang: float = (float(i) / 10.0) * TAU
		var em := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.14, 0.14)
		em.mesh = bm
		em.material_override = emat
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(em)
		var target := Vector3(cos(ang) * radius * 0.85, 1.6 + (float(i % 3) * 0.6), sin(ang) * radius * 0.85)
		tw.tween_property(em, "position", target, 0.48).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(em, "scale", Vector3(0.02, 0.02, 0.02), 0.48)

	tw.chain().tween_callback(fx.queue_free)


static func spawn_loot_drop(parent: Node3D, pos: Vector3, siglos_amount: int, xp_amount: int) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var loot := Node3D.new()
	loot.position = Vector3(pos.x, pos.y + 0.18, pos.z)
	parent.add_child(loot)

	# Diablo-style vertical golden loot beam
	var beam := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.04
	bm.bottom_radius = 0.22
	bm.height = 3.2
	bm.radial_segments = 10
	beam.mesh = bm
	beam.position = Vector3(0.0, 1.6, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.98, 0.82, 0.34, 0.45)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.76, 0.24)
	bmat.emission_energy_multiplier = 2.6
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.material_override = bmat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	loot.add_child(beam)

	# Spinning 3D Gold Siglos Coin
	var coin := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 0.22
	cm.height = 0.06
	cm.radial_segments = 10
	coin.mesh = cm
	coin.position = Vector3(0.0, 0.42, 0.0)
	coin.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.96, 0.78, 0.28)
	cmat.metallic = 0.75
	cmat.roughness = 0.25
	cmat.emission_enabled = true
	cmat.emission = Color(0.90, 0.62, 0.16)
	cmat.emission_energy_multiplier = 1.4
	coin.material_override = cmat
	loot.add_child(coin)

	var tw := loot.create_tween()
	tw.set_parallel(true)
	tw.tween_property(coin, "rotation_degrees:y", 720.0, 1.35)
	tw.tween_property(coin, "position:y", 0.95, 1.35).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(bmat, "albedo_color:a", 0.0, 0.45).set_delay(0.95)
	tw.chain().tween_callback(func() -> void:
		if SSNEPlayerState != null:
			SSNEPlayerState.add_siglos(siglos_amount)
			SSNEPlayerState.add_xp(xp_amount)
		if SSNEAudio != null:
			SSNEAudio.play_sfx("coin_trade", -5.0)
		if is_instance_valid(parent):
			spawn_floating_damage(parent, pos + Vector3(0.0, 0.4, 0.0), "+%d سکه  +%d XP" % [siglos_amount, xp_amount], Color(0.98, 0.86, 0.36), false)
		if is_instance_valid(loot):
			loot.queue_free()
	)
