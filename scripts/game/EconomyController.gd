extends "res://scripts/game/MainControllerBase.gd"

# Owns player progression, save-data marshalling, shop/rune actions, and timed rewards.

const SUPPLY_FREE_COOLDOWN_SECONDS := 14400
const SUPPLY_FREE_MAX_CHARGES := 2

func _update_menu_ui() -> void:
	var stats: Dictionary = _get_player_stats()
	var upgrade_data: Dictionary = {}
	for upgrade_id: String in UPGRADE_ORDER:
		var cost: int = _get_upgrade_cost(upgrade_id)
		upgrade_data[upgrade_id] = {
			"name": _get_upgrade_name(upgrade_id),
			"level": int(upgrade_levels[upgrade_id]),
			"value": _get_upgrade_value_text(upgrade_id, stats),
			"cost": cost,
			"can_afford": coins >= cost
		}
	menu_root.call("configure", coins, diamonds, current_level, upgrade_data, _get_supply_badges())
	_update_offline_reward_entry()


func _on_upgrade_pressed(upgrade_id: String) -> void:
	var cost: int = _get_upgrade_cost(upgrade_id)
	if coins < cost:
		return
	coins -= cost
	AudioManager.play("upgrade_buy")
	upgrade_levels[upgrade_id] += 1
	_save_game()
	_update_menu_ui()
	queue_redraw()


func _get_upgrade_cost(upgrade_id: String) -> int:
	return GAME_RULES.get_upgrade_cost(upgrade_id, upgrade_levels)


func _get_upgrade_name(upgrade_id: String) -> String:
	return GAME_RULES.get_upgrade_name(upgrade_id)


func _get_upgrade_value_text(upgrade_id: String, stats: Dictionary) -> String:
	return GAME_RULES.get_upgrade_value_text(upgrade_id, stats)


func _get_player_stats() -> Dictionary:
	return GAME_RULES.calculate_player_stats(
		selected_spinner_id,
		spinner_defs,
		upgrade_levels,
		equipped_rune_ids,
		rune_defs
	)


func _open_spinner_shop() -> void:
	AudioManager.play("ui_panel_open")
	spinner_shop.visible = true
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds)


func _close_spinner_shop() -> void:
	AudioManager.play("ui_button_click")
	spinner_shop.visible = false
	_update_menu_ui()


func _on_spinner_unlock_requested(spinner_id: String) -> void:
	if owned_spinner_ids.has(spinner_id):
		return
	var def: Dictionary = spinner_defs.get(spinner_id, {})
	var unlock: Dictionary = def.get("unlock", {"type": "coin", "cost": int(def.get("price", 0))})
	var unlock_type: String = str(unlock.get("type", "coin"))
	var cost: int = int(unlock.get("cost", 0))
	match unlock_type:
		"diamond":
			if diamonds < cost:
				return
			diamonds -= cost
		_:
			if coins < cost:
				return
			coins -= cost
	owned_spinner_ids.append(spinner_id)
	selected_spinner_id = spinner_id
	AudioManager.play("upgrade_buy")
	_save_game()
	_update_menu_ui()
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds)
	queue_redraw()


func _on_spinner_select_requested(spinner_id: String) -> void:
	if not owned_spinner_ids.has(spinner_id):
		return
	selected_spinner_id = spinner_id
	AudioManager.play("ui_item_select")
	_save_game()
	_update_menu_ui()
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds)
	queue_redraw()


func _open_rune_panel() -> void:
	AudioManager.play("ui_panel_open")
	rune_panel.visible = true
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds)


func _close_rune_panel() -> void:
	AudioManager.play("ui_button_click")
	rune_panel.visible = false
	_update_menu_ui()
	queue_redraw()


func _on_rune_equip_requested(slot_index: int, rune_id: String) -> void:
	if slot_index < 0 or slot_index >= equipped_rune_ids.size():
		return
	if not owned_rune_ids.has(rune_id):
		return

	for i in equipped_rune_ids.size():
		if equipped_rune_ids[i] == rune_id:
			equipped_rune_ids[i] = ""
	equipped_rune_ids[slot_index] = rune_id
	AudioManager.play("ui_item_select")
	_save_game()
	_update_menu_ui()
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds)
	queue_redraw()


func _on_rune_unequip_requested(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= equipped_rune_ids.size():
		return
	equipped_rune_ids[slot_index] = ""
	AudioManager.play("ui_item_select")
	_save_game()
	_update_menu_ui()
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds)
	queue_redraw()


func _on_rune_unlock_requested(rune_id: String) -> void:
	if owned_rune_ids.has(rune_id):
		return
	var rune: Dictionary = rune_defs.get(rune_id, {})
	if rune.is_empty():
		return
	var unlock: Dictionary = rune.get("unlock", {})
	var unlock_type: String = str(unlock.get("type", "coin"))
	var cost: int = int(unlock.get("cost", 0))
	match unlock_type:
		"diamond":
			if diamonds < cost:
				return
			diamonds -= cost
		_:
			if coins < cost:
				return
			coins -= cost
	owned_rune_ids.append(rune_id)
	AudioManager.play("upgrade_buy")
	_save_game()
	_update_menu_ui()
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds)
	queue_redraw()


func _get_level_reward() -> int:
	return GAME_RULES.get_level_reward(current_level)


func _claim_milestone_diamonds(cleared_level: int) -> int:
	if cleared_level % 5 != 0 or claimed_milestone_levels.has(cleared_level):
		return 0
	var reward: int = _get_milestone_diamond_reward(cleared_level)
	diamonds += reward
	claimed_milestone_levels.append(cleared_level)
	return reward


func _get_milestone_diamond_reward(level: int) -> int:
	return 20


func _load_save_data() -> void:
	var data: Dictionary = SaveManager.load_save()
	if data.is_empty():
		return

	coins = int(data.get("coins", coins))
	diamonds = int(data.get("diamonds", diamonds))
	current_level = maxi(1, int(data.get("current_level", current_level)))
	last_seen_unix_time = int(data.get("last_seen_unix_time", last_seen_unix_time))
	drag_tutorial_completed = bool(data.get("drag_tutorial_completed", drag_tutorial_completed))
	selected_spinner_id = str(data.get("selected_spinner_id", selected_spinner_id))
	owned_spinner_ids = _to_string_array(data.get("owned_spinner_ids", owned_spinner_ids))
	if data.has("rune_unlock_save_version"):
		owned_rune_ids = _to_string_array(data.get("owned_rune_ids", owned_rune_ids))
	else:
		owned_rune_ids = DEFAULT_OWNED_RUNE_IDS.duplicate()
	equipped_rune_ids = _to_fixed_string_array(data.get("equipped_rune_ids", equipped_rune_ids), 3)
	claimed_milestone_levels = _to_int_array(data.get("claimed_milestone_levels", claimed_milestone_levels))

	var saved_upgrade_levels: Dictionary = data.get("upgrade_levels", {})
	for upgrade_id in upgrade_levels.keys():
		upgrade_levels[upgrade_id] = int(saved_upgrade_levels.get(upgrade_id, upgrade_levels[upgrade_id]))

	supply_reward_state = data.get("supply_reward_state", {}) as Dictionary
	_normalize_supply_reward_state()

	if not owned_spinner_ids.has("player_basic"):
		owned_spinner_ids.append("player_basic")
	if not owned_spinner_ids.has(selected_spinner_id):
		selected_spinner_id = "player_basic"
	_sync_rune_inventory()


func _sync_rune_inventory() -> void:
	var valid_owned: Array[String] = []
	for rune_id: String in owned_rune_ids:
		if rune_defs.has(rune_id) and not valid_owned.has(rune_id):
			valid_owned.append(rune_id)
	owned_rune_ids = valid_owned
	for rune_id: String in DEFAULT_OWNED_RUNE_IDS:
		if rune_defs.has(rune_id) and not owned_rune_ids.has(rune_id):
			owned_rune_ids.append(rune_id)
	for i in equipped_rune_ids.size():
		if not equipped_rune_ids[i].is_empty() and (not rune_defs.has(equipped_rune_ids[i]) or not owned_rune_ids.has(equipped_rune_ids[i])):
			equipped_rune_ids[i] = ""


func _save_game() -> void:
	SaveManager.save_game({
		"coins": coins,
		"diamonds": diamonds,
		"current_level": current_level,
		"selected_spinner_id": selected_spinner_id,
		"owned_spinner_ids": owned_spinner_ids,
		"owned_rune_ids": owned_rune_ids,
		"rune_unlock_save_version": RUNE_UNLOCK_SAVE_VERSION,
		"equipped_rune_ids": equipped_rune_ids,
		"upgrade_levels": upgrade_levels,
		"drag_tutorial_completed": drag_tutorial_completed,
		"claimed_milestone_levels": claimed_milestone_levels,
		"last_seen_unix_time": last_seen_unix_time,
		"supply_reward_state": supply_reward_state
	})


func _to_string_array(value: Variant) -> Array[String]:
	var result: Array[String] = []
	if value is Array:
		for item: Variant in value:
			result.append(str(item))
	return result


func _to_fixed_string_array(value: Variant, target_size: int) -> Array[String]:
	var result: Array[String] = _to_string_array(value)
	while result.size() < target_size:
		result.append("")
	while result.size() > target_size:
		result.remove_at(result.size() - 1)
	return result


func _to_int_array(value: Variant) -> Array[int]:
	var result: Array[int] = []
	if value is Array:
		for item: Variant in value:
			result.append(int(item))
	return result


func _update_offline_reward_entry() -> void:
	var reward: Dictionary = _calculate_offline_reward()
	menu_root.call("configure_offline_reward", bool(reward.get("can_claim", false)), int(reward.get("minutes", 0)))


func _open_offline_reward_panel() -> void:
	AudioManager.play("ui_panel_open")
	var reward: Dictionary = _calculate_offline_reward()
	pending_offline_reward = reward
	offline_reward_panel.visible = true
	offline_reward_panel.call(
		"configure",
		int(reward.get("minutes", 0)),
		int(reward.get("coins", 0)),
		int(reward.get("diamonds", 0)),
		bool(reward.get("can_claim", false))
	)


func _calculate_offline_reward() -> Dictionary:
	if not pending_offline_reward.is_empty():
		return pending_offline_reward

	var now_unix_time: int = _get_unix_time()
	var reward: Dictionary = GAME_RULES.calculate_offline_reward(
		last_seen_unix_time,
		now_unix_time,
		_get_level_reward(),
		OFFLINE_MIN_SECONDS,
		OFFLINE_MAX_SECONDS
	)
	if bool(reward.get("needs_timestamp_seed", false)):
		last_seen_unix_time = now_unix_time
		_save_game()
		reward.erase("needs_timestamp_seed")
	return reward


func _close_offline_reward_panel() -> void:
	AudioManager.play("ui_button_click")
	offline_reward_panel.visible = false
	if not bool(pending_offline_reward.get("can_claim", false)):
		pending_offline_reward.clear()


func _on_offline_reward_claim_requested() -> void:
	if pending_offline_reward.is_empty():
		return
	if not bool(pending_offline_reward.get("can_claim", false)):
		return
	var reward_coins: int = int(pending_offline_reward.get("coins", 0))
	var reward_diamonds: int = int(pending_offline_reward.get("diamonds", 0))
	coins += reward_coins
	diamonds += reward_diamonds
	if reward_coins > 0:
		_play_coin_reward_audio(reward_coins)
	AudioManager.play("reward_claim")
	pending_offline_reward.clear()
	offline_reward_panel.visible = false
	last_seen_unix_time = _get_unix_time()
	_save_game()
	_update_menu_ui()
	queue_redraw()


func _open_supply_reward_panel(currency_id: String) -> void:
	AudioManager.play("ui_panel_open")
	_normalize_supply_reward_state()
	var panel_data: Dictionary = _get_supply_panel_data(currency_id)
	supply_reward_panel.visible = true
	supply_reward_panel.call("configure", panel_data)


func _close_supply_reward_panel() -> void:
	AudioManager.play("ui_button_click")
	supply_reward_panel.visible = false


func _on_supply_reward_claim_requested(currency_id: String) -> void:
	if currency_id not in ["coin", "diamond"]:
		return
	_normalize_supply_reward_state()
	if not _can_claim_supply_reward(currency_id):
		_open_supply_reward_panel(currency_id)
		return
	var amount: int = _get_supply_reward_amount(currency_id)
	if currency_id == "diamond":
		diamonds += amount
	else:
		coins += amount
		_play_coin_reward_audio(amount)
	_consume_supply_reward(currency_id)
	AudioManager.play("reward_claim")
	_save_game()
	_update_menu_ui()
	_open_supply_reward_panel(currency_id)
	queue_redraw()


func _get_supply_panel_data(currency_id: String) -> Dictionary:
	return {
		"currency_id": currency_id,
		"title": tr("supply.title") % _get_supply_currency_name(currency_id),
		"subtitle": tr("supply.subtitle"),
		"free": _get_supply_tier_data(currency_id)
	}


func _get_supply_tier_data(currency_id: String) -> Dictionary:
	return {
		"title": tr("supply.free"),
		"detail": "+%d %s\n%s" % [_get_supply_reward_amount(currency_id), _get_supply_currency_name(currency_id), _get_supply_free_status_text(currency_id)],
		"enabled": _can_claim_supply_reward(currency_id)
	}


func _get_supply_currency_name(currency_id: String) -> String:
	return tr("ui.diamond") if currency_id == "diamond" else tr("ui.coin")


func _get_supply_reward_amount(currency_id: String) -> int:
	return 20 if currency_id == "diamond" else _get_level_reward() * 4


func _can_claim_supply_reward(currency_id: String) -> bool:
	_refresh_supply_free_charges(currency_id)
	return int(_get_supply_currency_state(currency_id).get("free_charges", 0)) > 0


func _consume_supply_reward(currency_id: String) -> void:
	var currency_state: Dictionary = _get_supply_currency_state(currency_id)
	currency_state["free_charges"] = maxi(0, int(currency_state.get("free_charges", 0)) - 1)
	currency_state["free_last_refill_time"] = _get_unix_time()
	supply_reward_state[currency_id] = currency_state


func _get_supply_badges() -> Dictionary:
	return {
		"coin": _can_claim_supply_reward("coin"),
		"diamond": _can_claim_supply_reward("diamond")
	}


func _get_supply_free_status_text(currency_id: String) -> String:
	var charges: int = int(_get_supply_currency_state(currency_id).get("free_charges", 0))
	if charges > 0:
		return tr("supply.available") % [charges, SUPPLY_FREE_MAX_CHARGES]
	var remain_seconds: int = _get_supply_free_remaining_seconds(currency_id)
	var remain_hours: int = remain_seconds / 3600
	var remain_minutes: int = (remain_seconds % 3600) / 60
	return tr("supply.recover_in") % [remain_hours, remain_minutes]


func _get_supply_free_remaining_seconds(currency_id: String) -> int:
	var currency_state: Dictionary = _get_supply_currency_state(currency_id)
	var last_refill_time: int = int(currency_state.get("free_last_refill_time", _get_unix_time()))
	var elapsed_seconds: int = max(0, _get_unix_time() - last_refill_time)
	return maxi(0, SUPPLY_FREE_COOLDOWN_SECONDS - elapsed_seconds)


func _normalize_supply_reward_state() -> void:
	var normalized: Dictionary = {}
	for currency_id: String in ["coin", "diamond"]:
		var saved: Dictionary = _get_supply_currency_state(currency_id)
		normalized[currency_id] = {
			"free_charges": clampi(int(saved.get("free_charges", SUPPLY_FREE_MAX_CHARGES)), 0, SUPPLY_FREE_MAX_CHARGES),
			"free_last_refill_time": int(saved.get("free_last_refill_time", _get_unix_time()))
		}
	supply_reward_state = normalized
	for currency_id: String in ["coin", "diamond"]:
		_refresh_supply_free_charges(currency_id)


func _get_supply_currency_state(currency_id: String) -> Dictionary:
	if not supply_reward_state.has(currency_id) or not (supply_reward_state[currency_id] is Dictionary):
		supply_reward_state[currency_id] = {}
	return supply_reward_state[currency_id] as Dictionary


func _refresh_supply_free_charges(currency_id: String) -> void:
	var currency_state: Dictionary = _get_supply_currency_state(currency_id)
	var charges: int = int(currency_state.get("free_charges", SUPPLY_FREE_MAX_CHARGES))
	if charges >= SUPPLY_FREE_MAX_CHARGES:
		currency_state["free_charges"] = SUPPLY_FREE_MAX_CHARGES
		currency_state["free_last_refill_time"] = _get_unix_time()
		supply_reward_state[currency_id] = currency_state
		return

	var last_refill_time: int = int(currency_state.get("free_last_refill_time", _get_unix_time()))
	var elapsed_seconds: int = max(0, _get_unix_time() - last_refill_time)
	if elapsed_seconds < SUPPLY_FREE_COOLDOWN_SECONDS:
		return

	var gained_charges: int = elapsed_seconds / SUPPLY_FREE_COOLDOWN_SECONDS
	charges = mini(SUPPLY_FREE_MAX_CHARGES, charges + gained_charges)
	currency_state["free_charges"] = charges
	currency_state["free_last_refill_time"] = last_refill_time + gained_charges * SUPPLY_FREE_COOLDOWN_SECONDS
	if charges >= SUPPLY_FREE_MAX_CHARGES:
		currency_state["free_last_refill_time"] = _get_unix_time()
	supply_reward_state[currency_id] = currency_state


func _get_unix_time() -> int:
	return int(Time.get_unix_time_from_system())


func _play_coin_reward_audio(coin_amount: int) -> void:
	coin_audio_sequence += 1
	var sequence_id: int = coin_audio_sequence

	var tick_count: int = clampi(4 + coin_amount / 30, 5, COIN_TICK_MAX_COUNT)
	for i in tick_count:
		var delay: float = rng.randf_range(COIN_TICK_DELAY_MIN, COIN_TICK_DELAY_MAX) * float(i)
		get_tree().create_timer(delay).timeout.connect(_play_coin_tick_if_current.bind(sequence_id))


func _play_coin_tick_if_current(sequence_id: int) -> void:
	if sequence_id != coin_audio_sequence:
		return
	AudioManager.play("coin_pickup")


