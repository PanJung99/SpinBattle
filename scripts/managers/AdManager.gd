extends Node

signal rewarded_ad_completed(placement_id: String)
signal rewarded_ad_failed(placement_id: String)

var use_mock_ads: bool = true
var show_ad_entries: bool = true
var mock_normal_ad_seconds: int = 10
var mock_premium_ad_seconds: int = 30

var _mock_ad_layer: CanvasLayer
var _mock_ad_cancelled := false


func are_ad_entries_enabled() -> bool:
	return show_ad_entries


func show_rewarded_ad(placement_id: String) -> bool:
	if not show_ad_entries:
		rewarded_ad_failed.emit(placement_id)
		return false

	if use_mock_ads:
		if is_instance_valid(_mock_ad_layer):
			rewarded_ad_failed.emit(placement_id)
			return false
		_show_mock_ad_overlay(placement_id, _get_mock_ad_duration(placement_id))
		return true

	rewarded_ad_failed.emit(placement_id)
	return false


func _get_mock_ad_duration(placement_id: String) -> int:
	if placement_id.contains("premium_long"):
		return mock_premium_ad_seconds
	return mock_normal_ad_seconds


func _show_mock_ad_overlay(placement_id: String, duration_seconds: int) -> void:
	_mock_ad_cancelled = false
	_mock_ad_layer = CanvasLayer.new()
	_mock_ad_layer.name = "MockRewardedAdLayer"
	_mock_ad_layer.layer = 200
	_mock_ad_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(_mock_ad_layer)

	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.color = Color(0.0, 0.0, 0.0, 0.78)
	_mock_ad_layer.add_child(shade)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(430.0, 320.0)
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -215.0
	panel.offset_top = -160.0
	panel.offset_right = 215.0
	panel.offset_bottom = 160.0
	shade.add_child(panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.055, 0.075, 0.96)
	style.border_color = Color(0.25, 0.82, 1.0, 0.92)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 24
	style.content_margin_top = 24
	style.content_margin_right = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)

	var content := VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 16)
	panel.add_child(content)

	var title := Label.new()
	title.text = tr("ad.playing")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 1.0))
	content.add_child(title)

	var hint := Label.new()
	hint.text = tr("ad.mock") % placement_id
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.62, 0.86, 1.0, 1.0))
	content.add_child(hint)

	var countdown := Label.new()
	countdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	countdown.add_theme_font_size_override("font_size", 42)
	countdown.add_theme_color_override("font_color", Color(1.0, 0.86, 0.2, 1.0))
	content.add_child(countdown)

	var footer := Label.new()
	footer.text = tr("ad.autoclose")
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 18)
	footer.add_theme_color_override("font_color", Color(0.78, 0.88, 0.94, 1.0))
	content.add_child(footer)

	var close_button := Button.new()
	close_button.custom_minimum_size = Vector2(160.0, 42.0)
	close_button.text = tr("ad.close")
	close_button.add_theme_font_size_override("font_size", 20)
	InputManager.bind_button_activation(close_button, Callable(self, "_close_mock_ad_overlay"))
	content.add_child(close_button)

	for remaining in range(duration_seconds, 0, -1):
		if _mock_ad_cancelled or not is_instance_valid(countdown):
			return
		countdown.text = tr("time.seconds") % remaining
		await get_tree().create_timer(1.0).timeout

	rewarded_ad_completed.emit(placement_id)
	_close_mock_ad_overlay()


func _close_mock_ad_overlay() -> void:
	_mock_ad_cancelled = true
	if is_instance_valid(_mock_ad_layer):
		_mock_ad_layer.queue_free()
	_mock_ad_layer = null
