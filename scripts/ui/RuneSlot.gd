extends "res://scripts/ui/CutCornerButton.gd"

signal slot_pressed(slot_index: int)

var slot_index: int = 0


func _ready() -> void:
	super._ready()
	pressed.connect(_on_pressed)


func configure(new_slot_index: int, rune_id: String, rune_defs: Dictionary, is_selected: bool = false) -> void:
	slot_index = new_slot_index
	cut_size = 12.0
	border_width = 1.2 if is_selected else 0.7
	if is_selected:
		fill_color = Color(0.02, 0.14, 0.18, 0.94)
		border_color = Color(0.20, 0.88, 1.0, 0.96)
		hover_fill_color = Color(0.03, 0.18, 0.24, 0.98)
	else:
		fill_color = Color(0.04, 0.07, 0.09, 0.84)
		border_color = Color(0.22, 0.72, 1.0, 0.48)
		hover_fill_color = Color(0.06, 0.11, 0.15, 0.94)
	pressed_fill_color = Color(0.02, 0.06, 0.08, 0.98)
	if rune_id.is_empty():
		text = "槽位 %d\n空" % (slot_index + 1)
		queue_redraw()
		return

	var rune: Dictionary = rune_defs.get(rune_id, {})
	text = "槽位 %d\n%s\n%s" % [
		slot_index + 1,
		str(rune.get("name", rune_id)),
		str(rune.get("description", ""))
	]
	queue_redraw()


func _on_pressed() -> void:
	slot_pressed.emit(slot_index)
