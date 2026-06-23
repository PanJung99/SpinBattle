extends Node2D

const SPEED_TEXTURE: Texture2D = preload("res://assets/items/item_speed_pickup_v1.png")
const HEAL_TEXTURE: Texture2D = preload("res://assets/items/item_heal_pickup_v1.png")
const ATTACK_TEXTURE: Texture2D = preload("res://assets/items/item_attack_pickup_v1.png")
const DEFENSE_TEXTURE: Texture2D = preload("res://assets/items/item_defense_pickup_v1.png")

var item_type: String = "speed"
var radius: float = 18.0
var bob_time: float = 0.0


func setup(new_item_type: String, start_position: Vector2) -> void:
	item_type = new_item_type
	position = start_position
	bob_time = randf_range(0.0, TAU)


func _process(delta: float) -> void:
	bob_time += delta * 4.0
	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0 + sin(bob_time) * 0.08
	var color: Color = _get_item_color()
	draw_circle(Vector2.ZERO, radius * pulse + 5.0, Color(color.r, color.g, color.b, 0.12))
	var texture := _get_item_texture()
	var draw_size := radius * 2.65 * pulse
	var rect := Rect2(Vector2.ONE * -draw_size * 0.5, Vector2.ONE * draw_size)
	draw_texture_rect(texture, rect, false)


func _get_item_color() -> Color:
	match item_type:
		"speed":
			return Color(0.2, 0.72, 1.0)
		"heal":
			return Color(0.15, 0.95, 0.38)
		"attack":
			return Color(1.0, 0.28, 0.05)
		"defense":
			return Color(0.22, 0.82, 1.0)
		_:
			return Color.WHITE


func _get_item_texture() -> Texture2D:
	match item_type:
		"speed":
			return SPEED_TEXTURE
		"heal":
			return HEAL_TEXTURE
		"attack":
			return ATTACK_TEXTURE
		"defense":
			return DEFENSE_TEXTURE
		_:
			return SPEED_TEXTURE
