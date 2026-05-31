extends PanelContainer

signal equip_requested(rune_id: String)
signal unequip_requested(rune_id: String)

@onready var swatch: ColorRect = %Swatch
@onready var name_label: Label = %NameLabel
@onready var desc_label: Label = %DescLabel
@onready var action_button: Button = %ActionButton

var rune_id: String = ""
var rune_color := Color.WHITE
var is_equipped_now := false


func _ready() -> void:
	_flatten_theme()
	action_button.pressed.connect(_on_action_pressed)


func configure(new_rune_id: String, rune: Dictionary, is_equipped: bool) -> void:
	rune_id = new_rune_id
	rune_color = Color(str(rune.get("color", "#ffffff")))
	is_equipped_now = is_equipped
	swatch.color = rune_color
	name_label.text = str(rune.get("name", rune_id))
	desc_label.text = str(rune.get("description", ""))
	action_button.text = "卸下" if is_equipped else "装备"
	action_button.disabled = false
	if action_button.has_method("set_cut_corner_colors"):
		var button_fill := Color(rune_color.r * 0.14, rune_color.g * 0.14, rune_color.b * 0.14, 0.88)
		action_button.call("set_cut_corner_colors", button_fill, rune_color)
	queue_redraw()


func _on_action_pressed() -> void:
	if is_equipped_now:
		unequip_requested.emit(rune_id)
		return
	equip_requested.emit(rune_id)


func _draw() -> void:
	var fill := Color(0.03, 0.06, 0.075, 0.86)
	if is_equipped_now:
		fill = Color(rune_color.r * 0.08, rune_color.g * 0.08, rune_color.b * 0.08, 0.90)
	var border := rune_color if is_equipped_now else Color(0.22, 0.72, 1.0, 0.42)
	border.a = 0.86 if is_equipped_now else 0.42
	var points := _get_cut_corner_points(size, 12.0)
	draw_colored_polygon(points, fill)
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], border, 0.8, true)


func _flatten_theme() -> void:
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", empty)


func _get_cut_corner_points(rect_size: Vector2, cut_size: float) -> PackedVector2Array:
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
