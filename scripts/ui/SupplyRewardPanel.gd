extends Control

signal claim_requested(currency_id: String, tier_id: String)
signal closed

@onready var title_label: Label = %TitleLabel
@onready var subtitle_label: Label = %SubtitleLabel
@onready var free_button: Button = %FreeButton
@onready var normal_ad_button: Button = %NormalAdButton
@onready var premium_ad_button: Button = %PremiumAdButton
@onready var free_icon: TextureRect = %FreeIcon
@onready var normal_ad_icon: TextureRect = %NormalAdIcon
@onready var premium_ad_icon: TextureRect = %PremiumAdIcon
@onready var free_title_label: Label = %FreeTitleLabel
@onready var normal_ad_title_label: Label = %NormalAdTitleLabel
@onready var premium_ad_title_label: Label = %PremiumAdTitleLabel
@onready var free_detail_label: Label = %FreeDetailLabel
@onready var normal_ad_detail_label: Label = %NormalAdDetailLabel
@onready var premium_ad_detail_label: Label = %PremiumAdDetailLabel
@onready var close_button: Button = %CloseButton

const COIN_PILE_TEXTURES := {
	"free": preload("res://assets/ui/currency/coin_pile_small.png"),
	"normal_ad": preload("res://assets/ui/currency/coin_pile_medium.png"),
	"premium_ad": preload("res://assets/ui/currency/coin_pile_large.png")
}
const DIAMOND_PILE_TEXTURES := {
	"free": preload("res://assets/ui/currency/diamond_pile_small.png"),
	"normal_ad": preload("res://assets/ui/currency/diamond_pile_medium.png"),
	"premium_ad": preload("res://assets/ui/currency/diamond_pile_large.png")
}

var currency_id := "coin"
var can_claim := {
	"free": false,
	"normal_ad": false,
	"premium_ad": false
}


func _ready() -> void:
	InputManager.bind_button_activation(free_button, Callable(self, "_on_tier_pressed").bind("free"))
	InputManager.bind_button_activation(normal_ad_button, Callable(self, "_on_tier_pressed").bind("normal_ad"))
	InputManager.bind_button_activation(premium_ad_button, Callable(self, "_on_tier_pressed").bind("premium_ad"))
	InputManager.bind_button_activation(close_button, closed.emit)


func configure(data: Dictionary) -> void:
	currency_id = str(data.get("currency_id", "coin"))
	title_label.text = str(data.get("title", tr("supply.default_title")))
	subtitle_label.text = str(data.get("subtitle", ""))
	_configure_button(free_button, data.get("free", {}) as Dictionary, "free")
	_configure_button(normal_ad_button, data.get("normal_ad", {}) as Dictionary, "normal_ad")
	_configure_button(premium_ad_button, data.get("premium_ad", {}) as Dictionary, "premium_ad")


func _configure_button(button: Button, tier: Dictionary, tier_id: String) -> void:
	var enabled: bool = bool(tier.get("enabled", true))
	can_claim[tier_id] = enabled
	button.disabled = not enabled
	var title: Label = _get_tier_title_label(tier_id)
	var detail: Label = _get_tier_detail_label(tier_id)
	var icon: TextureRect = _get_tier_icon(tier_id)
	title.text = str(tier.get("title", ""))
	detail.text = str(tier.get("detail", ""))
	icon.texture = _get_tier_texture(tier_id)


func _get_tier_title_label(tier_id: String) -> Label:
	match tier_id:
		"normal_ad":
			return normal_ad_title_label
		"premium_ad":
			return premium_ad_title_label
		_:
			return free_title_label


func _get_tier_detail_label(tier_id: String) -> Label:
	match tier_id:
		"normal_ad":
			return normal_ad_detail_label
		"premium_ad":
			return premium_ad_detail_label
		_:
			return free_detail_label


func _get_tier_icon(tier_id: String) -> TextureRect:
	match tier_id:
		"normal_ad":
			return normal_ad_icon
		"premium_ad":
			return premium_ad_icon
		_:
			return free_icon


func _get_tier_texture(tier_id: String) -> Texture2D:
	if currency_id == "diamond":
		return DIAMOND_PILE_TEXTURES.get(tier_id, DIAMOND_PILE_TEXTURES["free"]) as Texture2D
	return COIN_PILE_TEXTURES.get(tier_id, COIN_PILE_TEXTURES["free"]) as Texture2D


func _on_tier_pressed(tier_id: String) -> void:
	if not bool(can_claim.get(tier_id, false)):
		return
	claim_requested.emit(currency_id, tier_id)
