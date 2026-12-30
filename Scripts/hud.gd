extends CanvasLayer

const HUD_ICONS_TEX: Texture2D = preload("res://pastas/hud/hud_icons.png")

const BLUE_BORDER := Color("#425b88")
const BLUE_ACCENT := Color("#7dd3fc")
const BLUE_BG := Color(0.035, 0.065, 0.125, 0.82)

const CRIMSON_BORDER := Color("#ae2f45")
const CRIMSON_ACCENT := Color("#fda4af")
const CRIMSON_BG := Color(0.095, 0.045, 0.075, 0.82)

const DEPTHS_BORDER := Color("#7e3af2")
const DEPTHS_ACCENT := Color("#d8b4fe")
const DEPTHS_BG := Color(0.055, 0.032, 0.105, 0.84)

const REGION_SPLIT_Y: float = 550.0

@export var stage_name: String = "FASE 1"
@export_enum("auto", "blue", "crimson", "depths") var theme_mode: String = "blue"
@export var region_title: String = "FASE 1 - CAVERNA AZUL"

@onready var left_panel: PanelContainer = $Root/Margin/TopBar/LeftPanel
@onready var right_panel: PanelContainer = $Root/Margin/TopBar/RightPanel
@onready var hearts: Array[TextureRect] = [
	$Root/Margin/TopBar/LeftPanel/LeftContent/HeartsBox/Heart1,
	$Root/Margin/TopBar/LeftPanel/LeftContent/HeartsBox/Heart2,
	$Root/Margin/TopBar/LeftPanel/LeftContent/HeartsBox/Heart3,
	$Root/Margin/TopBar/LeftPanel/LeftContent/HeartsBox/Heart4,
	$Root/Margin/TopBar/LeftPanel/LeftContent/HeartsBox/Heart5,
]
@onready var region_icon: TextureRect = $Root/Margin/TopBar/LeftPanel/LeftContent/RegionIcon
@onready var region_label: Label = $Root/Margin/TopBar/LeftPanel/LeftContent/RegionLabel
@onready var crystal_label: Label = $Root/Margin/TopBar/RightPanel/RightContent/CrystalLabel
@onready var enemy_label: Label = $Root/Margin/TopBar/RightPanel/RightContent/EnemyLabel
@onready var time_label: Label = $Root/Margin/TopBar/RightPanel/RightContent/TimeLabel
@onready var divider_1: ColorRect = $Root/Margin/TopBar/LeftPanel/LeftContent/Divider1
@onready var divider_2: ColorRect = $Root/Margin/TopBar/RightPanel/RightContent/Divider2
@onready var divider_3: ColorRect = $Root/Margin/TopBar/RightPanel/RightContent/Divider3

var elapsed_time: float = 0.0
var total_enemies: int = 0
var total_crystals: int = 0
var displayed_lives: int = GameProgress.MAX_LIVES
var current_region_theme: String = "blue"

var _stage_id: String = "stage_1"
var _crystal_pulse_timer: float = 0.0
var _group_poll_timer: float = 0.0
var _last_enemy_text: String = ""
var _last_crystal_text: String = ""
var _last_crystal_color_state: int = -1
var _last_time_text: String = ""
var _dash_bar_bg: ColorRect = null
var _dash_bar_fill: ColorRect = null
var _coin_label: Label = null
var _last_coin_count: int = -1
var _last_wallet_count: int = -1

var _player: Node2D = null
var _heart_full_atlas: AtlasTexture
var _heart_empty_atlas: AtlasTexture
var _blue_crystal_atlas: AtlasTexture
var _crimson_crystal_atlas: AtlasTexture
var _depths_crystal_atlas: AtlasTexture
var _panel_style: StyleBoxFlat


func _ready() -> void:
	_heart_full_atlas = _make_icon_atlas(0)
	_blue_crystal_atlas = _make_icon_atlas(1)
	_crimson_crystal_atlas = _make_icon_atlas(2)
	_heart_empty_atlas = _make_icon_atlas(5)
	_depths_crystal_atlas = _make_icon_atlas(6)

	_panel_style = StyleBoxFlat.new()
	_panel_style.bg_color = BLUE_BG
	_panel_style.border_color = BLUE_BORDER
	_panel_style.set_border_width_all(1)
	_panel_style.content_margin_left = 5.0
	_panel_style.content_margin_right = 6.0
	_panel_style.content_margin_top = 3.0
	_panel_style.content_margin_bottom = 3.0

	left_panel.add_theme_stylebox_override("panel", _panel_style)
	right_panel.add_theme_stylebox_override("panel", _panel_style)
	_create_dash_indicator()

	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.lives_changed.connect(_on_lives_changed)
		pm.crystals_changed.connect(_on_crystals_changed)
		if not pm.coins_changed.is_connected(_on_coins_changed):
			pm.coins_changed.connect(_on_coins_changed)
		if not pm.wallet_changed.is_connected(_on_wallet_changed):
			pm.wallet_changed.connect(_on_wallet_changed)
		_update_lives_display(pm.lives)
		_on_coins_changed(pm.coins)
		var st := PortalTransition.current
		var in_transition := st != null and st.is_transitioning
		if not in_transition and not pm.is_journey_completed():
			pm.resume_journey_timer()
	else:
		_update_lives_display(GameProgress.MAX_LIVES)

	call_deferred("_init_stage_refs")


func _init_stage_refs() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0] as Node2D

	var pm := GameProgress.ensure(get_tree())
	var parent_scene := get_parent()
	var scene_path := parent_scene.scene_file_path if parent_scene else ""
	if pm != null:
		var detected := pm.get_stage_id_for_scene(scene_path)
		if not detected.is_empty():
			_stage_id = detected

	total_enemies = get_tree().get_nodes_in_group("enemy").size()
	var remaining_crystals := get_tree().get_nodes_in_group("crystal").size()
	var already_collected := pm.get_stage_collected_crystals(_stage_id) if pm != null else 0
	total_crystals = remaining_crystals + already_collected

	if theme_mode == "auto":
		var is_crimson := is_instance_valid(_player) and _player.global_position.y > REGION_SPLIT_Y
		_apply_theme("crimson" if is_crimson else "blue")
	else:
		_apply_theme(theme_mode)
	_update_indicators(true)


func _process(delta: float) -> void:
	elapsed_time += delta
	var force_counts := false
	if _crystal_pulse_timer > 0.0:
		_crystal_pulse_timer = maxf(0.0, _crystal_pulse_timer - delta)
		if _crystal_pulse_timer == 0.0:
			force_counts = true
	_group_poll_timer -= delta
	if _group_poll_timer <= 0.0:
		_group_poll_timer = 0.10
		force_counts = true
	_update_indicators(force_counts)


func _make_icon_atlas(index: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = HUD_ICONS_TEX
	atlas.region = Rect2(index * 12, 0, 12, 12)
	return atlas


func _on_lives_changed(new_lives: int) -> void:
	_update_lives_display(new_lives)


func _on_crystals_changed(_total: int) -> void:
	_crystal_pulse_timer = 0.35
	_update_indicators(true)


func _on_coins_changed(total_coins: int) -> void:
	var pm := GameProgress.current
	var w := pm.coin_wallet if pm else 0
	if is_instance_valid(_coin_label) and (total_coins != _last_coin_count or w != _last_wallet_count):
		_last_coin_count = total_coins
		_last_wallet_count = w
		_coin_label.text = "MOEDAS: %d | CART: %d" % [total_coins, w]


func _on_wallet_changed(_new_wallet: int) -> void:
	var pm := GameProgress.current
	_on_coins_changed(pm.coins if pm else 0)


func _update_lives_display(count: int) -> void:
	displayed_lives = clampi(count, 0, hearts.size())
	for i in range(hearts.size()):
		if is_instance_valid(hearts[i]):
			hearts[i].texture = _heart_full_atlas if i < displayed_lives else _heart_empty_atlas


func _update_indicators(refresh_groups: bool = true) -> void:
	var pm := GameProgress.current
	if pm and pm.lives != displayed_lives:
		_update_lives_display(pm.lives)

	if is_instance_valid(_player):
		if theme_mode == "auto":
			var target_theme := "crimson" if _player.global_position.y > REGION_SPLIT_Y else "blue"
			if target_theme != current_region_theme:
				_apply_theme(target_theme)
	elif refresh_groups:
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Node2D

	# O(1) zero-allocation C++ count -> atualizacao instantanea sem polling de array
	var remaining := get_tree().get_node_count_in_group("enemy")
	if remaining > total_enemies:
		total_enemies = remaining
	var defeated := maxi(0, total_enemies - remaining)
	var next_enemy_text := "%d/%d" % [defeated, total_enemies]
	if next_enemy_text != _last_enemy_text:
		_last_enemy_text = next_enemy_text
		enemy_label.text = next_enemy_text

	if refresh_groups:
		if is_instance_valid(crystal_label):
			var collected_stage := pm.get_stage_collected_crystals(_stage_id) if pm != null else 0
			if total_crystals == 0:
				var rem_crystals := get_tree().get_node_count_in_group("crystal")
				total_crystals = collected_stage + rem_crystals
			var next_crystal_text := "%d/%d" % [collected_stage, total_crystals]
			if next_crystal_text != _last_crystal_text:
				_last_crystal_text = next_crystal_text
				crystal_label.text = next_crystal_text
			var color_state := 2 if _crystal_pulse_timer > 0.0 else (1 if (total_crystals > 0 and collected_stage >= total_crystals) else 0)
			if color_state != _last_crystal_color_state:
				_last_crystal_color_state = color_state
				if color_state == 2:
					crystal_label.add_theme_color_override("font_color", Color("#7dd3fc"))
				elif color_state == 1:
					crystal_label.add_theme_color_override("font_color", Color("#3ddc84"))
				else:
					crystal_label.add_theme_color_override("font_color", Color(0.97, 0.98, 1.0, 1.0))

	var pm_t := GameProgress.current
	var next_time_text := ""
	if pm_t:
		next_time_text = GameProgress.format_time_ms(pm_t.get_journey_time_ms())
	else:
		var total_sec := int(elapsed_time)
		var mins := total_sec / 60
		var secs := total_sec % 60
		next_time_text = "%02d:%02d.000" % [mins, secs]
	if next_time_text != _last_time_text:
		_last_time_text = next_time_text
		time_label.text = next_time_text

	_update_dash_indicator()


func _create_dash_indicator() -> void:
	var root_ctrl := get_node_or_null("Root") as Control
	if root_ctrl == null:
		return
	_dash_bar_bg = ColorRect.new()
	_dash_bar_bg.name = "DashEnergyBar"
	_dash_bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dash_bar_bg.position = Vector2(8.0, 27.0)
	_dash_bar_bg.size = Vector2(68.0, 3.0)
	_dash_bar_bg.color = Color(0.06, 0.10, 0.18, 0.85)
	root_ctrl.add_child(_dash_bar_bg)

	_dash_bar_fill = ColorRect.new()
	_dash_bar_fill.name = "Fill"
	_dash_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dash_bar_fill.position = Vector2(1.0, 1.0)
	_dash_bar_fill.size = Vector2(66.0, 1.0)
	_dash_bar_fill.color = Color("#38bdf8")
	_dash_bar_bg.add_child(_dash_bar_fill)

	var coin_pill := PanelContainer.new()
	coin_pill.name = "CoinPill"
	coin_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_pill.position = Vector2(80.0, 23.0)
	var cst := StyleBoxFlat.new()
	cst.bg_color = Color(0.03, 0.06, 0.12, 0.78)
	cst.border_color = Color(0.98, 0.75, 0.14, 0.55)
	cst.set_border_width_all(1)
	cst.content_margin_left = 4.0
	cst.content_margin_right = 5.0
	cst.content_margin_top = 1.0
	cst.content_margin_bottom = 1.0
	coin_pill.add_theme_stylebox_override("panel", cst)
	root_ctrl.add_child(coin_pill)

	_coin_label = Label.new()
	_coin_label.name = "CoinLabel"
	_coin_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin_label.add_theme_color_override("font_color", Color("#fbbf24"))
	_coin_label.add_theme_font_size_override("font_size", 10)
	_coin_label.text = "MOEDAS: 0 | CART: 0"
	coin_pill.add_child(_coin_label)


func _update_dash_indicator() -> void:
	if not is_instance_valid(_dash_bar_fill) or not is_instance_valid(_player):
		return
	if not _player.has_method("get_dash_cooldown_ratio"):
		return
	var ratio: float = float(_player.call("get_dash_cooldown_ratio"))
	var overcharged: bool = bool(_player.call("has_crystal_overcharge"))
	var strike_ready: bool = bool(_player.call("is_overcharge_strike_ready"))
	_dash_bar_fill.size.x = roundf(66.0 * ratio)
	if strike_ready:
		_dash_bar_fill.color = Color("#fbbf24")
	elif ratio >= 1.0:
		_dash_bar_fill.color = Color("#3ddc84") if overcharged else Color("#38bdf8")
	else:
		_dash_bar_fill.color = Color(0.35, 0.55, 0.78, 0.85)


func _apply_theme(tkey: String) -> void:
	current_region_theme = tkey
	if tkey == "depths":
		_panel_style.bg_color = DEPTHS_BG
		_panel_style.border_color = DEPTHS_BORDER
		region_icon.texture = _depths_crystal_atlas
		region_label.text = region_title if not region_title.is_empty() else ("%s - PROFUNDEZAS SUBTERRÂNEAS" % stage_name)
		region_label.add_theme_color_override("font_color", DEPTHS_ACCENT)
		divider_1.color = Color(DEPTHS_BORDER, 0.75)
		divider_2.color = Color(DEPTHS_BORDER, 0.75)
		if is_instance_valid(divider_3):
			divider_3.color = Color(DEPTHS_BORDER, 0.75)
	elif tkey == "crimson":
		_panel_style.bg_color = CRIMSON_BG
		_panel_style.border_color = CRIMSON_BORDER
		region_icon.texture = _crimson_crystal_atlas
		region_label.text = region_title if not region_title.is_empty() else ("%s - GRUTA CARMESIM" % stage_name)
		region_label.add_theme_color_override("font_color", CRIMSON_ACCENT)
		divider_1.color = Color(CRIMSON_BORDER, 0.7)
		divider_2.color = Color(CRIMSON_BORDER, 0.7)
		if is_instance_valid(divider_3):
			divider_3.color = Color(CRIMSON_BORDER, 0.7)
	else:
		_panel_style.bg_color = BLUE_BG
		_panel_style.border_color = BLUE_BORDER
		region_icon.texture = _blue_crystal_atlas
		region_label.text = region_title if not region_title.is_empty() else ("%s - CAVERNA AZUL" % stage_name)
		region_label.add_theme_color_override("font_color", BLUE_ACCENT)
		divider_1.color = Color(BLUE_BORDER, 0.7)
		divider_2.color = Color(BLUE_BORDER, 0.7)
		if is_instance_valid(divider_3):
			divider_3.color = Color(BLUE_BORDER, 0.7)
