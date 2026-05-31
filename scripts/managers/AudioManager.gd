## 音频管理器
## 读取 data/audio_events.json，并提供按事件 ID 播放的统一入口。
extends Node

const AUDIO_EVENTS_PATH: String = "res://data/audio_events.json"
const SFX_PLAYER_COUNT: int = 24

var _events: Dictionary = {}
var _stream_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_player_states: Dictionary = {}
var _music_player: AudioStreamPlayer = null
var _ambience_player: AudioStreamPlayer = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _play_sequence: int = 0


func _ready() -> void:
	_rng.randomize()
	_load_audio_events()
	_create_players()


func play(event_id: String, volume_offset_db: float = 0.0) -> void:
	var event: Dictionary = _events.get(event_id, {})
	if event.is_empty():
		return

	var stream_path: String = _pick_stream_path(event)
	if stream_path.is_empty():
		return

	var stream: AudioStream = _get_stream(stream_path)
	if stream == null:
		return

	var category: String = str(event.get("category", "sfx"))
	if category == "music":
		_play_loop(_music_player, stream, event)
	elif category == "ambience":
		_play_loop(_ambience_player, stream, event)
	else:
		_play_sfx(stream, event, volume_offset_db)


func stop_music() -> void:
	if _music_player != null:
		_music_player.stop()


func stop_ambience() -> void:
	if _ambience_player != null:
		_ambience_player.stop()


func reload_events() -> void:
	_events.clear()
	_stream_cache.clear()
	_load_audio_events()


func _load_audio_events() -> void:
	var file: FileAccess = FileAccess.open(AUDIO_EVENTS_PATH, FileAccess.READ)
	if file == null:
		push_error("[AudioManager] Audio events not found: %s" % AUDIO_EVENTS_PATH)
		return

	var json: JSON = JSON.new()
	var error: int = json.parse(file.get_as_text())
	if error != OK:
		push_error("[AudioManager] Failed to parse audio events: %s" % AUDIO_EVENTS_PATH)
		return

	var parsed: Variant = json.data
	if not parsed is Array:
		push_error("[AudioManager] Audio events must be an array: %s" % AUDIO_EVENTS_PATH)
		return

	var items: Array = parsed as Array
	for item: Variant in items:
		if not item is Dictionary:
			continue
		var event: Dictionary = item as Dictionary
		var id: String = str(event.get("id", ""))
		if id.is_empty():
			continue
		_events[id] = event

		for stream_path: String in _get_event_stream_paths(event):
			if not stream_path.is_empty() and not _stream_cache.has(stream_path):
				_stream_cache[stream_path] = _load_stream(stream_path)


func _pick_stream_path(event: Dictionary) -> String:
	var stream_paths: Array[String] = _get_event_stream_paths(event)
	if stream_paths.is_empty():
		return ""
	return stream_paths[_rng.randi_range(0, stream_paths.size() - 1)]


func _get_event_stream_paths(event: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var stream_paths_value: Variant = event.get("streamPaths", [])
	if stream_paths_value is Array:
		for item: Variant in stream_paths_value:
			var item_path: String = str(item)
			if not item_path.is_empty():
				result.append(item_path)

	var stream_path: String = str(event.get("streamPath", ""))
	if not stream_path.is_empty():
		result.append(stream_path)
	return result


func _get_stream(stream_path: String) -> AudioStream:
	if not _stream_cache.has(stream_path):
		_stream_cache[stream_path] = _load_stream(stream_path)
	return _stream_cache.get(stream_path, null) as AudioStream


func _load_stream(stream_path: String) -> AudioStream:
	if not ResourceLoader.exists(stream_path):
		push_warning("[AudioManager] Audio stream not found: %s" % stream_path)
		return null
	return ResourceLoader.load(stream_path) as AudioStream


func _create_players() -> void:
	for i: int in range(SFX_PLAYER_COUNT):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "SFXPlayer%d" % i
		player.finished.connect(_on_sfx_player_finished.bind(player))
		add_child(player)
		_sfx_players.append(player)
		_reset_sfx_player_state(player)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.name = "AmbiencePlayer"
	add_child(_ambience_player)


func _play_sfx(stream: AudioStream, event: Dictionary, volume_offset_db: float = 0.0) -> void:
	var player: AudioStreamPlayer = _get_sfx_player_for_event(event)
	if player == null:
		return

	_play_sequence += 1
	_sfx_player_states[player.get_instance_id()] = {
		"event_id": str(event.get("id", "")),
		"priority": int(event.get("priority", 0)),
		"sequence": _play_sequence,
	}
	player.stream = stream
	player.volume_db = float(event.get("volumeDb", 0.0)) + volume_offset_db
	player.pitch_scale = _rng.randf_range(float(event.get("pitchMin", 1.0)), float(event.get("pitchMax", 1.0)))
	player.play()


func _play_loop(player: AudioStreamPlayer, stream: AudioStream, event: Dictionary) -> void:
	if player == null:
		return
	if player.playing and player.stream == stream:
		return
	player.stream = stream
	player.volume_db = float(event.get("volumeDb", 0.0))
	player.pitch_scale = 1.0
	player.play()


func _get_sfx_player_for_event(event: Dictionary) -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _sfx_players:
		if not player.playing:
			return player

	var incoming_priority: int = int(event.get("priority", 0))
	var best_player: AudioStreamPlayer = null
	var best_priority: int = incoming_priority
	var best_sequence: int = 2147483647
	for player: AudioStreamPlayer in _sfx_players:
		var state: Dictionary = _sfx_player_states.get(player.get_instance_id(), {})
		var current_priority: int = int(state.get("priority", 0))
		if current_priority >= incoming_priority:
			continue
		var current_sequence: int = int(state.get("sequence", 0))
		if best_player == null or current_priority < best_priority or (
				current_priority == best_priority and current_sequence < best_sequence):
			best_player = player
			best_priority = current_priority
			best_sequence = current_sequence

	return best_player


func _on_sfx_player_finished(player: AudioStreamPlayer) -> void:
	_reset_sfx_player_state(player)


func _reset_sfx_player_state(player: AudioStreamPlayer) -> void:
	_sfx_player_states[player.get_instance_id()] = {
		"event_id": "",
		"priority": -1,
		"sequence": 0,
	}
