extends Control

signal pause_requested
signal resume_requested
signal restart_requested
signal menu_requested
signal result_primary_requested

@onready var level_label: Label = %LevelLabel
@onready var hint_label: Label = %HintLabel
@onready var pause_panel: PanelContainer = %PausePanel
@onready var result_panel: PanelContainer = %ResultPanel
@onready var result_label: Label = %ResultLabel
@onready var result_primary_button: Button = %ResultPrimaryButton


func _ready() -> void:
	%PauseButton.pressed.connect(pause_requested.emit)
	%ContinueButton.pressed.connect(resume_requested.emit)
	%RestartButton.pressed.connect(restart_requested.emit)
	%PauseMenuButton.pressed.connect(menu_requested.emit)
	%ResultMenuButton.pressed.connect(menu_requested.emit)
	result_primary_button.pressed.connect(result_primary_requested.emit)
	hide_pause()
	hide_result()


func set_level(level: int) -> void:
	level_label.text = "第 %d 关" % level


func set_hint(text: String) -> void:
	hint_label.text = text


func show_pause() -> void:
	pause_panel.visible = true
	set_hint("已暂停")


func hide_pause() -> void:
	pause_panel.visible = false


func show_result(text: String, primary_text: String) -> void:
	result_label.text = text
	result_primary_button.text = primary_text
	result_panel.visible = true
	set_hint("")


func hide_result() -> void:
	result_panel.visible = false
