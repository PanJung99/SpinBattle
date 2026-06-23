extends Node2D

const LIFETIME := 0.48

var _age := 0.0
var _radius := 150.0


func setup(world_position: Vector2, effect_radius: float) -> void:
	position = world_position
	_radius = maxf(effect_radius, 1.0)
	z_index = 96
	set_process(true)
	queue_redraw()
	get_tree().create_timer(LIFETIME + 0.05).timeout.connect(queue_free)


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / LIFETIME, 0.0, 1.0)
	var alpha: float = pow(1.0 - t, 1.18)
	if alpha <= 0.0:
		return

	var wave_radius: float = _radius * lerpf(0.16, 1.0, ease(t, 0.42))
	var core_width: float = lerpf(12.0, 3.0, t)
	draw_arc(Vector2.ZERO, wave_radius, 0.0, TAU, 96, Color(1.0, 0.72, 0.16, alpha * 0.76), core_width, true)
	draw_arc(Vector2.ZERO, wave_radius + 9.0, 0.0, TAU, 96, Color(1.0, 0.94, 0.58, alpha * 0.42), core_width * 0.52, true)

	for i in 10:
		var angle := TAU * float(i) / 10.0 + 0.18 * sin(float(i) * 2.17)
		var dir := Vector2(cos(angle), sin(angle))
		var start := dir * wave_radius * 0.62
		var end := dir * wave_radius * lerpf(0.88, 1.08, t)
		draw_line(start, end, Color(1.0, 0.78, 0.24, alpha * 0.30), 2.4, true)
