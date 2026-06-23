extends "res://scripts/game/MainControllerBase.gd"

# Owns all custom canvas drawing for menu, arena, spinners, tutorials, and aim indicators.

var _menu_energy_ring_texture: ImageTexture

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
	elif main.input_controller._should_show_drag_tutorial():
		_draw_drag_tutorial()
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
	_draw_menu_energy_column(center)
	_draw_menu_soft_energy_ring(center)
	_draw_menu_tech_rings(center)
	_draw_menu_spinner_focus(center)
	var stats: Dictionary = main.economy_controller._get_player_stats()
	var preview: Dictionary = {
		"pos": center,
		"radius": 88.0,
		"hp": stats["hp"],
		"max_hp": stats["hp"],
		"color": Color(str(stats["color"])),
		"image_path": str(stats.get("image_path", "")),
		"visual_diameter_px": float(stats.get("visual_diameter_px", 0.0)),
		"center_hole_diameter_px": float(stats.get("center_hole_diameter_px", 0.0)),
		"active": true,
		"angle": menu_spinner_angle
	}
	_draw_spinner(preview)
	_draw_menu_foreground_energy(center)


func _get_menu_center(size: Vector2) -> Vector2:
	return Vector2(size.x * 0.5, size.y * 0.315)


func _draw_menu_background_texture(rect: Rect2) -> void:
	var texture_size: Vector2 = MAIN_MENU_BACKGROUND_TEXTURE.get_size()
	if texture_size.x <= 0.0 or texture_size.y <= 0.0:
		return
	var scale: float = maxf(rect.size.x / texture_size.x, rect.size.y / texture_size.y)
	var draw_size: Vector2 = texture_size * scale
	var draw_position: Vector2 = rect.position + (rect.size - draw_size) * 0.5
	var draw_rect_target := Rect2(draw_position, draw_size)
	draw_texture_rect(MAIN_MENU_BACKGROUND_TEXTURE, draw_rect_target, false, Color(1.0, 1.0, 1.0, 0.72))


func _draw_menu_soft_energy_ring(center: Vector2) -> void:
	var texture := _get_menu_energy_ring_texture()
	var ring_size := Vector2(492.0, 492.0)
	var rect := Rect2(center - ring_size * 0.5, ring_size)
	draw_texture_rect(texture, rect, false, Color(0.95, 1.18, 1.30, 0.92))


func _get_menu_energy_ring_texture() -> Texture2D:
	if _menu_energy_ring_texture != null:
		return _menu_energy_ring_texture

	var texture_size := 512
	var center := Vector2(texture_size * 0.5, texture_size * 0.5)
	var image := Image.create(texture_size, texture_size, false, Image.FORMAT_RGBA8)
	for y in texture_size:
		for x in texture_size:
			var pos := Vector2(float(x), float(y))
			var offset := pos - center
			var dist := offset.length() / float(texture_size * 0.5)
			var angle := atan2(offset.y, offset.x)
			if angle < 0.0:
				angle += TAU

			var angular_noise := _menu_ring_noise(angle * 4.4) * 0.45 + _menu_ring_noise(angle * 13.0 + 1.7) * 0.35 + _menu_ring_noise(angle * 31.0 + 0.4) * 0.20
			var segment_gate := smoothstep(0.26, 0.96, angular_noise)
			var dim_gate := 0.48 + segment_gate * 0.74
			var outer_air := _ring_band(dist, 0.75, 0.18) * (0.11 + segment_gate * 0.14)
			var wide_glow := _ring_band(dist, 0.80, 0.075) * (0.22 + segment_gate * 0.34)
			var hot_core := _ring_band(dist, 0.815, 0.017) * (0.38 + segment_gate * 0.72)
			var inner_bleed := _ring_band(dist, 0.69, 0.045) * (0.08 + segment_gate * 0.15)
			var alpha := clampf(outer_air + wide_glow + hot_core + inner_bleed, 0.0, 0.95)
			if alpha <= 0.004:
				image.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue

			var core_mix := clampf(hot_core * 1.35, 0.0, 1.0)
			var color := Color(0.05, 0.62 + dim_gate * 0.16, 0.92 + dim_gate * 0.08, alpha)
			color = color.lerp(Color(0.78, 1.0, 1.0, alpha), core_mix)
			image.set_pixel(x, y, color)

	_menu_energy_ring_texture = ImageTexture.create_from_image(image)
	return _menu_energy_ring_texture


func _ring_band(value: float, center_value: float, width: float) -> float:
	var distance := absf(value - center_value)
	return clampf(1.0 - distance / maxf(width, 0.001), 0.0, 1.0)


func _menu_ring_noise(value: float) -> float:
	var wave := sin(value * 1.37) * 0.48 + sin(value * 2.91 + 1.6) * 0.32 + sin(value * 6.13 + 0.4) * 0.20
	return clampf(wave * 0.5 + 0.5, 0.0, 1.0)


func _draw_menu_tech_rings(center: Vector2) -> void:
	var spin: float = menu_spinner_angle * 0.24
	draw_circle(center, 220.0, Color(0.03, 0.08, 0.11, 0.72))
	draw_circle(center, 190.0, Color(0.04, 0.13, 0.17, 0.36))
	draw_circle(center, 150.0, Color(0.08, 0.14, 0.18, 0.70))
	_draw_menu_main_glow_ring(center)

	for i in 8:
		var radius: float = 88.0 + i * 16.0
		var alpha: float = 0.085 - i * 0.006
		var width: float = 0.58 if i % 2 == 0 else 0.36
		draw_arc(center, radius, 0.0, TAU, 320, Color(0.24, 0.82, 1.0, alpha), width, true)

	for ring_index in 8:
		var radius: float = 100.0 + ring_index * 15.0
		var cluster_count: int = 3 + ring_index / 2
		for cluster_index in cluster_count:
			var direction := -1.0 if ring_index % 2 == 0 else 1.0
			var cluster_angle: float = spin * direction * (0.80 + ring_index * 0.08) + TAU * cluster_index / cluster_count
			cluster_angle += 0.10 * sin(float(cluster_index * 2 + ring_index))
			var line_count: int = 1 + int((ring_index + cluster_index) % 2)
			for line_index in line_count:
				var start_angle: float = cluster_angle + line_index * 0.050
				var length: float = 0.22 + 0.09 * float((cluster_index + ring_index) % 4)
				var alpha: float = 0.26 - ring_index * 0.019
				var width: float = 0.96 if ring_index >= 5 else 0.64
				draw_arc(center, radius, start_angle, start_angle + length, 42, Color(0.18, 0.94, 1.0, alpha), width, true)

	for spoke_index in 20:
		var angle: float = spin * 0.40 + TAU * spoke_index / 20.0
		var inner_radius: float = 88.0 if spoke_index % 2 == 0 else 118.0
		var outer_radius: float = 210.0 if spoke_index % 4 == 0 else 190.0
		var inner: Vector2 = center + Vector2(cos(angle), sin(angle)) * inner_radius
		var outer: Vector2 = center + Vector2(cos(angle), sin(angle)) * outer_radius
		var alpha: float = 0.120 if spoke_index % 4 == 0 else 0.045
		draw_line(inner, outer, Color(0.58, 0.96, 1.0, alpha), 0.72, true)

	for spark_index in 18:
		var angle: float = spin * 1.60 + TAU * spark_index / 18.0
		angle += sin(float(spark_index) * 1.9 + menu_spinner_angle) * 0.08
		var radius: float = 120.0 + float(spark_index % 5) * 22.0
		var dot_pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius
		var alpha: float = 0.16 + 0.08 * sin(menu_spinner_angle * 2.4 + spark_index)
		draw_circle(dot_pos, 1.4 + float(spark_index % 3) * 0.35, Color(0.34, 0.95, 1.0, alpha))



func _draw_menu_main_glow_ring(center: Vector2) -> void:
	var radius: float = 202.0
	draw_arc(center, radius + 44.0, 0.0, TAU, 420, Color(0.14, 0.62, 0.95, 0.055), 0.70, true)
	draw_arc(center, radius + 28.0, 0.0, TAU, 420, Color(0.18, 0.74, 1.0, 0.080), 0.82, true)
	draw_arc(center, radius + 14.0, 0.0, TAU, 420, Color(0.28, 0.86, 1.0, 0.12), 1.10, true)
	draw_arc(center, radius + 4.0, 0.0, TAU, 512, Color(0.04, 0.38, 0.64, 0.26), 5.0, true)
	draw_arc(center, radius, 0.0, TAU, 512, Color(0.18, 1.45, 2.80, 0.55), 2.8, true)
	draw_arc(center, radius, 0.0, TAU, 512, Color(0.82, 2.35, 2.90, 0.68), 1.2, true)
	draw_arc(center, radius - 12.0, 0.0, TAU, 420, Color(0.28, 0.92, 1.0, 0.14), 1.2, true)

	var spin: float = menu_spinner_angle * 0.50
	for highlight_index in 6:
		var start_angle: float = spin * 0.52 + TAU * highlight_index / 6.0 + 0.09 * sin(menu_spinner_angle + highlight_index)
		var length: float = 0.34 + 0.09 * float(highlight_index % 3)
		var highlight_radius: float = radius + 1.0 + float(highlight_index % 2) * 7.0
		var alpha: float = 0.42 if highlight_index % 2 == 0 else 0.26
		draw_arc(center, highlight_radius, start_angle, start_angle + length, 36, Color(0.46, 1.10, 1.22, alpha), 2.6, true)
		draw_arc(center, highlight_radius + 4.0, start_angle + length * 0.20, start_angle + length * 0.78, 24, Color(0.12, 0.88, 1.0, alpha * 0.32), 4.6, true)

	for segment_index in 18:
		var start_angle: float = spin + TAU * segment_index / 18.0
		var length: float = 0.11 if segment_index % 3 == 0 else 0.065
		var segment_radius: float = radius + 9.0 + float(segment_index % 2) * 9.0
		var alpha: float = 0.34 if segment_index % 3 == 0 else 0.20
		draw_arc(center, segment_radius, start_angle, start_angle + length, 16, Color(0.18, 0.96, 1.0, alpha), 3.0, true)


func _draw_menu_foreground_energy(center: Vector2) -> void:
	var radius := 202.0
	var spin: float = menu_spinner_angle * 0.38
	for i in 5:
		var start_angle: float = spin + TAU * i / 5.0 + 0.22 * sin(float(i) + menu_spinner_angle * 0.7)
		var length: float = 0.18 + 0.05 * float(i % 2)
		var alpha: float = 0.22 if i % 2 == 0 else 0.15
		draw_arc(center, radius + 2.0, start_angle, start_angle + length, 22, Color(0.72, 1.0, 1.0, alpha), 2.2, true)
		draw_arc(center, radius + 8.0, start_angle + length * 0.15, start_angle + length * 0.70, 18, Color(0.18, 0.94, 1.0, alpha * 0.62), 4.4, true)

	for i in 3:
		var start_angle: float = spin * -0.62 + TAU * i / 3.0 + 0.38
		var length: float = 0.34
		var inner_radius: float = 101.0 + float(i % 2) * 8.0
		draw_arc(center, inner_radius, start_angle, start_angle + length, 28, Color(0.72, 1.0, 1.0, 0.15), 1.6, true)
		draw_arc(center, inner_radius + 5.0, start_angle + length * 0.25, start_angle + length * 0.75, 18, Color(0.16, 0.90, 1.0, 0.10), 3.2, true)


func _draw_menu_energy_column(center: Vector2) -> void:
	var height := 300.0
	var top := center + Vector2(0.0, -height * 0.56)
	var bottom := center + Vector2(0.0, height * 0.56)
	draw_line(top, bottom, Color(0.18, 0.88, 1.0, 0.12), 2.0, true)
	draw_line(top + Vector2(-48.0, 38.0), bottom + Vector2(-28.0, -18.0), Color(0.24, 0.88, 1.0, 0.08), 1.0, true)
	draw_line(top + Vector2(52.0, 28.0), bottom + Vector2(32.0, -28.0), Color(0.24, 0.88, 1.0, 0.08), 1.0, true)
	for i in 8:
		var x: float = -82.0 + i * 24.0
		var y_offset: float = 16.0 * sin(menu_spinner_angle * 1.4 + i)
		var start := center + Vector2(x, -134.0 + y_offset)
		var end := start + Vector2(0.0, 34.0 + float(i % 3) * 18.0)
		draw_line(start, end, Color(0.22, 0.92, 1.0, 0.09), 0.8, true)


func _draw_menu_spinner_focus(center: Vector2) -> void:
	draw_circle(center, 96.0, Color(0.02, 0.07, 0.09, 0.40))
	draw_circle(center, 72.0, Color(0.04, 0.10, 0.13, 0.42))
	draw_arc(center, 89.0, 0.0, TAU, 180, Color(0.24, 0.92, 1.0, 0.20), 1.0, true)
	draw_arc(center, 64.0, 0.0, TAU, 160, Color(0.42, 0.96, 1.0, 0.14), 0.7, true)


func _draw_menu_energy_platform(center: Vector2) -> void:
	var platform_center := center + Vector2(0.0, 136.0)
	draw_circle(platform_center, 88.0, Color(0.02, 0.08, 0.11, 0.18))
	for i in 5:
		var radius: float = 30.0 + i * 15.0
		var alpha: float = 0.17 - i * 0.026
		draw_arc(platform_center, radius, 0.0, TAU, 220, Color(0.14, 0.84, 1.0, alpha), 1.1, true)
	var pulse: float = 0.5 + 0.5 * sin(menu_spinner_angle * 2.0)
	draw_circle(platform_center, 12.0 + pulse * 3.0, Color(0.60, 0.98, 1.0, 0.24 + pulse * 0.12))
	draw_arc(platform_center, 92.0, 0.10, PI - 0.10, 140, Color(0.23, 0.92, 1.0, 0.20), 1.6, true)
	draw_arc(platform_center, 66.0, 0.16, PI - 0.16, 110, Color(0.35, 0.96, 1.0, 0.13), 1.1, true)


func _draw_arena() -> void:
	arena_controller.draw_arena(ARENA_BORDER_WIDTH, ARENA_GAP_DASH_COUNT)


func _draw_spinner(spinner: Dictionary, spinner_index: int = -1) -> void:
	var pos: Vector2 = spinner["pos"]
	var radius: float = spinner["radius"]
	var alpha: float = 1.0 if spinner["active"] else 0.25
	var color: Color = spinner["color"]
	color.a = alpha
	var texture: Texture2D = _get_spinner_texture(str(spinner.get("image_path", "")))

	var draw_radius: float = radius
	var target_rect := Rect2(Vector2(-draw_radius, -draw_radius), Vector2(draw_radius * 2.0, draw_radius * 2.0))
	_draw_player_speed_trail(spinner, spinner_index, texture, target_rect)
	var visual_angle: float = float(spinner.get("visual_angle", spinner["angle"]))
	draw_set_transform(pos, visual_angle, Vector2.ONE)
	draw_texture_rect(texture, target_rect, false, Color(1.0, 1.0, 1.0, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _should_draw_player_turn_markers(spinner, spinner_index):
		_draw_player_turn_markers(spinner)

	if not bool(spinner.get("hide_hp", false)):
		var hp_text: String = _format_spinner_hp_value(float(spinner["hp"]))
		var hp_font_size: int = _get_spinner_hp_font_size(spinner, hp_text)
		var text_size: Vector2 = draw_font.get_string_size(hp_text, HORIZONTAL_ALIGNMENT_CENTER, -1, hp_font_size)
		var text_ascent: float = draw_font.get_ascent(hp_font_size)
		var text_descent: float = draw_font.get_descent(hp_font_size)
		var text_position := Vector2(pos.x - text_size.x * 0.5, pos.y + (text_ascent - text_descent) * 0.5)
		draw_string(draw_font, text_position, hp_text, HORIZONTAL_ALIGNMENT_CENTER, -1, hp_font_size, Color.WHITE)


func _draw_player_speed_trail(spinner: Dictionary, spinner_index: int, texture: Texture2D, target_rect: Rect2) -> void:
	if spinner_index != 0 or not bool(spinner.get("is_player", false)):
		return
	var samples: Array = main.battle_controller.speed_trail_history.get(spinner_index, [])
	if samples.size() < 2:
		return

	var color_variant: Variant = spinner.get("color", Color(0.34, 0.90, 1.0))
	var accent_color: Color = color_variant if color_variant is Color else Color(str(color_variant))
	var lifetime: float = float(main.battle_controller.PLAYER_SPEED_TRAIL_LIFETIME)
	var draw_count: int = maxi(0, samples.size() - 1)
	for i in draw_count:
		var sample: Dictionary = samples[i]
		var age_t: float = clampf(float(sample.get("age", 0.0)) / lifetime, 0.0, 1.0)
		var order_t: float = float(i + 1) / float(samples.size())
		var intensity: float = float(sample.get("intensity", 1.0))
		var alpha: float = pow(1.0 - age_t, 1.18) * pow(order_t, 1.05) * 0.56 * intensity
		if alpha <= 0.005:
			continue
		var sample_pos: Vector2 = sample.get("pos", spinner["pos"])
		var sample_angle: float = float(sample.get("angle", spinner.get("visual_angle", spinner["angle"])))
		var sample_scale := Vector2.ONE * lerpf(0.84, 1.02, order_t)
		draw_set_transform(sample_pos, sample_angle, sample_scale)
		draw_texture_rect(texture, target_rect, false, Color(0.82, 0.96, 1.0, alpha * 0.62))
		draw_texture_rect(texture, target_rect, false, Color(accent_color.r, accent_color.g, accent_color.b, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _format_spinner_hp_value(hp: float) -> String:
	var value: int = maxi(0, int(ceil(hp)))
	if value < 1000:
		return str(value)
	if value < 1000000:
		return _format_compact_spinner_hp_value(float(value) / 1000.0, "k")
	return _format_compact_spinner_hp_value(float(value) / 1000000.0, "m")


func _format_compact_spinner_hp_value(value: float, suffix: String) -> String:
	var rounded_tenth: float = roundf(value * 10.0) / 10.0
	if rounded_tenth >= 1000.0 and suffix == "k":
		return _format_compact_spinner_hp_value(rounded_tenth / 1000.0, "m")
	if rounded_tenth < 10.0 and not is_equal_approx(rounded_tenth, floorf(rounded_tenth)):
		return "%.1f%s" % [rounded_tenth, suffix]
	return "%d%s" % [int(roundf(rounded_tenth)), suffix]


func _get_spinner_hp_font_size(spinner: Dictionary, hp_text: String) -> int:
	var hole_diameter: float = _get_spinner_center_hole_diameter(spinner)
	var target_text := hp_text if hp_text.length() > 3 else "999"
	var font_size: int = clampi(int(floorf(hole_diameter * 0.72)), SPINNER_HP_FONT_MIN_SIZE, SPINNER_HP_FONT_MAX_SIZE)
	var max_width: float = hole_diameter * SPINNER_HP_TEXT_WIDTH_RATIO
	var max_height: float = hole_diameter * SPINNER_HP_TEXT_HEIGHT_RATIO
	while font_size > SPINNER_HP_FONT_MIN_SIZE:
		var size: Vector2 = draw_font.get_string_size(target_text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var height: float = draw_font.get_ascent(font_size) + draw_font.get_descent(font_size)
		if size.x <= max_width and height <= max_height:
			break
		font_size -= 1
	return font_size


func _get_spinner_center_hole_diameter(spinner: Dictionary) -> float:
	var visual_diameter: float = float(spinner.get("visual_diameter_px", 0.0))
	var center_hole_diameter: float = float(spinner.get("center_hole_diameter_px", 0.0))
	var radius: float = float(spinner["radius"])
	if visual_diameter <= 0.0 or center_hole_diameter <= 0.0:
		return radius * 0.72
	return radius * 2.0 * center_hole_diameter / visual_diameter


func _should_draw_player_turn_markers(spinner: Dictionary, spinner_index: int) -> bool:
	if game_state != "playing" or turn_owner != "player":
		return false
	if spinner_index != 0 or not bool(spinner.get("is_player", false)):
		return false
	return bool(spinner.get("active", false))


func _draw_player_turn_markers(spinner: Dictionary) -> void:
	var pos: Vector2 = spinner["pos"]
	var radius: float = spinner["radius"]
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var marker_distance: float = radius + 31.0 + pulse * 3.0
	var marker_size: float = maxf(12.0, radius * 0.34)
	var marker_angles: Array[float] = [-PI * 0.5, PI * 0.82, PI * 0.18]
	for marker_angle: float in marker_angles:
		var marker_center: Vector2 = pos + Vector2(cos(marker_angle), sin(marker_angle)) * marker_distance
		var inward: Vector2 = (pos - marker_center).normalized()
		_draw_inward_turn_marker(marker_center, inward, marker_size)


func _draw_inward_turn_marker(marker_center: Vector2, inward: Vector2, marker_size: float) -> void:
	var side: Vector2 = inward.orthogonal()
	var tip: Vector2 = marker_center + inward * marker_size * 0.84
	var base_center: Vector2 = marker_center - inward * marker_size * 0.70
	var points := PackedVector2Array([
		tip,
		base_center + side * marker_size * 0.72,
		base_center - side * marker_size * 0.72
	])
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], Color(0.02, 0.03, 0.04, 0.92), 3.0, true)
	draw_colored_polygon(points, PLAYER_TURN_MARKER_COLOR)
	for i in points.size():
		draw_line(points[i], points[(i + 1) % points.size()], Color(0.05, 0.05, 0.02, 0.95), 0.8, true)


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


func _draw_drag_tutorial() -> void:
	var player: Dictionary = main.battle_controller._get_player()
	if player.is_empty():
		return

	var start: Vector2 = player["pos"]
	var radius: float = float(player["radius"])
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007)
	var launch_vec := Vector2.UP
	var effective_drag_max: float = main.input_controller._get_effective_drag_max_length(start, launch_vec)
	var pull_length: float = minf(drag_max_length * 0.58, effective_drag_max * 0.72)
	var pull_pos: Vector2 = start + Vector2.DOWN * pull_length
	var launch_end: Vector2 = start + Vector2.UP * pull_length * 0.92
	var guide_alpha: float = 0.58 + pulse * 0.24
	var soft_yellow := Color(1.0, 0.86, 0.10, guide_alpha)

	draw_arc(start, radius + 16.0 + pulse * 4.0, 0.0, TAU, 96, Color(1.0, 0.86, 0.10, 0.20 + pulse * 0.12), 3.0, true)
	draw_line(start, pull_pos, Color(1.0, 0.86, 0.10, 0.28), 6.0, true)
	draw_line(start, launch_end, soft_yellow, 7.0, true)
	_draw_guide_arrow_head(launch_end, Vector2.UP, soft_yellow)

	draw_circle(pull_pos, 22.0 + pulse * 5.0, Color(1.0, 0.86, 0.10, 0.14))
	draw_circle(pull_pos, 15.0, Color(1.0, 0.86, 0.10, 0.88))
	draw_circle(pull_pos + Vector2(4.0, 5.0), 7.0, Color(0.18, 0.12, 0.02, 0.45))


func _draw_guide_arrow_head(tip: Vector2, direction: Vector2, color: Color) -> void:
	var dir := direction.normalized()
	if dir.length() <= 0.0:
		return
	var side := dir.orthogonal()
	draw_colored_polygon(
		[
			tip,
			tip - dir * 30.0 + side * 16.0,
			tip - dir * 30.0 - side * 16.0
		],
		color
	)


func _draw_drag_arrow() -> void:
	var player: Dictionary = main.battle_controller._get_player()
	if player.is_empty():
		return
	var start: Vector2 = player["pos"]
	var launch_vec: Vector2 = start - drag_pos
	var launch_distance: float = launch_vec.length()
	var launch_power_ratio := 0.0
	if launch_distance > 0.001:
		var effective_drag_max: float = main.input_controller._get_effective_drag_max_length(start, launch_vec)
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
