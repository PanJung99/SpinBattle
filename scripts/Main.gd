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
const GAME_DATA_CATALOG = preload("res://scripts/game/GameDataCatalog.gd")
const GAME_RULES = preload("res://scripts/game/GameRules.gd")
const ARENA_CONTROLLER = preload("res://scripts/game/ArenaController.gd")
const BATTLE_CONTROLLER = preload("res://scripts/game/BattleController.gd")
const REWARD_CONTROLLER = preload("res://scripts/game/RewardController.gd")
const ECONOMY_CONTROLLER = preload("res://scripts/game/EconomyController.gd")
const INPUT_CONTROLLER = preload("res://scripts/game/InputController.gd")
const RENDER_CONTROLLER = preload("res://scripts/game/RenderController.gd")
const UI_CONTROLLER = preload("res://scripts/game/UiController.gd")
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
const SUPPLY_REWARD_PANEL_SCENE: PackedScene = preload("res://scenes/ui/supply_reward_panel.tscn")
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
const ARENA_GAP_WIDTH_MULTIPLIER := 0.65
const EDGE_POWER_SCREEN_PADDING := 24.0
const EDGE_POWER_MIN_DRAG_LENGTH := 72.0
const PLAYER_AD_REVIVE_HP_RATIO := 0.50
const COIN_TICK_DELAY_MIN := 0.035
const COIN_TICK_DELAY_MAX := 0.095
const COIN_TICK_MAX_COUNT := 12
const PLAYER_TURN_MARKER_COLOR := Color(1.0, 0.86, 0.08, 1.0)
const RUNE_UNLOCK_SAVE_VERSION := 1
const SPINNER_HP_FONT_MIN_SIZE := 10
const SPINNER_HP_FONT_MAX_SIZE := 24
const SPINNER_HP_TEXT_WIDTH_RATIO := 0.84
const SPINNER_HP_TEXT_HEIGHT_RATIO := 0.78
const DRAG_TUTORIAL_LEVEL := 1
const DEFAULT_OWNED_RUNE_IDS: Array[String] = []

var battle_controller = BATTLE_CONTROLLER.new()
var reward_controller = REWARD_CONTROLLER.new()
var economy_controller = ECONOMY_CONTROLLER.new()
var input_controller = INPUT_CONTROLLER.new()
var render_controller = RENDER_CONTROLLER.new()
var ui_controller = UI_CONTROLLER.new()
var arena_controller = ARENA_CONTROLLER.new()

var arena_center := Vector2.ZERO
var arena_radius := 280.0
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
var supply_reward_state: Dictionary = {}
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
var battle_ad_revive_used := false
var battle_loss_reward_granted := false
var pending_win_double_reward := 0
var pending_win_double_diamonds := 0
var pending_win_double_claimed := false
var drag_tutorial_completed := false

var hud_layer: CanvasLayer
var screen_shake: Node
var hud_root: Control
var menu_root: Control
var battle_root: Control
var reward_burst_effect: Control
var spinner_shop: Control
var rune_panel: Control
var offline_reward_panel: Control
var supply_reward_panel: Control
var draw_font: Font = SystemFont.new()
var spinner_defs: Dictionary = {}
var fixed_level_configs: Array = []
var cycle_level_configs: Array = []
var rune_defs: Dictionary = {}
var spinner_texture_cache: Dictionary = {}
var collision_audio_cooldowns: Dictionary = {}
var hard_surface_audio_cooldowns: Dictionary = {}
var coin_audio_sequence := 0


func _ready() -> void:
	rng.randomize()
	_setup_controllers()
	_load_game_data()
	economy_controller._load_save_data()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_setup_window()
	_create_glow_environment()
	_create_camera_effects()
	ui_controller._create_hud()
	_update_layout()
	battle_controller._show_menu()


func _setup_controllers() -> void:
	for controller in [arena_controller, battle_controller, reward_controller, economy_controller, input_controller, render_controller, ui_controller]:
		controller.setup(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		last_seen_unix_time = economy_controller._get_unix_time()
		economy_controller._save_game()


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


func _on_viewport_size_changed() -> void:
	_update_layout()


func _update_layout() -> void:
	var size := get_viewport_rect().size
	arena_center = Vector2(size.x * 0.5, size.y * 0.47)
	arena_radius = min(size.x * 0.39, size.y * 0.27)
	if is_instance_valid(battle_root):
		battle_root.call("configure_arena_layout", arena_center, arena_radius, size)
	if game_state != "menu":
		battle_controller._load_level_arena_settings()
	queue_redraw()


func _load_game_data() -> void:
	spinner_defs = GAME_DATA_CATALOG.load_dictionary(SPINNER_DATA_PATH)
	rune_defs = GAME_DATA_CATALOG.load_dictionary(RUNE_DATA_PATH)
	var level_sections: Dictionary = GAME_DATA_CATALOG.load_level_sections(LEVEL_DATA_PATH)
	fixed_level_configs = level_sections.get("fixed", []) as Array
	cycle_level_configs = level_sections.get("cycle", []) as Array




func _physics_process(delta: float) -> void:
	battle_controller._physics_process(delta)


func _input(event: InputEvent) -> void:
	input_controller._input(event)


func _draw() -> void:
	render_controller._draw()
