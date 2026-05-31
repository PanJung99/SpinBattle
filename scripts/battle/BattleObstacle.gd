extends Node2D

var obstacle_type: String = "pillar"
var radius: float = 34.0


func setup(new_type: String, start_position: Vector2, new_radius: float) -> void:
	obstacle_type = new_type
	position = start_position
	radius = new_radius
	queue_redraw()


func get_bounce_multiplier() -> float:
	if obstacle_type == "bumper":
		return 1.35
	return 0.92


func _draw() -> void:
	if obstacle_type == "bumper":
		_draw_bumper()
	else:
		_draw_pillar()


func _draw_pillar() -> void:
	draw_circle(Vector2.ZERO, radius + 8.0, Color(0.05, 0.07, 0.08, 0.55))
	draw_circle(Vector2.ZERO, radius, Color(0.32, 0.36, 0.40))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.72, 0.78, 0.84), 4.0)
	draw_circle(Vector2.ZERO, radius * 0.62, Color(0.18, 0.20, 0.23))


func _draw_bumper() -> void:
	draw_circle(Vector2.ZERO, radius + 12.0, Color(0.20, 0.75, 1.0, 0.20))
	draw_circle(Vector2.ZERO, radius, Color(0.08, 0.36, 0.48))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(0.35, 0.92, 1.0), 5.0)
	draw_circle(Vector2.ZERO, radius * 0.58, Color(0.95, 0.82, 0.18))
	draw_arc(Vector2.ZERO, radius * 0.58, 0.0, TAU, 48, Color.WHITE, 3.0)
