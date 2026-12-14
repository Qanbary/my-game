class_name SSNE3DPlayer
extends CharacterBody3D
## Seven Seals — True 3D Diablo-Isometric Pixel-Art Player Controller (CharacterBody3D)
## - Moves along the isometric 3D camera plane via touch SSNEVirtualJoystick or keyboard WASD/Arrows
## - Shaded Sprite3D (TEXTURE_FILTER_NEAREST) that receives real 3D lighting & casts real 3D shadows
## - Warm flickering OmniLight3D lantern aura illuminating nearby 3D walls, columns & flagstones
## - Integrated with SSNEPlayerState & 3D interaction proximity detection

signal nearby_interactable_changed(action_key: String, display_label: String)
signal combat_feedback(message: String)

const MOVE_SPEED: float = 7.4
const DODGE_SPEED: float = 15.5
const GRAVITY: float = 24.0
const CAMERA_YAW_DEG: float = 32.0

var joystick_input: Vector2 = Vector2.ZERO
var facing_right: bool = true
var interactables: Array = [] # Array of Dicts: {key, label, pos: Vector3, radius: float}
var active_interact_key: String = ""
var active_interact_label: String = ""

var _sprite: Sprite3D = null
var _lantern: OmniLight3D = null
var _slash_mesh: MeshInstance3D = null
var _walk_t: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.ZERO
var _attack_cd: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	add_to_group("player")
	_build_visual_rig()


func _build_visual_rig() -> void:
	# 1. 3D Capsule Collision
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.55
	col.shape = cap
	col.position = Vector3(0.0, 0.80, 0.0)
	add_child(col)

	# 2. Shaded 3D Pixel-Art Character Sprite (casts real 3D shadows & receives real firelight!)
	_sprite = Sprite3D.new()
	_sprite.name = "HeroSprite3D"
	if ResourceLoader.exists("res://assets/characters/chr_player_base_ast_b1_022.png"):
		_sprite.texture = load("res://assets/characters/chr_player_base_ast_b1_022.png") as Texture2D
	_sprite.pixel_size = 0.0185
	_sprite.centered = true
	_sprite.position = Vector3(0.0, 1.10, 0.0)
	_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_sprite.shaded = true
	_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(_sprite)

	# 3. Warm Diablo Lantern OmniLight3D (illuminates dark stone & architecture around hero)
	_lantern = OmniLight3D.new()
	_lantern.name = "HeroLanternLight"
	_lantern.position = Vector3(0.0, 1.85, 0.4)
	_lantern.light_color = Color(1.0, 0.72, 0.36)
	_lantern.light_energy = 1.65
	_lantern.omni_range = 10.5
	_lantern.omni_attenuation = 1.45
	_lantern.shadow_enabled = false # DirectionalLight3D handles global shadows for 60 FPS on mobile
	add_child(_lantern)

	# 4. Crisp 3D Slash Arc Feedback Mesh (briefly visible during melee attack)
	_slash_mesh = MeshInstance3D.new()
	var sm := TorusMesh.new()
	sm.inner_radius = 0.85
	sm.outer_radius = 1.18
	_slash_mesh.mesh = sm
	_slash_mesh.scale = Vector3(1.0, 0.15, 1.0)
	_slash_mesh.position = Vector3(0.0, 0.95, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.78, 0.34, 0.82)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.62, 0.18)
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_slash_mesh.material_override = mat
	_slash_mesh.visible = false
	add_child(_slash_mesh)


func set_joystick_input(raw_dir: Vector2, _snapped: Vector2, strength: float) -> void:
	joystick_input = raw_dir * strength


func trigger_attack() -> void:
	if _attack_cd > 0.0:
		return
	_attack_cd = 0.34
	if SSNEAudio != null:
		SSNEAudio.play_sfx("melee_slash", -4.0)
	if _slash_mesh != null:
		_slash_mesh.visible = true
		_slash_mesh.rotation.y = 0.0 if facing_right else PI
		var tw := create_tween()
		tw.tween_property(_slash_mesh, "rotation:y", _slash_mesh.rotation.y + 2.4, 0.16)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_slash_mesh):
				_slash_mesh.visible = false
		)
	combat_feedback.emit("ضربه شمشیر هخامنشی!")


func trigger_dodge() -> void:
	if _dodge_timer > 0.0:
		return
	_dodge_timer = 0.22
	var dir_2d: Vector2 = _get_combined_input()
	if dir_2d.length() < 0.1:
		dir_2d = Vector2(1.0 if facing_right else -1.0, 0.0)
	_dodge_dir = _screen_dir_to_world_3d(dir_2d.normalized())
	combat_feedback.emit("جاخالی سریع!")


func _get_combined_input() -> Vector2:
	var kb := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
	)
	if joystick_input.length() > 0.05:
		return joystick_input
	return kb.limit_length(1.0)


func _screen_dir_to_world_3d(screen_dir: Vector2) -> Vector3:
	# Rotate 2D screen input by camera yaw so UP always moves up-screen in isometric 3D
	var yaw_rad: float = deg_to_rad(CAMERA_YAW_DEG)
	var right := Vector3(cos(yaw_rad), 0.0, -sin(yaw_rad))
	var forward := Vector3(sin(yaw_rad), 0.0, cos(yaw_rad))
	return (right * screen_dir.x + forward * screen_dir.y).normalized()


func _physics_process(delta: float) -> void:
	_t += delta
	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)

	# Flicker player lantern organically
	if _lantern != null:
		_lantern.light_energy = 1.62 + 0.14 * sin(_t * 7.8) + 0.08 * cos(_t * 14.1)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	if _dodge_timer > 0.0:
		_dodge_timer = maxf(0.0, _dodge_timer - delta)
		velocity.x = _dodge_dir.x * DODGE_SPEED
		velocity.z = _dodge_dir.z * DODGE_SPEED
	else:
		var inp: Vector2 = _get_combined_input()
		if inp.length() > 0.05:
			var move_vec: Vector3 = _screen_dir_to_world_3d(inp)
			velocity.x = move_vec.x * MOVE_SPEED * inp.length()
			velocity.z = move_vec.z * MOVE_SPEED * inp.length()
			if absf(inp.x) > 0.1:
				facing_right = inp.x > 0.0
			_walk_t += delta * 11.0
		else:
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)
			_walk_t = 0.0

	move_and_slide()

	# Crisp sprite flip & subtle walk bob
	if _sprite != null:
		_sprite.flip_h = not facing_right
		var bob: float = absf(sin(_walk_t)) * 0.10 if _walk_t > 0.0 else sin(_t * 2.4) * 0.025
		_sprite.position.y = 1.10 + bob

	_check_nearby_interactables()


func _check_nearby_interactables() -> void:
	var best_key: String = ""
	var best_lbl: String = ""
	var best_d: float = 9999.0
	for item in interactables:
		var d: Dictionary = item as Dictionary
		var p: Vector3 = d["pos"] as Vector3
		var rad: float = float(d.get("radius", 3.2))
		var dist: float = Vector2(global_position.x - p.x, global_position.z - p.z).length()
		if dist <= rad and dist < best_d:
			best_d = dist
			best_key = str(d["key"])
			best_lbl = str(d["label"])

	if best_key != active_interact_key:
		active_interact_key = best_key
		active_interact_label = best_lbl
		nearby_interactable_changed.emit(best_key, best_lbl)
