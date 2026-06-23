extends "res://scripts/game/MainControllerBase.gd"

# Owns battle result rewards, rewarded-ad revive/double-reward flow, and reward burst presentation.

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
		pending_win_double_reward = reward
		pending_win_double_diamonds = diamond_reward
		pending_win_double_claimed = false
		_play_reward_burst(reward, diamond_reward)
		main.economy_controller._save_game()
		return
	else:
		result_text = tr("result.lose_coins") % reward if reward > 0 else tr("result.lose")
		primary_text = tr("result.retry")
	battle_root.call("show_result", result_text, primary_text, _get_result_ad_button_text(false))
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
	battle_root.call("show_result", pending_result_text, pending_result_primary_text, _get_result_ad_button_text(true))
	AudioManager.play("level_win")
	pending_result_text = ""
	pending_result_primary_text = ""


func _on_result_primary_pressed() -> void:
	AudioManager.play("ui_button_click")
	main.battle_controller._start_level(current_level)


func _on_result_ad_requested() -> void:
	if _can_show_win_double_reward():
		_claim_win_double_reward()
		return
	_try_ad_revive()


func _try_ad_revive() -> void:
	if not _can_show_ad_revive():
		return
	if not main.economy_controller._watch_rewarded_ad("battle_revive"):
		return
	var player: Dictionary = main.battle_controller._get_player()
	if player.is_empty():
		return
	battle_ad_revive_used = true
	player["active"] = true
	player["hp"] = maxf(1.0, float(player.get("max_hp", 1.0)) * PLAYER_AD_REVIVE_HP_RATIO)
	player["pos"] = arena_controller.get_spawn_position(PI * 0.5, 0.42)
	player["vel"] = Vector2.ZERO
	spinners[0] = player
	AudioManager.play("reward_claim")
	AudioManager.play("bgm_battle")
	AudioManager.play("amb_battle")
	battle_root.call("hide_result")
	game_state = "playing"
	main.battle_controller._begin_player_turn()
	queue_redraw()


func _claim_win_double_reward() -> void:
	if not _can_show_win_double_reward():
		return
	if not main.economy_controller._watch_rewarded_ad("win_double_reward"):
		return
	pending_win_double_claimed = true
	coins += pending_win_double_reward
	diamonds += pending_win_double_diamonds
	if pending_win_double_reward > 0:
		main.economy_controller._play_coin_reward_audio(pending_win_double_reward)
	AudioManager.play("reward_claim")
	main.economy_controller._save_game()
	main.economy_controller._update_menu_ui()
	var result_text := tr("result.win_double") % pending_win_double_reward
	if pending_win_double_diamonds > 0:
		result_text += tr("result.add_diamonds") % pending_win_double_diamonds
	battle_root.call("show_result", result_text, tr("result.next_level"), "")


func _can_show_win_double_reward() -> bool:
	return main.economy_controller._are_ad_entries_enabled() and (pending_win_double_reward > 0 or pending_win_double_diamonds > 0) and not pending_win_double_claimed and game_state == "result"


func _can_show_ad_revive() -> bool:
	if not main.economy_controller._are_ad_entries_enabled() or battle_ad_revive_used:
		return false
	if spinners.is_empty():
		return false
	var player: Dictionary = spinners[0]
	return not bool(player.get("active", false))


func _get_result_ad_button_text(win: bool) -> String:
	if win:
		return tr("result.ad_double") if _can_show_win_double_reward() else ""
	return tr("result.ad_revive") if _can_show_ad_revive() else ""
