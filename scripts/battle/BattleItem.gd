extends Node2D

var item_type: String = "speed"
var radius: float = 24.0
var bob_time: float = 0.0
var draw_font: Font = SystemFont.new()


func setup(new_item_type: String, start_position: Vector2) -> void:
	item_type = new_item_type
	position = start_position
	bob_time = randf_range(0.0, TAU)


func _process(delta: float) -> void:
	bob_time += delta * 4.0
	rotation += delta * 1.6
	queue_redraw()


func _draw() -> void:
	var pulse: float = 1.0 + sin(bob_time) * 0.08
	var color: Color = _get_item_color()
	draw_circle(Vector2.ZERO, radius * pulse + 7.0, Color(color.r, color.g, color.b, 0.18))
	draw_circle(Vector2.ZERO, radius * pulse, color)
	draw_arc(Vector2.ZERO, radius * pulse, 0.0, TAU, 48, Color.WHITE, 3.0)

	var label: String = "S" if item_type == "speed" else "+"
	var font_size: int = 28
	var text_size: Vector2 = draw_font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	draw_string(draw_font, -text_size * 0.5 + Vector2(0, 9), label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color.WHITE)


func _get_item_color() -> Color:
	match item_type:
		"speed":
			return Color(0.2, 0.72, 1.0)
		"heal":
			return Color(0.15, 0.95, 0.38)
		_:
			return Color.WHITE
