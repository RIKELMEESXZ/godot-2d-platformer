extends CanvasLayer

@onready var root_control: Control = $Root
@onready var panel: PanelContainer = $Root/TopCenter/BossPanel
@onready var name_label: Label = $Root/TopCenter/BossPanel/Content/Header/BossNameLabel
@onready var phase_label: Label = $Root/TopCenter/BossPanel/Content/Header/PhaseLabel
@onready var bar_frame: Control = $Root/TopCenter/BossPanel/Content/BarFrame
@onready var lag_bar: ColorRect = $Root/TopCenter/BossPanel/Content/BarFrame/LagBar
@onready var fill_bar: ColorRect = $Root/TopCenter/BossPanel/Content/BarFrame/FillBar
@onready var banner_label: Label = $Root/BannerLabel

var max_hp: int = 9
var current_hp: int = 9
var displayed_ratio: float = 1.0
var lag_ratio: float = 1.0
var _boss_name: String = "SENHOR DO SANTUÁRIO"
var is_boss_plus: bool = false
var mascot_regen_active: bool = false

var _banner_timer: float = 0.0
var _flash_timer: float = 0.0


func _ready() -> void:
	if banner_label:
		banner_label.modulate.a = 0.0


func bind_boss(boss: Node) -> void:
	if boss == null:
		return
	max_hp = maxi(1, int(boss.max_health))
	current_hp = clampi(int(boss.health), 0, max_hp)
	displayed_ratio = float(current_hp) / float(max_hp)
	lag_ratio = displayed_ratio

	_boss_name = "SENHOR DO SANTUÁRIO"
	if "boss_display_name" in boss and not str(boss.boss_display_name).is_empty():
		_boss_name = str(boss.boss_display_name)
	elif "BOSS_NAME" in boss and not str(boss.BOSS_NAME).is_empty():
		_boss_name = str(boss.BOSS_NAME)

	if name_label:
		name_label.text = _boss_name
	if phase_label:
		phase_label.text = boss.get_phase_title(boss.current_phase)
	_apply_phase_colors(boss.current_phase)
	_refresh_bars()

	if boss.has_signal("health_updated") and not boss.health_updated.is_connected(_on_boss_health_updated):
		boss.health_updated.connect(_on_boss_health_updated)
	elif boss.has_signal("health_changed") and not boss.health_changed.is_connected(_on_boss_health_updated):
		boss.health_changed.connect(_on_boss_health_updated)
	if boss.has_signal("phase_changed") and not boss.phase_changed.is_connected(_on_boss_phase_changed):
		boss.phase_changed.connect(_on_boss_phase_changed)
	if boss.has_signal("boss_defeated") and not boss.boss_defeated.is_connected(_on_boss_defeated):
		boss.boss_defeated.connect(_on_boss_defeated)

	show_banner("%s DESPERTOU!" % _boss_name, Color("#d8b4fe"), 1.6)


func _process(delta: float) -> void:
	if lag_ratio > displayed_ratio:
		lag_ratio = move_toward(lag_ratio, displayed_ratio, 0.55 * delta)
		_refresh_bars()
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if fill_bar:
			fill_bar.color = Color("#fff1f2") if _flash_timer > 0.06 else _phase_bar_color()
	if _banner_timer > 0.0:
		_banner_timer = maxf(0.0, _banner_timer - delta)
		if banner_label:
			banner_label.modulate.a = clampf(_banner_timer * 2.2, 0.0, 1.0)


func show_banner(msg: String, col: Color = Color("#d8b4fe"), duration: float = 1.6) -> void:
	if banner_label == null:
		return
	banner_label.text = msg
	banner_label.add_theme_color_override("font_color", col)
	banner_label.modulate.a = 1.0
	_banner_timer = duration


func set_boss_plus_badge(enabled: bool, with_mascot_regen: bool = false) -> void:
	is_boss_plus = enabled
	mascot_regen_active = enabled and with_mascot_regen
	if name_label:
		if is_boss_plus:
			name_label.text = ("%s [CHEFE+ REGEN]" % _boss_name) if mascot_regen_active else ("%s [CHEFE+]" % _boss_name)
		else:
			name_label.text = _boss_name
	if is_boss_plus:
		var msg := "CHEFE+ ATIVO (2X HP | REGEN COM MASCOTE)" if mascot_regen_active else "CHEFE+ ATIVO (2X HP)"
		show_banner(msg, Color("#fbbf24"), 2.1)


func set_fractional_hp(exact_hp: float, maximum: int) -> void:
	max_hp = maxi(1, maximum)
	displayed_ratio = clampf(exact_hp / float(max_hp), 0.0, 1.0)
	if displayed_ratio > lag_ratio:
		lag_ratio = displayed_ratio
	_refresh_bars()


func _on_boss_health_updated(cur: int, maximum: int) -> void:
	var took_dmg := cur < current_hp
	max_hp = maxi(1, maximum)
	current_hp = clampi(cur, 0, max_hp)
	displayed_ratio = float(current_hp) / float(max_hp)
	if took_dmg:
		_flash_timer = 0.12
	_refresh_bars()


func _on_boss_phase_changed(new_phase: int, phase_title: String) -> void:
	if phase_label:
		phase_label.text = phase_title
	_apply_phase_colors(new_phase)
	if new_phase == 2:
		show_banner("FASE 2 — IRA!", Color("#fb7185"), 1.8)
	elif new_phase == 3:
		show_banner("FASE 3 — DESESPERO!", Color("#7dd3fc"), 1.9)


func _on_boss_defeated() -> void:
	displayed_ratio = 0.0
	_refresh_bars()
	if phase_label:
		phase_label.text = "DERROTADO"
		phase_label.add_theme_color_override("font_color", Color("#3ddc84"))
	show_banner("%s DERROTADO!" % _boss_name, Color("#3ddc84"), 2.4)


func _phase_bar_color() -> Color:
	if phase_label and phase_label.text.find("3/3") != -1:
		return Color("#a855f7")
	if phase_label and phase_label.text.find("2/3") != -1:
		return Color("#f43f5e")
	return Color("#dc2626")


func _apply_phase_colors(phase_num: int) -> void:
	if phase_label:
		if phase_num == 1:
			phase_label.add_theme_color_override("font_color", Color("#7dd3fc"))
		elif phase_num == 2:
			phase_label.add_theme_color_override("font_color", Color("#fb7185"))
		else:
			phase_label.add_theme_color_override("font_color", Color("#d8b4fe"))
	if fill_bar:
		fill_bar.color = _phase_bar_color()


func _refresh_bars() -> void:
	if bar_frame == null or fill_bar == null or lag_bar == null:
		return
	var full_w := maxf(1.0, bar_frame.size.x - 2.0)
	if full_w <= 2.0:
		full_w = 274.0
	fill_bar.size.x = full_w * displayed_ratio
	lag_bar.size.x = full_w * maxf(displayed_ratio, lag_ratio)
