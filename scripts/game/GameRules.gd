extends RefCounted

# Central pure rules module: level selection, enemy scaling, spinner assembly,
# progression math, rune modifiers, and offline reward calculation.


static func get_current_level_template(current_level: int, fixed_level_configs: Array, cycle_level_configs: Array) -> Dictionary:
	if current_level <= fixed_level_configs.size():
		return fixed_level_configs[current_level - 1]
	if cycle_level_configs.is_empty():
		if not fixed_level_configs.is_empty():
			return fixed_level_configs[fixed_level_configs.size() - 1]
		return {"enemies": [{"spinner": "enemy_light"}]}
	var template_index: int = (current_level - fixed_level_configs.size() - 1) % cycle_level_configs.size()
	return cycle_level_configs[template_index]


static func get_scaled_enemy_overrides(enemy: Dictionary, spinner_defs: Dictionary, current_level: int) -> Dictionary:
	var def_id: String = str(enemy["spinner"])
	var def: Dictionary = spinner_defs.get(def_id, {})
	var scale: float = get_enemy_level_scale(current_level)
	var scaled_enemy: Dictionary = enemy.duplicate(true)
	scaled_enemy["hp"] = float(enemy.get("hp", def.get("hp", 40.0))) * scale
	scaled_enemy["attack"] = float(enemy.get("attack", def.get("attack", 1.0))) * (1.0 + (scale - 1.0) * 0.55)
	scaled_enemy["power"] = float(enemy.get("power", def.get("power", 700.0))) * minf(1.0 + (scale - 1.0) * 0.18, 1.55)
	return scaled_enemy


static func get_enemy_level_scale(current_level: int) -> float:
	return 1.0 + max(0, current_level - 1) * 0.052


static func make_spinner_from_def(
	def_id: String,
	pos: Vector2,
	overrides: Dictionary,
	is_player: bool,
	spinner_defs: Dictionary,
	rng: RandomNumberGenerator
) -> Dictionary:
	var def: Dictionary = spinner_defs.get(def_id, {})
	var spinner_name: String = str(overrides.get("name", def.get("name", def_id)))
	var radius: float = float(overrides.get("radius", def.get("radius", 36.0)))
	var hp: float = float(overrides.get("hp", def.get("hp", 40.0)))
	var mass: float = float(overrides.get("mass", def.get("mass", 1.0)))
	var power: float = float(overrides.get("power", def.get("power", 700.0)))
	var attack: float = float(overrides.get("attack", def.get("attack", 1.0)))
	var color: Color = Color(str(overrides.get("color", def.get("color", "#ffffff"))))
	var spinner: Dictionary = _make_spinner(spinner_name, pos, radius, hp, mass, power, color, is_player, rng)
	spinner["attack"] = attack
	spinner["friction"] = float(overrides.get("friction", def.get("friction", 0.985)))
	spinner["image_path"] = str(overrides.get("image_path", def.get("image_path", "")))
	spinner["visual_diameter_px"] = float(overrides.get("visual_diameter_px", def.get("visual_diameter_px", 0.0)))
	spinner["center_hole_diameter_px"] = float(overrides.get("center_hole_diameter_px", def.get("center_hole_diameter_px", 0.0)))
	spinner["def_id"] = def_id
	spinner["damage_reduction"] = float(overrides.get("damage_reduction", 0.0))
	spinner["shield_charges"] = int(overrides.get("shield_charges", 0))
	spinner["revive_charges"] = int(overrides.get("revive_charges", 0))
	spinner["duel_attack_multiplier"] = float(overrides.get("duel_attack_multiplier", 0.0))
	return spinner


static func get_level_reward(current_level: int) -> int:
	return 60 + current_level * 18


static func get_upgrade_cost(upgrade_id: String, upgrade_levels: Dictionary) -> int:
	var level: int = int(upgrade_levels.get(upgrade_id, 1))
	return 50 + level * 35


static func get_upgrade_name(upgrade_id: String) -> String:
	return upgrade_id


static func get_upgrade_value_text(upgrade_id: String, stats: Dictionary) -> String:
	match upgrade_id:
		"attack":
			return "%.2f" % float(stats["attack"])
		"crit":
			return "%.0f%%" % (float(stats["crit_chance"]) * 100.0)
		"hp":
			return "%.0f" % float(stats["hp"])
		_:
			return "-"


static func calculate_player_stats(
	selected_spinner_id: String,
	spinner_defs: Dictionary,
	upgrade_levels: Dictionary,
	equipped_rune_ids: Array[String],
	rune_defs: Dictionary
) -> Dictionary:
	var base: Dictionary = spinner_defs.get(selected_spinner_id, spinner_defs.get("player_basic", {}))
	var rune_modifiers: Dictionary = get_equipped_rune_modifiers(equipped_rune_ids, rune_defs)
	var speed_multiplier: float = rune_modifiers["speed_multiplier"]
	var attack_multiplier: float = rune_modifiers["attack_multiplier"]
	var hp_multiplier: float = rune_modifiers["hp_multiplier"]
	var mass_multiplier: float = rune_modifiers["mass_multiplier"]

	return {
		"name": "",
		"hp": (float(base.get("hp", 52.0)) + (int(upgrade_levels["hp"]) - 1) * 8.0) * hp_multiplier,
		"attack": (float(base.get("attack", 1.0)) + (int(upgrade_levels["attack"]) - 1) * 0.12) * attack_multiplier,
		"crit_chance": minf(0.35, 0.05 + (int(upgrade_levels["crit"]) - 1) * 0.01),
		"mass": maxf(0.35, float(base.get("mass", 1.0)) * mass_multiplier),
		"radius": float(base.get("radius", 38.0)),
		"power": float(base.get("power", 1640.0)) * speed_multiplier,
		"friction": float(base.get("friction", 0.985)),
		"image_path": str(base.get("image_path", "")),
		"visual_diameter_px": float(base.get("visual_diameter_px", 0.0)),
		"center_hole_diameter_px": float(base.get("center_hole_diameter_px", 0.0)),
		"color": base.get("color", "#2ec0ff"),
		"damage_reduction": rune_modifiers["damage_reduction"],
		"shield_charges": int(rune_modifiers["shield_charges"]),
		"revive_charges": int(rune_modifiers["revive_charges"]),
		"duel_attack_multiplier": rune_modifiers["duel_attack_multiplier"]
	}


static func get_equipped_rune_modifiers(equipped_rune_ids: Array[String], rune_defs: Dictionary) -> Dictionary:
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


static func calculate_offline_reward(
	last_seen_unix_time: int,
	now_unix_time: int,
	level_reward: int,
	min_seconds: int,
	max_seconds: int
) -> Dictionary:
	if last_seen_unix_time <= 0:
		return {
			"can_claim": false,
			"minutes": 0,
			"coins": 0,
			"diamonds": 0,
			"needs_timestamp_seed": true
		}

	var elapsed_seconds: int = clampi(now_unix_time - last_seen_unix_time, 0, max_seconds)
	if elapsed_seconds < min_seconds:
		return {
			"can_claim": false,
			"minutes": elapsed_seconds / 60,
			"coins": 0,
			"diamonds": 0
		}

	var minutes: int = elapsed_seconds / 60
	return {
		"can_claim": true,
		"minutes": minutes,
		"coins": int(floor(level_reward * minutes * 0.06)),
		"diamonds": mini(minutes / 120, 4)
	}


static func _make_spinner(
	spinner_name: String,
	pos: Vector2,
	radius: float,
	hp: float,
	mass: float,
	power: float,
	color: Color,
	is_player: bool,
	rng: RandomNumberGenerator
) -> Dictionary:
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
		"visual_diameter_px": 0.0,
		"center_hole_diameter_px": 0.0,
		"is_player": is_player,
		"active": true,
		"angle": rng.randf_range(0.0, TAU),
		"visual_angle": rng.randf_range(0.0, TAU),
		"spin_speed": rng.randf_range(4.8, 7.8),
		"ai_cooldown": rng.randf_range(0.5, 1.4),
		"damage_reduction": 0.0,
		"shield_charges": 0,
		"revive_charges": 0,
		"duel_attack_multiplier": 0.0
	}
