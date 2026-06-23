extends PanelContainer

signal equip_requested(rune_id: String)
signal unequip_requested(rune_id: String)
signal unlock_requested(rune_id: String)

@onready var swatch: ColorRect = %Swatch
@onready var name_label: Label = %NameLabel
@onready var desc_label: Label = %DescLabel
@onready var action_button: Button = %ActionButton

const ACTION_DRAG_CANCEL_DISTANCE := 12.0

var rune_id: String = ""
var rune_color := Color.WHITE
var is_equipped_now := false
var is_owned_now := false


func _ready() -> void:
	_flatten_theme()
	InputManager.bind_button_activation(action_button, Callable(self, "_on_action_pressed"), ACTION_DRAG_CANCEL_DISTANCE)


func configure(new_rune_id: String, rune: Dictionary, is_owned: bool, is_equipped: bool, can_unlock: bool) -> void:
	rune_id = new_rune_id
	rune_color = Color(str(rune.get("color", "#ffffff")))
	is_owned_now = is_owned
	is_equipped_now = is_equipped
	swatch.color = rune_color
	name_label.text = _localized(rune, "name_key")
	var desc_parts: PackedStringArray = []
	var quality_text: String = _localized(rune, "quality_key")
	var description_text: String = _localized(rune, "description_key")
	if not quality_text.is_empty():
		desc_parts.append(quality_text)
	if not description_text.is_empty():
		desc_parts.append(description_text)
	desc_label.text = "  ".join(desc_parts)
	if not is_owned:
		action_button.text = _get_unlock_text(rune, can_unlock)
		action_button.disabled = not can_unlock
	else:
		action_button.text = tr("ui.unequip") if is_equipped else tr("ui.equip")
		action_button.disabled = false
	if action_button.has_method("set_cut_corner_colors"):
		var button_fill := Color(rune_color.r * 0.14, rune_color.g * 0.14, rune_color.b * 0.14, 0.88)
		action_button.call("set_cut_corner_colors", button_fill, rune_color)
	queue_redraw()


func _on_action_pressed() -> void:
	if not is_owned_now:
		unlock_requested.emit(rune_id)
		return
	if is_equipped_now:
		unequip_requested.emit(rune_id)
		return
	equip_requested.emit(rune_id)


func _draw() -> void:
	var fill := Color(0.03, 0.06, 0.075, 0.86)
	if not is_owned_now:
		fill = Color(0.025, 0.035, 0.045, 0.76)
	elif is_equipped_now:
		fill = Color(rune_color.r * 0.08, rune_color.g * 0.08, rune_color.b * 0.08, 0.90)
	var border := rune_color if is_equipped_now else Color(0.22, 0.72, 1.0, 0.42)
	border.a = 0.28 if not is_owned_now else 0.86 if is_equipped_now else 0.42
	var points := _get_cut_corner_points(size, 12.0)
	draw_colored_polygon(points, fill)
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], border, 0.8, true)


func _get_unlock_text(rune: Dictionary, can_unlock: bool) -> String:
	var unlock: Dictionary = rune.get("unlock", {})
	var cost: int = int(unlock.get("cost", 0))
	match str(unlock.get("type", "")):
		"coin":
			if can_unlock:
				return "%d %s\n%s" % [cost, tr("ui.coin"), tr("ui.unlock")]
			return "%s\n%d" % [tr("ui.coin_not_enough"), cost]
		"diamond":
			if can_unlock:
				return "%d %s\n%s" % [cost, tr("ui.diamond"), tr("ui.unlock")]
			return "%s\n%d" % [tr("ui.diamond_not_enough"), cost]
		"ad":
			var count: int = int(unlock.get("count", 1))
			return "%s\n%s" % [tr("ui.watch_ad"), tr("ui.unlock")] if count <= 1 else "%s\n0/%d" % [tr("ui.watch_ad"), count]
	return tr("ui.unlock")


func _localized(def: Dictionary, key_field: String) -> String:
	var key := str(def.get(key_field, ""))
	if not key.is_empty():
		var translated := tr(key)
		if translated != key:
			return translated
	return ""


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
