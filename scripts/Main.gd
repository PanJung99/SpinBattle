extends Node2D

const DESIGN_SIZE := Vector2(720, 1280)
const PLAYER_COLOR := Color(0.18, 0.75, 1.0)
const ENEMY_COLORS := [
	Color(1.0, 0.28, 0.24),
	Color(0.82, 0.38, 1.0),
	Color(1.0, 0.78, 0.16),
	Color(0.25, 0.95, 0.42)
]
const SPINNER_DATA_PATH := "res://data/spinners.json"
const LEVEL_DATA_PATH := "res://data/levels.json"
const RUNE_DATA_PATH := "res://data/runes.json"
const DAMAGE_NUMBER_SCRIPT = preload("res://scripts/effects/DamageNumber.gd")
const SCREEN_SHAKE_SCRIPT = preload("res://scripts/effects/ScreenShake.gd")
const REWARD_BURST_SCRIPT = preload("res://scripts/effects/RewardBurstEffect.gd")
const COLLISION_SPARK_EFFECT_SCRIPT = preload("res://scripts/effects/CollisionSparkEffect.gd")
const SPINNER_EXPLOSION_EFFECT_SCRIPT = preload("res://scripts/effects/SpinnerExplosionEffect.gd")
const BATTLE_ITEM_SCRIPT = preload("res://scripts/battle/BattleItem.gd")
const BATTLE_OBSTACLE_SCRIPT = preload("res://scripts/battle/BattleObstacle.gd")
const SPINNER_SHOP_SCENE: PackedScene = preload("res://scenes/ui/spinner_shop.tscn")
const RUNE_PANEL_SCENE: PackedScene = preload("res://scenes/ui/rune_panel.tscn")
const OFFLINE_REWARD_PANEL_SCENE: PackedScene = preload("res://scenes/ui/offline_reward_panel.tscn")
const MAIN_MENU_SCENE: PackedScene = preload("res://scenes/ui/main_menu.tscn")
const BATTLE_HUD_SCENE: PackedScene = preload("res://scenes/ui/battle_hud.tscn")
const MAIN_MENU_BACKGROUND_TEXTURE: Texture2D = preload("res://assets/ui/main_menu_circle_pattern_preview.png")
const COIN_ICON_TEXTURE: Texture2D = preload("res://assets/ui/currency/coin.png")
const DIAMOND_ICON_TEXTURE: Texture2D = preload("res://assets/ui/currency/diamond.png")
const OFFLINE_MIN_SECONDS := 300
const OFFLINE_MAX_SECONDS := 28800
const UPGRADE_ORDER: Array[String] = ["crit", "attack", "hp"]
const COLLISION_AUDIO_MIN_DAMAGE := 0.55
const COLLISION_AUDIO_COOLDOWN := 0.14
const COLLISION_AUDIO_FULL_DAMAGE := 5.0
const COLLISION_AUDIO_MIN_OFFSET_DB := -11.0
const HARD_SURFACE_AUDIO_MIN_SPEED := 90.0
const HARD_SURFACE_AUDIO_COOLDOWN := 0.16
const COLLISION_SPARK_MIN_DAMAGE := 1.35
const COLLISION_SPARK_FULL_DAMAGE := 7.0
const ARENA_BORDER_WIDTH := 7.0
const ARENA_GAP_DASH_COUNT := 8
const EDGE_POWER_SCREEN_PADDING := 24.0
const EDGE_POWER_MIN_DRAG_LENGTH := 72.0
const COIN_TICK_DELAY_MIN := 0.035
const COIN_TICK_DELAY_MAX := 0.095
const COIN_TICK_MAX_COUNT := 12
const DEFAULT_OWNED_RUNE_IDS: Array[String] = [
	"rune_speed_common", "rune_speed_rare", "rune_speed_epic",
	"rune_attack_common", "rune_attack_rare", "rune_attack_epic",
	"rune_hp_common", "rune_hp_rare", "rune_hp_epic",
	"rune_heavy_common", "rune_heavy_rare", "rune_heavy_epic",
	"rune_tough_common", "rune_tough_rare", "rune_tough_epic",
	"rune_light_common", "rune_light_rare", "rune_light_epic",
	"rune_rekindle", "rune_duel", "rune_shield"
]

var arena_center := Vector2.ZERO
var arena_radius := 280.0
var current_arena_gap: Dictionary = {}
var spinners: Array[Dictionary] = []
var battle_items: Array[Node2D] = []
var battle_obstacles: Array[Node2D] = []
var current_level := 1
var game_state := "menu"
var turn_owner := "player"
var turn_wait_timer := 0.0
var active_turn_spinner := -1
var enemy_aim_direction := Vector2.ZERO
var enemy_aim_power := 0.0
var enemy_aim_progress := 0.0
var is_dragging := false
var drag_pos := Vector2.ZERO
var drag_max_length := 180.0
var rng := RandomNumberGenerator.new()
var coins := 200
var diamonds := 80
var selected_spinner_id := "player_basic"
var owned_spinner_ids: Array[String] = ["player_basic"]
var spinner_ad_unlock_progress: Dictionary = {}
var claimed_milestone_levels: Array[int] = []
var last_seen_unix_time := 0
var pending_offline_reward: Dictionary = {}
var owned_rune_ids: Array[String] = DEFAULT_OWNED_RUNE_IDS.duplicate()
var equipped_rune_ids: Array[String] = ["", "", ""]
var upgrade_levels := {
	"crit": 1,
	"attack": 1,
	"hp": 1
}
var menu_spinner_angle := 0.0
var last_eliminated_position := Vector2.ZERO
var pending_result_text := ""
var pending_result_primary_text := ""

var hud_layer: CanvasLayer
var screen_shake: Node
var hud_root: Control
var menu_root: Control
var battle_root: Control
var reward_burst_effect: Control
var spinner_shop: Control
var rune_panel: Control
var offline_reward_panel: Control
var draw_font: Font = SystemFont.new()
var spinner_defs: Dictionary = {}
var level_configs: Array = []
var rune_defs: Dictionary = {}
var spinner_texture_cache: Dictionary = {}
var collision_audio_cooldowns: Dictionary = {}
var hard_surface_audio_cooldowns: Dictionary = {}
var coin_audio_sequence := 0


func _ready() -> void:
	rng.randomize()
	_load_game_data()
	_load_save_data()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_setup_window()
	_create_glow_environment()
	_create_camera_effects()
	_create_hud()
	_update_layout()
	_show_menu()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		last_seen_unix_time = _get_unix_time()
		_save_game()


func _setup_window() -> void:
	get_window().min_size = Vector2i(360, 640)


func _create_glow_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.glow_enabled = true
	environment.glow_normalized = false
	environment.glow_intensity = 0.70
	environment.glow_strength = 0.86
	environment.glow_bloom = 0.045
	environment.glow_mix = 0.22
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_hdr_threshold = 0.92
	environment.glow_hdr_scale = 1.65
	environment.glow_hdr_luminance_cap = 10.0
	world_environment.environment = environment
	add_child(world_environment)


func _create_camera_effects() -> void:
	screen_shake = SCREEN_SHAKE_SCRIPT.new()
	add_child(screen_shake)
	screen_shake.call("setup", self)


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
	_create_reward_burst_effect()


func _create_menu_ui() -> void:
	menu_root = MAIN_MENU_SCENE.instantiate()
	hud_root.add_child(menu_root)
	menu_root.connect("start_requested", _on_start_pressed)
	menu_root.connect("upgrade_requested", _on_upgrade_pressed)
	menu_root.connect("offline_reward_requested", _open_offline_reward_panel)
	menu_root.connect("shop_requested", _open_spinner_shop)
	menu_root.connect("rune_requested", _open_rune_panel)


func _create_battle_ui() -> void:
	battle_root = BATTLE_HUD_SCENE.instantiate()
	hud_root.add_child(battle_root)
	battle_root.connect("pause_requested", _toggle_pause)
	battle_root.connect("resume_requested", _resume_battle)
	battle_root.connect("restart_requested", _restart_current_level)
	battle_root.connect("menu_requested", _show_menu)
	battle_root.connect("result_primary_requested", _on_result_primary_pressed)


func _create_spinner_shop_ui() -> void:
	spinner_shop = SPINNER_SHOP_SCENE.instantiate()
	spinner_shop.visible = false
	hud_root.add_child(spinner_shop)
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress)
	spinner_shop.connect("closed", _close_spinner_shop)
	spinner_shop.connect("unlock_requested", _on_spinner_unlock_requested)
	spinner_shop.connect("select_requested", _on_spinner_select_requested)


func _create_rune_panel_ui() -> void:
	rune_panel = RUNE_PANEL_SCENE.instantiate()
	rune_panel.visible = false
	hud_root.add_child(rune_panel)
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids)
	rune_panel.connect("closed", _close_rune_panel)
	rune_panel.connect("equip_requested", _on_rune_equip_requested)
	rune_panel.connect("unequip_requested", _on_rune_unequip_requested)


func _create_offline_reward_panel_ui() -> void:
	offline_reward_panel = OFFLINE_REWARD_PANEL_SCENE.instantiate()
	offline_reward_panel.visible = false
	hud_root.add_child(offline_reward_panel)
	offline_reward_panel.connect("claim_requested", _on_offline_reward_claim_requested)
	offline_reward_panel.connect("closed", _close_offline_reward_panel)


func _create_reward_burst_effect() -> void:
	reward_burst_effect = REWARD_BURST_SCRIPT.new()
	hud_root.add_child(reward_burst_effect)
	reward_burst_effect.connect("completed", _on_reward_burst_completed)


func _on_viewport_size_changed() -> void:
	_update_layout()


func _update_layout() -> void:
	var size := get_viewport_rect().size
	arena_center = Vector2(size.x * 0.5, size.y * 0.47)
	arena_radius = min(size.x * 0.39, size.y * 0.27)
	queue_redraw()


func _show_menu() -> void:
	game_state = "menu"
	AudioManager.stop_music()
	AudioManager.stop_ambience()
	AudioManager.play("bgm_menu")
	is_dragging = false
	spinners.clear()
	_clear_battle_items()
	_clear_battle_obstacles()
	menu_root.visible = true
	battle_root.visible = false
	battle_root.call("hide_result")
	battle_root.call("hide_pause")
	_update_menu_ui()
	queue_redraw()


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
	menu_root.call("configure", coins, diamonds, current_level, upgrade_data)
	_update_offline_reward_entry()


func _start_level(level: int) -> void:
	current_level = maxi(1, level)
	AudioManager.play("run_start")
	AudioManager.play("bgm_battle")
	AudioManager.play("amb_battle")
	_save_game()
	game_state = "playing"
	collision_audio_cooldowns.clear()
	hard_surface_audio_cooldowns.clear()
	pending_result_text = ""
	pending_result_primary_text = ""
	reward_burst_effect.call("clear")
	turn_owner = "player"
	turn_wait_timer = 0.0
	active_turn_spinner = 0
	last_eliminated_position = arena_center
	is_dragging = false
	battle_root.call("hide_result")
	battle_root.call("hide_pause")
	_clear_battle_items()
	_clear_battle_obstacles()
	_load_level_arena_gap()
	menu_root.visible = false
	battle_root.visible = true
	battle_root.call("set_level", current_level)
	_spawn_spinners()
	_spawn_level_obstacles()
	_begin_player_turn()
	queue_redraw()


func _spawn_spinners() -> void:
	spinners.clear()
	var player_pos: Vector2 = arena_center + Vector2(0, arena_radius * 0.48)
	spinners.append(_make_spinner_from_def(selected_spinner_id, player_pos, _get_player_stats(), true))

	var config: Dictionary = _get_current_level_template()
	var enemies: Array = config["enemies"]
	for i in enemies.size():
		var enemy: Dictionary = enemies[i]
		var angle: float = float(enemy.get("angle", -PI * 0.5 + (i - (enemies.size() - 1) * 0.5) * 0.62))
		var distance: float = float(enemy.get("distance", 0.46))
		var pos: Vector2 = arena_center + Vector2(cos(angle), sin(angle)) * arena_radius * distance
		spinners.append(_make_spinner_from_def(str(enemy["spinner"]), pos, _get_scaled_enemy_overrides(enemy), false))


func _load_level_arena_gap() -> void:
	current_arena_gap = {}
	var config: Dictionary = _get_current_level_template()
	if config.has("arena_gap"):
		current_arena_gap = (config["arena_gap"] as Dictionary).duplicate(true)


func _get_current_level_template() -> Dictionary:
	if level_configs.is_empty():
		return {"enemies": [{"spinner": "enemy_light"}]}
	var template_index: int = (current_level - 1) % level_configs.size()
	return level_configs[template_index]


func _get_scaled_enemy_overrides(enemy: Dictionary) -> Dictionary:
	var def_id: String = str(enemy["spinner"])
	var def: Dictionary = spinner_defs.get(def_id, {})
	var scale: float = _get_enemy_level_scale()
	var scaled_enemy: Dictionary = enemy.duplicate(true)
	scaled_enemy["hp"] = float(enemy.get("hp", def.get("hp", 40.0))) * scale
	scaled_enemy["attack"] = float(enemy.get("attack", def.get("attack", 1.0))) * (1.0 + (scale - 1.0) * 0.55)
	scaled_enemy["power"] = float(enemy.get("power", def.get("power", 700.0))) * minf(1.0 + (scale - 1.0) * 0.18, 1.55)
	return scaled_enemy


func _get_enemy_level_scale() -> float:
	return 1.0 + max(0, current_level - 1) * 0.055


func _make_spinner(spinner_name: String, pos: Vector2, radius: float, hp: float, mass: float, power: float, color: Color, is_player: bool) -> Dictionary:
	return {
		"name": spinner_name,
		"pos": pos,
		"vel": Vector2.ZERO,
		"radius": radius,
		"hp": hp,
		"max_hp": hp,
		"attack": 1.0,
		"mass": mass,
		"power": power,
		"friction": 0.985,
		"color": color,
		"image_path": "",
		"is_player": is_player,
		"active": true,
		"angle": rng.randf_range(0.0, TAU),
		"spin_speed": rng.randf_range(4.8, 7.8),
		"ai_cooldown": rng.randf_range(0.5, 1.4),
		"damage_reduction": 0.0,
		"shield_charges": 0,
		"revive_charges": 0,
		"duel_attack_multiplier": 0.0
	}


func _make_spinner_from_def(def_id: String, pos: Vector2, overrides: Dictionary, is_player: bool) -> Dictionary:
	var def: Dictionary = spinner_defs.get(def_id, {})
	var spinner_name: String = str(overrides.get("name", def.get("name", def_id)))
	var radius: float = float(overrides.get("radius", def.get("radius", 36.0)))
	var hp: float = float(overrides.get("hp", def.get("hp", 40.0)))
	var mass: float = float(overrides.get("mass", def.get("mass", 1.0)))
	var power: float = float(overrides.get("power", def.get("power", 700.0)))
	var attack: float = float(overrides.get("attack", def.get("attack", 1.0)))
	var color: Color = Color(str(overrides.get("color", def.get("color", "#ffffff"))))
	var spinner: Dictionary = _make_spinner(spinner_name, pos, radius, hp, mass, power, color, is_player)
	spinner["attack"] = attack
	spinner["friction"] = float(overrides.get("friction", def.get("friction", 0.985)))
	spinner["image_path"] = str(overrides.get("image_path", def.get("image_path", "")))
	spinner["def_id"] = def_id
	spinner["damage_reduction"] = float(overrides.get("damage_reduction", 0.0))
	spinner["shield_charges"] = int(overrides.get("shield_charges", 0))
	spinner["revive_charges"] = int(overrides.get("revive_charges", 0))
	spinner["duel_attack_multiplier"] = float(overrides.get("duel_attack_multiplier", 0.0))
	return spinner


func _load_game_data() -> void:
	spinner_defs = _load_json_dictionary(SPINNER_DATA_PATH)
	rune_defs = _load_json_dictionary(RUNE_DATA_PATH)
	level_configs = _load_json_array(LEVEL_DATA_PATH)
	if level_configs.is_empty():
		level_configs = [{"enemies": [{"spinner": "enemy_light"}]}]


func _load_json_dictionary(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("无法读取 Dictionary JSON: %s" % path)
	return {}


func _load_json_array(path: String) -> Array:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Array:
		return parsed
	push_error("无法读取 Array JSON: %s" % path)
	return []


func _physics_process(delta: float) -> void:
	if game_state == "menu":
		menu_spinner_angle += delta * 1.1
		queue_redraw()
		return

	if game_state != "playing":
		return

	_update_collision_audio_cooldowns(delta)
	_update_hard_surface_audio_cooldowns(delta)
	_update_movement(delta)
	_solve_arena_boundary()
	_solve_obstacle_collisions()
	_solve_spinner_collisions()
	_check_battle_item_pickups()
	_check_elimination()
	_check_result()
	if game_state == "playing":
		_update_turn_flow(delta)
	queue_redraw()


func _update_turn_flow(delta: float) -> void:
	if turn_owner == "player":
		return

	if not _is_board_settled():
		return

	if turn_owner == "enemy_aiming":
		_update_enemy_aim(delta)
		return

	turn_wait_timer -= delta
	if turn_wait_timer > 0.0:
		return

	if turn_owner == "enemy_wait":
		_prepare_enemy_turn()
	elif turn_owner == "enemy_moving":
		_begin_player_turn()


func _begin_player_turn() -> void:
	turn_owner = "player"
	active_turn_spinner = 0
	turn_wait_timer = 0.0
	battle_root.call("set_hint", "你的回合：拖拽蓝色陀螺，松手发射")
	_spawn_random_battle_item()


func _begin_enemy_wait() -> void:
	turn_owner = "enemy_wait"
	active_turn_spinner = -1
	enemy_aim_direction = Vector2.ZERO
	enemy_aim_power = 0.0
	enemy_aim_progress = 0.0
	turn_wait_timer = 0.65
	battle_root.call("set_hint", "敌方回合")


func _prepare_enemy_turn() -> void:
	var enemy_index: int = _pick_enemy_turn_spinner()
	if enemy_index == -1:
		_begin_player_turn()
		return

	var player: Dictionary = _get_player()
	if player.is_empty() or not player["active"]:
		return

	_spawn_random_battle_item()
	var dir: Vector2 = (player["pos"] - spinners[enemy_index]["pos"]).normalized()
	dir = dir.rotated(rng.randf_range(-0.28, 0.28))
	active_turn_spinner = enemy_index
	enemy_aim_direction = dir
	enemy_aim_power = float(spinners[enemy_index]["power"]) * rng.randf_range(0.95, 1.18)
	enemy_aim_progress = 0.0
	turn_owner = "enemy_aiming"
	turn_wait_timer = 0.58
	battle_root.call("set_hint", "敌方瞄准中")
	queue_redraw()


func _update_enemy_aim(delta: float) -> void:
	enemy_aim_progress = clampf(enemy_aim_progress + delta / 0.58, 0.0, 1.0)
	turn_wait_timer -= delta
	if turn_wait_timer > 0.0:
		queue_redraw()
		return
	_start_enemy_turn()


func _start_enemy_turn() -> void:
	if active_turn_spinner < 1 or active_turn_spinner >= spinners.size():
		_begin_player_turn()
		return
	if not spinners[active_turn_spinner]["active"]:
		_begin_player_turn()
		return
	spinners[active_turn_spinner]["vel"] = enemy_aim_direction * enemy_aim_power
	AudioManager.play("enemy_launch")
	turn_owner = "enemy_moving"
	turn_wait_timer = 0.45
	enemy_aim_progress = 0.0


func _pick_enemy_turn_spinner() -> int:
	var alive_indices: Array[int] = []
	for i in range(1, spinners.size()):
		if spinners[i]["active"]:
			alive_indices.append(i)
	if alive_indices.is_empty():
		return -1
	return alive_indices[rng.randi_range(0, alive_indices.size() - 1)]


func _is_board_settled() -> bool:
	for spinner in spinners:
		if spinner["active"] and spinner["vel"].length() > 42.0:
			return false
	return true


func _update_movement(delta: float) -> void:
	for i in spinners.size():
		if not spinners[i]["active"]:
			continue
		spinners[i]["pos"] += spinners[i]["vel"] * delta
		spinners[i]["vel"] *= pow(spinners[i]["friction"] * 0.996, delta * 60.0)
		if spinners[i]["vel"].length() < 24.0:
			spinners[i]["vel"] = Vector2.ZERO
		spinners[i]["angle"] += spinners[i]["spin_speed"] * delta


func _solve_spinner_collisions() -> void:
	for a in spinners.size():
		if not spinners[a]["active"]:
			continue
		for b in range(a + 1, spinners.size()):
			if not spinners[b]["active"]:
				continue

			var pos_a: Vector2 = spinners[a]["pos"]
			var pos_b: Vector2 = spinners[b]["pos"]
			var vel_a: Vector2 = spinners[a]["vel"]
			var vel_b: Vector2 = spinners[b]["vel"]
			var was_player_a: bool = bool(spinners[a].get("is_player", false))
			var was_player_b: bool = bool(spinners[b].get("is_player", false))
			var radius_a: float = spinners[a]["radius"]
			var radius_b: float = spinners[b]["radius"]
			var mass_a: float = spinners[a]["mass"]
			var mass_b: float = spinners[b]["mass"]
			var attack_a: float = _get_effective_attack(a)
			var attack_b: float = _get_effective_attack(b)
			var delta_pos: Vector2 = pos_b - pos_a
			var distance: float = maxf(delta_pos.length(), 0.001)
			var min_distance: float = radius_a + radius_b
			if distance >= min_distance:
				continue

			var normal: Vector2 = delta_pos / distance
			var overlap: float = min_distance - distance
			var total_mass: float = mass_a + mass_b
			spinners[a]["pos"] = pos_a - normal * overlap * (mass_b / total_mass)
			spinners[b]["pos"] = pos_b + normal * overlap * (mass_a / total_mass)

			var rel_vel: Vector2 = vel_b - vel_a
			var vel_along_normal: float = rel_vel.dot(normal)
			if vel_along_normal > 0.0:
				continue

			var restitution: float = 0.88
			var impulse: float = -(1.0 + restitution) * vel_along_normal
			impulse /= (1.0 / mass_a) + (1.0 / mass_b)
			var impulse_vec: Vector2 = normal * impulse
			spinners[a]["vel"] = vel_a - impulse_vec / mass_a
			spinners[b]["vel"] = vel_b + impulse_vec / mass_b

			var base_damage: float = clampf(absf(impulse) * 0.014, 0.0, 9.0)
			var speed_a: float = vel_a.length()
			var speed_b: float = vel_b.length()
			var speed_total: float = maxf(speed_a + speed_b, 1.0)
			var attack_share_a: float = lerpf(0.50, 1.40, speed_a / speed_total)
			var attack_share_b: float = lerpf(0.50, 1.40, speed_b / speed_total)
			var damage_to_a: float = base_damage * attack_b * attack_share_b
			var damage_to_b: float = base_damage * attack_a * attack_share_a
			var crit_a: bool = _roll_player_crit(a)
			var crit_b: bool = _roll_player_crit(b)
			if crit_b:
				damage_to_a *= 1.8
			if crit_a:
				damage_to_b *= 1.8
			damage_to_a = _apply_spinner_damage(a, damage_to_a, crit_b)
			damage_to_b = _apply_spinner_damage(b, damage_to_b, crit_a)
			var max_damage: float = maxf(damage_to_a, damage_to_b)
			var is_crit_collision: bool = crit_a or crit_b
			_spawn_collision_sparks((spinners[a]["pos"] + spinners[b]["pos"]) * 0.5, normal, max_damage, is_crit_collision)
			_apply_collision_shake(max_damage, is_crit_collision)
			_try_play_spinner_collision_audio(a, b, max_damage, is_crit_collision)

			if was_player_a and not was_player_b and spinners[b]["hp"] <= 0.0 and not _try_consume_rekindle(b):
				spinners[a]["pos"] = pos_a
				spinners[a]["vel"] = vel_a
				_eliminate_spinner(b)
				continue
			if was_player_b and not was_player_a and spinners[a]["hp"] <= 0.0 and not _try_consume_rekindle(a):
				spinners[b]["pos"] = pos_b
				spinners[b]["vel"] = vel_b
				_eliminate_spinner(a)
				continue


func _update_collision_audio_cooldowns(delta: float) -> void:
	var expired_keys: Array[String] = []
	for key: Variant in collision_audio_cooldowns.keys():
		var remaining: float = float(collision_audio_cooldowns[key]) - delta
		if remaining <= 0.0:
			expired_keys.append(str(key))
		else:
			collision_audio_cooldowns[key] = remaining
	for key: String in expired_keys:
		collision_audio_cooldowns.erase(key)


func _update_hard_surface_audio_cooldowns(delta: float) -> void:
	var expired_keys: Array[String] = []
	for key: Variant in hard_surface_audio_cooldowns.keys():
		var remaining: float = float(hard_surface_audio_cooldowns[key]) - delta
		if remaining <= 0.0:
			expired_keys.append(str(key))
		else:
			hard_surface_audio_cooldowns[key] = remaining
	for key: String in expired_keys:
		hard_surface_audio_cooldowns.erase(key)


func _try_play_spinner_collision_audio(a: int, b: int, max_damage: float, is_crit_collision: bool) -> void:
	if max_damage < COLLISION_AUDIO_MIN_DAMAGE:
		return

	var pair_key: String = "%d:%d" % [mini(a, b), maxi(a, b)]
	if float(collision_audio_cooldowns.get(pair_key, 0.0)) > 0.0:
		return

	collision_audio_cooldowns[pair_key] = COLLISION_AUDIO_COOLDOWN
	var volume_offset_db: float = _get_collision_audio_volume_offset(max_damage)
	AudioManager.play("spinner_crit" if is_crit_collision else "spinner_collision", volume_offset_db)


func _try_play_hard_surface_audio(key: String, impact_speed: float) -> void:
	if impact_speed < HARD_SURFACE_AUDIO_MIN_SPEED:
		return
	if float(hard_surface_audio_cooldowns.get(key, 0.0)) > 0.0:
		return

	hard_surface_audio_cooldowns[key] = HARD_SURFACE_AUDIO_COOLDOWN
	var strength: float = clampf(inverse_lerp(HARD_SURFACE_AUDIO_MIN_SPEED, 420.0, impact_speed), 0.0, 1.0)
	var volume_offset_db: float = lerpf(-9.0, 0.0, strength)
	AudioManager.play("hard_surface_hit", volume_offset_db)


func _get_collision_audio_volume_offset(max_damage: float) -> float:
	var strength: float = inverse_lerp(COLLISION_AUDIO_MIN_DAMAGE, COLLISION_AUDIO_FULL_DAMAGE, max_damage)
	strength = clampf(strength, 0.0, 1.0)
	return lerpf(COLLISION_AUDIO_MIN_OFFSET_DB, 0.0, strength)


func _spawn_collision_sparks(collision_position: Vector2, normal: Vector2, max_damage: float, is_crit_collision: bool) -> void:
	if max_damage < COLLISION_SPARK_MIN_DAMAGE:
		return
	var strength: float = inverse_lerp(COLLISION_SPARK_MIN_DAMAGE, COLLISION_SPARK_FULL_DAMAGE, max_damage)
	strength = clampf(strength, 0.0, 1.0)
	var effect: Node2D = COLLISION_SPARK_EFFECT_SCRIPT.new()
	add_child(effect)
	effect.call("setup", collision_position, normal, strength, is_crit_collision)


func _spawn_spinner_explosion(spinner: Dictionary) -> void:
	var texture: Texture2D = _get_spinner_texture(str(spinner.get("image_path", "")))
	var effect: Node2D = SPINNER_EXPLOSION_EFFECT_SCRIPT.new()
	add_child(effect)
	effect.call("setup", spinner["pos"], texture, float(spinner["radius"]), float(spinner.get("spin_speed", 0.0)))


func _apply_spinner_damage(spinner_index: int, amount: float, is_crit: bool = false) -> float:
	if amount <= 0.0 or spinner_index < 0 or spinner_index >= spinners.size():
		return 0.0
	if int(spinners[spinner_index].get("shield_charges", 0)) > 0:
		spinners[spinner_index]["shield_charges"] = int(spinners[spinner_index]["shield_charges"]) - 1
		_spawn_status_text("护盾", spinners[spinner_index]["pos"], Color(0.35, 0.94, 1.0))
		return 0.0

	var reduction: float = clampf(float(spinners[spinner_index].get("damage_reduction", 0.0)), 0.0, 0.75)
	var final_damage: float = amount * (1.0 - reduction)
	spinners[spinner_index]["hp"] -= final_damage
	_spawn_damage_number(final_damage, spinners[spinner_index]["pos"], _get_damage_number_color(spinner_index, is_crit), is_crit)
	return final_damage


func _spawn_status_text(text: String, world_position: Vector2, color: Color) -> void:
	var number: Node2D = DAMAGE_NUMBER_SCRIPT.new()
	add_child(number)
	number.call("setup", 1.0, world_position + Vector2(randf_range(-10.0, 10.0), -30.0), color)
	number.set("custom_text", text)


func _get_effective_attack(spinner_index: int) -> float:
	var attack: float = float(spinners[spinner_index].get("attack", 1.0))
	if spinner_index == 0 and float(spinners[spinner_index].get("duel_attack_multiplier", 0.0)) > 0.0 and _get_alive_enemy_count() == 1:
		attack *= 1.0 + float(spinners[spinner_index]["duel_attack_multiplier"])
	return attack


func _get_alive_enemy_count() -> int:
	var alive_count := 0
	for i in range(1, spinners.size()):
		if spinners[i]["active"]:
			alive_count += 1
	return alive_count


func _spawn_damage_number(amount: float, world_position: Vector2, color: Color, is_crit: bool = false) -> void:
	if amount < 0.5:
		return
	var number: Node2D = DAMAGE_NUMBER_SCRIPT.new()
	add_child(number)
	number.call("setup", amount, world_position + Vector2(randf_range(-12.0, 12.0), -26.0), color)
	if is_crit:
		number.set("custom_text", "暴击 -%d" % maxi(1, int(round(amount))))


func _get_damage_number_color(spinner_index: int, is_crit: bool = false) -> Color:
	if is_crit:
		return Color(1.0, 0.48, 0.05)
	if spinner_index == 0:
		return Color(1.0, 0.25, 0.18)
	return Color(1.0, 0.86, 0.18)


func _roll_player_crit(attacker_index: int) -> bool:
	if attacker_index != 0:
		return false
	return rng.randf() < float(spinners[0].get("crit_chance", 0.0))


func _apply_collision_shake(damage: float, is_crit: bool) -> void:
	if damage < 3.0:
		return
	var shake_strength: float = clampf(damage * 0.65, 2.0, 9.0)
	var shake_duration: float = 0.11
	if is_crit:
		shake_strength *= 1.35
		shake_duration = 0.15
	screen_shake.call("shake", shake_strength, shake_duration)


func _solve_arena_boundary() -> void:
	for i in spinners.size():
		if not spinners[i]["active"]:
			continue

		var spinner_pos: Vector2 = spinners[i]["pos"]
		var spinner_radius: float = spinners[i]["radius"]
		var to_spinner: Vector2 = spinner_pos - arena_center
		var distance: float = maxf(to_spinner.length(), 0.001)
		var max_distance: float = arena_radius - spinner_radius
		if distance <= max_distance:
			continue

		var spinner_angle: float = to_spinner.angle()
		if _is_in_arena_gap(spinner_angle):
			if distance > arena_radius + spinner_radius * 0.65:
				last_eliminated_position = spinner_pos
				spinners[i]["active"] = false
				spinners[i]["vel"] = Vector2.ZERO
			continue

		var normal: Vector2 = to_spinner / distance
		spinners[i]["pos"] = arena_center + normal * max_distance

		var velocity: Vector2 = spinners[i]["vel"]
		var outward_speed: float = velocity.dot(normal)
		if outward_speed > 0.0:
			spinners[i]["vel"] = velocity - normal * outward_speed * 1.85
			spinners[i]["vel"] *= 0.88
			_try_play_hard_surface_audio("arena:%d" % i, outward_speed)


func _is_in_arena_gap(angle: float) -> bool:
	if current_arena_gap.is_empty():
		return false
	var gap_angle: float = float(current_arena_gap.get("angle", 0.0))
	var gap_width: float = float(current_arena_gap.get("width", 0.0))
	return absf(angle_difference(gap_angle, angle)) <= gap_width * 0.5


func _spawn_level_obstacles() -> void:
	_clear_battle_obstacles()
	if current_level < 5:
		return

	var obstacle_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	obstacle_rng.seed = current_level * 10007
	var obstacle_type: String = "bumper" if current_level >= 10 else "pillar"
	_add_seeded_obstacle(obstacle_rng, obstacle_type, 0)


func _add_seeded_obstacle(obstacle_rng: RandomNumberGenerator, obstacle_type: String, obstacle_index: int) -> void:
	var radius: float = 30.0 if obstacle_type == "bumper" else 34.0
	var position: Vector2 = _get_seeded_obstacle_position(obstacle_rng, radius, obstacle_index)
	var obstacle: Node2D = BATTLE_OBSTACLE_SCRIPT.new()
	add_child(obstacle)
	obstacle.call("setup", obstacle_type, position, radius)
	battle_obstacles.append(obstacle)


func _get_seeded_obstacle_position(obstacle_rng: RandomNumberGenerator, obstacle_radius: float, obstacle_index: int) -> Vector2:
	for _attempt in 24:
		var angle: float = obstacle_rng.randf_range(0.0, TAU)
		var distance: float = obstacle_rng.randf_range(arena_radius * 0.12, arena_radius * 0.52)
		var candidate: Vector2 = arena_center + Vector2(cos(angle), sin(angle)) * distance
		if _is_obstacle_position_clear(candidate, obstacle_radius):
			return candidate

	var fallback_angle: float = obstacle_index * TAU / 3.0
	return arena_center + Vector2(cos(fallback_angle), sin(fallback_angle)) * arena_radius * 0.35


func _is_obstacle_position_clear(candidate: Vector2, obstacle_radius: float) -> bool:
	if candidate.distance_to(arena_center) + obstacle_radius > arena_radius * 0.72:
		return false
	for spinner: Dictionary in spinners:
		if candidate.distance_to(spinner["pos"]) < obstacle_radius + float(spinner["radius"]) + 72.0:
			return false
	for obstacle: Node2D in battle_obstacles:
		if is_instance_valid(obstacle) and candidate.distance_to(obstacle.position) < obstacle_radius + float(obstacle.get("radius")) + 42.0:
			return false
	return true


func _solve_obstacle_collisions() -> void:
	for spinner_index in spinners.size():
		if not spinners[spinner_index]["active"]:
			continue

		for obstacle: Node2D in battle_obstacles:
			if not is_instance_valid(obstacle):
				continue
			var spinner_pos: Vector2 = spinners[spinner_index]["pos"]
			var spinner_radius: float = spinners[spinner_index]["radius"]
			var obstacle_radius: float = float(obstacle.get("radius"))
			var delta_pos: Vector2 = spinner_pos - obstacle.position
			var distance: float = maxf(delta_pos.length(), 0.001)
			var min_distance: float = spinner_radius + obstacle_radius
			if distance >= min_distance:
				continue

			var normal: Vector2 = delta_pos / distance
			var overlap: float = min_distance - distance
			spinners[spinner_index]["pos"] = spinner_pos + normal * overlap

			var velocity: Vector2 = spinners[spinner_index]["vel"]
			var outward_speed: float = velocity.dot(normal)
			if outward_speed < 0.0:
				var bounce_multiplier: float = obstacle.call("get_bounce_multiplier")
				spinners[spinner_index]["vel"] = (velocity - normal * outward_speed * 1.9) * bounce_multiplier
				var damage: float = 2.0 if str(obstacle.get("obstacle_type")) == "bumper" else 1.0
				_apply_spinner_damage(spinner_index, damage)
				if str(obstacle.get("obstacle_type")) == "bumper":
					AudioManager.play("bumper_bounce")
				else:
					_try_play_hard_surface_audio("pillar:%d:%d" % [spinner_index, obstacle.get_instance_id()], absf(outward_speed))


func _check_elimination() -> void:
	for i in spinners.size():
		if not spinners[i]["active"]:
			continue
		var spinner_hp: float = spinners[i]["hp"]
		if spinner_hp <= 0.0:
			if _try_consume_rekindle(i):
				continue
			_eliminate_spinner(i)


func _try_consume_rekindle(spinner_index: int) -> bool:
	if int(spinners[spinner_index].get("revive_charges", 0)) <= 0:
		return false
	spinners[spinner_index]["revive_charges"] = int(spinners[spinner_index]["revive_charges"]) - 1
	spinners[spinner_index]["hp"] = 1.0
	spinners[spinner_index]["vel"] = Vector2.ZERO
	_spawn_status_text("复燃", spinners[spinner_index]["pos"], Color(1.0, 0.46, 0.12))
	return true


func _eliminate_spinner(spinner_index: int) -> void:
	if not spinners[spinner_index]["active"]:
		return
	last_eliminated_position = spinners[spinner_index]["pos"]
	_spawn_spinner_explosion(spinners[spinner_index])
	spinners[spinner_index]["active"] = false
	spinners[spinner_index]["vel"] = Vector2.ZERO
	AudioManager.play("spinner_eliminated")


func _check_result() -> void:
	var player := _get_player()
	if player.is_empty() or not player["active"]:
		_show_result(false)
		return

	var alive_enemies := 0
	for i in range(1, spinners.size()):
		if spinners[i]["active"]:
			alive_enemies += 1

	if alive_enemies == 0:
		_show_result(true)


func _show_result(win: bool) -> void:
	game_state = "result"
	AudioManager.stop_music()
	AudioManager.stop_ambience()
	if not win:
		AudioManager.play("level_lose")
	_clear_battle_items()
	var reward: int = _get_level_reward()
	coins += reward
	var diamond_reward: int = 0
	var result_text: String
	var primary_text: String
	if win:
		var cleared_level: int = current_level
		diamond_reward = _claim_milestone_diamonds(cleared_level)
		result_text = "胜利  +%d 金币" % reward
		if diamond_reward > 0:
			result_text += "  +%d 钻石" % diamond_reward
		current_level += 1
		primary_text = "下一关"
		pending_result_text = result_text
		pending_result_primary_text = primary_text
		_play_reward_burst(reward, diamond_reward)
		_save_game()
		return
	else:
		result_text = "失败  +%d 金币" % reward
		primary_text = "重试"
	battle_root.call("show_result", result_text, primary_text)
	_save_game()


func _play_reward_burst(coin_reward: int, diamond_reward: int) -> void:
	var coin_target: Vector2 = menu_root.call("get_currency_target_position", "coin") as Vector2
	var diamond_target: Vector2 = menu_root.call("get_currency_target_position", "diamond") as Vector2
	var source_position: Vector2 = last_eliminated_position
	if source_position == Vector2.ZERO:
		source_position = arena_center
	if coin_reward > 0:
		_play_coin_reward_audio(coin_reward)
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


func _toggle_pause() -> void:
	if game_state == "playing":
		game_state = "paused"
		AudioManager.play("pause_open")
		battle_root.call("show_pause")
	elif game_state == "paused":
		_resume_battle()


func _on_result_primary_pressed() -> void:
	AudioManager.play("ui_button_click")
	_start_level(current_level)


func _resume_battle() -> void:
	if game_state != "paused":
		return
	game_state = "playing"
	battle_root.call("hide_pause")
	battle_root.call("set_hint", "你的回合：拖拽蓝色陀螺，松手发射" if turn_owner == "player" else "敌方回合")


func _restart_current_level() -> void:
	AudioManager.play("ui_button_click")
	_start_level(current_level)


func _spawn_random_battle_item() -> void:
	if game_state != "playing":
		return
	if _has_active_battle_item():
		return

	var item_type: String = "speed" if rng.randf() < 0.5 else "heal"
	var item_position: Vector2 = _get_random_item_position()
	var item: Node2D = BATTLE_ITEM_SCRIPT.new()
	add_child(item)
	item.call("setup", item_type, item_position)
	battle_items.append(item)


func _has_active_battle_item() -> bool:
	for i in range(battle_items.size() - 1, -1, -1):
		if is_instance_valid(battle_items[i]):
			return true
		battle_items.remove_at(i)
	return false


func _get_random_item_position() -> Vector2:
	for _attempt in 16:
		var angle: float = rng.randf_range(0.0, TAU)
		var distance: float = sqrt(rng.randf()) * arena_radius * 0.72
		var candidate: Vector2 = arena_center + Vector2(cos(angle), sin(angle)) * distance
		var is_clear: bool = true
		for spinner: Dictionary in spinners:
			if spinner["active"] and candidate.distance_to(spinner["pos"]) < float(spinner["radius"]) + 56.0:
				is_clear = false
				break
		if is_clear:
			return candidate
	return arena_center


func _check_battle_item_pickups() -> void:
	for i in range(battle_items.size() - 1, -1, -1):
		var item: Node2D = battle_items[i]
		if not is_instance_valid(item):
			battle_items.remove_at(i)
			continue

		for spinner_index in spinners.size():
			if not spinners[spinner_index]["active"]:
				continue

			var pickup_distance: float = float(spinners[spinner_index]["radius"]) + float(item.get("radius"))
			if spinners[spinner_index]["pos"].distance_to(item.position) <= pickup_distance:
				_apply_battle_item(spinner_index, str(item.get("item_type")), item.position)
				item.queue_free()
				battle_items.remove_at(i)
				break


func _apply_battle_item(spinner_index: int, item_type: String, item_position: Vector2) -> void:
	AudioManager.play("item_pickup")
	match item_type:
		"speed":
			var velocity: Vector2 = spinners[spinner_index]["vel"]
			var max_speed: float = float(spinners[spinner_index]["power"])
			var target_speed: float = max_speed * 0.8
			var capped_speed: float = max_speed * 1.2
			var direction: Vector2 = velocity.normalized()
			if direction.length() < 0.001:
				direction = (arena_center - spinners[spinner_index]["pos"]).normalized()
			var new_speed: float = minf(maxf(velocity.length(), target_speed) + max_speed * 0.12, capped_speed)
			spinners[spinner_index]["vel"] = direction * new_speed
			_spawn_floating_text("加速", item_position, Color(0.35, 0.8, 1.0))
		"heal":
			var heal_amount: float = 12.0
			var max_hp: float = spinners[spinner_index]["max_hp"]
			spinners[spinner_index]["hp"] = minf(max_hp, float(spinners[spinner_index]["hp"]) + heal_amount)
			_spawn_floating_text("+%d" % int(heal_amount), item_position, Color(0.28, 1.0, 0.42))


func _spawn_floating_text(text: String, world_position: Vector2, color: Color) -> void:
	var number: Node2D = DAMAGE_NUMBER_SCRIPT.new()
	add_child(number)
	number.call("setup", 1.0, world_position + Vector2(0, -24.0), color)
	number.set("amount", 0.0)
	number.set("custom_text", text)


func _clear_battle_items() -> void:
	for item in battle_items:
		if is_instance_valid(item):
			item.queue_free()
	battle_items.clear()


func _clear_battle_obstacles() -> void:
	for obstacle in battle_obstacles:
		if is_instance_valid(obstacle):
			obstacle.queue_free()
	battle_obstacles.clear()


func _on_start_pressed() -> void:
	AudioManager.play("ui_button_click")
	_start_level(current_level)


func _on_upgrade_pressed(upgrade_id: String) -> void:
	var cost: int = _get_upgrade_cost(upgrade_id)
	if coins >= cost:
		coins -= cost
	elif not _watch_rewarded_ad("upgrade_%s" % upgrade_id):
		return
	AudioManager.play("upgrade_buy")
	upgrade_levels[upgrade_id] += 1
	_save_game()
	_update_menu_ui()
	queue_redraw()


func _get_upgrade_cost(upgrade_id: String) -> int:
	var level: int = upgrade_levels[upgrade_id]
	return 50 + level * 35


func _get_upgrade_name(upgrade_id: String) -> String:
	match upgrade_id:
		"attack":
			return "攻击"
		"crit":
			return "暴击"
		"hp":
			return "血量"
		_:
			return upgrade_id


func _get_upgrade_value_text(upgrade_id: String, stats: Dictionary) -> String:
	match upgrade_id:
		"attack":
			return "%.2f" % float(stats["attack"])
		"crit":
			return "%.0f%%" % (float(stats["crit_chance"]) * 100.0)
		"hp":
			return "%.0f" % float(stats["hp"])
		_:
			return "-"


func _get_player_stats() -> Dictionary:
	var base: Dictionary = spinner_defs.get(selected_spinner_id, spinner_defs.get("player_basic", {}))
	var rune_modifiers: Dictionary = _get_equipped_rune_modifiers()
	var speed_multiplier: float = rune_modifiers["speed_multiplier"]
	var attack_multiplier: float = rune_modifiers["attack_multiplier"]
	var hp_multiplier: float = rune_modifiers["hp_multiplier"]
	var mass_multiplier: float = rune_modifiers["mass_multiplier"]

	return {
		"name": base.get("name", "赤刃"),
		"hp": (float(base.get("hp", 52.0)) + (int(upgrade_levels["hp"]) - 1) * 8.0) * hp_multiplier,
		"attack": (float(base.get("attack", 1.0)) + (int(upgrade_levels["attack"]) - 1) * 0.12) * attack_multiplier,
		"crit_chance": minf(0.35, 0.05 + (int(upgrade_levels["crit"]) - 1) * 0.01),
		"mass": maxf(0.35, float(base.get("mass", 1.0)) * mass_multiplier),
		"radius": float(base.get("radius", 38.0)),
		"power": float(base.get("power", 1640.0)) * speed_multiplier,
		"friction": float(base.get("friction", 0.985)),
		"image_path": str(base.get("image_path", "")),
		"color": base.get("color", "#2ec0ff"),
		"damage_reduction": rune_modifiers["damage_reduction"],
		"shield_charges": int(rune_modifiers["shield_charges"]),
		"revive_charges": int(rune_modifiers["revive_charges"]),
		"duel_attack_multiplier": rune_modifiers["duel_attack_multiplier"]
	}


func _get_equipped_rune_modifiers() -> Dictionary:
	var modifiers := {
		"speed_multiplier": 1.0,
		"attack_multiplier": 1.0,
		"hp_multiplier": 1.0,
		"mass_multiplier": 1.0,
		"damage_reduction": 0.0,
		"shield_charges": 0,
		"revive_charges": 0,
		"duel_attack_multiplier": 0.0
	}
	for rune_id: String in equipped_rune_ids:
		if rune_id.is_empty():
			continue
		var rune: Dictionary = rune_defs.get(rune_id, {})
		var effects: Dictionary = rune.get("effects", {})
		if effects.is_empty() and rune.has("effect"):
			effects[str(rune.get("effect", ""))] = float(rune.get("value", 0.0))
		for effect_key: Variant in effects.keys():
			var effect: String = str(effect_key)
			var value: float = float(effects[effect_key])
			match effect:
				"speed_multiplier", "attack_multiplier", "hp_multiplier", "mass_multiplier", "damage_reduction", "duel_attack_multiplier":
					modifiers[effect] += value
				"shield_charges", "revive_charges":
					modifiers[effect] += int(value)
	return modifiers


func _open_spinner_shop() -> void:
	AudioManager.play("ui_panel_open")
	spinner_shop.visible = true
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress)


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
			if not _watch_rewarded_ad("unlock_spinner_%s" % spinner_id):
				return
			var progress: int = int(spinner_ad_unlock_progress.get(spinner_id, 0)) + 1
			var required_count: int = int(unlock.get("count", 1))
			spinner_ad_unlock_progress[spinner_id] = progress
			_save_game()
			if progress < required_count:
				spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress)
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
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress)
	queue_redraw()


func _on_spinner_select_requested(spinner_id: String) -> void:
	if not owned_spinner_ids.has(spinner_id):
		return
	selected_spinner_id = spinner_id
	AudioManager.play("ui_item_select")
	_save_game()
	_update_menu_ui()
	spinner_shop.call("configure", spinner_defs, owned_spinner_ids, selected_spinner_id, coins, diamonds, spinner_ad_unlock_progress)
	queue_redraw()


func _open_rune_panel() -> void:
	AudioManager.play("ui_panel_open")
	rune_panel.visible = true
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids)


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
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids)
	queue_redraw()


func _on_rune_unequip_requested(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= equipped_rune_ids.size():
		return
	equipped_rune_ids[slot_index] = ""
	AudioManager.play("ui_item_select")
	_save_game()
	_update_menu_ui()
	rune_panel.call("configure", rune_defs, owned_rune_ids, equipped_rune_ids)
	queue_redraw()


func _get_level_reward() -> int:
	return 60 + current_level * 18


func _claim_milestone_diamonds(cleared_level: int) -> int:
	if cleared_level % 5 != 0 or claimed_milestone_levels.has(cleared_level):
		return 0
	var reward: int = 20
	diamonds += reward
	claimed_milestone_levels.append(cleared_level)
	return reward


func _watch_rewarded_ad(_placement_id: String) -> bool:
	return AdManager.show_rewarded_ad(_placement_id)


func _load_save_data() -> void:
	var data: Dictionary = SaveManager.load_save()
	if data.is_empty():
		return

	coins = int(data.get("coins", coins))
	diamonds = int(data.get("diamonds", diamonds))
	current_level = maxi(1, int(data.get("current_level", current_level)))
	last_seen_unix_time = int(data.get("last_seen_unix_time", last_seen_unix_time))
	selected_spinner_id = str(data.get("selected_spinner_id", selected_spinner_id))
	owned_spinner_ids = _to_string_array(data.get("owned_spinner_ids", owned_spinner_ids))
	owned_rune_ids = _to_string_array(data.get("owned_rune_ids", owned_rune_ids))
	equipped_rune_ids = _to_fixed_string_array(data.get("equipped_rune_ids", equipped_rune_ids), 3)
	claimed_milestone_levels = _to_int_array(data.get("claimed_milestone_levels", claimed_milestone_levels))

	var saved_upgrade_levels: Dictionary = data.get("upgrade_levels", {})
	for upgrade_id in upgrade_levels.keys():
		upgrade_levels[upgrade_id] = int(saved_upgrade_levels.get(upgrade_id, upgrade_levels[upgrade_id]))

	var saved_ad_progress: Dictionary = data.get("spinner_ad_unlock_progress", {})
	spinner_ad_unlock_progress.clear()
	for key: Variant in saved_ad_progress.keys():
		spinner_ad_unlock_progress[str(key)] = int(saved_ad_progress[key])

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
		if not equipped_rune_ids[i].is_empty() and not rune_defs.has(equipped_rune_ids[i]):
			equipped_rune_ids[i] = ""


func _save_game() -> void:
	SaveManager.save_game({
		"coins": coins,
		"diamonds": diamonds,
		"current_level": current_level,
		"selected_spinner_id": selected_spinner_id,
		"owned_spinner_ids": owned_spinner_ids,
		"owned_rune_ids": owned_rune_ids,
		"equipped_rune_ids": equipped_rune_ids,
		"upgrade_levels": upgrade_levels,
		"spinner_ad_unlock_progress": spinner_ad_unlock_progress,
		"claimed_milestone_levels": claimed_milestone_levels
		,
		"last_seen_unix_time": last_seen_unix_time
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

	if last_seen_unix_time <= 0:
		last_seen_unix_time = _get_unix_time()
		_save_game()
		return {
			"can_claim": false,
			"minutes": 0,
			"coins": 0,
			"diamonds": 0
		}

	var elapsed_seconds: int = clampi(_get_unix_time() - last_seen_unix_time, 0, OFFLINE_MAX_SECONDS)
	if elapsed_seconds < OFFLINE_MIN_SECONDS:
		return {
			"can_claim": false,
			"minutes": elapsed_seconds / 60,
			"coins": 0,
			"diamonds": 0
		}

	var minutes: int = elapsed_seconds / 60
	var base_reward: int = _get_level_reward()
	var reward_coins: int = int(floor(base_reward * minutes * 0.06))
	var reward_diamonds: int = mini(minutes / 120, 4)
	return {
		"can_claim": true,
		"minutes": minutes,
		"coins": reward_coins,
		"diamonds": reward_diamonds
	}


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


func _input(event: InputEvent) -> void:
	if game_state != "playing" or turn_owner != "player":
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var touch_pos := _event_position_to_canvas(touch.position)
		if touch.pressed:
			_try_begin_drag(touch_pos)
		elif is_dragging:
			_release_drag()
	elif event is InputEventScreenDrag and is_dragging:
		drag_pos = _event_position_to_canvas(event.position)
		queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse := event as InputEventMouseButton
		var mouse_pos := _event_position_to_canvas(mouse.position)
		if mouse.pressed:
			_try_begin_drag(mouse_pos)
		elif is_dragging:
			_release_drag()
	elif event is InputEventMouseMotion and is_dragging:
		drag_pos = _event_position_to_canvas(event.position)
		queue_redraw()


func _event_position_to_canvas(event_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * event_position


func _try_begin_drag(pointer_pos: Vector2) -> void:
	var player := _get_player()
	if player.is_empty() or not player["active"]:
		return
	if pointer_pos.distance_to(player["pos"]) <= player["radius"] * 2.0:
		is_dragging = true
		drag_pos = pointer_pos


func _release_drag() -> void:
	var player := _get_player()
	if player.is_empty():
		is_dragging = false
		return

	var launch_vec: Vector2 = player["pos"] - drag_pos
	var launch_distance: float = launch_vec.length()
	if launch_distance > 12.0:
		var effective_drag_max: float = _get_effective_drag_max_length(player["pos"], launch_vec)
		var launch_power_ratio: float = clampf(launch_distance / effective_drag_max, 0.0, 1.0)
		spinners[0]["vel"] = launch_vec.normalized() * player["power"] * launch_power_ratio
		AudioManager.play("spinner_launch")
		_begin_enemy_wait()
	is_dragging = false


func _get_effective_drag_max_length(player_pos: Vector2, launch_vec: Vector2) -> float:
	if launch_vec.length() < 0.001:
		return drag_max_length

	var pull_direction: Vector2 = -launch_vec.normalized()
	var distance_to_edge: float = _get_distance_to_viewport_edge(player_pos, pull_direction)
	var available_drag_distance: float = maxf(EDGE_POWER_MIN_DRAG_LENGTH, distance_to_edge - EDGE_POWER_SCREEN_PADDING)
	return minf(drag_max_length, available_drag_distance)


func _get_distance_to_viewport_edge(origin: Vector2, direction: Vector2) -> float:
	var viewport_size := get_viewport_rect().size
	var max_distance: float = INF

	if direction.x > 0.001:
		max_distance = minf(max_distance, (viewport_size.x - origin.x) / direction.x)
	elif direction.x < -0.001:
		max_distance = minf(max_distance, -origin.x / direction.x)

	if direction.y > 0.001:
		max_distance = minf(max_distance, (viewport_size.y - origin.y) / direction.y)
	elif direction.y < -0.001:
		max_distance = minf(max_distance, -origin.y / direction.y)

	return max_distance


func _get_player() -> Dictionary:
	if spinners.is_empty():
		return {}
	return spinners[0]


func _draw() -> void:
	if game_state == "menu":
		_draw_menu()
		return

	_draw_background()
	_draw_arena()
	for i in spinners.size():
		if not spinners[i]["active"]:
			continue
		_draw_spinner(spinners[i], i)
	if is_dragging:
		_draw_drag_arrow()
	if turn_owner == "enemy_aiming":
		_draw_enemy_aim_arrow()


func _draw_background() -> void:
	var rect := get_viewport_rect()
	draw_rect(rect, Color(0.12, 0.13, 0.15))
	var step := 120.0
	for x in range(-60, int(rect.size.x + step), int(step)):
		for y in range(-60, int(rect.size.y + step), int(step)):
			draw_circle(Vector2(x, y), 28.0, Color(0.23, 0.25, 0.28, 0.18))


func _draw_menu() -> void:
	var rect: Rect2 = get_viewport_rect()
	draw_rect(rect, Color(0.11, 0.12, 0.14))
	_draw_menu_background_texture(rect)
	var center: Vector2 = _get_menu_center(rect.size)
	_draw_menu_tech_rings(center)
	var stats: Dictionary = _get_player_stats()
	var preview: Dictionary = {
		"pos": center,
		"radius": 78.0,
		"hp": stats["hp"],
		"max_hp": stats["hp"],
		"color": Color(str(stats["color"])),
		"image_path": str(stats.get("image_path", "")),
		"active": true,
		"angle": menu_spinner_angle
	}
	_draw_spinner(preview)


func _get_menu_center(size: Vector2) -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.33)


func _draw_menu_background_texture(rect: Rect2) -> void:
	var texture_size: Vector2 = MAIN_MENU_BACKGROUND_TEXTURE.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	var scale: float = maxf(rect.size.x / texture_size.x, rect.size.y / texture_size.y)
	var draw_size: Vector2 = texture_size * scale
	var draw_position: Vector2 = rect.position + (rect.size - draw_size) * 0.5
	var draw_rect_target := Rect2(draw_position, draw_size)
	draw_texture_rect(MAIN_MENU_BACKGROUND_TEXTURE, draw_rect_target, false, Color(1.0, 1.0, 1.0, 0.72))


func _draw_menu_tech_rings(center: Vector2) -> void:
	var spin: float = menu_spinner_angle * 0.24
	draw_circle(center, 222.0, Color(0.04, 0.08, 0.11, 0.82))
	draw_circle(center, 178.0, Color(0.05, 0.14, 0.18, 0.40))
	draw_circle(center, 132.0, Color(0.10, 0.15, 0.19, 0.78))
	_draw_menu_main_glow_ring(center)

	for i in 5:
		var radius: float = 104.0 + i * 22.0
		var alpha: float = 0.095 - i * 0.010
		draw_arc(center, radius, 0.0, TAU, 256, Color(0.26, 0.78, 0.94, alpha), 0.45, true)

	for ring_index in 6:
		if ring_index == 1 or ring_index == 4:
			continue
		var radius: float = 112.0 + ring_index * 18.0
		var cluster_count: int = 2 + ring_index / 2
		for cluster_index in cluster_count:
			var cluster_angle: float = spin * (0.70 + ring_index * 0.12) + TAU * cluster_index / cluster_count
			cluster_angle += 0.12 * sin(float(cluster_index * 2 + ring_index))
			var line_count: int = 1
			for line_index in line_count:
				var start_angle: float = cluster_angle + line_index * 0.050
				var length: float = 0.42 + 0.12 * float((cluster_index + ring_index) % 3)
				var alpha: float = 0.22 - ring_index * 0.022
				draw_arc(center, radius, start_angle, start_angle + length, 42, Color(0.20, 0.90, 1.0, alpha), 0.46, true)

	for spoke_index in 12:
		var angle: float = spin * 0.45 + TAU * spoke_index / 12.0
		var inner: Vector2 = center + Vector2(cos(angle), sin(angle)) * 90.0
		var outer: Vector2 = center + Vector2(cos(angle), sin(angle)) * 202.0
		var alpha: float = 0.075 if spoke_index % 2 == 0 else 0.032
		draw_line(inner, outer, Color(0.55, 0.94, 1.0, alpha), 0.55, true)



func _draw_menu_main_glow_ring(center: Vector2) -> void:
	var radius: float = 214.0
	draw_arc(center, radius + 46.0, 0.0, TAU, 384, Color(0.18, 0.66, 0.95, 0.08), 0.55, true)
	draw_arc(center, radius + 28.0, 0.0, TAU, 384, Color(0.20, 0.76, 1.0, 0.12), 0.62, true)
	draw_arc(center, radius + 14.0, 0.0, TAU, 384, Color(0.30, 0.86, 1.0, 0.16), 0.70, true)
	draw_arc(center, radius, 0.0, TAU, 512, Color(0.10, 1.65, 3.10, 1.0), 6.0, true)
	draw_arc(center, radius, 0.0, TAU, 512, Color(1.18, 2.65, 3.40, 1.0), 2.2, true)


func _draw_arena() -> void:
	draw_circle(arena_center, arena_radius, Color(0.16, 0.26, 0.29, 0.82))
	_draw_arena_border()
	draw_arc(arena_center, arena_radius * 0.64, 0.0, TAU, 120, Color(0.05, 0.09, 0.12, 0.28), 3.0)
	draw_arc(arena_center, arena_radius * 0.35, 0.0, TAU, 100, Color(0.05, 0.09, 0.12, 0.22), 3.0)
	_draw_arena_gap()


func _draw_arena_border() -> void:
	if current_arena_gap.is_empty():
		draw_arc(arena_center, arena_radius, 0.0, TAU, 160, Color(0.22, 0.88, 1.0), ARENA_BORDER_WIDTH)
		return

	var gap_angle: float = float(current_arena_gap.get("angle", 0.0))
	var gap_half_width: float = float(current_arena_gap.get("width", 0.0)) * 0.5
	var gap_start: float = gap_angle - gap_half_width
	var gap_end: float = gap_angle + gap_half_width
	draw_arc(arena_center, arena_radius, gap_end, gap_start + TAU, 160, Color(0.22, 0.88, 1.0), ARENA_BORDER_WIDTH)


func _draw_arena_gap() -> void:
	if current_arena_gap.is_empty():
		return
	var gap_angle: float = float(current_arena_gap.get("angle", 0.0))
	var gap_width: float = float(current_arena_gap.get("width", 0.0))
	var start_angle: float = gap_angle - gap_width * 0.5
	var dash_count: int = ARENA_GAP_DASH_COUNT
	for dash_index in dash_count:
		var dash_start: float = start_angle + gap_width * dash_index / dash_count
		var dash_end: float = start_angle + gap_width * (dash_index + 0.50) / dash_count
		draw_arc(arena_center, arena_radius, dash_start, dash_end, 8, Color(1.0, 0.12, 0.08, 0.58), ARENA_BORDER_WIDTH)


func _draw_spinner(spinner: Dictionary, spinner_index: int = -1) -> void:
	var pos: Vector2 = spinner["pos"]
	var radius: float = spinner["radius"]
	var alpha: float = 1.0 if spinner["active"] else 0.25
	var color: Color = spinner["color"]
	color.a = alpha
	var texture: Texture2D = _get_spinner_texture(str(spinner.get("image_path", "")))

	if spinner["active"] and _should_draw_spinner_focus_ring(spinner_index):
		draw_circle(pos, radius + 10.0, Color(color.r, color.g, color.b, 0.16))

	var draw_radius: float = radius
	var target_rect := Rect2(Vector2(-draw_radius, -draw_radius), Vector2(draw_radius * 2.0, draw_radius * 2.0))
	draw_set_transform(pos, spinner["angle"], Vector2.ONE)
	draw_texture_rect(texture, target_rect, false, Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var hp_text: String = str(maxi(0, int(ceil(spinner["hp"]))))
	var hp_font_size: int = 28
	var text_size: Vector2 = draw_font.get_string_size(hp_text, HORIZONTAL_ALIGNMENT_CENTER, -1, hp_font_size)
	var text_ascent: float = draw_font.get_ascent(hp_font_size)
	var text_descent: float = draw_font.get_descent(hp_font_size)
	var text_position := Vector2(pos.x - text_size.x * 0.5, pos.y + (text_ascent - text_descent) * 0.5)
	draw_string(draw_font, text_position, hp_text, HORIZONTAL_ALIGNMENT_CENTER, -1, hp_font_size, Color.WHITE)


func _should_draw_spinner_focus_ring(spinner_index: int) -> bool:
	if game_state == "menu":
		return true
	if spinner_index < 0:
		return false
	if turn_owner == "player":
		return spinner_index == 0
	if turn_owner == "enemy_aiming":
		return spinner_index == active_turn_spinner
	if turn_owner == "enemy_wait" or turn_owner == "enemy_moving":
		if active_turn_spinner == -1:
			return spinner_index > 0
		return spinner_index == active_turn_spinner
	return false


func _get_spinner_texture(image_path: String) -> Texture2D:
	if image_path.is_empty():
		push_error("Spinner image_path is empty.")
		return Texture2D.new()
	if spinner_texture_cache.has(image_path):
		return spinner_texture_cache[image_path] as Texture2D
	if not ResourceLoader.exists(image_path):
		push_error("Spinner texture missing: %s" % image_path)
		return Texture2D.new()
	var texture: Texture2D = ResourceLoader.load(image_path) as Texture2D
	spinner_texture_cache[image_path] = texture
	return texture


func _draw_drag_arrow() -> void:
	var player := _get_player()
	if player.is_empty():
		return
	var start: Vector2 = player["pos"]
	var launch_vec: Vector2 = start - drag_pos
	var launch_distance: float = launch_vec.length()
	var launch_power_ratio := 0.0
	if launch_distance > 0.001:
		var effective_drag_max: float = _get_effective_drag_max_length(start, launch_vec)
		launch_power_ratio = clampf(launch_distance / effective_drag_max, 0.0, 1.0)
	var end: Vector2 = start
	if launch_distance > 0.001:
		end = start + launch_vec.normalized() * drag_max_length * launch_power_ratio
	draw_line(start, drag_pos, Color(1.0, 0.86, 0.18, 0.45), 7.0)
	draw_line(start, end, Color(1.0, 0.78, 0.08), 8.0)
	var dir: Vector2 = (end - start).normalized()
	if dir.length() > 0.0:
		var side: Vector2 = dir.orthogonal()
		draw_colored_polygon([end, end - dir * 28.0 + side * 15.0, end - dir * 28.0 - side * 15.0], Color(1.0, 0.78, 0.08))
	draw_arc(start, drag_max_length, 0.0, TAU, 96, Color(1.0, 1.0, 1.0, 0.12), 2.0)


func _draw_enemy_aim_arrow() -> void:
	if active_turn_spinner < 1 or active_turn_spinner >= spinners.size():
		return
	if not spinners[active_turn_spinner]["active"]:
		return
	var spinner: Dictionary = spinners[active_turn_spinner]
	var start: Vector2 = spinner["pos"]
	var pull_length: float = lerpf(28.0, drag_max_length * 0.82, enemy_aim_progress)
	var pull_pos: Vector2 = start - enemy_aim_direction * pull_length
	var end: Vector2 = start + enemy_aim_direction * pull_length * 1.08
	var pulse: float = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.018)
	var line_color: Color = Color(1.0, 0.34 + pulse * 0.20, 0.12, 0.42 + pulse * 0.22)
	var arrow_color: Color = Color(1.0, 0.58 + pulse * 0.18, 0.12, 0.82)
	draw_line(start, pull_pos, line_color, 6.0, true)
	draw_line(start, end, arrow_color, 7.0, true)
	var dir: Vector2 = enemy_aim_direction.normalized()
	if dir.length() > 0.0:
		var side: Vector2 = dir.orthogonal()
		draw_colored_polygon([end, end - dir * 26.0 + side * 14.0, end - dir * 26.0 - side * 14.0], arrow_color)
	draw_arc(start, pull_length, 0.0, TAU, 80, Color(1.0, 0.55, 0.16, 0.09 + pulse * 0.05), 2.0, true)


func _hp_ratio(spinner: Dictionary) -> float:
	return clampf(spinner["hp"] / spinner["max_hp"], 0.0, 1.0)
