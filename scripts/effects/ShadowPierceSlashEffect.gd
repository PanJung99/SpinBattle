extends Node2D

const LIFETIME := 0.62
const BLADE_SLASH_TEXTURE: Texture2D = preload("res://assets/effects/kenney_slash_02.png")
const SHADOW_SLASH_TEXTURE: Texture2D = preload("res://assets/effects/kenney_slash_03.png")
const SHADOW_TRACE_TEXTURE: Texture2D = preload("res://assets/effects/kenney_trace_03.png")

var _age := 0.0
var _radius := 36.0
var _slash_color := Color(0.42, 0.12, 1.0, 1.0)
var _core_color := Color(0.94, 0.78, 1.0, 1.0)
var _style := "shadow"


func setup(world_position: Vector2, direction: Vector2, effect_radius: float, slash_color: Color = Color(0.42, 0.12, 1.0, 1.0), core_color: Color = Color(0.94, 0.78, 1.0, 1.0), style: String = "shadow") -> void:
	position = world_position
	rotation = direction.angle()
	_radius = maxf(effect_radius, 1.0)
	_slash_color = slash_color
	_slash_color.a = 1.0
	_core_color = core_color
	_core_color.a = 1.0
	_style = style
	z_index = 104
	set_process(true)
	queue_redraw()
	get_tree().create_timer(LIFETIME + 0.05).timeout.connect(queue_free)


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / LIFETIME, 0.0, 1.0)
	var alpha: float = pow(1.0 - t, 1.08)
	if alpha <= 0.0:
		return

	if _style == "blade":
		_draw_blade_slash(t, alpha)
	else:
		_draw_shadow_slash(t, alpha)


func _draw_blade_slash(t: float, alpha: float) -> void:
	var scale := lerpf(0.92, 1.18, t)
	var slash_size := Vector2(_radius * 5.2, _radius * 3.4) * scale
	var offset := Vector2(_radius * 0.10, -_radius * 0.06)
	var slash_rect := Rect2(offset - slash_size * 0.5, slash_size)
	var glow_color := Color(_slash_color.r, _slash_color.g, _slash_color.b, alpha * 0.86)
	var core_color := Color(_core_color.r, _core_color.g, _core_color.b, alpha)
	var texture := BLADE_SLASH_TEXTURE
	if texture == null:
		return
	draw_texture_rect(texture, slash_rect.grow(_radius * 0.16), false, glow_color)
	draw_texture_rect(texture, slash_rect, false, core_color)


func _draw_shadow_slash(t: float, alpha: float) -> void:
	var scale := lerpf(0.90, 1.20, t)
	var slash_size := Vector2(_radius * 3.1, _radius * 5.0) * scale
	var slash_rect := Rect2(Vector2.ZERO - slash_size * 0.5, slash_size)
	var glow_color := Color(_slash_color.r, _slash_color.g, _slash_color.b, alpha * 0.90)
	var core_color := Color(_core_color.r, _core_color.g, _core_color.b, alpha * 0.94)
	var slash_texture := SHADOW_SLASH_TEXTURE
	if slash_texture == null:
		return
	draw_texture_rect(slash_texture, slash_rect.grow(_radius * 0.16), false, glow_color)
	draw_texture_rect(slash_texture, slash_rect, false, core_color)

	var trace_size := Vector2(_radius * 1.35, _radius * 5.0) * lerpf(0.86, 1.08, t)
	var trace_rect := Rect2(Vector2(_radius * 0.12, 0.0) - trace_size * 0.5, trace_size)
	var trace_texture := SHADOW_TRACE_TEXTURE
	if trace_texture != null:
		draw_texture_rect(trace_texture, trace_rect, false, Color(_slash_color.r, _slash_color.g, _slash_color.b, alpha * 0.44))
