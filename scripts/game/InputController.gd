extends "res://scripts/game/MainControllerBase.gd"

# Owns player drag input and first-level drag tutorial state transitions.

func _input(event: InputEvent) -> void:
	if game_state != "playing" or turn_owner != "player":
		return

	var pointer := InputManager.get_primary_pointer_event(event)
	if pointer.is_empty():
		return

	var pointer_pos := _event_position_to_canvas(pointer["position"])
	match str(pointer["type"]):
		InputManager.POINTER_PRESS:
			_try_begin_drag(pointer_pos)
		InputManager.POINTER_RELEASE:
			if is_dragging:
				_release_drag()
		InputManager.POINTER_MOVE:
			if is_dragging:
				drag_pos = pointer_pos
				queue_redraw()


func _event_position_to_canvas(event_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * event_position


func _try_begin_drag(pointer_pos: Vector2) -> void:
	var player: Dictionary = main.battle_controller._get_player()
	if player.is_empty() or not player["active"]:
		return
	if pointer_pos.distance_to(player["pos"]) <= player["radius"] * 2.0:
		is_dragging = true
		drag_pos = pointer_pos


func _release_drag() -> void:
	var player: Dictionary = main.battle_controller._get_player()
	if player.is_empty():
		is_dragging = false
		return

	var launch_vec: Vector2 = player["pos"] - drag_pos
	var launch_distance: float = launch_vec.length()
	if launch_distance > 12.0:
		var effective_drag_max: float = _get_effective_drag_max_length(player["pos"], launch_vec)
		var launch_power_ratio: float = clampf(launch_distance / effective_drag_max, 0.0, 1.0)
		spinners[0]["vel"] = launch_vec.normalized() * player["power"] * launch_power_ratio
		AudioManager.play("spinner_launch")
		_complete_drag_tutorial()
		main.battle_controller._on_player_launched()
		main.battle_controller._begin_enemy_wait()
	is_dragging = false


func _complete_drag_tutorial() -> void:
	if drag_tutorial_completed:
		return
	drag_tutorial_completed = true
	main.economy_controller._save_game()


func _should_show_drag_tutorial() -> bool:
	if drag_tutorial_completed or current_level != DRAG_TUTORIAL_LEVEL:
		return false
	if game_state != "playing" or turn_owner != "player":
		return false
	var player: Dictionary = main.battle_controller._get_player()
	return not player.is_empty() and bool(player.get("active", false))


func _get_player_turn_hint() -> String:
	if _should_show_drag_tutorial():
		return tr("battle.drag_tutorial")
	return tr("battle.player_turn")


func _get_effective_drag_max_length(player_pos: Vector2, launch_vec: Vector2) -> float:
	if launch_vec.length() < 0.001:
		return drag_max_length

	var pull_direction: Vector2 = -launch_vec.normalized()
	var distance_to_edge: float = _get_distance_to_viewport_edge(player_pos, pull_direction)
	var available_drag_distance: float = maxf(EDGE_POWER_MIN_DRAG_LENGTH, distance_to_edge - EDGE_POWER_SCREEN_PADDING)
	return minf(drag_max_length, available_drag_distance)


func _get_distance_to_viewport_edge(origin: Vector2, direction: Vector2) -> float:
	var viewport_size := get_viewport_rect().size
	var max_distance: float = INF

	if direction.x > 0.001:
		max_distance = minf(max_distance, (viewport_size.x - origin.x) / direction.x)
	elif direction.x < -0.001:
		max_distance = minf(max_distance, -origin.x / direction.x)

	if direction.y > 0.001:
		max_distance = minf(max_distance, (viewport_size.y - origin.y) / direction.y)
	elif direction.y < -0.001:
		max_distance = minf(max_distance, -origin.y / direction.y)

	return max_distance


