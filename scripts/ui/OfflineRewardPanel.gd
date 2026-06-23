extends Control

signal claim_requested(use_ad: bool)
signal closed

@onready var time_label: Label = %TimeLabel
@onready var reward_label: Label = %RewardLabel
@onready var claim_button: Button = %ClaimButton
@onready var ad_claim_button: Button = %AdClaimButton
@onready var close_button: Button = %CloseButton

var reward_coins: int = 0
var reward_diamonds: int = 0
var offline_minutes: int = 0
var can_claim_reward := false


func _ready() -> void:
	InputManager.bind_button_activation(claim_button, Callable(self, "_on_claim_pressed"))
	InputManager.bind_button_activation(ad_claim_button, Callable(self, "_on_ad_claim_pressed"))
	InputManager.bind_button_activation(close_button, Callable(self, "_on_close_pressed"))


func configure(minutes: int, coins: int, diamonds: int, can_claim: bool = true, show_ad_entries: bool = true) -> void:
	offline_minutes = minutes
	reward_coins = coins
	reward_diamonds = diamonds
	can_claim_reward = can_claim
	time_label.text = tr("offline.time") % _format_minutes(offline_minutes)
	if reward_diamonds > 0:
		reward_label.text = "%s  %d %s\n%s  %d %s" % [
			tr("offline.reward"),
			reward_coins,
			tr("ui.coin"),
			tr("offline.extra_diamond"),
			reward_diamonds,
			tr("ui.diamond")
		]
	else:
		reward_label.text = "%s  %d %s" % [tr("offline.reward"), reward_coins, tr("ui.coin")]
	ad_claim_button.text = "%s  %d %s" % [tr("offline.ad_double_claim"), reward_coins * 2, tr("ui.coin")]
	ad_claim_button.visible = show_ad_entries
	claim_button.text = tr("ui.claim") if can_claim_reward else tr("ui.cannot_claim")
	claim_button.disabled = not can_claim_reward
	ad_claim_button.disabled = not can_claim_reward or reward_coins <= 0


func _format_minutes(minutes: int) -> String:
	var hours: int = minutes / 60
	var remain_minutes: int = minutes % 60
	if hours > 0:
		return tr("time.hours_minutes") % [hours, remain_minutes]
	return tr("time.minutes") % remain_minutes


func _on_claim_pressed() -> void:
	if not can_claim_reward:
		return
	claim_requested.emit(false)


func _on_ad_claim_pressed() -> void:
	if not can_claim_reward:
		return
	claim_requested.emit(true)


func _on_close_pressed() -> void:
	closed.emit()
