extends Control

signal closed
signal unlock_requested(spinner_id: String)
signal select_requested(spinner_id: String)

const SHOP_ITEM_SCENE: PackedScene = preload("res://scenes/ui/spinner_shop_item.tscn")
const SPINNER_DISPLAY_ORDER: Array[String] = [
	"player_basic",
	"player_speed",
	"player_thunder",
	"player_shadow",
	"player_heavy",
	"player_attack",
]

@onready var coins_label: Label = %CoinsLabel
@onready var item_list: VBoxContainer = %ItemList
@onready var close_button: Button = %CloseButton

var spinner_defs: Dictionary = {}
var owned_ids: Array[String] = []
var selected_id: String = ""
var current_coins: int = 0
var current_diamonds: int = 0
var ad_unlock_progress: Dictionary = {}
var show_ad_entries := true


func _ready() -> void:
	InputManager.bind_button_activation(close_button, Callable(self, "_on_close_pressed"))


func configure(new_spinner_defs: Dictionary, new_owned_ids: Array[String], new_selected_id: String, coins: int, diamonds: int, new_ad_unlock_progress: Dictionary, new_show_ad_entries: bool = true) -> void:
	spinner_defs = new_spinner_defs
	owned_ids = new_owned_ids
	selected_id = new_selected_id
	current_coins = coins
	current_diamonds = diamonds
	ad_unlock_progress = new_ad_unlock_progress
	show_ad_entries = new_show_ad_entries
	_render()


func _render() -> void:
	coins_label.text = tr("ui.shop_currencies") % [current_coins, current_diamonds]
	for child: Node in item_list.get_children():
		child.queue_free()

	var player_ids: Array[String] = _get_player_spinner_ids()
	for spinner_id: String in player_ids:
		var def: Dictionary = spinner_defs[spinner_id]
		var item: Control = SHOP_ITEM_SCENE.instantiate()
		item_list.add_child(item)
		item.call("configure", spinner_id, def, owned_ids.has(spinner_id), selected_id == spinner_id, current_coins, current_diamonds, int(ad_unlock_progress.get(spinner_id, 0)))
		item.connect("unlock_requested", _on_unlock_pressed)
		item.connect("select_requested", _on_select_pressed)


func _get_player_spinner_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: Variant in spinner_defs.keys():
		var spinner_id: String = str(key)
		var def: Dictionary = spinner_defs[spinner_id]
		if bool(def.get("shop_enabled", false)):
			var unlock: Dictionary = def.get("unlock", {})
			if not show_ad_entries and str(unlock.get("type", "")) == "ad":
				continue
			ids.append(spinner_id)
	ids.sort_custom(func(a: String, b: String) -> bool:
		var index_a: int = SPINNER_DISPLAY_ORDER.find(a)
		var index_b: int = SPINNER_DISPLAY_ORDER.find(b)
		if index_a == -1:
			index_a = SPINNER_DISPLAY_ORDER.size()
		if index_b == -1:
			index_b = SPINNER_DISPLAY_ORDER.size()
		if index_a == index_b:
			return a < b
		return index_a < index_b
	)
	return ids


func _on_unlock_pressed(spinner_id: String) -> void:
	unlock_requested.emit(spinner_id)


func _on_select_pressed(spinner_id: String) -> void:
	select_requested.emit(spinner_id)


func _on_close_pressed() -> void:
	closed.emit()
