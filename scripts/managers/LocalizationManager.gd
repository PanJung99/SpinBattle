extends Node

signal locale_changed(locale: String)

const DEFAULT_LOCALE := "zh_CN"
const FALLBACK_LOCALE := "en"

var _locale := DEFAULT_LOCALE


func _ready() -> void:
	_apply_locale()


func t(key: String, args: Dictionary = {}) -> String:
	if key.is_empty():
		return ""
	var text := tr(key)
	if text == key:
		var previous_locale := TranslationServer.get_locale()
		TranslationServer.set_locale(FALLBACK_LOCALE)
		text = TranslationServer.translate(key)
		TranslationServer.set_locale(previous_locale)
		if text == key:
			return ""
	return text.format(args)


func has_key(key: String, locale: String = "") -> bool:
	if key.is_empty():
		return false
	var previous_locale := TranslationServer.get_locale()
	if not locale.is_empty():
		TranslationServer.set_locale(_to_godot_locale(locale))
	var translated := TranslationServer.translate(key)
	TranslationServer.set_locale(previous_locale)
	return translated != key


func set_locale(locale: String) -> void:
	var normalized := _normalize_locale(locale)
	if normalized.is_empty() or normalized == _locale:
		return
	_locale = normalized
	_apply_locale()
	locale_changed.emit(_locale)


func get_locale() -> String:
	return _locale


func reload() -> void:
	_apply_locale()


func _apply_locale() -> void:
	TranslationServer.set_locale(_to_godot_locale(_locale))


func _normalize_locale(locale: String) -> String:
	return locale.strip_edges().replace("-", "_")


func _to_godot_locale(locale: String) -> String:
	var normalized := _normalize_locale(locale)
	var parts := normalized.split("_")
	if parts.size() < 2:
		return normalized.to_lower()
	return "%s_%s" % [parts[0].to_lower(), parts[1].to_upper()]
