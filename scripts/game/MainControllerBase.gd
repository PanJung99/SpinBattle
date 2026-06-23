extends RefCounted

# Shared adapter for controllers extracted from Main.gd.
# Controllers own behavior; Main remains the Godot Node that provides scene-tree,
# canvas, UI node, and legacy state storage during this refactor.

var main: Node2D


func setup(new_main: Node2D) -> void:
	main = new_main


var battle_controller:
	get: return main.battle_controller
var reward_controller:
	get: return main.reward_controller
var economy_controller:
	get: return main.economy_controller
var input_controller:
	get: return main.input_controller
var render_controller:
	get: return main.render_controller
var ui_controller:
	get: return main.ui_controller
var arena_controller:
	get: return main.arena_controller


var DESIGN_SIZE:
	get: return main.DESIGN_SIZE
var PLAYER_COLOR:
	get: return main.PLAYER_COLOR
var ENEMY_COLORS:
	get: return main.ENEMY_COLORS
var SPINNER_DATA_PATH:
	get: return main.SPINNER_DATA_PATH
var LEVEL_DATA_PATH:
	get: return main.LEVEL_DATA_PATH
var RUNE_DATA_PATH:
	get: return main.RUNE_DATA_PATH
var GAME_DATA_CATALOG:
	get: return main.GAME_DATA_CATALOG
var GAME_RULES:
	get: return main.GAME_RULES
var ARENA_CONTROLLER:
	get: return main.ARENA_CONTROLLER
var DAMAGE_NUMBER_SCRIPT:
	get: return main.DAMAGE_NUMBER_SCRIPT
var SCREEN_SHAKE_SCRIPT:
	get: return main.SCREEN_SHAKE_SCRIPT
var REWARD_BURST_SCRIPT:
	get: return main.REWARD_BURST_SCRIPT
var COLLISION_SPARK_EFFECT_SCRIPT:
	get: return main.COLLISION_SPARK_EFFECT_SCRIPT
var SPINNER_EXPLOSION_EFFECT_SCRIPT:
	get: return main.SPINNER_EXPLOSION_EFFECT_SCRIPT
var BATTLE_ITEM_SCRIPT:
	get: return main.BATTLE_ITEM_SCRIPT
var BATTLE_OBSTACLE_SCRIPT:
	get: return main.BATTLE_OBSTACLE_SCRIPT
var SPINNER_SHOP_SCENE:
	get: return main.SPINNER_SHOP_SCENE
var RUNE_PANEL_SCENE:
	get: return main.RUNE_PANEL_SCENE
var OFFLINE_REWARD_PANEL_SCENE:
	get: return main.OFFLINE_REWARD_PANEL_SCENE
var SUPPLY_REWARD_PANEL_SCENE:
	get: return main.SUPPLY_REWARD_PANEL_SCENE
var MAIN_MENU_SCENE:
	get: return main.MAIN_MENU_SCENE
var BATTLE_HUD_SCENE:
	get: return main.BATTLE_HUD_SCENE
var MAIN_MENU_BACKGROUND_TEXTURE:
	get: return main.MAIN_MENU_BACKGROUND_TEXTURE
var COIN_ICON_TEXTURE:
	get: return main.COIN_ICON_TEXTURE
var DIAMOND_ICON_TEXTURE:
	get: return main.DIAMOND_ICON_TEXTURE
var OFFLINE_MIN_SECONDS:
	get: return main.OFFLINE_MIN_SECONDS
var OFFLINE_MAX_SECONDS:
	get: return main.OFFLINE_MAX_SECONDS
var UPGRADE_ORDER:
	get: return main.UPGRADE_ORDER
var COLLISION_AUDIO_MIN_DAMAGE:
	get: return main.COLLISION_AUDIO_MIN_DAMAGE
var COLLISION_AUDIO_COOLDOWN:
	get: return main.COLLISION_AUDIO_COOLDOWN
var COLLISION_AUDIO_FULL_DAMAGE:
	get: return main.COLLISION_AUDIO_FULL_DAMAGE
var COLLISION_AUDIO_MIN_OFFSET_DB:
	get: return main.COLLISION_AUDIO_MIN_OFFSET_DB
var HARD_SURFACE_AUDIO_MIN_SPEED:
	get: return main.HARD_SURFACE_AUDIO_MIN_SPEED
var HARD_SURFACE_AUDIO_COOLDOWN:
	get: return main.HARD_SURFACE_AUDIO_COOLDOWN
var COLLISION_SPARK_MIN_DAMAGE:
	get: return main.COLLISION_SPARK_MIN_DAMAGE
var COLLISION_SPARK_FULL_DAMAGE:
	get: return main.COLLISION_SPARK_FULL_DAMAGE
var ARENA_BORDER_WIDTH:
	get: return main.ARENA_BORDER_WIDTH
var ARENA_GAP_DASH_COUNT:
	get: return main.ARENA_GAP_DASH_COUNT
var ARENA_GAP_WIDTH_MULTIPLIER:
	get: return main.ARENA_GAP_WIDTH_MULTIPLIER
var EDGE_POWER_SCREEN_PADDING:
	get: return main.EDGE_POWER_SCREEN_PADDING
var EDGE_POWER_MIN_DRAG_LENGTH:
	get: return main.EDGE_POWER_MIN_DRAG_LENGTH
var PLAYER_AD_REVIVE_HP_RATIO:
	get: return main.PLAYER_AD_REVIVE_HP_RATIO
var COIN_TICK_DELAY_MIN:
	get: return main.COIN_TICK_DELAY_MIN
var COIN_TICK_DELAY_MAX:
	get: return main.COIN_TICK_DELAY_MAX
var COIN_TICK_MAX_COUNT:
	get: return main.COIN_TICK_MAX_COUNT
var PLAYER_TURN_MARKER_COLOR:
	get: return main.PLAYER_TURN_MARKER_COLOR
var RUNE_UNLOCK_SAVE_VERSION:
	get: return main.RUNE_UNLOCK_SAVE_VERSION
var SPINNER_HP_FONT_MIN_SIZE:
	get: return main.SPINNER_HP_FONT_MIN_SIZE
var SPINNER_HP_FONT_MAX_SIZE:
	get: return main.SPINNER_HP_FONT_MAX_SIZE
var SPINNER_HP_TEXT_WIDTH_RATIO:
	get: return main.SPINNER_HP_TEXT_WIDTH_RATIO
var SPINNER_HP_TEXT_HEIGHT_RATIO:
	get: return main.SPINNER_HP_TEXT_HEIGHT_RATIO
var DRAG_TUTORIAL_LEVEL:
	get: return main.DRAG_TUTORIAL_LEVEL
var DEFAULT_OWNED_RUNE_IDS:
	get: return main.DEFAULT_OWNED_RUNE_IDS


var arena_center:
	get: return main.arena_center
	set(value): main.arena_center = value
var arena_radius:
	get: return main.arena_radius
	set(value): main.arena_radius = value
var spinners:
	get: return main.spinners
	set(value): main.spinners = value
var battle_items:
	get: return main.battle_items
	set(value): main.battle_items = value
var battle_obstacles:
	get: return main.battle_obstacles
	set(value): main.battle_obstacles = value
var current_level:
	get: return main.current_level
	set(value): main.current_level = value
var game_state:
	get: return main.game_state
	set(value): main.game_state = value
var turn_owner:
	get: return main.turn_owner
	set(value): main.turn_owner = value
var turn_wait_timer:
	get: return main.turn_wait_timer
	set(value): main.turn_wait_timer = value
var active_turn_spinner:
	get: return main.active_turn_spinner
	set(value): main.active_turn_spinner = value
var enemy_aim_direction:
	get: return main.enemy_aim_direction
	set(value): main.enemy_aim_direction = value
var enemy_aim_power:
	get: return main.enemy_aim_power
	set(value): main.enemy_aim_power = value
var enemy_aim_progress:
	get: return main.enemy_aim_progress
	set(value): main.enemy_aim_progress = value
var is_dragging:
	get: return main.is_dragging
	set(value): main.is_dragging = value
var drag_pos:
	get: return main.drag_pos
	set(value): main.drag_pos = value
var drag_max_length:
	get: return main.drag_max_length
	set(value): main.drag_max_length = value
var rng:
	get: return main.rng
	set(value): main.rng = value
var coins:
	get: return main.coins
	set(value): main.coins = value
var diamonds:
	get: return main.diamonds
	set(value): main.diamonds = value
var selected_spinner_id:
	get: return main.selected_spinner_id
	set(value): main.selected_spinner_id = value
var owned_spinner_ids:
	get: return main.owned_spinner_ids
	set(value): main.owned_spinner_ids = value
var spinner_ad_unlock_progress:
	get: return main.spinner_ad_unlock_progress
	set(value): main.spinner_ad_unlock_progress = value
var claimed_milestone_levels:
	get: return main.claimed_milestone_levels
	set(value): main.claimed_milestone_levels = value
var last_seen_unix_time:
	get: return main.last_seen_unix_time
	set(value): main.last_seen_unix_time = value
var pending_offline_reward:
	get: return main.pending_offline_reward
	set(value): main.pending_offline_reward = value
var supply_reward_state:
	get: return main.supply_reward_state
	set(value): main.supply_reward_state = value
var owned_rune_ids:
	get: return main.owned_rune_ids
	set(value): main.owned_rune_ids = value
var equipped_rune_ids:
	get: return main.equipped_rune_ids
	set(value): main.equipped_rune_ids = value
var upgrade_levels:
	get: return main.upgrade_levels
	set(value): main.upgrade_levels = value
var menu_spinner_angle:
	get: return main.menu_spinner_angle
	set(value): main.menu_spinner_angle = value
var last_eliminated_position:
	get: return main.last_eliminated_position
	set(value): main.last_eliminated_position = value
var pending_result_text:
	get: return main.pending_result_text
	set(value): main.pending_result_text = value
var pending_result_primary_text:
	get: return main.pending_result_primary_text
	set(value): main.pending_result_primary_text = value
var battle_ad_revive_used:
	get: return main.battle_ad_revive_used
	set(value): main.battle_ad_revive_used = value
var battle_loss_reward_granted:
	get: return main.battle_loss_reward_granted
	set(value): main.battle_loss_reward_granted = value
var pending_win_double_reward:
	get: return main.pending_win_double_reward
	set(value): main.pending_win_double_reward = value
var pending_win_double_diamonds:
	get: return main.pending_win_double_diamonds
	set(value): main.pending_win_double_diamonds = value
var pending_win_double_claimed:
	get: return main.pending_win_double_claimed
	set(value): main.pending_win_double_claimed = value
var drag_tutorial_completed:
	get: return main.drag_tutorial_completed
	set(value): main.drag_tutorial_completed = value
var hud_layer:
	get: return main.hud_layer
	set(value): main.hud_layer = value
var screen_shake:
	get: return main.screen_shake
	set(value): main.screen_shake = value
var hud_root:
	get: return main.hud_root
	set(value): main.hud_root = value
var menu_root:
	get: return main.menu_root
	set(value): main.menu_root = value
var battle_root:
	get: return main.battle_root
	set(value): main.battle_root = value
var reward_burst_effect:
	get: return main.reward_burst_effect
	set(value): main.reward_burst_effect = value
var spinner_shop:
	get: return main.spinner_shop
	set(value): main.spinner_shop = value
var rune_panel:
	get: return main.rune_panel
	set(value): main.rune_panel = value
var offline_reward_panel:
	get: return main.offline_reward_panel
	set(value): main.offline_reward_panel = value
var supply_reward_panel:
	get: return main.supply_reward_panel
	set(value): main.supply_reward_panel = value
var draw_font:
	get: return main.draw_font
	set(value): main.draw_font = value
var spinner_defs:
	get: return main.spinner_defs
	set(value): main.spinner_defs = value
var fixed_level_configs:
	get: return main.fixed_level_configs
	set(value): main.fixed_level_configs = value
var cycle_level_configs:
	get: return main.cycle_level_configs
	set(value): main.cycle_level_configs = value
var rune_defs:
	get: return main.rune_defs
	set(value): main.rune_defs = value
var spinner_texture_cache:
	get: return main.spinner_texture_cache
	set(value): main.spinner_texture_cache = value
var collision_audio_cooldowns:
	get: return main.collision_audio_cooldowns
	set(value): main.collision_audio_cooldowns = value
var hard_surface_audio_cooldowns:
	get: return main.hard_surface_audio_cooldowns
	set(value): main.hard_surface_audio_cooldowns = value
var coin_audio_sequence:
	get: return main.coin_audio_sequence
	set(value): main.coin_audio_sequence = value


func add_child(node: Node, force_readable_name: bool = false, internal: Node.InternalMode = Node.INTERNAL_MODE_DISABLED) -> void:
	main.add_child(node, force_readable_name, internal)


func queue_redraw() -> void:
	main.queue_redraw()


func get_tree() -> SceneTree:
	return main.get_tree()


func get_viewport_rect() -> Rect2:
	return main.get_viewport_rect()


func get_canvas_transform() -> Transform2D:
	return main.get_canvas_transform()


func draw_rect(rect: Rect2, color: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	main.draw_rect(rect, color, filled, width, antialiased)


func draw_circle(position: Vector2, radius: float, color: Color, filled: bool = true, width: float = -1.0, antialiased: bool = false) -> void:
	main.draw_circle(position, radius, color, filled, width, antialiased)


func draw_arc(center: Vector2, radius: float, start_angle: float, end_angle: float, point_count: int, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	main.draw_arc(center, radius, start_angle, end_angle, point_count, color, width, antialiased)


func draw_line(from: Vector2, to: Vector2, color: Color, width: float = -1.0, antialiased: bool = false) -> void:
	main.draw_line(from, to, color, width, antialiased)


func draw_texture_rect(texture: Texture2D, rect: Rect2, tile: bool, modulate: Color = Color(1, 1, 1, 1), transpose: bool = false) -> void:
	main.draw_texture_rect(texture, rect, tile, modulate, transpose)


func draw_colored_polygon(points: PackedVector2Array, color: Color, uvs: PackedVector2Array = PackedVector2Array(), texture: Texture2D = null) -> void:
	main.draw_colored_polygon(points, color, uvs, texture)


func draw_string(font: Font, pos: Vector2, text: String, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, font_size: int = 16, modulate: Color = Color(1, 1, 1, 1), justification_flags: int = 3, direction: TextServer.Direction = TextServer.DIRECTION_AUTO, orientation: TextServer.Orientation = TextServer.ORIENTATION_HORIZONTAL) -> void:
	main.draw_string(font, pos, text, alignment, width, font_size, modulate, justification_flags, direction, orientation)


func draw_set_transform(position: Vector2, rotation: float = 0.0, scale: Vector2 = Vector2(1, 1)) -> void:
	main.draw_set_transform(position, rotation, scale)
