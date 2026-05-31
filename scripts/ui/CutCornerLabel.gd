extends Label

@export var fill_color := Color(0.10, 0.16, 0.20, 0.95)
@export var border_color := Color(0.22, 0.72, 1.0, 0.90)
@export var cut_size := 8.0
@export var border_width := 0.45


func _ready() -> void:
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", empty)


func _draw() -> void:
	var points := _get_cut_corner_points(size)
	draw_colored_polygon(points, fill_color)
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], border_color, border_width, true)
	_draw_centered_text()


func set_cut_corner_colors(new_fill: Color, new_border: Color) -> void:
	fill_color = new_fill
	border_color = new_border
	queue_redraw()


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


func _draw_centered_text() -> void:
	if text.is_empty():
		return
	var font: Font = get_theme_font("font")
	var font_size: int = get_theme_font_size("font_size")
	var font_color: Color = get_theme_color("font_color")
	var lines: PackedStringArray = text.split("\n")
	var line_count: int = lines.size()
	var line_height: float = font.get_height(font_size)
	var line_gap: float = 1.0
	var gap_count: int = maxi(0, line_count - 1)
	var total_height: float = line_height * line_count + line_gap * gap_count
	var y: float = (size.y - total_height) * 0.5 + font.get_ascent(font_size)
	for line: String in lines:
		var text_width: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		draw_string(font, Vector2((size.x - text_width) * 0.5, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, font_color)
		y += line_height + line_gap
