extends Button

var fill_color := Color(0.025, 0.065, 0.085, 0.78)
var border_color := Color(0.46, 0.72, 0.82, 0.70)
var cut_size := 10.0
var border_width := 0.5


func _ready() -> void:
	_flatten_theme()
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


func _draw() -> void:
	var points := _get_cut_corner_points(size)
	var current_fill := Color(0.035, 0.085, 0.110, 0.84) if is_hovered() else fill_color
	if button_pressed:
		current_fill = Color(0.020, 0.050, 0.065, 0.88)
	draw_colored_polygon(points, current_fill)
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], border_color, border_width, true)
	_draw_centered_text()


func configure(can_claim: bool, minutes: int) -> void:
	if can_claim:
		text = tr("offline.entry_claim") % minutes
	else:
		text = tr("offline.reward")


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
