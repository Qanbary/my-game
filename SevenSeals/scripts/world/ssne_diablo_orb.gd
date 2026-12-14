class_name SSNEDiabloOrb
extends Control
## Seven Seals — Phase 4: Sculpted Diablo IV Liquid Health / Energy Globe
## Renders a dark-iron & aged-bronze circular orb with animated liquid meniscus,
## inner crimson/gold glow, specular glass highlight, and crisp numeric readout.

var fill_color: Color = Color(0.72, 0.08, 0.10, 1.0)
var fill_glow_color: Color = Color(0.96, 0.24, 0.18, 1.0)
var empty_color: Color = Color(0.06, 0.04, 0.05, 0.94)
var bezel_outer: Color = Color(0.14, 0.12, 0.14, 1.0)
var bezel_bronze: Color = Color(0.68, 0.49, 0.24, 1.0)

var current_val: float = 100.0
var max_val: float = 100.0
var title_text: String = "جان"
var _display_ratio: float = 1.0
var _wave_t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(74, 74)


func set_values(val: float, mval: float) -> void:
	current_val = maxf(0.0, val)
	max_val = maxf(1.0, mval)


func _process(delta: float) -> void:
	_wave_t += delta * 3.2
	var target_ratio: float = clampf(current_val / max_val, 0.0, 1.0)
	_display_ratio = lerpf(_display_ratio, target_ratio, clampf(delta * 8.0, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5 - 2.0
	if r <= 4.0:
		return

	# 1. Outer Dark-Iron Shadow & Bezel
	draw_circle(c + Vector2(0.0, 2.0), r + 2.0, Color(0.0, 0.0, 0.0, 0.55))
	draw_circle(c, r + 1.5, bezel_outer)
	draw_arc(c, r + 0.5, 0.0, TAU, 36, bezel_bronze, 2.2, true)

	# 2. Inner Dark Cavity
	var ir: float = r - 3.5
	draw_circle(c, ir, empty_color)

	# 3. Animated Liquid Fill Clipped Inside Circle
	if _display_ratio > 0.01:
		var fill_y: float = c.y + ir - (2.0 * ir * _display_ratio)
		var pts := PackedVector2Array()
		var steps: int = 24
		# Build polygon across liquid surface with gentle sine wave, then follow bottom arc
		var left_x: float = c.x - ir
		var right_x: float = c.x + ir
		for i in range(steps + 1):
			var frac: float = float(i) / float(steps)
			var px: float = lerpf(left_x, right_x, frac)
			var dx: float = px - c.x
			var max_dy: float = sqrt(maxf(0.0, ir * ir - dx * dx))
			var wave: float = sin(_wave_t + frac * 5.2) * (2.2 if (_display_ratio > 0.08 and _display_ratio < 0.96) else 0.4)
			var py: float = clampf(fill_y + wave, c.y - max_dy, c.y + max_dy)
			pts.append(Vector2(px, py))
		for i in range(steps, -1, -1):
			var frac: float = float(i) / float(steps)
			var px: float = lerpf(left_x, right_x, frac)
			var dx: float = px - c.x
			var max_dy: float = sqrt(maxf(0.0, ir * ir - dx * dx))
			pts.append(Vector2(px, c.y + max_dy))
		if pts.size() >= 3:
			draw_colored_polygon(pts, fill_color)
			# Bright meniscus top rim highlight
			var rim_pts := PackedVector2Array()
			for i in range(steps + 1):
				rim_pts.append(pts[i])
			draw_polyline(rim_pts, fill_glow_color, 2.0, true)

	# 4. Subtle Inner Vignette Ring & Upper-Left Glass Specular Glint
	draw_arc(c, ir - 1.0, 0.0, TAU, 32, Color(0.02, 0.01, 0.02, 0.55), 2.5, true)
	draw_arc(c + Vector2(-ir * 0.14, -ir * 0.14), ir * 0.62, deg_to_rad(205.0), deg_to_rad(268.0), 14, Color(1.0, 0.96, 0.90, 0.32), 2.6, true)

	# 5. Four Bronze Cardinal Rivets on Bezel
	for ang_deg in [0.0, 90.0, 180.0, 270.0]:
		var a: float = deg_to_rad(ang_deg)
		var rp: Vector2 = c + Vector2(cos(a), sin(a)) * (r - 0.5)
		draw_circle(rp, 2.3, bezel_bronze)

	# 6. Crisp Centered Numeric Value + Tiny Title
	var font: Font = ThemeDB.fallback_font
	if font != null:
		var val_str: String = "%d" % int(round(current_val))
		var v_sz: Vector2 = font.get_string_size(val_str, HORIZONTAL_ALIGNMENT_CENTER, -1, 16)
		var v_pos: Vector2 = Vector2(c.x - v_sz.x * 0.5, c.y + 4.0)
		draw_string(font, v_pos + Vector2(1.0, 1.0), val_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.0, 0.0, 0.0, 0.9))
		draw_string(font, v_pos, val_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.98, 0.94, 0.86, 1.0))
		var t_sz: Vector2 = font.get_string_size(title_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
		var t_pos: Vector2 = Vector2(c.x - t_sz.x * 0.5, c.y + 18.0)
		draw_string(font, t_pos + Vector2(1.0, 1.0), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.0, 0.0, 0.0, 0.85))
		draw_string(font, t_pos, title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.92, 0.80, 0.56, 0.95))
