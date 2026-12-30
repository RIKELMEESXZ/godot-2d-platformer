class_name PowerupHUD
extends CanvasLayer

const UI_THEME: Theme = preload("res://pastas/ui/underground_theme.tres")

var _form_label: Label = null
var _buff_label: Label = null
var _combo_label: Label = null
var _panel: PanelContainer = null


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_refresh()


func _build_ui() -> void:
	var root := Control.new()
	root.name = "PowerupHUDRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI_THEME
	add_child(root)

	_panel = PanelContainer.new()
	_panel.name = "PowerupStrip"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = Vector2(8.0, 74.0)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.03, 0.06, 0.13, 0.82)
	st.border_color = Color("#38bdf8")
	st.set_border_width_all(1)
	st.content_margin_left = 6.0
	st.content_margin_right = 6.0
	st.content_margin_top = 2.0
	st.content_margin_bottom = 2.0
	_panel.add_theme_stylebox_override("panel", st)
	root.add_child(_panel)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	_panel.add_child(hbox)

	_form_label = Label.new()
	_form_label.name = "HeroFormLabel"
	_form_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_form_label.add_theme_font_size_override("font_size", 8)
	hbox.add_child(_form_label)

	_buff_label = Label.new()
	_buff_label.name = "ActiveBuffLabel"
	_buff_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_label.add_theme_font_size_override("font_size", 8)
	_buff_label.add_theme_color_override("font_color", Color("#fbbf24"))
	hbox.add_child(_buff_label)

	_combo_label = Label.new()
	_combo_label.name = "ComboLabel"
	_combo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_label.add_theme_font_size_override("font_size", 8)
	_combo_label.add_theme_color_override("font_color", Color("#3ddc84"))
	hbox.add_child(_combo_label)


func _process(_delta: float) -> void:
	_refresh()


func _refresh() -> void:
	if _panel != null:
		var has_kyra_hud := get_parent() != null and get_parent().get_node_or_null("KyraHUD") != null and GameSettings.is_kyra_enabled()
		_panel.position = Vector2(8.0, 74.0 if has_kyra_hud else 36.0)
	var pwm := PowerupManager.current
	if pwm == null or _form_label == null:
		return
	var fname: String = PowerupCatalog.get_form_name(pwm.hero_form_tier)
	var fcol: Color = PowerupCatalog.get_form_color(pwm.hero_form_tier)
	var prog := ProgressionManager.current
	var lv_prefix := ("NV.%d %s | " % [prog.hero_level, GameSettings.get_difficulty_label().substr(0, 4)]) if prog != null else ""
	if pwm.hero_form_tier == PowerupCatalog.HERO_FORM_NORMAL:
		_form_label.text = "%sFORMA: NORMAL (%d/25M)" % [lv_prefix, mini(pwm.hero_evo_coins, 25)]
	elif pwm.hero_form_tier == PowerupCatalog.HERO_FORM_AMPLIFIED:
		_form_label.text = "%sFORMA: AMPLIADA (%d/50M)" % [lv_prefix, mini(pwm.hero_evo_coins, 50)]
	else:
		_form_label.text = "%sFORMA: ESPIRITUAL" % lv_prefix
	_form_label.add_theme_color_override("font_color", fcol)

	var buff_txt: String = pwm.get_hud_buff_summary()
	if _buff_label:
		_buff_label.visible = not buff_txt.is_empty()
		_buff_label.text = "| %s" % buff_txt

	if _combo_label:
		_combo_label.visible = pwm.coin_combo_count >= 2
		_combo_label.text = "| COMBO %dX" % pwm.coin_combo_count
