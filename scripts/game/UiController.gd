extends "res://scripts/game/MainControllerBase.gd"

# Owns HUD and panel scene instantiation plus signal wiring to feature controllers.

func _create_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)

	hud_root = Control.new()
	hud_root.name = "HUDRoot"
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(hud_root)

	_create_menu_ui()
	_create_battle_ui()
	_create_spinner_shop_ui()
	_create_rune_panel_ui()
	_create_offline_reward_panel_ui()
	_create_supply_reward_panel_ui()
	_create_reward_burst_effect()


func _create_menu_ui() -> void:
	menu_root = MAIN_MENU_SCENE.instantiate()
	hud_root.add_child(menu_root)
	menu_root.connect("start_requested", Callable(battle_controller, "_on_start_pressed"))
	menu_root.connect("upgrade_requested", Callable(economy_controller, "_on_upgrade_pressed"))
	menu_root.connect("offline_reward_requested", Callable(economy_controller, "_open_offline_reward_panel"))
	menu_root.connect("currency_supply_requested", Callable(economy_controller, "_open_supply_reward_panel"))
	menu_root.connect("shop_requested", Callable(economy_controller, "_open_spinner_shop"))
	menu_root.connect("rune_requested", Callable(economy_controller, "_open_rune_panel"))


func _create_battle_ui() -> void:
	battle_root = BATTLE_HUD_SCENE.instantiate()
	hud_root.add_child(battle_root)
	battle_root.connect("pause_requested", Callable(battle_controller, "_toggle_pause"))
	battle_root.connect("resume_requested", Callable(battle_controller, "_resume_battle"))
	battle_root.connect("restart_requested", Callable(battle_controller, "_restart_current_level"))
	battle_root.connect("menu_requested", Callable(battle_controller, "_show_menu"))
	battle_root.connect("result_primary_requested", Callable(reward_controller, "_on_result_primary_pressed"))
	battle_root.connect("result_ad_requested", Callable(reward_controller, "_on_result_ad_requested"))
	battle_root.connect("skill_requested", Callable(battle_controller, "_on_skill_pressed"))


func _create_spinner_shop_ui() -> void:
	spinner_shop = SPINNER_SHOP_SCENE.instantiate()
	spinner_shop.visible = false
	hud_root.add_child(spinner_shop)
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress, economy_controller._are_ad_entries_enabled())
	spinner_shop.connect("closed", Callable(economy_controller, "_close_spinner_shop"))
	spinner_shop.connect("unlock_requested", Callable(economy_controller, "_on_spinner_unlock_requested"))
	spinner_shop.connect("select_requested", Callable(economy_controller, "_on_spinner_select_requested"))


func _create_rune_panel_ui() -> void:
	rune_panel = RUNE_PANEL_SCENE.instantiate()
	rune_panel.visible = false
	hud_root.add_child(rune_panel)
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids, coins, diamonds, economy_controller._are_ad_entries_enabled())
	rune_panel.connect("closed", Callable(economy_controller, "_close_rune_panel"))
	rune_panel.connect("equip_requested", Callable(economy_controller, "_on_rune_equip_requested"))
	rune_panel.connect("unequip_requested", Callable(economy_controller, "_on_rune_unequip_requested"))
	rune_panel.connect("unlock_requested", Callable(economy_controller, "_on_rune_unlock_requested"))


func _create_offline_reward_panel_ui() -> void:
	offline_reward_panel = OFFLINE_REWARD_PANEL_SCENE.instantiate()
	offline_reward_panel.visible = false
	hud_root.add_child(offline_reward_panel)
	offline_reward_panel.connect("claim_requested", Callable(economy_controller, "_on_offline_reward_claim_requested"))
	offline_reward_panel.connect("closed", Callable(economy_controller, "_close_offline_reward_panel"))


func _create_supply_reward_panel_ui() -> void:
	supply_reward_panel = SUPPLY_REWARD_PANEL_SCENE.instantiate()
	supply_reward_panel.visible = false
	hud_root.add_child(supply_reward_panel)
	supply_reward_panel.connect("claim_requested", Callable(economy_controller, "_on_supply_reward_claim_requested"))
	supply_reward_panel.connect("closed", Callable(economy_controller, "_close_supply_reward_panel"))


func _create_reward_burst_effect() -> void:
	reward_burst_effect = REWARD_BURST_SCRIPT.new()
	hud_root.add_child(reward_burst_effect)
	reward_burst_effect.connect("completed", Callable(reward_controller, "_on_reward_burst_completed"))


