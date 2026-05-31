extends Control

signal completed

const COIN_ICON_SIZE := Vector2(36.0, 36.0)
const DIAMOND_ICON_SIZE := Vector2(40.0, 40.0)
const MAX_COIN_ICONS := 28
const MAX_DIAMOND_ICONS := 12

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var active_tweens: int = 0
var completion_pending: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	rng.randomize()


func play_rewards(
	source_position: Vector2,
	coin_texture: Texture2D,
	coin_amount: int,
	coin_target: Vector2,
	diamond_texture: Texture2D,
	diamond_amount: int,
	diamond_target: Vector2
) -> void:
	completion_pending = true
	if coin_amount > 0:
		var coin_count: int = clampi(8 + coin_amount / 12, 12, MAX_COIN_ICONS)
		_spawn_icon_burst(coin_texture, coin_count, COIN_ICON_SIZE, source_position, coin_target, 0.0)
	if diamond_amount > 0:
		var diamond_count: int = clampi(4 + diamond_amount / 5, 5, MAX_DIAMOND_ICONS)
		_spawn_icon_burst(diamond_texture, diamond_count, DIAMOND_ICON_SIZE, source_position + Vector2(18.0, -10.0), diamond_target, 0.16)
	if active_tweens == 0:
		completion_pending = false
		completed.emit()


func clear() -> void:
	completion_pending = false
	active_tweens = 0
	for child: Node in get_children():
		child.queue_free()


func _spawn_icon_burst(texture: Texture2D, count: int, icon_size: Vector2, source_position: Vector2, target_position: Vector2, delay_offset: float) -> void:
	for i in count:
		var icon: TextureRect = TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = texture
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = icon_size
		icon.size = icon_size
		icon.pivot_offset = icon_size * 0.5
		icon.position = source_position - icon_size * 0.5
		icon.modulate = Color(1.0, 1.0, 1.0, 0.0)
		add_child(icon)

		var burst_angle: float = rng.randf_range(-PI, PI)
		var burst_distance: float = rng.randf_range(72.0, 176.0)
		var burst_position: Vector2 = source_position + Vector2(cos(burst_angle), sin(burst_angle)) * burst_distance
		var target_jitter: Vector2 = Vector2(rng.randf_range(-18.0, 18.0), rng.randf_range(-10.0, 10.0))
		var delay: float = delay_offset + rng.randf_range(0.0, 0.18) + float(i) * 0.012
		var burst_time: float = rng.randf_range(0.18, 0.28)
		var fly_time: float = rng.randf_range(0.44, 0.62)

		active_tweens += 1
		var tween: Tween = create_tween()
		tween.set_parallel(true)
		tween.tween_property(icon, "position", burst_position - icon_size * 0.5, burst_time).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(icon, "modulate:a", 1.0, 0.10).set_delay(delay)
		tween.tween_property(icon, "scale", Vector2(1.18, 1.18), burst_time).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(icon, "rotation", rng.randf_range(-0.85, 0.85), burst_time + fly_time).set_delay(delay)
		tween.set_parallel(false)
		tween.tween_property(icon, "position", target_position + target_jitter - icon_size * 0.5, fly_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(icon, "scale", Vector2(0.42, 0.42), fly_time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(icon, "modulate:a", 0.0, 0.16).set_delay(maxf(0.0, fly_time - 0.16))
		tween.finished.connect(_on_icon_tween_finished.bind(icon))


func _on_icon_tween_finished(icon: TextureRect) -> void:
	active_tweens = maxi(0, active_tweens - 1)
	icon.queue_free()
	if completion_pending and active_tweens == 0:
		completion_pending = false
		completed.emit()
