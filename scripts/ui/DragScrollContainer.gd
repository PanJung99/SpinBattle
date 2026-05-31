extends ScrollContainer

@export var drag_threshold := 6.0

var _dragging := false
var _drag_moved := false
var _last_position := Vector2.ZERO


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		_drag_moved = false
		_last_position = event.position
		return

	if event is InputEventScreenTouch:
		_dragging = event.pressed
		_drag_moved = false
		_last_position = event.position
		return

	if not _dragging:
		return

	if event is InputEventMouseMotion:
		_apply_drag(event.position)
	elif event is InputEventScreenDrag:
		_apply_drag(event.position)


func _apply_drag(position: Vector2) -> void:
	var delta := position - _last_position
	if delta.length() >= drag_threshold:
		_drag_moved = true
	scroll_vertical = maxi(0, scroll_vertical - int(round(delta.y)))
	scroll_horizontal = maxi(0, scroll_horizontal - int(round(delta.x)))
	_last_position = position
	if _drag_moved:
		accept_event()
