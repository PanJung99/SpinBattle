extends Node2D

const SPINNER_TEXTURE: Texture2D = preload("res://assets/spinners/spinner_blade_four_balanced_centered_v1.png")
const EXPLOSION_EFFECT_SCRIPT: Script = preload("res://scripts/effects/SpinnerExplosionEffect.gd")

const SPINNER_RADIUS := 92.0
const DEBUG_SPIN_SPEED := 13.0
const START_DELAY := 0.45
const REPLAY_DELAY := 1.9

var spinner_sprite: Sprite2D
var hint_label: Label
var center_position := Vector2.ZERO
var play_sequence := 0


func _ready() -> void:
	get_viewport().size_changed.connect(_update_layout)
	_create_spinner()
	_create_hint()
	_update_layout()
	get_tree().create_timer(START_DELAY).timeout.connect(_trigger_explosion)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_trigger_explosion()
	elif event is InputEventKey and event.pressed and not event.echo:
		_trigger_explosion()


func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.13, 0.15, 0.18))
	for x in range(0, int(viewport_size.x) + 1, 90):
		draw_line(Vector2(x, 0), Vector2(x, viewport_size.y), Color(1, 1, 1, 0.035), 1.0)
	for y in range(0, int(viewport_size.y) + 1, 90):
		draw_line(Vector2(0, y), Vector2(viewport_size.x, y), Color(1, 1, 1, 0.035), 1.0)
	draw_circle(center_position, SPINNER_RADIUS, Color(0.25, 0.85, 0.95, 0.08))
	draw_arc(center_position, SPINNER_RADIUS, 0.0, TAU, 96, Color(0.35, 0.95, 1.0, 0.42), 2.0)


func _create_spinner() -> void:
	spinner_sprite = Sprite2D.new()
	spinner_sprite.name = "PlayerSpinnerPreview"
	spinner_sprite.texture = SPINNER_TEXTURE
	spinner_sprite.centered = true
	spinner_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var texture_size := SPINNER_TEXTURE.get_size()
	var display_scale := (SPINNER_RADIUS * 2.0) / maxf(texture_size.x, texture_size.y)
	spinner_sprite.scale = Vector2.ONE * display_scale
	add_child(spinner_sprite)


func _create_hint() -> void:
	var canvas_layer := CanvasLayer.new()
	canvas_layer.name = "DebugUi"
	add_child(canvas_layer)

	hint_label = Label.new()
	hint_label.text = "点击或按任意键重新播放死亡特效"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 28)
	hint_label.add_theme_color_override("font_color", Color(0.86, 0.92, 0.96, 0.9))
	canvas_layer.add_child(hint_label)


func _update_layout() -> void:
	var viewport_size := get_viewport_rect().size
	center_position = viewport_size * 0.5
	if spinner_sprite != null:
		spinner_sprite.position = center_position
	if hint_label != null:
		hint_label.position = Vector2(0.0, viewport_size.y - 92.0)
		hint_label.size = Vector2(viewport_size.x, 44.0)
	queue_redraw()


func _trigger_explosion() -> void:
	play_sequence += 1
	var current_sequence := play_sequence
	spinner_sprite.visible = false

	var explosion: Node = EXPLOSION_EFFECT_SCRIPT.new()
	add_child(explosion)
	explosion.setup(center_position, SPINNER_TEXTURE, SPINNER_RADIUS, DEBUG_SPIN_SPEED)

	get_tree().create_timer(REPLAY_DELAY).timeout.connect(_show_spinner.bind(current_sequence))


func _show_spinner(sequence_id: int) -> void:
	if sequence_id != play_sequence:
		return
	spinner_sprite.visible = true
