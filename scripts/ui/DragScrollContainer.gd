extends ScrollContainer

@export var drag_threshold := 6.0

var _dragging := false
var _drag_moved := false
var _last_position := Vector2.ZERO


func _gui_input(event: InputEvent) -> void:
	var pointer := InputManager.get_primary_pointer_event(event)
	if pointer.is_empty():
		return

	match str(pointer["type"]):
		InputManager.POINTER_PRESS:
			_dragging = true
			_drag_moved = false
			_last_position = pointer["position"]
		InputManager.POINTER_RELEASE:
			_dragging = false
			_drag_moved = false
			_last_position = pointer["position"]
		InputManager.POINTER_MOVE:
			if _dragging:
				_apply_drag(pointer["position"])


func _apply_drag(position: Vector2) -> void:
	var delta := position - _last_position
	if delta.length() >= drag_threshold:
		_drag_moved = true
	scroll_vertical = maxi(0, scroll_vertical - int(round(delta.y)))
	scroll_horizontal = maxi(0, scroll_horizontal - int(round(delta.x)))
	_last_position = position
	if _drag_moved:
		accept_event()
