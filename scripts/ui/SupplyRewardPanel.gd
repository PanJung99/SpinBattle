extends Control

signal claim_requested(currency_id: String)
signal closed

@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var free_button: Button = %FreeButton
@onready var free_icon: TextureRect = %FreeIcon
@onready var free_title_label: Label = %FreeTitleLabel
@onready var free_detail_label: Label = %FreeDetailLabel
@onready var close_button: Button = %CloseButton

const COIN_TEXTURE = preload("res://assets/ui/currency/coin_pile_small.png")
const DIAMOND_TEXTURE = preload("res://assets/ui/currency/diamond_pile_small.png")

var currency_id := "coin"
var can_claim := false


func _ready() -> void:
	InputManager.bind_button_activation(free_button, Callable(self, "_on_claim_pressed"))
	InputManager.bind_button_activation(close_button, closed.emit)


func configure(data: Dictionary) -> void:
	currency_id = str(data.get("currency_id", "coin"))
	title_label.text = str(data.get("title", tr("supply.default_title")))
	subtitle_label.text = str(data.get("subtitle", ""))
	var reward: Dictionary = data.get("free", {}) as Dictionary
	can_claim = bool(reward.get("enabled", false))
	free_button.disabled = not can_claim
	free_title_label.text = str(reward.get("title", ""))
	free_detail_label.text = str(reward.get("detail", ""))
	free_icon.texture = DIAMOND_TEXTURE if currency_id == "diamond" else COIN_TEXTURE


func _on_claim_pressed() -> void:
	if can_claim:
		claim_requested.emit(currency_id)
