extends Control

const SAVE_PATH := "user://save_data.json"
const MAIN_SCENE := "res://scenes/main.tscn"

var status_label: Label
var path_label: Label
var clear_button: Button
var back_button: Button


func _ready() -> void:
	get_viewport().size_changed.connect(_update_layout)
	_create_ui()
	_refresh_status("准备就绪")
	_update_layout()


func _create_ui() -> void:
	var background := ColorRect.new()
	background.name = "Background"
	background.color = Color(0.11, 0.13, 0.17)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(620.0, 360.0)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(panel)

	var content := VBoxContainer.new()
	content.name = "Content"
	content.add_theme_constant_override("separation", 22)
	panel.add_child(content)

	var title_label := Label.new()
	title_label.text = "清除存档"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 40)
	title_label.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	content.add_child(title_label)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 28)
	content.add_child(status_label)

	path_label = Label.new()
	path_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	path_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	path_label.add_theme_font_size_override("font_size", 18)
	path_label.add_theme_color_override("font_color", Color(0.70, 0.82, 0.90))
	content.add_child(path_label)

	clear_button = Button.new()
	clear_button.text = "清除当前存档"
	clear_button.custom_minimum_size = Vector2(0.0, 64.0)
	clear_button.add_theme_font_size_override("font_size", 28)
	InputManager.bind_button_activation(clear_button, Callable(self, "_on_clear_pressed"))
	content.add_child(clear_button)

	back_button = Button.new()
	back_button.text = "返回主场景"
	back_button.custom_minimum_size = Vector2(0.0, 56.0)
	back_button.add_theme_font_size_override("font_size", 24)
	InputManager.bind_button_activation(back_button, Callable(self, "_on_back_pressed"))
	content.add_child(back_button)


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.09, 0.11, 0.92)
	style.border_color = Color(0.30, 0.83, 1.0, 0.82)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 36.0
	style.content_margin_right = 36.0
	style.content_margin_top = 34.0
	style.content_margin_bottom = 34.0
	return style


func _update_layout() -> void:
	for child in get_children():
		if child is Control and child.name == "Panel":
			var panel := child as Control
			var viewport_size := get_viewport_rect().size
			var panel_size := Vector2(
				minf(620.0, viewport_size.x - 48.0),
				minf(360.0, viewport_size.y - 48.0)
			)
			panel.size = panel_size
			panel.position = (viewport_size - panel_size) * 0.5


func _refresh_status(prefix: String = "") -> void:
	var has_save := FileAccess.file_exists(SAVE_PATH)
	var absolute_path := ProjectSettings.globalize_path(SAVE_PATH)
	var state_text := "检测到存档" if has_save else "当前没有存档"

	status_label.text = "%s：%s" % [prefix, state_text]
	status_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.82, 0.28) if has_save else Color(0.54, 1.0, 0.65)
	)
	path_label.text = absolute_path


func _on_clear_pressed() -> void:
	SaveManager.clear_save()
	_refresh_status("已清除")


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_SCENE)
