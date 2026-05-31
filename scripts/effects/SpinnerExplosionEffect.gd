extends GPUParticles2D

const EXPLOSION_SHADER: Shader = preload("res://assets/shader/explosion.gdshader")

static var particle_texture: Texture2D = null


func setup(start_position: Vector2, texture: Texture2D, radius: float, spin_speed: float = 0.0) -> void:
	position = start_position
	z_index = 28
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	self.texture = _get_particle_texture()
	var texture_size: Vector2 = texture.get_size()
	var texture_extent: Vector2 = texture_size * 0.5
	var visual_diameter: float = radius * 2.0
	var source_diameter: float = maxf(texture_size.x, texture_size.y)
	var texture_to_world_scale: float = visual_diameter / source_diameter
	scale = Vector2.ONE * texture_to_world_scale
	visibility_rect = Rect2(-texture_extent * 1.8, texture_size * 3.6)
	one_shot = true
	emitting = false
	amount = 1800
	lifetime = 1.28
	explosiveness = 1.0
	randomness = 0.72

	var material := ShaderMaterial.new()
	material.shader = EXPLOSION_SHADER
	material.set_shader_parameter("sprite", texture)
	material.set_shader_parameter("spread", 180.0)
	material.set_shader_parameter("initial_linear_velocity_min", 5.0 / texture_to_world_scale)
	material.set_shader_parameter("initial_linear_velocity_max", 8.0 / texture_to_world_scale)
	material.set_shader_parameter("scale_min", 0.18)
	material.set_shader_parameter("scale_max", 0.42)
	material.set_shader_parameter("lifetime_randomness", 0.34)
	material.set_shader_parameter("damping_min", 0.0 / texture_to_world_scale)
	material.set_shader_parameter("damping_max", 0.0 / texture_to_world_scale)
	material.set_shader_parameter("emission_box_extents", Vector3(texture_extent.x, texture_extent.y, 0.0))
	material.set_shader_parameter("spin_velocity", spin_speed * 18.0 / texture_to_world_scale)
	process_material = material

	emitting = true
	restart()
	get_tree().create_timer(lifetime + 0.16).timeout.connect(queue_free)


static func _get_particle_texture() -> Texture2D:
	if particle_texture != null:
		return particle_texture

	var image := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color.WHITE)
	particle_texture = ImageTexture.create_from_image(image)
	return particle_texture
