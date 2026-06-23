extends "res://scripts/game/MainControllerBase.gd"

# Owns battle flow, turn logic, physics, combat effects, items, and obstacles.
# UI and economy actions are requested through Main's other controllers.

const ARC_STORM_EFFECT_SCRIPT = preload("res://scripts/effects/ArcStormEffect.gd")
const SHADOW_PIERCE_SLASH_EFFECT_SCRIPT = preload("res://scripts/effects/ShadowPierceSlashEffect.gd")
const ANCHOR_SHOCKWAVE_EFFECT_SCRIPT = preload("res://scripts/effects/AnchorShockwaveEffect.gd")
const BASIC_BLADE_SPINNER_ID := "player_basic"
const STAR_RING_SPINNER_ID := "player_attack"
const BLUE_METEOR_SPINNER_ID := "player_speed"
const IRON_CORE_SPINNER_ID := "player_heavy"
const THUNDER_CORE_SPINNER_ID := "player_thunder"
const SHADOW_STRIKE_SPINNER_ID := "player_shadow"
const STAR_SPLIT_PASSIVE_CHANCE := 0.25
const STAR_SPLIT_MAX_PASSIVE_TRIGGERS_PER_ATTACK := 2
const STAR_SPLIT_SHARDS_PER_TRIGGER := 2
const STAR_SPLIT_MAX_SHARDS := 4
const STAR_SPLIT_COLLISION_COOLDOWN := 0.16
const STAR_SPLIT_SHARD_SPEED_MULTIPLIER := 1.18
const STAR_SPLIT_SHARD_POWER_MULTIPLIER := 0.78
const STAR_SPLIT_ACTIVE_CLONE_COUNT := 3
const STAR_SPLIT_ACTIVE_CLONE_RADIUS_MULTIPLIER := 0.76
const STAR_SPLIT_ACTIVE_CLONE_SPEED_MULTIPLIER := 1.05
const STAR_SPLIT_ACTIVE_CLONE_ATTACK_MULTIPLIER := 0.70
const CHASE_WIND_SPEED_THRESHOLD_RATIO := 0.55
const CHASE_WIND_BOOST_RATIO := 0.10
const CHASE_WIND_SPEED_CAP_RATIO := 1.22
const CHASE_WIND_COOLDOWN := 0.25
const PLAYER_SPEED_TRAIL_THRESHOLD_RATIO := 0.50
const PLAYER_SPEED_TRAIL_FULL_RATIO := 0.92
const PLAYER_SPEED_TRAIL_MIN_SPEED := 320.0
const PLAYER_SPEED_TRAIL_LIFETIME := 0.24
const PLAYER_SPEED_TRAIL_MAX_SAMPLES := 18
const PLAYER_SPEED_TRAIL_MIN_SAMPLE_DISTANCE := 3.0
const ELECTRO_SURGE_MARK_PLAYER_ATTACKS := 2
const ELECTRO_SURGE_RADIUS := 146.0
const ELECTRO_SURGE_DAMAGE := 6.0
const THUNDER_DOMAIN_RADIUS_MULTIPLIER := 1.28
const THUNDER_DOMAIN_DAMAGE_MULTIPLIER := 6.0
const SHADOW_PIERCE_SPEED_THRESHOLD_RATIO := 0.55
const SHADOW_PIERCE_DAMAGE := 6.0
const SHADOW_PIERCE_SPEED_RETENTION := 0.62
const SHADOW_PIERCE_EXIT_GAP := 8.0
const SHADOW_CHAIN_MAX_TARGETS := 3
const SHADOW_CHAIN_DAMAGE := 8.5
const SHADOW_CHAIN_SPEED_RETENTION := 0.72
const SHADOW_CHAIN_EXIT_GAP := 12.0
const SHADOW_CHAIN_VISUAL_STEP_DELAY := 0.20
const BASIC_BLADE_ACTIVE_DAMAGE := 25.0
const METEOR_DASH_SPEED_MULTIPLIER := 1.28
const METEOR_DASH_ATTACK_MULTIPLIER := 2.7
const METEOR_DASH_FRICTION_BONUS := 0.012
const METEOR_DASH_DURATION := 0.90
const ANCHOR_SHOCKWAVE_RADIUS := 155.0
const ANCHOR_SHOCKWAVE_DAMAGE := 42.0
const ANCHOR_SHOCKWAVE_PUSH_MIN := 220.0
const ANCHOR_SHOCKWAVE_PUSH_MAX := 560.0
const ANCHOR_SHOCKWAVE_DAMAGE_TAKEN_MULTIPLIER := 0.55
const BATTLE_ITEM_TYPES := ["speed", "heal", "attack", "defense"]
const BATTLE_ITEM_ATTACK_BONUS := 0.18
const BATTLE_ITEM_DEFENSE_BONUS := 0.18
const BATTLE_ITEM_DEFENSE_CAP := 0.55

var star_split_available := false
var star_split_charged := false
var star_split_attack_active := false
var star_split_used := false
var star_split_spawned_count := 0
var star_split_passive_trigger_count := 0
var star_split_collision_cooldowns: Dictionary = {}
var chase_wind_cooldowns: Dictionary = {}
var speed_trail_history: Dictionary = {}
var electro_surge_marks: Dictionary = {}
var shadow_pierce_used := false
var active_skill_id := ""
var active_skill_charged := false
var active_skill_used := false
var basic_blade_active_pending := false
var meteor_dash_timer := 0.0
var thunder_domain_active := false
var thunder_domain_triggered_targets: Dictionary = {}
var anchor_shockwave_active := false
var anchor_shockwave_pending := false
var shadow_chain_active := false
var shadow_chain_pending := false

func _show_menu() -> void:
	game_state = "menu"
	AudioManager.stop_music()
	AudioManager.stop_ambience()
	AudioManager.play("bgm_menu")
	is_dragging = false
	spinners.clear()
	speed_trail_history.clear()
	electro_surge_marks.clear()
	shadow_pierce_used = false
	_reset_active_skill()
	_clear_battle_items()
	_clear_battle_obstacles()
	menu_root.visible = true
	battle_root.visible = false
	battle_root.call("hide_result")
	battle_root.call("hide_pause")
	main.economy_controller._update_menu_ui()
	queue_redraw()


func _start_level(level: int) -> void:
	current_level = maxi(1, level)
	AudioManager.play("run_start")
	AudioManager.play("bgm_battle")
	AudioManager.play("amb_battle")
	main.economy_controller._save_game()
	game_state = "playing"
	collision_audio_cooldowns.clear()
	hard_surface_audio_cooldowns.clear()
	chase_wind_cooldowns.clear()
	speed_trail_history.clear()
	electro_surge_marks.clear()
	shadow_pierce_used = false
	pending_result_text = ""
	pending_result_primary_text = ""
	battle_ad_revive_used = false
	battle_loss_reward_granted = false
	pending_win_double_reward = 0
	pending_win_double_diamonds = 0
	pending_win_double_claimed = false
	_reset_star_split_skill()
	_reset_active_skill()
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
	_load_level_arena_settings()
	menu_root.visible = false
	battle_root.visible = true
	battle_root.call("set_level", current_level)
	_spawn_spinners()
	_spawn_level_obstacles()
	_setup_active_skill()
	_begin_player_turn()
	queue_redraw()


func _spawn_spinners() -> void:
	spinners.clear()
	var player_pos: Vector2 = arena_controller.get_spawn_position(PI * 0.5, 0.48)
	spinners.append(GAME_RULES.make_spinner_from_def(
		selected_spinner_id,
		player_pos,
		main.economy_controller._get_player_stats(),
		true,
		spinner_defs,
		rng
	))

	var config: Dictionary = GAME_RULES.get_current_level_template(current_level, fixed_level_configs, cycle_level_configs)
	var enemies: Array = config["enemies"]
	for i in enemies.size():
		var enemy: Dictionary = enemies[i]
		var angle: float = float(enemy.get("angle", -PI * 0.5 + (i - (enemies.size() - 1) * 0.5) * 0.62))
		var distance: float = float(enemy.get("distance", 0.46))
		var pos: Vector2 = arena_controller.get_spawn_position(angle, distance)
		spinners.append(GAME_RULES.make_spinner_from_def(
			str(enemy["spinner"]),
			pos,
			GAME_RULES.get_scaled_enemy_overrides(enemy, spinner_defs, current_level),
			false,
			spinner_defs,
			rng
		))


func _load_level_arena_settings() -> void:
	arena_controller.load_from_config(
		GAME_RULES.get_current_level_template(current_level, fixed_level_configs, cycle_level_configs),
		arena_center,
		arena_radius,
		ARENA_GAP_WIDTH_MULTIPLIER
	)
	_update_battle_hud_arena_layout()


func _update_battle_hud_arena_layout() -> void:
	if not is_instance_valid(battle_root):
		return
	var arena_bottom: float = arena_controller.get_rect().end.y if arena_controller.is_rect() else arena_center.y + arena_radius
	battle_root.call("configure_arena_layout", arena_center, arena_radius, get_viewport_rect().size, arena_bottom)


func _physics_process(delta: float) -> void:
	if game_state == "menu":
		menu_spinner_angle += delta * 1.1
		queue_redraw()
		return

	if game_state != "playing":
		return

	_update_collision_audio_cooldowns(delta)
	_update_hard_surface_audio_cooldowns(delta)
	_update_chase_wind_cooldowns(delta)
	_update_meteor_dash(delta)
	_update_movement(delta)
	_update_speed_trails(delta)
	_update_star_split_cooldowns(delta)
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
		_finish_star_split_attack()
		_advance_electro_surge_marks_after_player_attack()
		_prepare_enemy_turn()
	elif turn_owner == "enemy_moving":
		_begin_player_turn()


func _begin_player_turn() -> void:
	turn_owner = "player"
	active_turn_spinner = 0
	turn_wait_timer = 0.0
	battle_root.call("set_hint", main.input_controller._get_player_turn_hint())
	chase_wind_cooldowns.clear()
	speed_trail_history.clear()
	basic_blade_active_pending = false
	meteor_dash_timer = 0.0
	thunder_domain_active = false
	thunder_domain_triggered_targets.clear()
	anchor_shockwave_active = false
	anchor_shockwave_pending = false
	shadow_chain_active = false
	shadow_chain_pending = false
	shadow_pierce_used = false
	star_split_attack_active = false
	star_split_spawned_count = 0
	star_split_passive_trigger_count = 0
	star_split_collision_cooldowns.clear()
	_clear_star_split_shards(false)
	_update_skill_ui()
	_spawn_random_battle_item()


func _begin_enemy_wait() -> void:
	turn_owner = "enemy_wait"
	active_turn_spinner = -1
	enemy_aim_direction = Vector2.ZERO
	enemy_aim_power = 0.0
	enemy_aim_progress = 0.0
	turn_wait_timer = 0.65
	battle_root.call("set_hint", tr("battle.enemy_turn"))
	_update_skill_ui()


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
	speed_trail_history.clear()
	thunder_domain_active = false
	thunder_domain_triggered_targets.clear()
	anchor_shockwave_active = false
	anchor_shockwave_pending = false
	shadow_chain_active = false
	shadow_chain_pending = false
	turn_owner = "enemy_aiming"
	turn_wait_timer = 0.58
	battle_root.call("set_hint", tr("battle.enemy_aiming"))
	_update_skill_ui()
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
	speed_trail_history.clear()
	turn_owner = "enemy_moving"
	turn_wait_timer = 0.45
	enemy_aim_progress = 0.0


func _pick_enemy_turn_spinner() -> int:
	var alive_indices: Array[int] = []
	for i in range(1, spinners.size()):
		if _is_enemy_spinner(i):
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
		spinners[i]["vel"] *= pow(_get_surface_velocity_retention(spinners[i]), delta * 60.0)
		if spinners[i]["vel"].length() < 24.0:
			spinners[i]["vel"] = Vector2.ZERO
		spinners[i]["angle"] += spinners[i]["spin_speed"] * delta
		spinners[i]["visual_angle"] = float(spinners[i].get("visual_angle", spinners[i]["angle"])) + spinners[i]["spin_speed"] * 0.35 * delta


func _get_surface_velocity_retention(spinner: Dictionary) -> float:
	var bonus: float = METEOR_DASH_FRICTION_BONUS if _is_player_spinner_dictionary(spinner) and meteor_dash_timer > 0.0 else 0.0
	return clampf(float(spinner["friction"]) * 0.996 + bonus, 0.0, 0.999)


func _is_player_spinner_dictionary(spinner: Dictionary) -> bool:
	return not spinners.is_empty() and bool(spinner.get("is_player", false)) and str(spinner.get("def_id", "")) == str(spinners[0].get("def_id", ""))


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
			var same_team: bool = _get_spinner_team(a) == _get_spinner_team(b)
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
			if same_team and _get_spinner_team(a) == "player":
				damage_to_a = 0.0
				damage_to_b = 0.0
			var crit_a: bool = _roll_player_crit(a)
			var crit_b: bool = _roll_player_crit(b)
			if crit_b:
				damage_to_a *= 1.8
			if crit_a:
				damage_to_b *= 1.8
			damage_to_a = _apply_spinner_damage(a, damage_to_a, crit_b)
			damage_to_b = _apply_spinner_damage(b, damage_to_b, crit_a)
			var max_damage: float = maxf(damage_to_a, damage_to_b)
			var collision_position: Vector2 = (spinners[a]["pos"] + spinners[b]["pos"]) * 0.5
			var basic_blade_a: float = _try_apply_basic_blade_active(a, b, vel_a, collision_position)
			var basic_blade_b: float = _try_apply_basic_blade_active(b, a, vel_b, collision_position)
			max_damage = maxf(maxf(max_damage, basic_blade_a), basic_blade_b)
			var anchor_damage_a: float = _try_trigger_anchor_shockwave(a, b, collision_position)
			var anchor_damage_b: float = _try_trigger_anchor_shockwave(b, a, collision_position)
			max_damage = maxf(maxf(max_damage, anchor_damage_a), anchor_damage_b)
			var shadow_chain_a: Dictionary = _try_trigger_shadow_chain(a, b, vel_a, collision_position)
			var shadow_chain_b: Dictionary = _try_trigger_shadow_chain(b, a, vel_b, collision_position)
			if bool(shadow_chain_a.get("triggered", false)):
				max_damage = maxf(max_damage, float(shadow_chain_a.get("damage", 0.0)))
				pos_a = spinners[a]["pos"]
				vel_a = spinners[a]["vel"]
				spinners[b]["pos"] = pos_b
				spinners[b]["vel"] = vel_b
			if bool(shadow_chain_b.get("triggered", false)):
				max_damage = maxf(max_damage, float(shadow_chain_b.get("damage", 0.0)))
				pos_b = spinners[b]["pos"]
				vel_b = spinners[b]["vel"]
				spinners[a]["pos"] = pos_a
				spinners[a]["vel"] = vel_a
			var shadow_pierce_a: Dictionary = {"triggered": false, "damage": 0.0}
			var shadow_pierce_b: Dictionary = {"triggered": false, "damage": 0.0}
			if not bool(shadow_chain_a.get("triggered", false)):
				shadow_pierce_a = _try_apply_shadow_pierce(a, b, vel_a, speed_a, collision_position)
			if not bool(shadow_chain_b.get("triggered", false)):
				shadow_pierce_b = _try_apply_shadow_pierce(b, a, vel_b, speed_b, collision_position)
			if bool(shadow_pierce_a.get("triggered", false)):
				max_damage = maxf(max_damage, float(shadow_pierce_a.get("damage", 0.0)))
				pos_a = spinners[a]["pos"]
				vel_a = spinners[a]["vel"]
				spinners[b]["pos"] = pos_b
				spinners[b]["vel"] = vel_b
			if bool(shadow_pierce_b.get("triggered", false)):
				max_damage = maxf(max_damage, float(shadow_pierce_b.get("damage", 0.0)))
				pos_b = spinners[b]["pos"]
				vel_b = spinners[b]["vel"]
				spinners[a]["pos"] = pos_a
				spinners[a]["vel"] = vel_a
			var is_crit_collision: bool = crit_a or crit_b
			_spawn_collision_sparks(collision_position, normal, max_damage, is_crit_collision)
			_apply_collision_shake(max_damage, is_crit_collision)
			_try_play_spinner_collision_audio(a, b, max_damage, is_crit_collision)
			_try_apply_chase_wind(a, b, speed_a)
			_try_apply_chase_wind(b, a, speed_b)
			_try_apply_electro_surge(a, b)
			_try_apply_electro_surge(b, a)
			_try_spawn_star_split_shards(a, b, normal, collision_position)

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


func _update_chase_wind_cooldowns(delta: float) -> void:
	var expired_keys: Array[String] = []
	for key: Variant in chase_wind_cooldowns.keys():
		var remaining: float = float(chase_wind_cooldowns[key]) - delta
		if remaining <= 0.0:
			expired_keys.append(str(key))
		else:
			chase_wind_cooldowns[key] = remaining
	for key: String in expired_keys:
		chase_wind_cooldowns.erase(key)


func _update_meteor_dash(delta: float) -> void:
	if meteor_dash_timer <= 0.0:
		return
	var was_active := meteor_dash_timer > 0.0
	meteor_dash_timer = maxf(0.0, meteor_dash_timer - delta)
	if was_active and meteor_dash_timer <= 0.0:
		_update_skill_ui()


func _update_speed_trails(delta: float) -> void:
	_age_speed_trail_samples(delta)
	if turn_owner != "enemy_wait":
		return
	if spinners.is_empty() or not bool(spinners[0].get("active", false)):
		return

	var player: Dictionary = spinners[0]
	var velocity: Vector2 = player["vel"]
	var speed: float = velocity.length()
	var power: float = maxf(float(player.get("power", 0.0)), 1.0)
	var threshold: float = maxf(power * PLAYER_SPEED_TRAIL_THRESHOLD_RATIO, PLAYER_SPEED_TRAIL_MIN_SPEED)
	if speed < threshold:
		return

	var full_speed: float = maxf(power * PLAYER_SPEED_TRAIL_FULL_RATIO, threshold + 1.0)
	var speed_ratio: float = clampf(inverse_lerp(threshold, full_speed, speed), 0.0, 1.0)
	_add_speed_trail_sample(0, player, lerpf(0.45, 1.0, speed_ratio))


func _age_speed_trail_samples(delta: float) -> void:
	var expired_keys: Array[int] = []
	for key: Variant in speed_trail_history.keys():
		var samples: Array = speed_trail_history[key]
		var kept_samples: Array = []
		for sample: Variant in samples:
			if not sample is Dictionary:
				continue
			var sample_dict: Dictionary = sample
			sample_dict["age"] = float(sample_dict.get("age", 0.0)) + delta
			if float(sample_dict["age"]) < PLAYER_SPEED_TRAIL_LIFETIME:
				kept_samples.append(sample_dict)
		if kept_samples.is_empty():
			expired_keys.append(int(key))
		else:
			speed_trail_history[key] = kept_samples
	for key: int in expired_keys:
		speed_trail_history.erase(key)


func _add_speed_trail_sample(spinner_index: int, spinner: Dictionary, intensity: float) -> void:
	var samples: Array = speed_trail_history.get(spinner_index, [])
	if not samples.is_empty():
		var last_sample: Dictionary = samples[samples.size() - 1]
		var last_pos: Vector2 = last_sample.get("pos", spinner["pos"])
		var current_pos: Vector2 = spinner["pos"]
		if last_pos.distance_to(current_pos) < PLAYER_SPEED_TRAIL_MIN_SAMPLE_DISTANCE:
			return

	samples.append({
		"pos": spinner["pos"],
		"angle": float(spinner.get("visual_angle", spinner.get("angle", 0.0))),
		"age": 0.0,
		"intensity": clampf(intensity, 0.0, 1.0),
	})
	while samples.size() > PLAYER_SPEED_TRAIL_MAX_SAMPLES:
		samples.pop_front()
	speed_trail_history[spinner_index] = samples


func _advance_electro_surge_marks_after_player_attack() -> void:
	var expired_keys: Array[int] = []
	for key: Variant in electro_surge_marks.keys():
		var spinner_index: int = int(key)
		if spinner_index < 0 or spinner_index >= spinners.size() or not _is_enemy_spinner(spinner_index):
			expired_keys.append(spinner_index)
			continue

		var remaining_attacks: int = int(electro_surge_marks[key]) - 1
		if remaining_attacks <= 0:
			expired_keys.append(spinner_index)
		else:
			electro_surge_marks[key] = remaining_attacks
	for key: int in expired_keys:
		electro_surge_marks.erase(key)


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
	var volume_offset_db: float = lerpf(-3.0, 4.0, strength)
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
	var texture: Texture2D = main.render_controller._get_spinner_texture(str(spinner.get("image_path", "")))
	var effect: Node2D = SPINNER_EXPLOSION_EFFECT_SCRIPT.new()
	add_child(effect)
	effect.call(
		"setup",
		spinner["pos"],
		texture,
		float(spinner["radius"]),
		float(spinner.get("spin_speed", 0.0)),
		spinner.get("color", Color(1.0, 0.32, 0.22)),
		bool(spinner.get("is_player", false))
	)


func _try_apply_chase_wind(source_index: int, target_index: int, source_speed: float) -> void:
	if not _is_spinner_def(source_index, BLUE_METEOR_SPINNER_ID):
		return
	if not _is_enemy_spinner(target_index):
		return
	if source_speed < float(spinners[source_index]["power"]) * CHASE_WIND_SPEED_THRESHOLD_RATIO:
		return

	var key := "spinner:%d" % source_index
	if float(chase_wind_cooldowns.get(key, 0.0)) > 0.0:
		return

	var velocity: Vector2 = spinners[source_index]["vel"]
	var direction := velocity.normalized()
	if direction.length() < 0.001:
		direction = (spinners[source_index]["pos"] - spinners[target_index]["pos"]).normalized()
	if direction.length() < 0.001:
		return

	var max_speed: float = float(spinners[source_index]["power"])
	var current_speed: float = velocity.length()
	var speed_cap: float = max_speed * CHASE_WIND_SPEED_CAP_RATIO
	var boosted_speed: float = current_speed if current_speed >= speed_cap else minf(current_speed + max_speed * CHASE_WIND_BOOST_RATIO, speed_cap)
	spinners[source_index]["vel"] = direction * boosted_speed
	chase_wind_cooldowns[key] = CHASE_WIND_COOLDOWN
	_spawn_status_text(tr("status.chase_wind"), spinners[source_index]["pos"], Color(0.35, 0.82, 1.0))


func _try_apply_electro_surge(source_index: int, target_index: int) -> void:
	if not _is_spinner_def(source_index, THUNDER_CORE_SPINNER_ID):
		return
	if not _is_enemy_spinner(target_index):
		return

	if thunder_domain_active and turn_owner == "enemy_wait":
		if thunder_domain_triggered_targets.has(target_index):
			return
		thunder_domain_triggered_targets[target_index] = true
		electro_surge_marks.erase(target_index)
		_trigger_electro_surge(
			target_index,
			ELECTRO_SURGE_RADIUS * THUNDER_DOMAIN_RADIUS_MULTIPLIER,
			ELECTRO_SURGE_DAMAGE * THUNDER_DOMAIN_DAMAGE_MULTIPLIER,
			tr("active.thunder_domain.name")
		)
		return

	if electro_surge_marks.has(target_index):
		electro_surge_marks.erase(target_index)
		_trigger_electro_surge(target_index)
	else:
		electro_surge_marks[target_index] = ELECTRO_SURGE_MARK_PLAYER_ATTACKS
		_spawn_status_text(tr("status.shocked"), spinners[target_index]["pos"], Color(0.56, 0.96, 1.0))


func _trigger_electro_surge(target_index: int, radius: float = ELECTRO_SURGE_RADIUS, damage: float = ELECTRO_SURGE_DAMAGE, status_text: String = "") -> void:
	if target_index < 0 or target_index >= spinners.size() or not bool(spinners[target_index].get("active", false)):
		return

	var origin: Vector2 = spinners[target_index]["pos"]
	for i in range(1, spinners.size()):
		if not _is_enemy_spinner(i):
			continue
		if spinners[i]["pos"].distance_to(origin) > radius:
			continue
		_apply_spinner_damage(i, damage)

	var effect: Node2D = ARC_STORM_EFFECT_SCRIPT.new()
	effect.call("setup", origin, radius)
	add_child(effect)
	effect.global_position = origin
	AudioManager.play("electro_surge")
	_spawn_status_text(tr("status.electro_surge") if status_text.is_empty() else status_text, origin, Color(0.70, 1.0, 1.0))
	screen_shake.call("shake", 3.6, 0.10)


func _try_apply_basic_blade_active(source_index: int, target_index: int, source_velocity: Vector2, collision_position: Vector2) -> float:
	if not basic_blade_active_pending:
		return 0.0
	if turn_owner != "enemy_wait":
		return 0.0
	if not _is_spinner_def(source_index, BASIC_BLADE_SPINNER_ID):
		return 0.0
	if not _is_enemy_spinner(target_index):
		return 0.0

	basic_blade_active_pending = false
	var damage: float = _apply_spinner_damage(target_index, BASIC_BLADE_ACTIVE_DAMAGE * _get_effective_attack(source_index), true)
	var direction := source_velocity.normalized()
	if direction.length() < 0.001:
		direction = (spinners[target_index]["pos"] - spinners[source_index]["pos"]).normalized()
	if direction.length() < 0.001:
		direction = Vector2.RIGHT
	_spawn_shadow_pierce_slash(collision_position, direction, float(spinners[source_index]["radius"]), Color(1.0, 0.18, 0.08), Color(1.0, 0.82, 0.58), "blade")
	_spawn_status_text(tr("status.basic_blade"), collision_position, Color(1.0, 0.42, 0.20))
	screen_shake.call("shake", 3.2, 0.08)
	return damage


func _try_trigger_anchor_shockwave(source_index: int, target_index: int, collision_position: Vector2) -> float:
	if not anchor_shockwave_active or not anchor_shockwave_pending:
		return 0.0
	if turn_owner != "enemy_wait":
		return 0.0
	if not _is_spinner_def(source_index, IRON_CORE_SPINNER_ID):
		return 0.0
	if not _is_enemy_spinner(target_index):
		return 0.0

	anchor_shockwave_pending = false
	var max_damage := 0.0
	for i in range(1, spinners.size()):
		if not _is_enemy_spinner(i):
			continue
		var offset: Vector2 = spinners[i]["pos"] - collision_position
		var distance: float = offset.length()
		if distance > ANCHOR_SHOCKWAVE_RADIUS:
			continue
		var distance_t: float = clampf(distance / ANCHOR_SHOCKWAVE_RADIUS, 0.0, 1.0)
		var strength: float = 1.0 - distance_t
		var direction := offset.normalized()
		if direction.length() < 0.001:
			direction = (spinners[i]["pos"] - spinners[source_index]["pos"]).normalized()
		if direction.length() < 0.001:
			direction = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU))
		var push_speed: float = lerpf(ANCHOR_SHOCKWAVE_PUSH_MIN, ANCHOR_SHOCKWAVE_PUSH_MAX, strength)
		spinners[i]["vel"] += direction * push_speed
		var damage: float = _apply_spinner_damage(i, ANCHOR_SHOCKWAVE_DAMAGE * lerpf(0.55, 1.0, strength))
		max_damage = maxf(max_damage, damage)

	_spawn_anchor_shockwave(collision_position)
	_spawn_status_text(tr("status.anchor_shockwave"), collision_position, Color(1.0, 0.76, 0.22))
	screen_shake.call("shake", 5.2, 0.13)
	return max_damage


func _spawn_anchor_shockwave(world_position: Vector2) -> void:
	var effect: Node2D = ANCHOR_SHOCKWAVE_EFFECT_SCRIPT.new()
	add_child(effect)
	effect.call("setup", world_position, ANCHOR_SHOCKWAVE_RADIUS)


func _try_trigger_shadow_chain(source_index: int, target_index: int, source_velocity: Vector2, collision_position: Vector2) -> Dictionary:
	if not shadow_chain_active or not shadow_chain_pending:
		return {"triggered": false, "damage": 0.0}
	if turn_owner != "enemy_wait":
		return {"triggered": false, "damage": 0.0}
	if not _is_spinner_def(source_index, SHADOW_STRIKE_SPINNER_ID):
		return {"triggered": false, "damage": 0.0}
	if not _is_enemy_spinner(target_index):
		return {"triggered": false, "damage": 0.0}

	var forward: Vector2 = source_velocity.normalized()
	if forward.length() < 0.001:
		forward = (spinners[target_index]["pos"] - spinners[source_index]["pos"]).normalized()
	if forward.length() < 0.001:
		forward = Vector2.RIGHT

	shadow_chain_pending = false
	shadow_chain_active = false
	shadow_pierce_used = true

	var targets: Array[int] = _get_shadow_chain_targets(target_index)
	var total_damage := 0.0
	var max_damage := 0.0
	var previous_position: Vector2 = collision_position
	var last_direction: Vector2 = forward
	var attack_multiplier: float = _get_effective_attack(source_index)

	for chain_index in targets.size():
		var chained_target: int = targets[chain_index]
		if not _is_enemy_spinner(chained_target):
			continue
		var target_position: Vector2 = spinners[chained_target]["pos"]
		var slash_direction: Vector2 = (target_position - previous_position).normalized()
		if slash_direction.length() < 0.001:
			slash_direction = last_direction
		last_direction = slash_direction
		var damage: float = _apply_spinner_damage(chained_target, SHADOW_CHAIN_DAMAGE * attack_multiplier, true)
		total_damage += damage
		max_damage = maxf(max_damage, damage)
		var hit_text: String = tr("status.shadow_chain") if chain_index == 0 else tr("status.chain_slash")
		var hit_color: Color = Color(0.90, 0.42, 1.0) if chain_index == 0 else Color(0.82, 0.36, 1.0)
		_spawn_shadow_chain_hit_visual(
			target_position,
			slash_direction,
			float(spinners[source_index]["radius"]) * 1.15,
			hit_text,
			hit_color,
			SHADOW_CHAIN_VISUAL_STEP_DELAY * chain_index
		)
		previous_position = target_position

	var exit_distance: float = float(spinners[source_index]["radius"]) + SHADOW_CHAIN_EXIT_GAP
	spinners[source_index]["pos"] = previous_position + last_direction * exit_distance
	var exit_speed: float = maxf(source_velocity.length() * SHADOW_CHAIN_SPEED_RETENTION, float(spinners[source_index]["power"]) * 0.30)
	spinners[source_index]["vel"] = last_direction * exit_speed
	screen_shake.call("shake", 5.0, 0.12)
	_update_skill_ui()
	return {"triggered": not targets.is_empty(), "damage": max_damage}


func _spawn_shadow_chain_hit_visual(world_position: Vector2, direction: Vector2, radius: float, text: String, color: Color, delay: float) -> void:
	if delay <= 0.0:
		_spawn_shadow_chain_hit_visual_now(world_position, direction, radius, text, color)
		return
	get_tree().create_timer(delay).timeout.connect(_spawn_shadow_chain_hit_visual_now.bind(world_position, direction, radius, text, color))


func _spawn_shadow_chain_hit_visual_now(world_position: Vector2, direction: Vector2, radius: float, text: String, color: Color) -> void:
	_spawn_shadow_pierce_slash(world_position, direction, radius)
	_spawn_status_text(text, world_position, color)
	screen_shake.call("shake", 3.4, 0.08)
	AudioManager.play("spinner_crit")


func _get_shadow_chain_targets(first_target_index: int) -> Array[int]:
	var targets: Array[int] = []
	targets.append(first_target_index)
	var origin: Vector2 = spinners[first_target_index]["pos"]
	while targets.size() < SHADOW_CHAIN_MAX_TARGETS:
		var nearest_index := -1
		var nearest_distance := INF
		for i in range(1, spinners.size()):
			if targets.has(i):
				continue
			if not _is_enemy_spinner(i):
				continue
			if float(spinners[i].get("hp", 0.0)) <= 0.0:
				continue
			var candidate_position: Vector2 = spinners[i]["pos"]
			var distance: float = origin.distance_squared_to(candidate_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest_index = i
		if nearest_index == -1:
			break
		targets.append(nearest_index)
		origin = spinners[nearest_index]["pos"] as Vector2
	if not targets.is_empty():
		var repeat_index := 0
		while targets.size() < SHADOW_CHAIN_MAX_TARGETS:
			targets.append(targets[repeat_index % targets.size()])
			repeat_index += 1
	return targets


func _try_apply_shadow_pierce(source_index: int, target_index: int, source_velocity: Vector2, source_speed: float, collision_position: Vector2) -> Dictionary:
	if shadow_pierce_used:
		return {"triggered": false, "damage": 0.0}
	if turn_owner != "enemy_wait":
		return {"triggered": false, "damage": 0.0}
	if not _is_spinner_def(source_index, SHADOW_STRIKE_SPINNER_ID):
		return {"triggered": false, "damage": 0.0}
	if not _is_enemy_spinner(target_index):
		return {"triggered": false, "damage": 0.0}
	if source_speed < float(spinners[source_index]["power"]) * SHADOW_PIERCE_SPEED_THRESHOLD_RATIO:
		return {"triggered": false, "damage": 0.0}

	var forward := source_velocity.normalized()
	if forward.length() < 0.001:
		forward = (spinners[target_index]["pos"] - spinners[source_index]["pos"]).normalized()
	if forward.length() < 0.001:
		return {"triggered": false, "damage": 0.0}

	shadow_pierce_used = true
	var damage: float = _apply_spinner_damage(target_index, SHADOW_PIERCE_DAMAGE * _get_effective_attack(source_index))
	var exit_distance: float = float(spinners[source_index]["radius"]) + float(spinners[target_index]["radius"]) + SHADOW_PIERCE_EXIT_GAP
	spinners[source_index]["pos"] = spinners[target_index]["pos"] + forward * exit_distance
	spinners[source_index]["vel"] = forward * maxf(source_speed * SHADOW_PIERCE_SPEED_RETENTION, float(spinners[source_index]["power"]) * 0.24)
	_spawn_shadow_pierce_slash(collision_position, forward, float(spinners[source_index]["radius"]))
	_spawn_status_text(tr("status.shadow_pierce"), collision_position, Color(0.86, 0.42, 1.0))
	screen_shake.call("shake", 3.0, 0.08)
	return {"triggered": true, "damage": damage}


func _spawn_shadow_pierce_slash(world_position: Vector2, direction: Vector2, radius: float, slash_color: Color = Color(0.42, 0.12, 1.0), core_color: Color = Color(0.94, 0.78, 1.0), style: String = "shadow") -> void:
	var effect: Node2D = SHADOW_PIERCE_SLASH_EFFECT_SCRIPT.new()
	add_child(effect)
	effect.call("setup", world_position, direction, radius, slash_color, core_color, style)


func _reset_star_split_skill() -> void:
	star_split_available = false
	star_split_charged = false
	star_split_attack_active = false
	star_split_used = false
	star_split_spawned_count = 0
	star_split_passive_trigger_count = 0
	star_split_collision_cooldowns.clear()


func _reset_active_skill() -> void:
	active_skill_id = ""
	active_skill_charged = false
	active_skill_used = false
	basic_blade_active_pending = false
	meteor_dash_timer = 0.0
	thunder_domain_active = false
	thunder_domain_triggered_targets.clear()
	shadow_chain_active = false
	shadow_chain_pending = false


func _setup_active_skill() -> void:
	active_skill_id = _get_active_skill_id_for_spinner(selected_spinner_id)
	active_skill_charged = false
	active_skill_used = false
	basic_blade_active_pending = false
	meteor_dash_timer = 0.0
	thunder_domain_active = false
	thunder_domain_triggered_targets.clear()
	anchor_shockwave_active = false
	anchor_shockwave_pending = false
	shadow_chain_active = false
	shadow_chain_pending = false
	star_split_available = active_skill_id == "star_split"
	star_split_charged = false
	star_split_attack_active = false
	star_split_used = false
	star_split_spawned_count = 0
	star_split_passive_trigger_count = 0
	star_split_collision_cooldowns.clear()
	_update_skill_ui()


func _get_active_skill_id_for_spinner(spinner_id: String) -> String:
	match spinner_id:
		BASIC_BLADE_SPINNER_ID:
			return "basic_blade"
		BLUE_METEOR_SPINNER_ID:
			return "meteor_dash"
		IRON_CORE_SPINNER_ID:
			return "anchor_shockwave"
		STAR_RING_SPINNER_ID:
			return "star_split"
		THUNDER_CORE_SPINNER_ID:
			return "thunder_domain"
		SHADOW_STRIKE_SPINNER_ID:
			return "shadow_chain"
		_:
			return ""


func _get_active_skill_name() -> String:
	match active_skill_id:
		"basic_blade":
			return tr("active.basic_blade.name")
		"meteor_dash":
			return tr("active.meteor_dash.name")
		"anchor_shockwave":
			return tr("active.anchor_shockwave.name")
		"star_split":
			return tr("active.star_split.name")
		"thunder_domain":
			return tr("active.thunder_domain.name")
		"shadow_chain":
			return tr("active.shadow_chain.name")
		_:
			return ""


func _on_skill_pressed() -> void:
	if active_skill_id.is_empty() or active_skill_used or active_skill_charged:
		return
	if game_state != "playing" or turn_owner != "player":
		return
	active_skill_charged = true
	if active_skill_id == "star_split":
		star_split_charged = true
	AudioManager.play("ui_item_select")
	battle_root.call("set_hint", tr("battle.skill_charged") % _get_active_skill_name())
	_update_skill_ui()


func _on_player_launched() -> void:
	var should_spawn_star_split_clones := false
	if active_skill_charged:
		active_skill_charged = false
		active_skill_used = true
		match active_skill_id:
			"basic_blade":
				basic_blade_active_pending = true
				_spawn_status_text(tr("status.basic_blade"), spinners[0]["pos"], Color(1.0, 0.36, 0.18))
			"meteor_dash":
				_activate_meteor_dash()
			"anchor_shockwave":
				_activate_anchor_shockwave()
			"star_split":
				star_split_charged = false
				star_split_used = true
				should_spawn_star_split_clones = true
			"thunder_domain":
				_activate_thunder_domain()
			"shadow_chain":
				_activate_shadow_chain()

	if star_split_available:
		star_split_attack_active = true
		star_split_spawned_count = 0
		star_split_passive_trigger_count = 0
		star_split_collision_cooldowns.clear()
		if should_spawn_star_split_clones:
			_spawn_star_split_clones()
			_spawn_status_text(tr("active.star_split.name"), spinners[0]["pos"], Color(0.62, 0.96, 1.0))
	_update_skill_ui()


func _activate_meteor_dash() -> void:
	if spinners.is_empty() or not bool(spinners[0].get("active", false)):
		return
	var velocity: Vector2 = spinners[0]["vel"]
	if velocity.length() > 0.001:
		spinners[0]["vel"] = velocity * METEOR_DASH_SPEED_MULTIPLIER
	meteor_dash_timer = METEOR_DASH_DURATION
	_spawn_status_text(tr("active.meteor_dash.name"), spinners[0]["pos"], Color(0.38, 0.90, 1.0))


func _activate_anchor_shockwave() -> void:
	if spinners.is_empty() or not bool(spinners[0].get("active", false)):
		return
	anchor_shockwave_active = true
	anchor_shockwave_pending = true
	_spawn_status_text(tr("status.anchor_shockwave"), spinners[0]["pos"], Color(1.0, 0.76, 0.22))


func _activate_thunder_domain() -> void:
	if spinners.is_empty() or not bool(spinners[0].get("active", false)):
		return
	thunder_domain_active = true
	thunder_domain_triggered_targets.clear()
	_spawn_status_text(tr("active.thunder_domain.name"), spinners[0]["pos"], Color(0.70, 1.0, 1.0))
	var origin: Vector2 = spinners[0]["pos"]
	var effect: Node2D = ARC_STORM_EFFECT_SCRIPT.new()
	effect.call("setup", origin, ELECTRO_SURGE_RADIUS * 1.05)
	add_child(effect)
	effect.global_position = origin


func _activate_shadow_chain() -> void:
	if spinners.is_empty() or not bool(spinners[0].get("active", false)):
		return
	shadow_chain_active = true
	shadow_chain_pending = true
	_spawn_status_text(tr("status.shadow_chain"), spinners[0]["pos"], Color(0.90, 0.42, 1.0))


func _update_skill_ui() -> void:
	if not is_instance_valid(battle_root):
		return
	if game_state != "playing" or active_skill_id.is_empty():
		battle_root.call("configure_skill", false)
		return
	if active_skill_charged:
		battle_root.call("configure_skill", true, tr("battle.skill_ready"), false)
	elif active_skill_id == "star_split" and star_split_attack_active:
		battle_root.call("configure_skill", true, tr("battle.skill_split_active"), false)
	elif active_skill_id == "meteor_dash" and meteor_dash_timer > 0.0:
		battle_root.call("configure_skill", true, tr("battle.skill_dash_active"), false)
	elif active_skill_id == "anchor_shockwave" and anchor_shockwave_active:
		battle_root.call("configure_skill", true, tr("battle.skill_armor_active"), false)
	elif active_skill_id == "thunder_domain" and thunder_domain_active:
		battle_root.call("configure_skill", true, tr("battle.skill_thunder_active"), false)
	elif active_skill_id == "shadow_chain" and shadow_chain_active:
		battle_root.call("configure_skill", true, tr("battle.skill_shadow_active"), false)
	elif active_skill_used:
		battle_root.call("configure_skill", true, tr("battle.skill_used"), false)
	else:
		battle_root.call("configure_skill", true, _get_active_skill_name(), turn_owner == "player")


func _update_star_split_cooldowns(delta: float) -> void:
	var expired_keys: Array[String] = []
	for key: Variant in star_split_collision_cooldowns.keys():
		var remaining: float = float(star_split_collision_cooldowns[key]) - delta
		if remaining <= 0.0:
			expired_keys.append(str(key))
		else:
			star_split_collision_cooldowns[key] = remaining
	for key: String in expired_keys:
		star_split_collision_cooldowns.erase(key)


func _try_spawn_star_split_shards(a: int, b: int, normal: Vector2, collision_position: Vector2) -> void:
	if not star_split_attack_active or star_split_spawned_count >= STAR_SPLIT_MAX_SHARDS:
		return
	if turn_owner != "enemy_wait":
		return
	if star_split_passive_trigger_count >= STAR_SPLIT_MAX_PASSIVE_TRIGGERS_PER_ATTACK:
		return

	var source_index: int = _get_star_split_source_index(a, b)
	if source_index == -1:
		return
	var enemy_index: int = b if source_index == a else a

	var key := "source:%d:enemy:%d" % [source_index, enemy_index]
	if float(star_split_collision_cooldowns.get(key, 0.0)) > 0.0:
		return
	star_split_collision_cooldowns[key] = STAR_SPLIT_COLLISION_COOLDOWN
	if rng.randf() > STAR_SPLIT_PASSIVE_CHANCE:
		return
	star_split_passive_trigger_count += 1

	var source_velocity: Vector2 = spinners[source_index]["vel"]
	var forward := source_velocity.normalized()
	if forward.length() < 0.001:
		forward = (spinners[enemy_index]["pos"] - spinners[source_index]["pos"]).normalized()
	if forward.length() < 0.001:
		forward = normal

	var spawn_count: int = mini(STAR_SPLIT_SHARDS_PER_TRIGGER, STAR_SPLIT_MAX_SHARDS - star_split_spawned_count)
	for side_index in spawn_count:
		var side := -1.0 if side_index == 0 else 1.0
		_spawn_star_split_shard(source_index, collision_position, forward.rotated(side * 0.46), side)
		star_split_spawned_count += 1
	_spawn_status_text(tr("status.star_split"), collision_position, Color(0.62, 0.96, 1.0))


func _get_star_split_source_index(a: int, b: int) -> int:
	if _is_star_split_source(a) and _is_enemy_spinner(b):
		return a
	if _is_star_split_source(b) and _is_enemy_spinner(a):
		return b
	return -1


func _is_star_split_source(spinner_index: int) -> bool:
	if spinner_index < 0 or spinner_index >= spinners.size():
		return false
	if not bool(spinners[spinner_index].get("active", false)):
		return false
	return spinner_index == 0 or bool(spinners[spinner_index].get("star_split_can_trigger", false))


func _spawn_star_split_clones() -> void:
	if spinners.is_empty() or not spinners[0]["active"]:
		return

	var player: Dictionary = spinners[0]
	var launch_velocity: Vector2 = player["vel"]
	var forward := launch_velocity.normalized()
	if forward.length() < 0.001:
		return
	var side_axis := forward.orthogonal()
	var base_speed: float = launch_velocity.length() * STAR_SPLIT_ACTIVE_CLONE_SPEED_MULTIPLIER
	var forward_distance: float = float(player["radius"]) * (1.0 + STAR_SPLIT_ACTIVE_CLONE_RADIUS_MULTIPLIER) + 4.0
	var lateral_distance: float = float(player["radius"]) * 1.05
	for clone_index in STAR_SPLIT_ACTIVE_CLONE_COUNT:
		var offset_index := float(clone_index - 1)
		var direction := forward.rotated(offset_index * 0.34).normalized()
		var spawn_offset := forward * forward_distance + side_axis * offset_index * lateral_distance
		_spawn_star_split_clone(player["pos"] + spawn_offset, direction, base_speed, offset_index)


func _spawn_star_split_clone(spawn_position: Vector2, direction: Vector2, speed: float, offset_index: float) -> void:
	var player: Dictionary = spinners[0]
	var clone_radius: float = float(player["radius"]) * STAR_SPLIT_ACTIVE_CLONE_RADIUS_MULTIPLIER
	var clone := {
		"name": "star_split_clone",
		"pos": spawn_position,
		"vel": direction * speed,
		"radius": clone_radius,
		"hp": maxf(8.0, float(player["max_hp"]) * 0.22),
		"max_hp": maxf(8.0, float(player["max_hp"]) * 0.22),
		"attack": float(player.get("attack", 1.0)) * STAR_SPLIT_ACTIVE_CLONE_ATTACK_MULTIPLIER,
		"mass": maxf(0.18, float(player.get("mass", 1.0)) * 0.48),
		"power": float(player.get("power", 1200.0)) * 0.70,
		"friction": 0.988,
		"color": Color(0.62, 0.96, 1.0),
		"image_path": str(player.get("image_path", "")),
		"visual_diameter_px": float(player.get("visual_diameter_px", 0.0)),
		"center_hole_diameter_px": float(player.get("center_hole_diameter_px", 0.0)),
		"is_player": false,
		"team": "player",
		"active": true,
		"angle": randf_range(0.0, TAU),
		"visual_angle": randf_range(0.0, TAU),
		"spin_speed": (12.0 + randf_range(0.0, 4.0)) * (1.0 if offset_index >= 0.0 else -1.0),
		"temporary_player_spinner": true,
		"star_split_can_trigger": true,
		"hide_hp": true,
		"def_id": "star_split_clone"
	}
	spinners.append(clone)


func _spawn_star_split_shard(source_index: int, spawn_position: Vector2, direction: Vector2, side: float) -> void:
	var player: Dictionary = spinners[0]
	var shard_radius: float = float(player["radius"]) * 0.42
	var source_speed: float = float(spinners[source_index]["vel"].length()) if source_index >= 0 and source_index < spinners.size() else float(player["vel"].length())
	var shard_speed: float = maxf(source_speed * STAR_SPLIT_SHARD_SPEED_MULTIPLIER, float(player["power"]) * STAR_SPLIT_SHARD_POWER_MULTIPLIER)
	var shard := {
		"name": "star_split_shard",
		"pos": spawn_position + direction.normalized() * (float(player["radius"]) * 0.42),
		"vel": direction.normalized() * shard_speed,
		"radius": shard_radius,
		"hp": maxf(5.0, float(player["max_hp"]) * 0.15),
		"max_hp": maxf(5.0, float(player["max_hp"]) * 0.15),
		"attack": float(player.get("attack", 1.0)) * 0.42,
		"mass": maxf(0.12, float(player.get("mass", 1.0)) * 0.22),
		"power": float(player.get("power", 1200.0)) * 0.55,
		"friction": 0.988,
		"color": Color(0.62, 0.96, 1.0),
		"image_path": str(player.get("image_path", "")),
		"visual_diameter_px": float(player.get("visual_diameter_px", 0.0)),
		"center_hole_diameter_px": float(player.get("center_hole_diameter_px", 0.0)),
		"is_player": false,
		"team": "player",
		"active": true,
		"angle": randf_range(0.0, TAU),
		"visual_angle": randf_range(0.0, TAU),
		"spin_speed": (14.0 + randf_range(0.0, 5.0)) * side,
		"temporary_player_spinner": true,
		"hide_hp": true,
		"def_id": "star_split_shard"
	}
	spinners.append(shard)
	_spawn_collision_sparks(spawn_position, direction.orthogonal(), COLLISION_SPARK_FULL_DAMAGE * 0.65, true)


func _finish_star_split_attack() -> void:
	if not star_split_attack_active and not _has_star_split_shards():
		return
	star_split_attack_active = false
	star_split_spawned_count = 0
	star_split_passive_trigger_count = 0
	star_split_collision_cooldowns.clear()
	_clear_star_split_shards(true)
	_update_skill_ui()


func _has_star_split_shards() -> bool:
	for spinner: Dictionary in spinners:
		if bool(spinner.get("temporary_player_spinner", false)) and bool(spinner.get("active", false)):
			return true
	return false


func _clear_star_split_shards(play_explosion: bool) -> void:
	for i in range(spinners.size() - 1, 0, -1):
		if not bool(spinners[i].get("temporary_player_spinner", false)):
			continue
		if not spinners[i]["active"]:
			continue
		if play_explosion:
			_eliminate_spinner(i)
		else:
			spinners[i]["active"] = false
			spinners[i]["vel"] = Vector2.ZERO


func _get_spinner_team(spinner_index: int) -> String:
	if spinner_index < 0 or spinner_index >= spinners.size():
		return ""
	if str(spinners[spinner_index].get("team", "")) == "player":
		return "player"
	if bool(spinners[spinner_index].get("is_player", false)):
		return "player"
	return "enemy"


func _is_spinner_def(spinner_index: int, def_id: String) -> bool:
	if spinner_index < 0 or spinner_index >= spinners.size():
		return false
	if not bool(spinners[spinner_index].get("active", false)):
		return false
	return str(spinners[spinner_index].get("def_id", "")) == def_id


func _is_enemy_spinner(spinner_index: int) -> bool:
	if spinner_index <= 0 or spinner_index >= spinners.size():
		return false
	if not spinners[spinner_index]["active"]:
		return false
	return _get_spinner_team(spinner_index) == "enemy"


func _apply_spinner_damage(spinner_index: int, amount: float, is_crit: bool = false) -> float:
	if amount <= 0.0 or spinner_index < 0 or spinner_index >= spinners.size():
		return 0.0
	if bool(spinners[spinner_index].get("temporary_player_spinner", false)):
		return 0.0
	if int(spinners[spinner_index].get("shield_charges", 0)) > 0:
		spinners[spinner_index]["shield_charges"] = int(spinners[spinner_index]["shield_charges"]) - 1
		_spawn_status_text(tr("status.shield"), spinners[spinner_index]["pos"], Color(0.35, 0.94, 1.0))
		return 0.0

	var reduction: float = clampf(float(spinners[spinner_index].get("damage_reduction", 0.0)), 0.0, 0.75)
	var passive_multiplier: float = 1.0
	if spinner_index == 0 and anchor_shockwave_active and _is_spinner_def(spinner_index, IRON_CORE_SPINNER_ID):
		passive_multiplier *= ANCHOR_SHOCKWAVE_DAMAGE_TAKEN_MULTIPLIER
	var final_damage: float = amount * passive_multiplier * (1.0 - reduction)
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
	if spinner_index == 0 and meteor_dash_timer > 0.0 and _is_spinner_def(spinner_index, BLUE_METEOR_SPINNER_ID):
		attack *= METEOR_DASH_ATTACK_MULTIPLIER
	if spinner_index == 0 and float(spinners[spinner_index].get("duel_attack_multiplier", 0.0)) > 0.0 and _get_alive_enemy_count() == 1:
		attack *= 1.0 + float(spinners[spinner_index]["duel_attack_multiplier"])
	return attack


func _get_alive_enemy_count() -> int:
	var alive_count := 0
	for i in range(1, spinners.size()):
		if _is_enemy_spinner(i):
			alive_count += 1
	return alive_count


func _spawn_damage_number(amount: float, world_position: Vector2, color: Color, is_crit: bool = false) -> void:
	if amount < 0.5:
		return
	var number: Node2D = DAMAGE_NUMBER_SCRIPT.new()
	add_child(number)
	number.call("setup", amount, world_position + Vector2(randf_range(-12.0, 12.0), -26.0), color)
	if is_crit:
		number.set("custom_text", tr("status.crit_damage") % maxi(1, int(round(amount))))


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
	if arena_controller.is_rect():
		_solve_rect_arena_boundary()
		return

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
		if arena_controller.is_in_gap(spinner_angle):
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


func _solve_rect_arena_boundary() -> void:
	var rect: Rect2 = arena_controller.get_rect()
	for i in spinners.size():
		if not spinners[i]["active"]:
			continue

		var spinner_pos: Vector2 = spinners[i]["pos"]
		var spinner_radius: float = spinners[i]["radius"]
		var min_x: float = rect.position.x + spinner_radius
		var max_x: float = rect.end.x - spinner_radius
		var min_y: float = rect.position.y + spinner_radius
		var max_y: float = rect.end.y - spinner_radius
		var velocity: Vector2 = spinners[i]["vel"]
		var wall_speed := 0.0
		var corrected := false

		if spinner_pos.x < min_x:
			wall_speed = maxf(wall_speed, absf(velocity.x))
			spinner_pos.x = min_x
			corrected = true
			if velocity.x < 0.0:
				velocity.x = -velocity.x * 0.88
		elif spinner_pos.x > max_x:
			wall_speed = maxf(wall_speed, absf(velocity.x))
			spinner_pos.x = max_x
			corrected = true
			if velocity.x > 0.0:
				velocity.x = -velocity.x * 0.88

		if spinner_pos.y < min_y:
			wall_speed = maxf(wall_speed, absf(velocity.y))
			spinner_pos.y = min_y
			corrected = true
			if velocity.y < 0.0:
				velocity.y = -velocity.y * 0.88
		elif spinner_pos.y > max_y:
			wall_speed = maxf(wall_speed, absf(velocity.y))
			spinner_pos.y = max_y
			corrected = true
			if velocity.y > 0.0:
				velocity.y = -velocity.y * 0.88

		if corrected:
			spinners[i]["pos"] = spinner_pos
			spinners[i]["vel"] = velocity
		if wall_speed > 0.0:
			_try_play_hard_surface_audio("arena_rect:%d" % i, wall_speed)


func _spawn_level_obstacles() -> void:
	_clear_battle_obstacles()
	var config: Dictionary = GAME_RULES.get_current_level_template(current_level, fixed_level_configs, cycle_level_configs)
	if config.has("obstacles"):
		_spawn_configured_obstacles(config["obstacles"] as Array)
		return

	if current_level < 5:
		return

	var obstacle_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	obstacle_rng.seed = current_level * 10007
	var obstacle_type: String = "bumper" if current_level >= 10 else "pillar"
	_add_seeded_obstacle(obstacle_rng, obstacle_type, 0)


func _spawn_configured_obstacles(obstacle_configs: Array) -> void:
	for obstacle_index in mini(obstacle_configs.size(), 2):
		var obstacle_config_variant: Variant = obstacle_configs[obstacle_index]
		if not (obstacle_config_variant is Dictionary):
			continue
		_add_configured_obstacle(obstacle_config_variant as Dictionary, obstacle_index)


func _add_configured_obstacle(obstacle_config: Dictionary, obstacle_index: int) -> void:
	var obstacle_type: String = str(obstacle_config.get("type", "pillar"))
	var radius: float = _get_obstacle_radius(obstacle_type, obstacle_config)
	var position: Vector2 = _get_configured_obstacle_position(obstacle_config, radius, obstacle_index)
	var obstacle: Node2D = BATTLE_OBSTACLE_SCRIPT.new()
	add_child(obstacle)
	obstacle.call("setup", obstacle_type, position, radius)
	battle_obstacles.append(obstacle)


func _add_seeded_obstacle(obstacle_rng: RandomNumberGenerator, obstacle_type: String, obstacle_index: int) -> void:
	var radius: float = _get_obstacle_radius(obstacle_type, {})
	var position: Vector2 = _get_seeded_obstacle_position(obstacle_rng, radius, obstacle_index)
	var obstacle: Node2D = BATTLE_OBSTACLE_SCRIPT.new()
	add_child(obstacle)
	obstacle.call("setup", obstacle_type, position, radius)
	battle_obstacles.append(obstacle)


func _get_obstacle_radius(obstacle_type: String, obstacle_config: Dictionary) -> float:
	if obstacle_config.has("radius"):
		return float(obstacle_config["radius"])
	match obstacle_type:
		"bumper":
			return 30.0
		"spike":
			return 32.0
		_:
			return 34.0


func _get_configured_obstacle_position(obstacle_config: Dictionary, obstacle_radius: float, obstacle_index: int) -> Vector2:
	var candidate: Vector2
	if obstacle_config.has("position"):
		var position_config: Dictionary = obstacle_config["position"] as Dictionary
		candidate = arena_center + Vector2(float(position_config.get("x", 0.0)), float(position_config.get("y", 0.0))) * arena_radius
	else:
		var angle: float = float(obstacle_config.get("angle", float(obstacle_index) * TAU / 3.0))
		var distance: float = float(obstacle_config.get("distance", 0.24))
		candidate = arena_controller.get_spawn_position(angle, distance)

	if _is_obstacle_position_clear(candidate, obstacle_radius):
		return candidate

	var obstacle_rng: RandomNumberGenerator = RandomNumberGenerator.new()
	obstacle_rng.seed = current_level * 10007 + obstacle_index * 971
	return _get_seeded_obstacle_position(obstacle_rng, obstacle_radius, obstacle_index)


func _get_seeded_obstacle_position(obstacle_rng: RandomNumberGenerator, obstacle_radius: float, obstacle_index: int) -> Vector2:
	for _attempt in 24:
		var candidate: Vector2
		if arena_controller.is_rect():
			candidate = arena_controller.get_random_point_in_rect(obstacle_rng, obstacle_radius + 42.0)
		else:
			var angle: float = obstacle_rng.randf_range(0.0, TAU)
			var distance: float = obstacle_rng.randf_range(arena_radius * 0.12, arena_radius * 0.52)
			candidate = arena_center + Vector2(cos(angle), sin(angle)) * distance
		if _is_obstacle_position_clear(candidate, obstacle_radius):
			return candidate

	var fallback_angle: float = obstacle_index * TAU / 3.0
	return arena_controller.get_spawn_position(fallback_angle, 0.35)


func _is_obstacle_position_clear(candidate: Vector2, obstacle_radius: float) -> bool:
	if arena_controller.is_rect():
		if not arena_controller.get_rect().grow(-obstacle_radius - 24.0).has_point(candidate):
			return false
	else:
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
				var damage: float = float(obstacle.call("get_collision_damage"))
				_apply_spinner_damage(spinner_index, damage)
				if str(obstacle.get("obstacle_type")) == "bumper":
					AudioManager.play("bumper_bounce")
				else:
					_try_play_hard_surface_audio("obstacle:%d:%d" % [spinner_index, obstacle.get_instance_id()], absf(outward_speed))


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
	_spawn_status_text(tr("status.rekindle"), spinners[spinner_index]["pos"], Color(1.0, 0.46, 0.12))
	return true


func _eliminate_spinner(spinner_index: int) -> void:
	if not spinners[spinner_index]["active"]:
		return
	last_eliminated_position = spinners[spinner_index]["pos"]
	_spawn_spinner_explosion(spinners[spinner_index])
	var radius: float = float(spinners[spinner_index].get("radius", 36.0))
	var is_player: bool = bool(spinners[spinner_index].get("is_player", false))
	var is_temporary: bool = bool(spinners[spinner_index].get("temporary_player_spinner", false))
	var shake_strength: float = clampf(radius * (0.18 if is_player else 0.13), 4.5, 10.0)
	var shake_duration: float = 0.16 if is_player else 0.13
	if is_temporary:
		shake_strength = clampf(radius * 0.16, 1.4, 3.2)
		shake_duration = 0.08
	screen_shake.call("shake", shake_strength, shake_duration)
	spinners[spinner_index]["active"] = false
	spinners[spinner_index]["vel"] = Vector2.ZERO
	AudioManager.play("spinner_eliminated")


func _check_result() -> void:
	var player: Dictionary = _get_player()
	if player.is_empty() or not player["active"]:
		main.reward_controller._show_result(false)
		return

	var alive_enemies := 0
	for i in range(1, spinners.size()):
		if _is_enemy_spinner(i):
			alive_enemies += 1

	if alive_enemies == 0:
		main.reward_controller._show_result(true)


func _toggle_pause() -> void:
	if game_state == "playing":
		game_state = "paused"
		AudioManager.play("pause_open")
		battle_root.call("show_pause")
	elif game_state == "paused":
		_resume_battle()


func _resume_battle() -> void:
	if game_state != "paused":
		return
	game_state = "playing"
	battle_root.call("hide_pause")
	battle_root.call("set_hint", main.input_controller._get_player_turn_hint() if turn_owner == "player" else tr("battle.enemy_turn"))


func _restart_current_level() -> void:
	AudioManager.play("ui_button_click")
	_start_level(current_level)


func _spawn_random_battle_item() -> void:
	if game_state != "playing":
		return
	if _has_active_battle_item():
		return

	var item_type: String = str(BATTLE_ITEM_TYPES[rng.randi_range(0, BATTLE_ITEM_TYPES.size() - 1)])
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
		var candidate: Vector2
		if arena_controller.is_rect():
			candidate = arena_controller.get_random_point_in_rect(rng, 58.0)
		else:
			var angle: float = rng.randf_range(0.0, TAU)
			var distance: float = sqrt(rng.randf()) * arena_radius * 0.72
			candidate = arena_center + Vector2(cos(angle), sin(angle)) * distance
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
			_spawn_floating_text(tr("status.speed_up"), item_position, Color(0.35, 0.8, 1.0))
		"heal":
			var heal_amount: float = 12.0
			var max_hp: float = spinners[spinner_index]["max_hp"]
			spinners[spinner_index]["hp"] = minf(max_hp, float(spinners[spinner_index]["hp"]) + heal_amount)
			_spawn_floating_text("+%d" % int(heal_amount), item_position, Color(0.28, 1.0, 0.42))
		"attack":
			spinners[spinner_index]["attack"] = float(spinners[spinner_index].get("attack", 1.0)) + BATTLE_ITEM_ATTACK_BONUS
			_spawn_floating_text(tr("status.attack_up") % int(round(BATTLE_ITEM_ATTACK_BONUS * 100.0)), item_position, Color(1.0, 0.36, 0.12))
		"defense":
			var current_reduction: float = float(spinners[spinner_index].get("damage_reduction", 0.0))
			spinners[spinner_index]["damage_reduction"] = minf(current_reduction + BATTLE_ITEM_DEFENSE_BONUS, BATTLE_ITEM_DEFENSE_CAP)
			_spawn_floating_text(tr("status.defense_up") % int(round(BATTLE_ITEM_DEFENSE_BONUS * 100.0)), item_position, Color(0.36, 0.88, 1.0))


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


func _get_player() -> Dictionary:
	if spinners.is_empty():
		return {}
	return spinners[0]


func _hp_ratio(spinner: Dictionary) -> float:
	return clampf(spinner["hp"] / spinner["max_hp"], 0.0, 1.0)
