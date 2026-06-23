extends Control

signal closed
signal equip_requested(slot_index: int, rune_id: String)
signal unequip_requested(slot_index: int)
signal unlock_requested(rune_id: String)

const RUNE_SLOT_SCENE: PackedScene = preload("res://scenes/ui/rune_slot.tscn")
const RUNE_ITEM_SCENE: PackedScene = preload("res://scenes/ui/rune_item.tscn")

@onready var hint_label: Label = %HintLabel
@onready var slot_list: HBoxContainer = %SlotList
@onready var rune_list: VBoxContainer = %RuneList
@onready var close_button: Button = %CloseButton

var rune_defs: Dictionary = {}
var owned_rune_ids: Array[String] = []
var equipped_rune_ids: Array[String] = []
var coins := 0
var diamonds := 0
var show_ad_entries := true
var selected_slot_index: int = 0


func _ready() -> void:
	InputManager.bind_button_activation(close_button, Callable(self, "_on_close_pressed"))


func configure(new_rune_defs: Dictionary, new_owned_rune_ids: Array[String], new_equipped_rune_ids: Array[String], new_coins: int = 0, new_diamonds: int = 0, new_show_ad_entries: bool = true) -> void:
	rune_defs = new_rune_defs
	owned_rune_ids = new_owned_rune_ids
	equipped_rune_ids = new_equipped_rune_ids
	coins = new_coins
	diamonds = new_diamonds
	show_ad_entries = new_show_ad_entries
	selected_slot_index = clampi(selected_slot_index, 0, max(0, equipped_rune_ids.size() - 1))
	_render()


func _render() -> void:
	hint_label.text = tr("ui.current_slot") % (selected_slot_index + 1)
	for child: Node in slot_list.get_children():
		child.queue_free()
	for child: Node in rune_list.get_children():
		child.queue_free()

	for slot_index: int in equipped_rune_ids.size():
		var slot: Button = RUNE_SLOT_SCENE.instantiate()
		slot_list.add_child(slot)
		slot.call("configure", slot_index, equipped_rune_ids[slot_index], rune_defs, slot_index == selected_slot_index)
		slot.connect("slot_pressed", _on_slot_pressed)

	for rune_key: Variant in rune_defs.keys():
		var rune_id := str(rune_key)
		var rune: Dictionary = rune_defs.get(rune_id, {})
		var unlock: Dictionary = rune.get("unlock", {})
		if not show_ad_entries and str(unlock.get("type", "")) == "ad":
			continue
		var item: Control = RUNE_ITEM_SCENE.instantiate()
		rune_list.add_child(item)
		var is_owned := owned_rune_ids.has(rune_id)
		item.call("configure", rune_id, rune, is_owned, is_owned and equipped_rune_ids.has(rune_id), _can_unlock_rune(rune))
		item.connect("equip_requested", _on_equip_pressed)
		item.connect("unequip_requested", _on_item_unequip_pressed)
		item.connect("unlock_requested", _on_unlock_pressed)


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


func _on_unlock_pressed(rune_id: String) -> void:
	unlock_requested.emit(rune_id)


func _can_unlock_rune(rune: Dictionary) -> bool:
	var unlock: Dictionary = rune.get("unlock", {})
	match str(unlock.get("type", "")):
		"coin":
			return coins >= int(unlock.get("cost", 0))
		"diamond":
			return diamonds >= int(unlock.get("cost", 0))
		"ad":
			return true
	return true


func _on_close_pressed() -> void:
	closed.emit()
