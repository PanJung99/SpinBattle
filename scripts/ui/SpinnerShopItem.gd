extends PanelContainer

signal unlock_requested(spinner_id: String)
signal select_requested(spinner_id: String)

@onready var preview: TextureRect = %Preview
@onready var name_label: Label = %NameLabel
@onready var desc_label: Label = %DescLabel
@onready var stat_label: Label = %StatLabel
@onready var action_button: Button = %ActionButton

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
	name_label.text = str(def.get("name", spinner_id))
	desc_label.text = str(def.get("description", ""))
	stat_label.text = "速度 %.0f  攻击 %.2f  血量 %.0f" % [
		float(def.get("power", 0.0)),
		float(def.get("attack", 1.0)),
		float(def.get("hp", 0.0))
	]

	if action_button.pressed.is_connected(_on_action_pressed):
		action_button.pressed.disconnect(_on_action_pressed)
	action_button.pressed.connect(_on_action_pressed)

	if is_selected:
		action_button.text = "使用中"
		action_button.disabled = true
		action_mode = "none"
	elif is_owned:
		action_button.text = "装备"
		action_button.disabled = false
		action_mode = "select"
	else:
		var unlock_type: String = str(unlock.get("type", "coin"))
		var cost: int = int(unlock.get("cost", 0))
		var count: int = int(unlock.get("count", 1))
		match unlock_type:
			"diamond":
				action_button.text = "%d 钻石\n解锁" % cost
				action_button.disabled = current_diamonds < cost
			"ad":
				action_button.text = "广告解锁\n%d/%d" % [ad_progress, count]
				action_button.disabled = false
			_:
				action_button.text = "%d 金币\n购买" % cost
				action_button.disabled = current_coins < cost
		action_mode = "unlock"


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
