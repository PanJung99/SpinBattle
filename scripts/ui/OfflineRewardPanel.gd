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
	claim_button.pressed.connect(_on_claim_pressed)
	ad_claim_button.pressed.connect(_on_ad_claim_pressed)
	close_button.pressed.connect(_on_close_pressed)


func configure(minutes: int, coins: int, diamonds: int, can_claim: bool = true) -> void:
	offline_minutes = minutes
	reward_coins = coins
	reward_diamonds = diamonds
	can_claim_reward = can_claim
	time_label.text = "挂机中 %s" % _format_minutes(offline_minutes)
	if reward_diamonds > 0:
		reward_label.text = "挂机收益  %d 金币\n额外获得  %d 钻石" % [reward_coins, reward_diamonds]
	else:
		reward_label.text = "挂机收益  %d 金币" % reward_coins
	ad_claim_button.text = "看广告翻倍领取  %d 金币" % (reward_coins * 2)
	claim_button.text = "领取" if can_claim_reward else "无法领取"
	claim_button.disabled = not can_claim_reward
	ad_claim_button.disabled = not can_claim_reward or reward_coins <= 0


func _format_minutes(minutes: int) -> String:
	var hours: int = minutes / 60
	var remain_minutes: int = minutes % 60
	if hours > 0:
		return "%d 小时 %d 分钟" % [hours, remain_minutes]
	return "%d 分钟" % remain_minutes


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
