extends Control

signal start_requested
signal upgrade_requested(upgrade_id: String)
signal offline_reward_requested
signal shop_requested
signal rune_requested

const UPGRADE_ORDER: Array[String] = ["crit", "attack", "hp"]
const UPGRADE_COLORS: Dictionary = {
	"crit": Color(1.0, 0.48, 0.08),
	"attack": Color(0.12, 0.72, 1.0),
	"hp": Color(0.36, 0.95, 0.26)
}

@onready var coin_label: Label = %CoinLabel
@onready var diamond_label: Label = %DiamondLabel
@onready var coin_pill: Control = %CoinPill
@onready var diamond_pill: Control = %DiamondPill
@onready var start_button: Button = %StartButton
@onready var offline_reward_entry: Button = %OfflineRewardEntry
@onready var shop_button: Button = %ShopButton
@onready var rune_button: Button = %RuneButton
@onready var upgrade_buttons: Dictionary = {
	"crit": %CritButton,
	"attack": %AttackButton,
	"hp": %HpButton
}
@onready var upgrade_title_labels: Dictionary = _collect_upgrade_labels("Title")
@onready var upgrade_level_labels: Dictionary = _collect_upgrade_labels("Level")
@onready var upgrade_value_labels: Dictionary = _collect_upgrade_labels("Value")
@onready var upgrade_cost_panels: Dictionary = _collect_upgrade_cost_nodes("Cost")
@onready var upgrade_cost_icons: Dictionary = _collect_upgrade_cost_nodes("Cost/CostStack/PriceRow/CostIcon")
@onready var upgrade_cost_labels: Dictionary = _collect_upgrade_cost_nodes("Cost/CostStack/PriceRow/CostAmount")


func _ready() -> void:
	start_button.pressed.connect(start_requested.emit)
	offline_reward_entry.pressed.connect(offline_reward_requested.emit)
	shop_button.pressed.connect(shop_requested.emit)
	rune_button.pressed.connect(rune_requested.emit)
	for upgrade_id: String in UPGRADE_ORDER:
		var button: Button = upgrade_buttons[upgrade_id] as Button
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cost_panel: Control = upgrade_cost_panels[upgrade_id] as Control
		cost_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		cost_panel.gui_input.connect(_on_upgrade_cost_gui_input.bind(upgrade_id))
		_apply_upgrade_button_style(upgrade_id, button)
		_apply_upgrade_cost_style(upgrade_id, cost_panel)


func _on_upgrade_cost_gui_input(event: InputEvent, upgrade_id: String) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and not mouse_event.pressed:
			upgrade_requested.emit(upgrade_id)
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if not touch_event.pressed:
			upgrade_requested.emit(upgrade_id)


func configure(coins: int, diamonds: int, current_level: int, upgrade_data: Dictionary) -> void:
	coin_label.text = str(coins)
	diamond_label.text = str(diamonds)
	start_button.text = "开始挑战  第 %d 关" % current_level
	for upgrade_id: String in UPGRADE_ORDER:
		var button: Button = upgrade_buttons[upgrade_id] as Button
		var item: Dictionary = upgrade_data[upgrade_id] as Dictionary
		var title_label: Label = upgrade_title_labels[upgrade_id] as Label
		var level_label: Label = upgrade_level_labels[upgrade_id] as Label
		var value_label: Label = upgrade_value_labels[upgrade_id] as Label
		var cost_icon: TextureRect = upgrade_cost_icons[upgrade_id] as TextureRect
		var cost_label: Label = upgrade_cost_labels[upgrade_id] as Label
		title_label.text = str(item["name"])
		level_label.text = "Lv.%d" % int(item["level"])
		value_label.text = "当前值  %s" % str(item["value"])
		if bool(item["can_afford"]):
			cost_icon.visible = true
			cost_label.text = str(int(item["cost"]))
		else:
			cost_icon.visible = false
			cost_label.text = "看广告"
		button.disabled = false


func configure_offline_reward(can_claim: bool, minutes: int) -> void:
	offline_reward_entry.call("configure", can_claim, minutes)


func get_currency_target_position(currency_id: String) -> Vector2:
	var target: Control = diamond_pill if currency_id == "diamond" else coin_pill
	return target.get_global_rect().get_center()


func _collect_upgrade_labels(label_name: String) -> Dictionary:
	var result: Dictionary = {}
	for upgrade_id: String in UPGRADE_ORDER:
		var button: Button = upgrade_buttons[upgrade_id] as Button
		result[upgrade_id] = button.get_node("Content/%s" % label_name) as Label
	return result


func _collect_upgrade_cost_nodes(node_path: String) -> Dictionary:
	var result: Dictionary = {}
	for upgrade_id: String in UPGRADE_ORDER:
		var button: Button = upgrade_buttons[upgrade_id] as Button
		result[upgrade_id] = button.get_node("Content/%s" % node_path)
	return result


func _apply_upgrade_button_style(upgrade_id: String, button: Button) -> void:
	var color: Color = UPGRADE_COLORS[upgrade_id] as Color
	if button.has_method("set_cut_corner_colors"):
		button.call("set_cut_corner_colors", Color(0.04, 0.07, 0.09, 0.90), Color(color.r, color.g, color.b, 0.86))
		return
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.04, 0.07, 0.09, 0.86)
	normal.border_color = Color(color.r, color.g, color.b, 0.72)
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.corner_radius_top_left = 8
	normal.corner_radius_top_right = 8
	normal.corner_radius_bottom_left = 8
	normal.corner_radius_bottom_right = 8
	normal.content_margin_left = 8
	normal.content_margin_top = 8
	normal.content_margin_right = 8
	normal.content_margin_bottom = 8

	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(color.r * 0.18, color.g * 0.18, color.b * 0.18, 0.92)
	hover.border_color = Color(color.r, color.g, color.b, 0.95)

	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = Color(color.r * 0.26, color.g * 0.26, color.b * 0.26, 0.94)
	pressed.border_color = color

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)


func _apply_upgrade_cost_style(upgrade_id: String, panel: Control) -> void:
	var color: Color = UPGRADE_COLORS[upgrade_id] as Color
	if panel.has_method("set_cut_corner_colors"):
		panel.call(
			"set_cut_corner_colors",
			Color(color.r * 0.38, color.g * 0.38, color.b * 0.38, 0.95),
			Color(color.r, color.g, color.b, 0.90)
		)
		return
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(color.r * 0.38, color.g * 0.38, color.b * 0.38, 0.95)
	normal.border_color = Color(color.r, color.g, color.b, 0.88)
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 2
	normal.corner_radius_top_left = 6
	normal.corner_radius_top_right = 6
	normal.corner_radius_bottom_left = 6
	normal.corner_radius_bottom_right = 6
	normal.content_margin_left = 6
	normal.content_margin_top = 4
	normal.content_margin_right = 6
	normal.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", normal)
