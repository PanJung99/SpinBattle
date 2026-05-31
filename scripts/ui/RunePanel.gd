extends Control

signal closed
signal equip_requested(slot_index: int, rune_id: String)
signal unequip_requested(slot_index: int)

const RUNE_SLOT_SCENE: PackedScene = preload("res://scenes/ui/rune_slot.tscn")
const RUNE_ITEM_SCENE: PackedScene = preload("res://scenes/ui/rune_item.tscn")

@onready var hint_label: Label = %HintLabel
@onready var slot_list: HBoxContainer = %SlotList
@onready var rune_list: VBoxContainer = %RuneList
@onready var close_button: Button = %CloseButton

var rune_defs: Dictionary = {}
var owned_rune_ids: Array[String] = []
var equipped_rune_ids: Array[String] = []
var selected_slot_index: int = 0


func _ready() -> void:
	close_button.pressed.connect(_on_close_pressed)


func configure(new_rune_defs: Dictionary, new_owned_rune_ids: Array[String], new_equipped_rune_ids: Array[String]) -> void:
	rune_defs = new_rune_defs
	owned_rune_ids = new_owned_rune_ids
	equipped_rune_ids = new_equipped_rune_ids
	selected_slot_index = clampi(selected_slot_index, 0, max(0, equipped_rune_ids.size() - 1))
	_render()


func _render() -> void:
	hint_label.text = "当前槽位 %d" % (selected_slot_index + 1)
	for child: Node in slot_list.get_children():
		child.queue_free()
	for child: Node in rune_list.get_children():
		child.queue_free()

	for slot_index: int in equipped_rune_ids.size():
		var slot: Button = RUNE_SLOT_SCENE.instantiate()
		slot_list.add_child(slot)
		slot.call("configure", slot_index, equipped_rune_ids[slot_index], rune_defs, slot_index == selected_slot_index)
		slot.connect("slot_pressed", _on_slot_pressed)

	for rune_id: String in owned_rune_ids:
		var rune: Dictionary = rune_defs.get(rune_id, {})
		var item: Control = RUNE_ITEM_SCENE.instantiate()
		rune_list.add_child(item)
		item.call("configure", rune_id, rune, equipped_rune_ids.has(rune_id))
		item.connect("equip_requested", _on_equip_pressed)
		item.connect("unequip_requested", _on_item_unequip_pressed)


func _on_slot_pressed(slot_index: int) -> void:
	selected_slot_index = slot_index
	_render()


func _on_equip_pressed(rune_id: String) -> void:
	equip_requested.emit(selected_slot_index, rune_id)


func _on_item_unequip_pressed(rune_id: String) -> void:
	var equipped_index: int = equipped_rune_ids.find(rune_id)
	if equipped_index == -1:
		return
	unequip_requested.emit(equipped_index)


func _on_close_pressed() -> void:
	closed.emit()
