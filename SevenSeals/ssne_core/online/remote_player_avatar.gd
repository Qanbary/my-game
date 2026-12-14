class_name SSNERemotePlayerAvatar
extends Node2D
## Lightweight nearest-neighbor pixel-art avatar for other players in the same Book I zone.

var char_id: String = ""
var target_pos: Vector2 = Vector2.ZERO
var _sprite: Sprite2D = null
var _name_lbl: Label = null


func setup(player_data: Dictionary) -> void:
	char_id = str(player_data.get("char_id", ""))
	var p_name := str(player_data.get("name", "مسافر"))
	var p_lvl := int(player_data.get("level", 1))
	target_pos = Vector2(float(player_data.get("x", 960.0)), float(player_data.get("y", 860.0)))
	global_position = target_pos
	z_index = 2

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex_path := "res://assets/characters/chr_wanderer_ast_b1_004.png"
	if not ResourceLoader.exists(tex_path):
		tex_path = "res://assets/characters/player_traveler_b1.png"
	if ResourceLoader.exists(tex_path):
		_sprite.texture = load(tex_path)
	_sprite.scale = Vector2(0.58, 0.58)
	_sprite.modulate = Color(0.88, 0.96, 1.0, 1.0)
	add_child(_sprite)

	_name_lbl = Label.new()
	_name_lbl.text = "%s (سطح %d)" % [p_name, p_lvl]
	_name_lbl.position = Vector2(-68, -62)
	_name_lbl.size = Vector2(136, 22)
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0, 1.0))
	_name_lbl.add_theme_font_size_override("font_size", 12)
	add_child(_name_lbl)


func set_remote_target(pos: Vector2, facing: String) -> void:
	target_pos = pos
	if _sprite != null:
		if facing == "left":
			_sprite.flip_h = true
		elif facing == "right":
			_sprite.flip_h = false


func _process(delta: float) -> void:
	global_position = global_position.lerp(target_pos, clampf(delta * 10.0, 0.0, 1.0))
