extends Node

var target: Node2D
var rng := RandomNumberGenerator.new()
var base_position := Vector2.ZERO
var strength: float = 0.0
var duration: float = 0.0
var time_left: float = 0.0


func _ready() -> void:
	rng.randomize()


func setup(target_node: Node2D) -> void:
	target = target_node
	base_position = target.position


func shake(new_strength: float, new_duration: float) -> void:
	strength = maxf(strength, new_strength)
	duration = maxf(duration, new_duration)
	time_left = maxf(time_left, new_duration)


func _process(delta: float) -> void:
	if target == null:
		return

	if time_left <= 0.0:
		target.position = base_position
		strength = 0.0
		duration = 0.0
		return

	time_left -= delta
	var progress: float = time_left / maxf(duration, 0.001)
	var current_strength: float = strength * progress
	target.position = base_position + Vector2(
		rng.randf_range(-current_strength, current_strength),
		rng.randf_range(-current_strength, current_strength)
	)
