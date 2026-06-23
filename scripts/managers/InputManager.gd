extends Node

const POINTER_PRESS := "press"
const POINTER_RELEASE := "release"
const POINTER_MOVE := "move"
const UI_ACTIVATION_DEDUPE_MS := 180
const SYNTHETIC_MOUSE_SUPPRESS_MS := 120

var _last_touch_msec := -100000
var _last_ui_activation_msec: Dictionary = {}
var _button_drag_states: Dictionary = {}


func get_primary_pointer_event(event: InputEvent) -> Dictionary:
	var now := Time.get_ticks_msec()
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_last_touch_msec = now
		return {
			"type": POINTER_PRESS if touch.pressed else POINTER_RELEASE,
			"position": touch.position
		}

	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		_last_touch_msec = now
		return {
			"type": POINTER_MOVE,
			"position": drag.position
		}

	if now - _last_touch_msec <= SYNTHETIC_MOUSE_SUPPRESS_MS:
		return {}

	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return {}
		return {
			"type": POINTER_PRESS if mouse.pressed else POINTER_RELEASE,
			"position": mouse.position
		}

	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		return {
			"type": POINTER_MOVE,
			"position": motion.position
		}

	return {}


func bind_button_activation(button: Button, callback: Callable, drag_cancel_distance := 0.0) -> void:
	button.pressed.connect(_on_button_pressed.bind(button, callback))
	if drag_cancel_distance > 0.0:
		button.gui_input.connect(_on_button_pointer_input.bind(button, drag_cancel_distance))


func _on_button_pressed(button: Button, callback: Callable) -> void:
	if _is_duplicate_ui_activation(button):
		return
	var state: Dictionary = _button_drag_states.get(button.get_instance_id(), {})
	if bool(state.get("drag_cancelled", false)):
		return
	callback.call()


func _on_button_pointer_input(event: InputEvent, button: Button, drag_cancel_distance: float) -> void:
	var pointer := get_primary_pointer_event(event)
	if pointer.is_empty():
		return

	var id := button.get_instance_id()
	match str(pointer["type"]):
		POINTER_PRESS:
			_button_drag_states[id] = {
				"tracking": true,
				"start": pointer["position"],
				"drag_cancelled": false
			}
		POINTER_RELEASE:
			var state: Dictionary = _button_drag_states.get(id, {})
			state["tracking"] = false
			_button_drag_states[id] = state
		POINTER_MOVE:
			var state: Dictionary = _button_drag_states.get(id, {})
			if not bool(state.get("tracking", false)):
				return
			var start: Vector2 = state.get("start", pointer["position"])
			var position: Vector2 = pointer["position"]
			if position.distance_to(start) >= drag_cancel_distance:
				state["drag_cancelled"] = true
				_button_drag_states[id] = state


func _is_duplicate_ui_activation(control: Control) -> bool:
	var id := control.get_instance_id()
	var now := Time.get_ticks_msec()
	var last := int(_last_ui_activation_msec.get(id, -100000))
	if now - last <= UI_ACTIVATION_DEDUPE_MS:
		return true
	_last_ui_activation_msec[id] = now
	return false
