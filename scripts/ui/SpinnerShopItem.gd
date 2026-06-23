extends PanelContainer

signal unlock_requested(spinner_id: String)
signal select_requested(spinner_id: String)

@onready var preview: TextureRect = %Preview
@onready var name_label: Label = %NameLabel
@onready var desc_label: Label = %DescLabel
@onready var skill_label: Label = %SkillLabel
@onready var stat_label: Label = %StatLabel
@onready var action_button: Button = %ActionButton

const ACTION_DRAG_CANCEL_DISTANCE := 12.0

var spinner_id: String = ""
var unlock: Dictionary = {}
var action_mode: String = "select"
@export var border_color := Color(0.22, 0.72, 1.0, 0.52)
@export var fill_color := Color(0.04, 0.07, 0.09, 0.90)
@export var cut_size := 10.0
@export var border_width := 0.5
@export var content_margin_left := 14.0
@export var content_margin_top := 12.0
@export var content_margin_right := 14.0
@export var content_margin_bottom := 12.0


func _ready() -> void:
	_apply_content_margins()
	InputManager.bind_button_activation(action_button, Callable(self, "_on_action_pressed"), ACTION_DRAG_CANCEL_DISTANCE)


func _draw() -> void:
	var points := _get_cut_corner_points(size)
	draw_colored_polygon(points, fill_color)
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], border_color, border_width, true)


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


func configure(new_spinner_id: String, def: Dictionary, is_owned: bool, is_selected: bool, current_coins: int, current_diamonds: int, ad_progress: int) -> void:
	spinner_id = new_spinner_id
	unlock = def.get("unlock", {"type": "coin", "cost": int(def.get("price", 0))})
	var image_path: String = str(def.get("image_path", ""))
	if not image_path.is_empty() and ResourceLoader.exists(image_path):
		preview.texture = ResourceLoader.load(image_path) as Texture2D
	else:
		preview.texture = null
	name_label.text = _localized(def, "name_key")
	desc_label.text = _localized(def, "description_key")
	skill_label.text = _build_skill_text(def)
	stat_label.text = tr("ui.stat_line") % [
		float(def.get("power", 0.0)),
		float(def.get("attack", 1.0)),
		float(def.get("hp", 0.0))
	]

	if is_selected:
		action_button.text = tr("ui.equipped")
		action_button.disabled = true
		action_mode = "none"
	elif is_owned:
		action_button.text = tr("ui.equip")
		action_button.disabled = false
		action_mode = "select"
	else:
		var unlock_type: String = str(unlock.get("type", "coin"))
		var cost: int = int(unlock.get("cost", 0))
		var count: int = int(unlock.get("count", 1))
		match unlock_type:
			"diamond":
				action_button.text = "%d %s\n%s" % [cost, tr("ui.diamond"), tr("ui.unlock")]
				action_button.disabled = current_diamonds < cost
			"ad":
				action_button.text = "%s\n%d/%d" % [tr("ui.ad_unlock"), ad_progress, count]
				action_button.disabled = false
			_:
				action_button.text = "%d %s\n%s" % [cost, tr("ui.coin"), tr("ui.buy")]
				action_button.disabled = current_coins < cost
		action_mode = "unlock"


func _build_skill_text(def: Dictionary) -> String:
	var lines := PackedStringArray()
	var passive_name: String = _localized(def, "passive_name_key")
	var passive_description: String = _localized(def, "passive_description_key")
	if not passive_name.is_empty():
		var passive_suffix: String = ""
		if not passive_description.is_empty():
			passive_suffix = " - %s" % passive_description
		lines.append("%s：%s%s" % [tr("ui.passive"), passive_name, passive_suffix])

	var active_name: String = _localized(def, "active_name_key")
	var active_description: String = _localized(def, "active_description_key")
	if not active_name.is_empty():
		var active_suffix: String = ""
		if not active_description.is_empty():
			active_suffix = " - %s" % active_description
		lines.append("%s：%s%s" % [tr("ui.active"), active_name, active_suffix])
	return "\n".join(lines)


func _localized(def: Dictionary, key_field: String) -> String:
	var key := str(def.get(key_field, ""))
	if not key.is_empty():
		var translated := tr(key)
		if translated != key:
			return translated
	return ""


func _on_action_pressed() -> void:
	if action_mode == "unlock":
		unlock_requested.emit(spinner_id)
	elif action_mode == "select":
		select_requested.emit(spinner_id)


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
