extends "res://scripts/game/MainControllerBase.gd"

# Owns player progression, save-data marshalling, shop/rune actions, ads, and timed rewards.

const SUPPLY_FREE_COOLDOWN_SECONDS := 14400
const SUPPLY_FREE_MAX_CHARGES := 2
const SUPPLY_AD_DAILY_LIMIT := 5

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
	menu_root.call("configure", coins, diamonds, current_level, upgrade_data, _are_ad_entries_enabled(), _get_supply_badges())
	_update_offline_reward_entry()


func _on_upgrade_pressed(upgrade_id: String) -> void:
	var cost: int = _get_upgrade_cost(upgrade_id)
	if coins >= cost:
		coins -= cost
	elif not _are_ad_entries_enabled() or not _watch_rewarded_ad("upgrade_%s" % upgrade_id):
		return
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
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress, _are_ad_entries_enabled())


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
		"ad":
			if not _are_ad_entries_enabled():
				return
			if not _watch_rewarded_ad("unlock_spinner_%s" % spinner_id):
				return
			var progress: int = int(spinner_ad_unlock_progress.get(spinner_id, 0)) + 1
			var required_count: int = int(unlock.get("count", 1))
			spinner_ad_unlock_progress[spinner_id] = progress
			_save_game()
			if progress < required_count:
				spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress, _are_ad_entries_enabled())
				return
		_:
			if coins < cost:
				return
			coins -= cost
	owned_spinner_ids.append(spinner_id)
	selected_spinner_id = spinner_id
	AudioManager.play("upgrade_buy")
	_save_game()
	_update_menu_ui()
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress, _are_ad_entries_enabled())
	queue_redraw()


func _on_spinner_select_requested(spinner_id: String) -> void:
	if not owned_spinner_ids.has(spinner_id):
		return
	selected_spinner_id = spinner_id
	AudioManager.play("ui_item_select")
	_save_game()
	_update_menu_ui()
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress, _are_ad_entries_enabled())
	queue_redraw()


func _open_rune_panel() -> void:
	AudioManager.play("ui_panel_open")
	rune_panel.visible = true
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds, _are_ad_entries_enabled())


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
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds, _are_ad_entries_enabled())
	queue_redraw()


func _on_rune_unequip_requested(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= equipped_rune_ids.size():
		return
	equipped_rune_ids[slot_index] = ""
	AudioManager.play("ui_item_select")
	_save_game()
	_update_menu_ui()
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds, _are_ad_entries_enabled())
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
		"ad":
			if not _are_ad_entries_enabled():
				return
			if not _watch_rewarded_ad("unlock_rune_%s" % rune_id):
				return
		_:
			if coins < cost:
				return
			coins -= cost
	owned_rune_ids.append(rune_id)
	AudioManager.play("upgrade_buy")
	_save_game()
	_update_menu_ui()
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds, _are_ad_entries_enabled())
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


func _watch_rewarded_ad(_placement_id: String) -> bool:
	return AdManager.show_rewarded_ad(_placement_id)


func _are_ad_entries_enabled() -> bool:
	if AdManager.has_method("are_ad_entries_enabled"):
		return bool(AdManager.call("are_ad_entries_enabled"))
	return true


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

	var saved_ad_progress: Dictionary = data.get("spinner_ad_unlock_progress", {})
	spinner_ad_unlock_progress.clear()
	for key: Variant in saved_ad_progress.keys():
		spinner_ad_unlock_progress[str(key)] = int(saved_ad_progress[key])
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
		"spinner_ad_unlock_progress": spinner_ad_unlock_progress,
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
		bool(reward.get("can_claim", false)),
		_are_ad_entries_enabled()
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


func _on_offline_reward_claim_requested(use_ad: bool) -> void:
	if pending_offline_reward.is_empty():
		return
	if not bool(pending_offline_reward.get("can_claim", false)):
		return
	var reward_coins: int = int(pending_offline_reward.get("coins", 0))
	var reward_diamonds: int = int(pending_offline_reward.get("diamonds", 0))
	if use_ad:
		if not _are_ad_entries_enabled():
			return
		if not _watch_rewarded_ad("offline_double_coins"):
			return
		reward_coins *= 2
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


func _on_supply_reward_claim_requested(currency_id: String, tier_id: String) -> void:
	_normalize_supply_reward_state()
	if not _can_claim_supply_reward(currency_id, tier_id):
		_open_supply_reward_panel(currency_id)
		return

	if tier_id != "free":
		if not _are_ad_entries_enabled():
			return
		if not _watch_rewarded_ad(_get_supply_ad_placement(currency_id, tier_id)):
			return

	var amount: int = _get_supply_reward_amount(currency_id, tier_id)
	if currency_id == "diamond":
		diamonds += amount
	else:
		coins += amount
		_play_coin_reward_audio(amount)

	_consume_supply_reward(currency_id, tier_id)
	AudioManager.play("reward_claim")
	_save_game()
	_update_menu_ui()
	_open_supply_reward_panel(currency_id)
	queue_redraw()


func _get_supply_panel_data(currency_id: String) -> Dictionary:
	var display_name: String = _get_supply_currency_name(currency_id)
	return {
		"currency_id": currency_id,
		"title": tr("supply.title") % display_name,
		"subtitle": tr("supply.subtitle"),
		"free": _get_supply_tier_data(currency_id, "free"),
		"normal_ad": _get_supply_tier_data(currency_id, "normal_ad"),
		"premium_ad": _get_supply_tier_data(currency_id, "premium_ad")
	}


func _get_supply_tier_data(currency_id: String, tier_id: String) -> Dictionary:
	var amount: int = _get_supply_reward_amount(currency_id, tier_id)
	var enabled: bool = _can_claim_supply_reward(currency_id, tier_id)
	var title: String
	var detail: String
	match tier_id:
		"free":
			title = tr("supply.free")
			detail = "+%d %s\n%s" % [amount, _get_supply_currency_name(currency_id), _get_supply_free_status_text(currency_id)]
		"normal_ad":
			title = tr("supply.normal_ad")
			detail = "%s\n+%d %s\n%s" % [
				tr("supply.watch_ad"),
				amount,
				_get_supply_currency_name(currency_id),
				tr("supply.today") % [_get_supply_ad_remaining(currency_id, tier_id), SUPPLY_AD_DAILY_LIMIT]
			]
		_:
			title = tr("supply.premium_ad")
			detail = "%s\n+%d %s\n%s" % [
				tr("supply.premium_watch_ad"),
				amount,
				_get_supply_currency_name(currency_id),
				tr("supply.today") % [_get_supply_ad_remaining(currency_id, tier_id), SUPPLY_AD_DAILY_LIMIT]
			]
	return {
		"title": title,
		"detail": detail,
		"enabled": enabled
	}


func _get_supply_currency_name(currency_id: String) -> String:
	return tr("ui.diamond") if currency_id == "diamond" else tr("ui.coin")


func _get_supply_reward_amount(currency_id: String, tier_id: String) -> int:
	var level_reward: int = _get_level_reward()
	if currency_id == "diamond":
		return _get_supply_diamond_reward_amount(tier_id)
	return int(round(level_reward * _get_supply_coin_reward_multiplier(tier_id)))


func _get_supply_diamond_reward_amount(tier_id: String) -> int:
	match tier_id:
		"free":
			return 20
		"normal_ad":
			return 40
		_:
			return 100


func _get_supply_coin_reward_multiplier(tier_id: String) -> float:
	match tier_id:
		"free":
			return 4.0
		"normal_ad":
			return 10.0
		_:
			return 20.0

func _can_claim_supply_reward(currency_id: String, tier_id: String) -> bool:
	_refresh_supply_free_charges(currency_id)
	if tier_id == "free":
		return int(_get_supply_currency_state(currency_id).get("free_charges", 0)) > 0
	return _get_supply_ad_remaining(currency_id, tier_id) > 0 and _are_ad_entries_enabled()


func _consume_supply_reward(currency_id: String, tier_id: String) -> void:
	var currency_state: Dictionary = _get_supply_currency_state(currency_id)
	if tier_id == "free":
		currency_state["free_charges"] = maxi(0, int(currency_state.get("free_charges", 0)) - 1)
		currency_state["free_last_refill_time"] = _get_unix_time()
	else:
		_reset_supply_daily_counts_if_needed(currency_id)
		var used_key: String = "%s_used" % tier_id
		currency_state[used_key] = int(currency_state.get(used_key, 0)) + 1
	supply_reward_state[currency_id] = currency_state


func _get_supply_badges() -> Dictionary:
	return {
		"coin": _can_claim_supply_reward("coin", "free"),
		"diamond": _can_claim_supply_reward("diamond", "free")
	}


func _get_supply_ad_placement(currency_id: String, tier_id: String) -> String:
	return "supply_%s_%s" % [currency_id, "premium_long" if tier_id == "premium_ad" else "normal"]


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


func _get_supply_ad_remaining(currency_id: String, tier_id: String) -> int:
	_reset_supply_daily_counts_if_needed(currency_id)
	var currency_state: Dictionary = _get_supply_currency_state(currency_id)
	var used_key: String = "%s_used" % tier_id
	return maxi(0, SUPPLY_AD_DAILY_LIMIT - int(currency_state.get(used_key, 0)))


func _normalize_supply_reward_state() -> void:
	for currency_id_variant in ["coin", "diamond"]:
		var currency_id: String = str(currency_id_variant)
		var currency_state: Dictionary = _get_supply_currency_state(currency_id)
		if not currency_state.has("free_charges"):
			currency_state["free_charges"] = SUPPLY_FREE_MAX_CHARGES
		if not currency_state.has("free_last_refill_time"):
			currency_state["free_last_refill_time"] = _get_unix_time()
		if not currency_state.has("daily_key"):
			currency_state["daily_key"] = _get_current_day_key()
		if not currency_state.has("normal_ad_used"):
			currency_state["normal_ad_used"] = 0
		if not currency_state.has("premium_ad_used"):
			currency_state["premium_ad_used"] = 0
		supply_reward_state[currency_id] = currency_state
		_refresh_supply_free_charges(currency_id)
		_reset_supply_daily_counts_if_needed(currency_id)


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


func _reset_supply_daily_counts_if_needed(currency_id: String) -> void:
	var currency_state: Dictionary = _get_supply_currency_state(currency_id)
	var day_key: String = _get_current_day_key()
	if str(currency_state.get("daily_key", "")) == day_key:
		return
	currency_state["daily_key"] = day_key
	currency_state["normal_ad_used"] = 0
	currency_state["premium_ad_used"] = 0
	supply_reward_state[currency_id] = currency_state


func _get_current_day_key() -> String:
	var date: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(date["year"]), int(date["month"]), int(date["day"])]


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


