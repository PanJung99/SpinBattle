extends "res://scripts/game/MainControllerBase.gd"

# Owns arena runtime geometry and the arena's custom canvas drawing.

const FILL_COLOR := Color(0.16, 0.26, 0.29, 0.82)
const BORDER_COLOR := Color(0.22, 0.88, 1.0)

var center := Vector2.ZERO
var radius := 280.0
var shape := "circle"
var rect_size := Vector2.ZERO
var gap: Dictionary = {}


func load_from_config(config: Dictionary, new_center: Vector2, new_radius: float, gap_width_multiplier: float) -> void:
	center = new_center
	radius = new_radius
	shape = "circle"
	rect_size = Vector2.ZERO
	gap = {}

	if config.has("arena"):
		var arena: Dictionary = config["arena"] as Dictionary
		shape = str(arena.get("shape", "circle"))
		if is_rect():
			var width: float = float(arena.get("width", 2.0))
			var height: float = float(arena.get("height", width))
			rect_size = Vector2(radius * width, radius * height)

	if config.has("arena_gap"):
		gap = (config["arena_gap"] as Dictionary).duplicate(true)
		gap["width"] = float(gap.get("width", 0.0)) * gap_width_multiplier


func is_rect() -> bool:
	return shape == "rect" or shape == "square"


func get_rect() -> Rect2:
	var resolved_rect_size := rect_size
	if resolved_rect_size == Vector2.ZERO:
		resolved_rect_size = Vector2(radius * 2.0, radius * 1.5)
	return Rect2(center - resolved_rect_size * 0.5, resolved_rect_size)


func get_spawn_position(angle: float, distance: float) -> Vector2:
	var direction := Vector2(cos(angle), sin(angle)).normalized()
	if direction.length() <= 0.0:
		return center
	return center + direction * get_direction_extent(direction) * clampf(distance, 0.0, 0.92)


func get_direction_extent(direction: Vector2) -> float:
	if not is_rect():
		return radius
	var rect := get_rect()
	var half_size := rect.size * 0.5
	var extent := INF
	if absf(direction.x) > 0.001:
		extent = minf(extent, half_size.x / absf(direction.x))
	if absf(direction.y) > 0.001:
		extent = minf(extent, half_size.y / absf(direction.y))
	return extent


func is_in_gap(angle: float) -> bool:
	if gap.is_empty():
		return false
	var gap_angle: float = float(gap.get("angle", 0.0))
	var gap_width: float = float(gap.get("width", 0.0))
	return absf(angle_difference(gap_angle, angle)) <= gap_width * 0.5


func get_random_point_in_rect(random: RandomNumberGenerator, margin: float) -> Vector2:
	var rect := get_rect().grow(-margin)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return center
	return Vector2(
		random.randf_range(rect.position.x, rect.end.x),
		random.randf_range(rect.position.y, rect.end.y)
	)


func draw_arena(border_width: float, gap_dash_count: int) -> void:
	if is_rect():
		_draw_rect_arena(get_rect(), border_width)
	else:
		_draw_circle_arena(border_width, gap_dash_count)


func _draw_circle_arena(border_width: float, gap_dash_count: int) -> void:
	draw_circle(center, radius, FILL_COLOR)
	_draw_arena_border(border_width)
	draw_arc(center, radius * 0.64, 0.0, TAU, 120, Color(0.05, 0.09, 0.12, 0.28), 3.0)
	draw_arc(center, radius * 0.35, 0.0, TAU, 100, Color(0.05, 0.09, 0.12, 0.22), 3.0)
	_draw_arena_gap(border_width, gap_dash_count)


func _draw_rect_arena(rect: Rect2, border_width: float) -> void:
	draw_rect(rect, FILL_COLOR)
	draw_rect(rect, BORDER_COLOR, false, border_width)

	var inner_rect := rect.grow(-rect.size.y * 0.18)
	draw_rect(inner_rect, Color(0.05, 0.09, 0.12, 0.25), false, 3.0)
	var center_line_color := Color(0.05, 0.09, 0.12, 0.20)
	draw_line(Vector2(center.x, rect.position.y), Vector2(center.x, rect.end.y), center_line_color, 3.0, true)
	draw_line(Vector2(rect.position.x, center.y), Vector2(rect.end.x, center.y), center_line_color, 3.0, true)

	draw_rect(rect.grow(9.0), Color(0.22, 0.88, 1.0, 0.12), false, 2.0)
	draw_rect(rect.grow(18.0), Color(0.22, 0.88, 1.0, 0.06), false, 1.0)


func _draw_arena_border(border_width: float) -> void:
	if gap.is_empty():
		draw_arc(center, radius, 0.0, TAU, 160, BORDER_COLOR, border_width)
		return

	var gap_angle: float = float(gap.get("angle", 0.0))
	var gap_half_width: float = float(gap.get("width", 0.0)) * 0.5
	var gap_start: float = gap_angle - gap_half_width
	var gap_end: float = gap_angle + gap_half_width
	draw_arc(center, radius, gap_end, gap_start + TAU, 160, BORDER_COLOR, border_width)


func _draw_arena_gap(border_width: float, gap_dash_count: int) -> void:
	if gap.is_empty():
		return
	var gap_angle: float = float(gap.get("angle", 0.0))
	var gap_width: float = float(gap.get("width", 0.0))
	var start_angle: float = gap_angle - gap_width * 0.5
	for dash_index in gap_dash_count:
		var dash_start: float = start_angle + gap_width * dash_index / gap_dash_count
		var dash_end: float = start_angle + gap_width * (dash_index + 0.50) / gap_dash_count
		draw_arc(center, radius, dash_start, dash_end, 8, Color(1.0, 0.12, 0.08, 0.58), border_width)
