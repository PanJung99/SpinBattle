extends Button

@export var fill_color := Color(0.04, 0.07, 0.09, 0.90)
@export var border_color := Color(0.24, 0.74, 1.0, 0.86)
@export var hover_fill_color := Color(0.07, 0.12, 0.16, 0.96)
@export var pressed_fill_color := Color(0.03, 0.06, 0.08, 0.98)
@export var cut_size := 12.0
@export var border_width := 0.5
@export var inner_inset := 0.0
@export var inner_fill_color := Color(1.0, 1.0, 1.0, 0.0)
@export var inner_hover_fill_color := Color(1.0, 1.0, 1.0, 0.0)
@export var inner_pressed_fill_color := Color(1.0, 1.0, 1.0, 0.0)
@export var inner_border_color := Color(1.0, 1.0, 1.0, 0.0)
@export var inner_border_width := 0.0


func _ready() -> void:
	_flatten_theme()
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var points := _get_cut_corner_points(rect.size)
	var current_fill := pressed_fill_color if button_pressed else hover_fill_color if is_hovered() else fill_color
	draw_colored_polygon(points, current_fill)
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], border_color, border_width, true)
	if inner_inset > 0.0:
		var inner_points: PackedVector2Array = _get_inset_cut_corner_points(inner_inset)
		var current_inner_fill: Color = inner_pressed_fill_color if button_pressed else inner_hover_fill_color if is_hovered() else inner_fill_color
		if current_inner_fill.a > 0.0:
			draw_colored_polygon(inner_points, current_inner_fill)
		if inner_border_width > 0.0:
			for i in inner_points.size():
				draw_line(inner_points[i], inner_points[(i + 1) % inner_points.size()], inner_border_color, inner_border_width, true)
	_draw_centered_text()


func set_cut_corner_colors(new_fill: Color, new_border: Color) -> void:
	fill_color = new_fill
	border_color = new_border
	hover_fill_color = Color(new_border.r * 0.18, new_border.g * 0.18, new_border.b * 0.18, 0.96)
	pressed_fill_color = Color(new_border.r * 0.26, new_border.g * 0.26, new_border.b * 0.26, 0.98)
	queue_redraw()


func _flatten_theme() -> void:
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", empty)
	add_theme_stylebox_override("hover", empty)
	add_theme_stylebox_override("pressed", empty)
	add_theme_stylebox_override("disabled", empty)
	add_theme_stylebox_override("focus", empty)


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


func _get_inset_cut_corner_points(inset: float) -> PackedVector2Array:
	var inner_size: Vector2 = Vector2(maxf(0.0, size.x - inset * 2.0), maxf(0.0, size.y - inset * 2.0))
	var inner_points: PackedVector2Array = _get_cut_corner_points(inner_size)
	for i in inner_points.size():
		inner_points[i] += Vector2(inset, inset)
	return inner_points


func _draw_centered_text() -> void:
	if text.is_empty():
		return
	var font: Font = get_theme_font("font")
	var font_size: int = get_theme_font_size("font_size")
	var font_color: Color = get_theme_color("font_disabled_color") if disabled else get_theme_color("font_color")
	var lines: PackedStringArray = text.split("\n")
	var line_count: int = lines.size()
	var line_height: float = font.get_height(font_size)
	var line_gap: float = 2.0
	var gap_count: int = maxi(0, line_count - 1)
	var total_height: float = line_height * line_count + line_gap * gap_count
	var y: float = (size.y - total_height) * 0.5 + font.get_ascent(font_size)
	for line: String in lines:
		var text_width: float = font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		draw_string(font, Vector2((size.x - text_width) * 0.5, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, font_color)
		y += line_height + line_gap
