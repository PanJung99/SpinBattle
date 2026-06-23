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
	if obstacle_type == "spike":
		return 0.72
	return 0.92


func get_collision_damage() -> float:
	match obstacle_type:
		"bumper":
			return 2.0
		"spike":
			return 7.0
		_:
			return 1.0


func _draw() -> void:
	match obstacle_type:
		"bumper":
			_draw_bumper()
		"spike":
			_draw_spike()
		_:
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


func _draw_spike() -> void:
	draw_circle(Vector2.ZERO, radius + 10.0, Color(1.0, 0.12, 0.06, 0.16))
	draw_circle(Vector2.ZERO, radius * 0.88, Color(0.18, 0.06, 0.06))
	for spike_index in 8:
		var angle := TAU * float(spike_index) / 8.0
		var dir := Vector2(cos(angle), sin(angle))
		var side := dir.orthogonal()
		var tip := dir * (radius + 10.0)
		var left := dir * (radius * 0.38) + side * (radius * 0.20)
		var right := dir * (radius * 0.38) - side * (radius * 0.20)
		draw_colored_polygon(PackedVector2Array([tip, left, right]), Color(0.92, 0.12, 0.08))
	draw_circle(Vector2.ZERO, radius * 0.42, Color(0.45, 0.05, 0.04))
	draw_arc(Vector2.ZERO, radius * 0.86, 0.0, TAU, 72, Color(1.0, 0.36, 0.22), 3.0, true)
