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
]
@onready var region_icon: TextureRect = $Root/Margin/TopBar/LeftPanel/LeftContent/RegionIcon
@onready var region_label: Label = $Root/Margin/TopBar/LeftPanel/LeftContent/RegionLabel
@onready var enemy_label: Label = $Root/Margin/TopBar/RightPanel/RightContent/EnemyLabel
@onready var time_label: Label = $Root/Margin/TopBar/RightPanel/RightContent/TimeLabel
@onready var divider_1: ColorRect = $Root/Margin/TopBar/LeftPanel/LeftContent/Divider1
@onready var divider_2: ColorRect = $Root/Margin/TopBar/RightPanel/RightContent/Divider2

var elapsed_time: float = 0.0
var total_enemies: int = 0
var displayed_lives: int = 3
var current_region_theme: String = "blue"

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

	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.lives_changed.connect(_on_lives_changed)
		_update_lives_display(pm.lives)
		if not pm.is_journey_completed():
			pm.resume_journey_timer()
	else:
		_update_lives_display(3)

	call_deferred("_init_stage_refs")


func _init_stage_refs() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0] as Node2D

	total_enemies = get_tree().get_nodes_in_group("enemy").size()
	if theme_mode == "auto":
		var is_crimson := is_instance_valid(_player) and _player.global_position.y > REGION_SPLIT_Y
		_apply_theme("crimson" if is_crimson else "blue")
	else:
		_apply_theme(theme_mode)
	_update_indicators()


func _process(delta: float) -> void:
	elapsed_time += delta
	_update_indicators()


func _make_icon_atlas(index: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = HUD_ICONS_TEX
	atlas.region = Rect2(index * 12, 0, 12, 12)
	return atlas


func _on_lives_changed(new_lives: int) -> void:
	_update_lives_display(new_lives)


func _update_lives_display(count: int) -> void:
	displayed_lives = clampi(count, 0, hearts.size())
	for i in range(hearts.size()):
		if is_instance_valid(hearts[i]):
			hearts[i].texture = _heart_full_atlas if i < displayed_lives else _heart_empty_atlas


func _update_indicators() -> void:
	var pm := GameProgress.current
	if pm and pm.lives != displayed_lives:
		_update_lives_display(pm.lives)

	if is_instance_valid(_player):
		if theme_mode == "auto":
			var target_theme := "crimson" if _player.global_position.y > REGION_SPLIT_Y else "blue"
			if target_theme != current_region_theme:
				_apply_theme(target_theme)
	else:
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			_player = players[0] as Node2D

	var remaining := get_tree().get_nodes_in_group("enemy").size()
	if remaining > total_enemies:
		total_enemies = remaining
	var defeated := maxi(0, total_enemies - remaining)
	enemy_label.text = "%d/%d" % [defeated, total_enemies]

	var pm_t := GameProgress.current
	if pm_t:
		time_label.text = GameProgress.format_time_ms(pm_t.get_journey_time_ms())
	else:
		var total_sec := int(elapsed_time)
		var mins := total_sec / 60
		var secs := total_sec % 60
		time_label.text = "%02d:%02d.000" % [mins, secs]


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
	elif tkey == "crimson":
		_panel_style.bg_color = CRIMSON_BG
		_panel_style.border_color = CRIMSON_BORDER
		region_icon.texture = _crimson_crystal_atlas
		region_label.text = region_title if not region_title.is_empty() else ("%s - GRUTA CARMESIM" % stage_name)
		region_label.add_theme_color_override("font_color", CRIMSON_ACCENT)
		divider_1.color = Color(CRIMSON_BORDER, 0.7)
		divider_2.color = Color(CRIMSON_BORDER, 0.7)
	else:
		_panel_style.bg_color = BLUE_BG
		_panel_style.border_color = BLUE_BORDER
		region_icon.texture = _blue_crystal_atlas
		region_label.text = region_title if not region_title.is_empty() else ("%s - CAVERNA AZUL" % stage_name)
		region_label.add_theme_color_override("font_color", BLUE_ACCENT)
		divider_1.color = Color(BLUE_BORDER, 0.7)
		divider_2.color = Color(BLUE_BORDER, 0.7)
