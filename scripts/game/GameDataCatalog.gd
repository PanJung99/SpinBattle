extends RefCounted

# Loads static JSON catalogs and normalizes legacy/new level formats.
# Runtime progression, save data, and battle state stay outside this module.


static func load_dictionary(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("无法读取 Dictionary JSON: %s" % path)
	return {}


static func load_level_sections(path: String) -> Dictionary:
	var fixed_configs: Array = []
	var cycle_configs: Array = []
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)

	if parsed is Dictionary:
		var data: Dictionary = parsed
		fixed_configs = _to_dictionary_array(data.get("fixed", data.get("tutorial", [])))
		cycle_configs = _to_dictionary_array(data.get("cycle", []))
	elif parsed is Array:
		var legacy_levels: Array = parsed
		for i in legacy_levels.size():
			if not (legacy_levels[i] is Dictionary):
				continue
			if i < 30:
				fixed_configs.append(legacy_levels[i])
			else:
				cycle_configs.append(legacy_levels[i])

	if fixed_configs.is_empty():
		fixed_configs = [{"enemies": [{"spinner": "enemy_light"}]}]

	return {
		"fixed": fixed_configs,
		"cycle": cycle_configs
	}


static func _to_dictionary_array(value: Variant) -> Array:
	var result: Array = []
	if not (value is Array):
		return result
	for item: Variant in value:
		if item is Dictionary:
			result.append(item)
	return result
