extends Control

signal pause_requested
signal resume_requested
signal restart_requested
signal menu_requested
signal result_primary_requested
signal result_ad_requested
signal skill_requested

@onready var level_label: Label = %LevelLabel
@onready var hint_label: Label = %HintLabel
@onready var skill_button: Button = %SkillButton
@onready var bottom_prompt: VBoxContainer = %BottomPrompt
@onready var pause_panel: PanelContainer = %PausePanel
@onready var result_panel: PanelContainer = %ResultPanel
@onready var result_label: Label = %ResultLabel
@onready var result_primary_button: Button = %ResultPrimaryButton
@onready var result_ad_button: Button = %ResultAdButton


func _ready() -> void:
	InputManager.bind_button_activation(%PauseButton, pause_requested.emit)
	InputManager.bind_button_activation(%ContinueButton, resume_requested.emit)
	InputManager.bind_button_activation(%RestartButton, restart_requested.emit)
	InputManager.bind_button_activation(%PauseMenuButton, menu_requested.emit)
	InputManager.bind_button_activation(%ResultMenuButton, menu_requested.emit)
	InputManager.bind_button_activation(result_primary_button, result_primary_requested.emit)
	InputManager.bind_button_activation(result_ad_button, result_ad_requested.emit)
	InputManager.bind_button_activation(skill_button, skill_requested.emit)
	hide_pause()
	hide_result()


func set_level(level: int) -> void:
	level_label.text = tr("battle.level") % level


func set_hint(text: String) -> void:
	hint_label.text = text


func configure_skill(visible: bool, text: String = "", enabled: bool = true) -> void:
	skill_button.visible = visible
	skill_button.text = text
	skill_button.disabled = not enabled


func configure_arena_layout(arena_center: Vector2, arena_radius: float, viewport_size: Vector2, arena_bottom_override: float = -1.0) -> void:
	var prompt_width: float = minf(620.0, viewport_size.x - 36.0)
	var prompt_height: float = 122.0
	var arena_bottom: float = arena_bottom_override if arena_bottom_override >= 0.0 else arena_center.y + arena_radius
	var target_y: float = arena_bottom + 18.0
	var max_y: float = viewport_size.y - prompt_height - 28.0
	target_y = minf(target_y, max_y)
	target_y = maxf(target_y, arena_bottom + 8.0)
	bottom_prompt.position = Vector2((viewport_size.x - prompt_width) * 0.5, target_y)
	bottom_prompt.size = Vector2(prompt_width, prompt_height)


func show_pause() -> void:
	pause_panel.visible = true
	set_hint(tr("battle.paused"))


func hide_pause() -> void:
	pause_panel.visible = false


func show_result(text: String, primary_text: String, ad_text: String = "") -> void:
	result_label.text = text
	result_primary_button.text = primary_text
	result_ad_button.visible = not ad_text.is_empty()
	result_ad_button.text = ad_text
	result_panel.visible = true
	set_hint("")


func hide_result() -> void:
	result_ad_button.visible = false
	result_panel.visible = false
