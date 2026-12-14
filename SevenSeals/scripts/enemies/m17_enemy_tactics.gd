class_name SSNEM17EnemyTactics
extends RefCounted

# ==============================================================================
# M17 — SHARED ENEMY COMBAT TACTICS, TELEGRAPHS, STATUS BADGES & 6-STATUS HELPER
# Stateless utility extending existing enemy AI scripts without duplicating systems.
# Godot 4.7.2 strict GDScript compliant.
# ==============================================================================

const STATUS_NAMES_FA := {
	"BLEED": "خونریزی",
	"POISON": "زهر",
	"BURN": "سوختگی",
	"STAGGERED": "تلوتلو",
	"STUN": "گیجی",
	"ARMOR_BREAK": "شکست زره",
	"SLOW": "کُند",
}


static func spawn_telegraph_ring(host: Node2D, world_pos: Vector2, radius: float, duration: float, is_heavy: bool = false) -> Node2D:
	if host == null or not is_instance_valid(host) or host.get_parent() == null:
		return null
	var root := Node2D.new()
	root.global_position = world_pos
	root.z_index = 4

	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	var segs: int = 24
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.68))
	ring.polygon = pts
	ring.color = Color(0.96, 0.30, 0.16, 0.24) if is_heavy else Color(0.95, 0.52, 0.20, 0.20)
	root.add_child(ring)

	var outline := Line2D.new()
	outline.width = 2.6 if is_heavy else 1.8
	outline.default_color = Color(1.0, 0.42, 0.22, 0.85) if is_heavy else Color(1.0, 0.72, 0.30, 0.80)
	for j in range(segs + 1):
		var a2: float = TAU * float(j % segs) / float(segs)
		outline.add_point(Vector2(cos(a2) * radius, sin(a2) * radius * 0.68))
	root.add_child(outline)

	host.get_parent().add_child(root)
	ring.scale = Vector2(0.35, 0.35)
	var tw := root.create_tween()
	tw.tween_property(ring, "scale", Vector2(1.0, 1.0), maxf(0.08, duration))
	tw.parallel().tween_property(ring, "color:a", 0.46 if is_heavy else 0.34, maxf(0.08, duration))
	tw.tween_callback(func() -> void:
		if is_instance_valid(root):
			root.queue_free()
	)
	return root


static func apply_unified_status(
	statuses: Dictionary,
	status_id: String,
	duration: float,
	is_boss: bool = false,
	boss_stun_cd: float = 0.0
) -> Dictionary:
	var applied_dur: float = maxf(0.1, duration)
	var new_boss_stun_cd: float = boss_stun_cd
	var resisted: bool = false

	if is_boss:
		match status_id:
			"STUN":
				if boss_stun_cd > 0.0:
					return {"applied": false, "resisted": true, "boss_stun_cd": boss_stun_cd, "duration": 0.0}
				applied_dur *= 0.45
				new_boss_stun_cd = 6.0
			"STAGGERED":
				applied_dur *= 0.55
			"SLOW":
				applied_dur *= 0.65
			"ARMOR_BREAK":
				applied_dur *= 0.75
			"POISON":
				applied_dur *= 0.80
			_:
				applied_dur *= 0.85

	var prev: float = float(statuses.get(status_id, 0.0))
	statuses[status_id] = maxf(prev, applied_dur)
	return {
		"applied": true,
		"resisted": resisted,
		"boss_stun_cd": new_boss_stun_cd,
		"duration": float(statuses[status_id]),
	}


static func tick_unified_statuses(statuses: Dictionary, dot_accum: float, delta: float) -> Dictionary:
	var expired: Array[String] = []
	for k in statuses.keys():
		var ks: String = str(k)
		var rem: float = float(statuses[k]) - delta
		if rem <= 0.0:
			expired.append(ks)
		else:
			statuses[k] = rem
	for ek in expired:
		statuses.erase(ek)

	var dot_dmg: int = 0
	var next_accum: float = dot_accum + delta
	if next_accum >= 1.0:
		next_accum = 0.0
		if statuses.has("BLEED"):
			dot_dmg += 6
		if statuses.has("BURN"):
			dot_dmg += 8
		if statuses.has("POISON"):
			dot_dmg += 5

	var dmg_taken_mult: float = 1.30 if statuses.has("ARMOR_BREAK") else 1.0
	var outgoing_mult: float = 0.85 if statuses.has("POISON") else 1.0
	var move_mult: float = 0.52 if statuses.has("SLOW") else 1.0

	return {
		"dot_accum": next_accum,
		"dot_damage": dot_dmg,
		"is_stunned": statuses.has("STUN"),
		"is_staggered": statuses.has("STAGGERED"),
		"is_slowed": statuses.has("SLOW"),
		"damage_taken_mult": dmg_taken_mult,
		"outgoing_damage_mult": outgoing_mult,
		"move_speed_mult": move_mult,
	}


static func get_status_tint(statuses: Dictionary) -> Color:
	if statuses.has("STUN"):
		return Color(1.0, 0.92, 0.52, 1.0)
	if statuses.has("BURN"):
		return Color(1.0, 0.58, 0.30, 1.0)
	if statuses.has("POISON"):
		return Color(0.55, 0.94, 0.52, 1.0)
	if statuses.has("BLEED"):
		return Color(1.0, 0.45, 0.45, 1.0)
	if statuses.has("ARMOR_BREAK"):
		return Color(0.65, 0.85, 1.0, 1.0)
	if statuses.has("SLOW"):
		return Color(0.68, 0.82, 0.96, 1.0)
	return Color(1.0, 1.0, 1.0, 1.0)


static func update_status_badge(host: Node2D, statuses: Dictionary, y_offset: float = -124.0) -> void:
	if host == null or not is_instance_valid(host):
		return
	var lbl: Label = host.get_node_or_null("M17StatusBadge") as Label
	if statuses.is_empty():
		if lbl != null:
			lbl.visible = false
		return
	if lbl == null:
		lbl = Label.new()
		lbl.name = "M17StatusBadge"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.04, 0.95))
		lbl.add_theme_constant_override("outline_size", 3)
		lbl.size = Vector2(156, 18)
		lbl.position = Vector2(-78, y_offset)
		host.add_child(lbl)
	var tags: Array[String] = []
	for k in statuses.keys():
		var ks: String = str(k)
		var fa: String = str(STATUS_NAMES_FA.get(ks, ks))
		tags.append("[%s]" % fa)
		if tags.size() >= 2:
			break
	lbl.text = " ".join(tags)
	lbl.add_theme_color_override("font_color", get_status_tint(statuses))
	lbl.visible = true
