extends PanelContainer

@export var fill_color := Color(0.04, 0.07, 0.09, 0.94)
@export var border_color := Color(0.22, 0.72, 1.0, 0.72)
@export var cut_size := 12.0
@export var border_width := 0.5
@export var content_margin_left := 0.0
@export var content_margin_top := 0.0
@export var content_margin_right := 0.0
@export var content_margin_bottom := 0.0


func _ready() -> void:
	_apply_content_margins()


func _draw() -> void:
	var points := _get_cut_corner_points(size)
	draw_colored_polygon(points, fill_color)
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], border_color, border_width, true)


func set_cut_corner_colors(new_fill: Color, new_border: Color) -> void:
	fill_color = new_fill
	border_color = new_border
	queue_redraw()


func _apply_content_margins() -> void:
	var empty := StyleBoxFlat.new()
	empty.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	empty.border_width_left = 0
	empty.border_width_top = 0
	empty.border_width_right = 0
	empty.border_width_bottom = 0
	empty.content_margin_left = content_margin_left
	empty.content_margin_top = content_margin_top
	empty.content_margin_right = content_margin_right
	empty.content_margin_bottom = content_margin_bottom
	add_theme_stylebox_override("panel", empty)


func _get_cut_corner_points(rect_size: Vector2) -> PackedVector2Array:
	var cut: float = minf(cut_size, minf(rect_size.x, rect_size.y) * 0.28)
	return PackedVector2Array([
		Vector2(cut, 0.0),
		Vector2(rect_size.x - cut, 0.0),
		Vector2(rect_size.x, cut),
		Vector2(rect_size.x, rect_size.y - cut),
		Vector2(rect_size.x - cut, rect_size.y),
		Vector2(cut, rect_size.y),
		Vector2(0.0, rect_size.y - cut),
		Vector2(0.0, cut)
	])
