extends CPUParticles2D

const MIN_LIFETIME := 0.18
const MAX_LIFETIME := 0.32
const SPARK_TEXTURE_SIZE := Vector2i(6, 42)

static var spark_texture: Texture2D = null


func setup(collision_position: Vector2, collision_normal: Vector2, strength: float, is_crit: bool) -> void:
	position = collision_position
	z_index = 24
	one_shot = true
	explosiveness = 1.0
	randomness = 0.72
	local_coords = false
	particle_flag_align_y = true
	texture = _get_spark_texture()

	var normal: Vector2 = collision_normal.normalized()
	if normal.length() < 0.001:
		normal = Vector2.RIGHT

	amount = int(lerpf(3.0, 18.0, strength)) + (5 if is_crit else 0)
	lifetime = lerpf(MIN_LIFETIME, MAX_LIFETIME, strength) + (0.06 if is_crit else 0.0)
	preprocess = 0.0
	speed_scale = 1.0

	direction = Vector2(normal.y, -normal.x)
	spread = 82.0
	initial_velocity_min = lerpf(105.0, 320.0, strength)
	initial_velocity_max = lerpf(210.0, 560.0, strength) * (1.16 if is_crit else 1.0)
	gravity = Vector2(0.0, 380.0)
	damping_min = 720.0
	damping_max = 1160.0
	angle_min = -6.0
	angle_max = 6.0
	angular_velocity_min = -10.0
	angular_velocity_max = 10.0
	scale_amount_min = lerpf(0.30, 0.74, strength)
	scale_amount_max = lerpf(0.54, 1.22, strength) * (1.12 if is_crit else 1.0)
	hue_variation_min = -0.045
	hue_variation_max = 0.035
	color = Color(1.0, 0.72, 0.20, 0.96) if not is_crit else Color(0.92, 0.94, 1.0, 0.98)
	color_ramp = _make_color_ramp(is_crit)

	emitting = true
	get_tree().create_timer(lifetime + 0.12).timeout.connect(queue_free)


static func _get_spark_texture() -> Texture2D:
	if spark_texture != null:
		return spark_texture

	var image := Image.create(SPARK_TEXTURE_SIZE.x, SPARK_TEXTURE_SIZE.y, false, Image.FORMAT_RGBA8)
	var center_x: float = float(SPARK_TEXTURE_SIZE.x - 1) * 0.5
	for y in SPARK_TEXTURE_SIZE.y:
		var y_t: float = float(y) / float(SPARK_TEXTURE_SIZE.y - 1)
		var tail: float = pow(1.0 - y_t, 1.85)
		for x in SPARK_TEXTURE_SIZE.x:
			var x_t: float = absf(float(x) - center_x) / center_x
			var core: float = pow(1.0 - clampf(x_t, 0.0, 1.0), 1.7)
			var alpha: float = clampf(core * tail, 0.0, 1.0)
			image.set_pixel(x, y, Color(1.0, 0.88, 0.34, alpha))

	spark_texture = ImageTexture.create_from_image(image)
	return spark_texture


func _make_color_ramp(is_crit: bool) -> Gradient:
	var gradient := Gradient.new()
	gradient.set_offset(0, 0.0)
	gradient.set_color(0, Color(1.0, 0.96, 0.72, 1.0) if not is_crit else Color(0.92, 1.0, 1.0, 1.0))
	gradient.set_offset(1, 1.0)
	gradient.set_color(1, Color(1.0, 0.30, 0.04, 0.0) if not is_crit else Color(0.36, 0.72, 1.0, 0.0))
	return gradient
