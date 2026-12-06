extends "res://scripts/game/MainControllerBase.gd"

# Owns battle result rewards, reward burst presentation.

func _show_result(win: bool) -> void:
	game_state = "result"
	AudioManager.stop_music()
	AudioManager.stop_ambience()
	if not win:
		AudioManager.play("level_lose")
	main.battle_controller._clear_battle_items()
	var full_reward: int = main.economy_controller._get_level_reward()
	var reward: int = full_reward if win else int(floor(full_reward * 0.8))
	if not win and battle_loss_reward_granted:
		reward = 0
	else:
		coins += reward
		if not win:
			battle_loss_reward_granted = true
	var diamond_reward: int = 0
	var result_text: String
	var primary_text: String
	if win:
		var cleared_level: int = current_level
		diamond_reward = main.economy_controller._claim_milestone_diamonds(cleared_level)
		result_text = tr("result.win_coins") % reward
		if diamond_reward > 0:
			result_text += tr("result.add_diamonds") % diamond_reward
		current_level += 1
		primary_text = tr("result.next_level")
		pending_result_text = result_text
		pending_result_primary_text = primary_text
		_play_reward_burst(reward, diamond_reward)
		main.economy_controller._save_game()
		return
	else:
		result_text = tr("result.lose_coins") % reward if reward > 0 else tr("result.lose")
		primary_text = tr("result.retry")
	battle_root.call("show_result", result_text, primary_text)
	main.economy_controller._save_game()


func _play_reward_burst(coin_reward: int, diamond_reward: int) -> void:
	var coin_target: Vector2 = menu_root.call("get_currency_target_position", "coin") as Vector2
	var diamond_target: Vector2 = menu_root.call("get_currency_target_position", "diamond") as Vector2
	var source_position: Vector2 = last_eliminated_position
	if source_position == Vector2.ZERO:
		source_position = arena_center
	if coin_reward > 0:
		main.economy_controller._play_coin_reward_audio(coin_reward)
	reward_burst_effect.call(
		"play_rewards",
		source_position,
		COIN_ICON_TEXTURE,
		coin_reward,
		coin_target,
		DIAMOND_ICON_TEXTURE,
		diamond_reward,
		diamond_target
	)


func _on_reward_burst_completed() -> void:
	if pending_result_text.is_empty():
		return
	battle_root.call("show_result", pending_result_text, pending_result_primary_text)
	AudioManager.play("level_win")
	pending_result_text = ""
	pending_result_primary_text = ""


func _on_result_primary_pressed() -> void:
	AudioManager.play("ui_button_click")
	main.battle_controller._start_level(current_level)
