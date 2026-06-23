extends Node2D

const ARC_STORM_SPARK_TEXTURES: Array[Texture2D] = [
	preload("res://assets/effects/spark_01.png"),
	preload("res://assets/effects/spark_02.png"),
	preload("res://assets/effects/spark_03.png"),
	preload("res://assets/effects/spark_04.png"),
]

const LIFETIME: float = 0.7
const SPARK_COUNT_MIN: int = 12
const SPARK_COUNT_MAX: int = 18
const SPARK_SPAWN_WINDOW_RATIO: float = 0.32
const SPARK_LIFETIME_MIN_RATIO: float = 0.18
const SPARK_LIFETIME_MAX_RATIO: float = 0.28
const SPARK_POSITION_RADIUS_RATIO: float = 0.75
const SPARK_DIAMETER_MIN_RATIO: float = 0.42
const SPARK_DIAMETER_MAX_RATIO: float = 0.68

var radius: float = 96.0
var lifetime: float = LIFETIME
var _elapsed: float = 0.0
var _spark_textures: Array[Texture2D] = []
var _spark_material: CanvasItemMaterial = null


func setup(world_position: Vector2, effect_radius: float) -> void:
	position = world_position
	configure(effect_radius, ARC_STORM_SPARK_TEXTURES)


func configure(effect_radius: float, textures: Array[Texture2D]) -> void:
	radius = maxf(effect_radius, 1.0)
	_spark_textures = textures


func _ready() -> void:
	z_index = 105
	_spark_material = CanvasItemMaterial.new()
	_spark_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_create_sparks()


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _elapsed >= lifetime:
		queue_free()


func _draw() -> void:
	pass


func _create_sparks() -> void:
	if _spark_textures.is_empty():
		return
	var spark_count: int = randi_range(SPARK_COUNT_MIN, SPARK_COUNT_MAX)
	for i: int in range(spark_count):
		var texture: Texture2D = _spark_textures.pick_random()
		if texture == null:
			continue
		var spark := Sprite2D.new()
		spark.name = "ArcStormSpark"
		spark.texture = texture
		spark.centered = true
		spark.visible = false
		spark.position = _get_random_spark_position()
		spark.rotation = randf() * TAU
		spark.modulate = Color(0.62, 0.95, 0.92, 0.0)
		spark.material = _spark_material
		var texture_size: float = maxf(maxf(texture.get_width(), texture.get_height()), 1.0)
		var diameter: float = radius * randf_range(SPARK_DIAMETER_MIN_RATIO, SPARK_DIAMETER_MAX_RATIO)
		var base_scale: Vector2 = Vector2.ONE * (diameter / texture_size)
		spark.scale = base_scale
		add_child(spark)

		var delay: float = randf_range(0.0, lifetime * SPARK_SPAWN_WINDOW_RATIO)
		var spark_lifetime: float = randf_range(lifetime * SPARK_LIFETIME_MIN_RATIO, lifetime * SPARK_LIFETIME_MAX_RATIO)
		var peak_alpha: float = randf_range(0.5, 0.78)
		var alpha_tween := create_tween()
		alpha_tween.tween_interval(delay)
		alpha_tween.tween_callback(func() -> void:
			if is_instance_valid(spark):
				spark.visible = true
		)
		alpha_tween.tween_property(spark, "modulate:a", peak_alpha, spark_lifetime * 0.28)
		alpha_tween.tween_property(spark, "modulate:a", 0.0, spark_lifetime * 0.72).set_ease(Tween.EASE_IN)

		var scale_tween := create_tween()
		scale_tween.tween_interval(delay)
		scale_tween.tween_property(spark, "scale", base_scale * randf_range(1.12, 1.28), spark_lifetime)


func _get_random_spark_position() -> Vector2:
	var angle: float = randf() * TAU
	var distance: float = radius * SPARK_POSITION_RADIUS_RATIO * sqrt(randf())
	return Vector2.RIGHT.rotated(angle) * distance
