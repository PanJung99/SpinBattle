extends Node2D

const FRAGMENT_SHADER: Shader = preload("res://assets/shader/spinner_fragment.gdshader")
const FLASH_TEXTURE: Texture2D = preload("res://assets/effects/color_burst_1.png")
const IMPACT_TEXTURE: Texture2D = preload("res://assets/effects/impact_1.png")
const FRAGMENT_COUNT := 11
const FLASH_LIFETIME := 0.18
const FLASH_DIAMETER_RADIUS_MULTIPLIER := 3.45
const FLASH_ALPHA := 0.82
const IMPACT_LIFETIME := 0.30
const IMPACT_DIAMETER_RADIUS_MULTIPLIER := 5.67
const IMPACT_ALPHA := 0.72
const TOTAL_LIFETIME := 1.16

var _impact_radius := 36.0
var _impact_color := Color(1.0, 0.32, 0.22, 1.0)
var _impact_time := 0.0
var _flash_sprite: Sprite2D
var _flash_base_scale := Vector2.ONE
var _impact_sprite: Sprite2D
var _impact_base_scale := Vector2.ONE
var _fragments: Array[Dictionary] = []


func setup(start_position: Vector2, texture: Texture2D, radius: float, spin_speed: float = 0.0, accent_color: Color = Color.WHITE, is_player: bool = false) -> void:
	position = start_position
	z_index = 28
	_impact_radius = radius
	_impact_color = accent_color if accent_color != Color.WHITE else Color(1.0, 0.32, 0.22, 1.0)
	_build_flash_sprite(radius)
	_build_impact_sprite(radius)
	_build_texture_fragments(texture, radius, spin_speed, is_player)
	set_process(true)
	get_tree().create_timer(TOTAL_LIFETIME + 0.12).timeout.connect(queue_free)


func _process(delta: float) -> void:
	_impact_time += delta
	_update_flash_sprite()
	_update_impact_sprite()
	_update_fragments()


func _build_flash_sprite(radius: float) -> void:
	_flash_sprite = _make_additive_sprite(FLASH_TEXTURE, 0)
	var target_diameter := radius * FLASH_DIAMETER_RADIUS_MULTIPLIER
	_flash_base_scale = Vector2.ONE * (target_diameter / maxf(FLASH_TEXTURE.get_width(), FLASH_TEXTURE.get_height()))
	_flash_sprite.scale = _flash_base_scale * 0.58
	_flash_sprite.modulate = Color(1.0, 0.95, 0.72, 0.0)


func _build_impact_sprite(radius: float) -> void:
	_impact_sprite = _make_additive_sprite(IMPACT_TEXTURE, 1)
	var target_diameter := radius * IMPACT_DIAMETER_RADIUS_MULTIPLIER
	_impact_base_scale = Vector2.ONE * (target_diameter / maxf(IMPACT_TEXTURE.get_width(), IMPACT_TEXTURE.get_height()))
	_impact_sprite.scale = _impact_base_scale * 0.42
	_impact_sprite.modulate = Color(1.0, 0.96, 0.84, 0.0)


func _make_additive_sprite(texture: Texture2D, sprite_z_index: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	add_child(sprite)
	sprite.texture = texture
	sprite.centered = true
	sprite.z_index = sprite_z_index
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sprite.material = material
	return sprite


func _update_flash_sprite() -> void:
	if not is_instance_valid(_flash_sprite):
		return
	var t: float = clampf(_impact_time / FLASH_LIFETIME, 0.0, 1.0)
	var alpha: float = (1.0 - ease(t, 0.44)) * FLASH_ALPHA
	var tint := Color(1.0, 0.98, 0.88, 1.0).lerp(_impact_color, 0.10)
	tint.a = alpha
	_flash_sprite.modulate = tint
	_flash_sprite.scale = _flash_base_scale * lerpf(0.58, 1.08, ease(t, 0.38))
	_flash_sprite.rotation = _impact_time * 1.1


func _update_impact_sprite() -> void:
	if not is_instance_valid(_impact_sprite):
		return
	var t: float = clampf(_impact_time / IMPACT_LIFETIME, 0.0, 1.0)
	var alpha: float = (1.0 - ease(t, 0.58)) * IMPACT_ALPHA
	var tint := Color(0.78, 0.95, 1.0, 1.0).lerp(_impact_color, 0.08)
	tint.a = alpha
	_impact_sprite.modulate = tint
	_impact_sprite.scale = _impact_base_scale * lerpf(0.42, 1.18, ease(t, 0.36))


func _build_texture_fragments(texture: Texture2D, radius: float, spin_speed: float, is_player: bool) -> void:
	_fragments.clear()
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var texture_size := texture.get_size()
	var source_diameter: float = maxf(texture_size.x, texture_size.y)
	var scale_value: float = radius * 2.0 / source_diameter
	var fragment_count := FRAGMENT_COUNT + (1 if is_player else 0)
	var base_width := TAU / float(fragment_count)
	var spin_bias := clampf(spin_speed * 0.0025, -1.6, 1.6)
	var accumulated_angle := rng.randf_range(-0.18, 0.18)

	for i in fragment_count:
		var sprite := Sprite2D.new()
		add_child(sprite)
		sprite.texture = texture
		sprite.centered = true
		sprite.scale = Vector2.ONE * scale_value
		sprite.z_index = 2
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

		var material := ShaderMaterial.new()
		material.shader = FRAGMENT_SHADER
		var angle_width := base_width * rng.randf_range(0.62, 1.34)
		var angle_center := accumulated_angle + angle_width * 0.5 + rng.randf_range(-0.05, 0.05)
		accumulated_angle += angle_width
		material.set_shader_parameter("angle_center", angle_center)
		material.set_shader_parameter("angle_width", angle_width)
		material.set_shader_parameter("inner_radius", rng.randf_range(0.0, 0.18))
		material.set_shader_parameter("outer_radius", rng.randf_range(0.42, 0.55))
		material.set_shader_parameter("edge_softness", rng.randf_range(0.006, 0.014))
		material.set_shader_parameter("fade", 1.0)
		material.set_shader_parameter("crack_seed", rng.randf_range(0.0, 100.0))
		material.set_shader_parameter("crack_amount", rng.randf_range(0.045, 0.105))
		sprite.material = material

		var direction := Vector2.RIGHT.rotated(angle_center + rng.randf_range(-0.18, 0.18))
		_fragments.append({
			"node": sprite,
			"direction": direction,
			"speed": rng.randf_range(radius * 2.25, radius * 4.1),
			"start_rotation": rng.randf_range(-0.22, 0.22),
			"spin": rng.randf_range(-5.2, 5.2) + spin_bias,
			"fade_delay": rng.randf_range(0.18, 0.34)
		})


func _update_fragments() -> void:
	var t: float = clampf(_impact_time / TOTAL_LIFETIME, 0.0, 1.0)
	var travel_t: float = ease(t, 0.34)
	for fragment: Dictionary in _fragments:
		var sprite := fragment["node"] as Sprite2D
		if not is_instance_valid(sprite):
			continue
		var direction: Vector2 = fragment["direction"]
		var speed: float = float(fragment["speed"])
		sprite.position = direction * speed * travel_t
		sprite.rotation = float(fragment["start_rotation"]) + float(fragment["spin"]) * _impact_time
		var fade_delay: float = float(fragment["fade_delay"])
		var fade_t: float = clampf((_impact_time - fade_delay) / maxf(TOTAL_LIFETIME - fade_delay, 0.001), 0.0, 1.0)
		var alpha := 1.0 - ease(fade_t, 0.62)
		sprite.modulate = Color(1.0, 1.0, 1.0, alpha)
		var material := sprite.material as ShaderMaterial
		if material != null:
			material.set_shader_parameter("fade", alpha)
