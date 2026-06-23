extends Node2D

var amount: float = 0.0
var velocity: Vector2 = Vector2(0, -44)
var lifetime: float = 1.08
var age: float = 0.0
var text_color: Color = Color(1.0, 0.25, 0.18)
var custom_text: String = ""
var font: Font = SystemFont.new()


func setup(damage_amount: float, start_position: Vector2, color: Color) -> void:
	amount = damage_amount
	position = start_position
	text_color = color
	rotation = randf_range(-0.08, 0.08)
	scale = Vector2.ONE * clampf(0.95 + damage_amount * 0.035, 0.95, 1.45)


func _process(delta: float) -> void:
	age += delta
	position += velocity * delta
	velocity.y -= 18.0 * delta
	if age >= lifetime:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var alpha: float = 1.0 - clampf(age / lifetime, 0.0, 1.0)
	var damage_text: String = custom_text if not custom_text.is_empty() else "-%d" % maxi(1, int(round(amount)))
	var font_size: int = 30
	var text_size: Vector2 = font.get_string_size(damage_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var draw_pos: Vector2 = -text_size * 0.5
	var outline_color: Color = Color(0.0, 0.0, 0.0, alpha * 0.82)
	var final_color: Color = text_color
	final_color.a = alpha

	var outline_offsets: Array[Vector2] = [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]
	for offset: Vector2 in outline_offsets:
		draw_string(font, draw_pos + offset, damage_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, outline_color)
	draw_string(font, draw_pos, damage_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, final_color)
