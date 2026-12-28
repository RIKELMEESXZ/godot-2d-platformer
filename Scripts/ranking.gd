extends Control

const GOLD_COLOR := Color("#fbbf24")
const SILVER_COLOR := Color("#7dd3fc")
const BRONZE_COLOR := Color("#fb923c")
const SELF_COLOR := Color("#3ddc84")
const NORMAL_COLOR := Color("#e2e8f0")
const MUTED_COLOR := Color("#94a3b8")

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var status_label: Label = $UI/Margin/Panel/Content/StatusLabel
@onready var rows_container: VBoxContainer = $UI/Margin/Panel/Content/ListFrame/Scroll/Rows
@onready var self_summary_label: Label = $UI/Margin/Panel/Content/Footer/SelfSummaryLabel
@onready var refresh_btn: Button = $UI/Margin/Panel/Content/Footer/Actions/RefreshBtn
@onready var back_btn: Button = $UI/Margin/Panel/Content/Footer/Actions/BackBtn


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()

	var rc := OnlineRanking.ensure(get_tree())
	if rc:
		if not rc.ranking_loaded.is_connected(_on_ranking_loaded):
			rc.ranking_loaded.connect(_on_ranking_loaded)

	if back_btn:
		back_btn.grab_focus()
	request_refresh()


func _exit_tree() -> void:
	var rc := OnlineRanking.current
	if rc and rc.ranking_loaded.is_connected(_on_ranking_loaded):
		rc.ranking_loaded.disconnect(_on_ranking_loaded)


func _process(delta: float) -> void:
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 10.0 * delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func request_refresh() -> void:
	_clear_rows()
	if status_label:
		status_label.visible = true
		status_label.add_theme_color_override("font_color", SILVER_COLOR)
		status_label.text = "CARREGANDO CLASSIFICAÇÃO..."
	if refresh_btn:
		refresh_btn.disabled = true

	var pm := GameProgress.ensure(get_tree())
	var pid := pm.player_id if pm else ""
	_update_local_self_summary(pm, {})

	var rc := OnlineRanking.ensure(get_tree())
	if rc:
		rc.fetch_ranking(pid, 100)


func _on_ranking_loaded(ok: bool, entries: Array, player_entry: Dictionary, error_msg: String) -> void:
	if refresh_btn:
		refresh_btn.disabled = false
	_clear_rows()

	var pm := GameProgress.ensure(get_tree())
	_update_local_self_summary(pm, player_entry)

	if not ok:
		if status_label:
			status_label.visible = true
			status_label.add_theme_color_override("font_color", Color("#fb7185"))
			status_label.text = error_msg if not error_msg.is_empty() else "SERVIÇO DE RANKING INDISPONÍVEL."
		return

	if entries.is_empty():
		if status_label:
			status_label.visible = true
			status_label.add_theme_color_override("font_color", MUTED_COLOR)
			status_label.text = "NENHUM RESULTADO REGISTRADO AINDA. SEJA O PRIMEIRO!"
		return

	if status_label:
		status_label.visible = false

	var local_pid := pm.player_id if pm else ""
	var max_rows := mini(entries.size(), 100)
	for i in range(max_rows):
		var item = entries[i]
		if typeof(item) == TYPE_DICTIONARY:
			_add_ranking_row(item, local_pid)


func _add_ranking_row(entry: Dictionary, local_pid: String) -> void:
	var rank_num := int(entry.get("rank", 0))
	var nick := str(entry.get("nickname", "---"))
	var time_ms := int(entry.get("completion_time_ms", 0))
	var date_str := _format_date(str(entry.get("completed_at", "")))
	var is_self := not local_pid.is_empty() and str(entry.get("player_id", "")) == local_pid

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	style.set_border_width_all(1)

	var text_col := NORMAL_COLOR
	if rank_num == 1:
		style.bg_color = Color(0.20, 0.15, 0.04, 0.88)
		style.border_color = GOLD_COLOR
		text_col = GOLD_COLOR
	elif rank_num == 2:
		style.bg_color = Color(0.08, 0.16, 0.25, 0.85)
		style.border_color = SILVER_COLOR
		text_col = SILVER_COLOR
	elif rank_num == 3:
		style.bg_color = Color(0.18, 0.10, 0.05, 0.85)
		style.border_color = BRONZE_COLOR
		text_col = BRONZE_COLOR
	elif is_self:
		style.bg_color = Color(0.05, 0.18, 0.13, 0.88)
		style.border_color = SELF_COLOR
		text_col = SELF_COLOR
	else:
		style.bg_color = Color(0.05, 0.08, 0.15, 0.72)
		style.border_color = Color(0.20, 0.28, 0.44, 0.65)

	if is_self and rank_num <= 3:
		style.border_color = SELF_COLOR

	panel.add_theme_stylebox_override("panel", style)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	panel.add_child(hbox)

	var pos_lbl := Label.new()
	pos_lbl.custom_minimum_size = Vector2(46, 0)
	pos_lbl.text = "#%d" % rank_num
	pos_lbl.add_theme_color_override("font_color", text_col)
	hbox.add_child(pos_lbl)

	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.text = ("%s (VOCÊ)" % nick) if is_self else nick
	name_lbl.add_theme_color_override("font_color", SELF_COLOR if is_self else text_col)
	hbox.add_child(name_lbl)

	var time_lbl := Label.new()
	time_lbl.custom_minimum_size = Vector2(88, 0)
	time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_lbl.text = GameProgress.format_time_ms(time_ms)
	time_lbl.add_theme_color_override("font_color", text_col)
	hbox.add_child(time_lbl)

	var date_lbl := Label.new()
	date_lbl.custom_minimum_size = Vector2(78, 0)
	date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	date_lbl.text = date_str
	date_lbl.add_theme_color_override("font_color", MUTED_COLOR)
	hbox.add_child(date_lbl)

	rows_container.add_child(panel)


func _update_local_self_summary(pm: GameProgress, player_entry: Dictionary) -> void:
	if self_summary_label == null:
		return
	if not player_entry.is_empty() and int(player_entry.get("rank", 0)) > 0:
		var r := int(player_entry["rank"])
		var t := GameProgress.format_time_ms(int(player_entry.get("completion_time_ms", 0)))
		self_summary_label.text = "SUA POSIÇÃO: %dº LUGAR  |  RECORDE: %s" % [r, t]
		self_summary_label.add_theme_color_override("font_color", SELF_COLOR)
	elif pm and pm.personal_best_ms > 0:
		var t := GameProgress.format_time_ms(pm.personal_best_ms)
		if pm.last_known_rank > 0:
			self_summary_label.text = "SUA POSIÇÃO: %dº LUGAR  |  RECORDE: %s" % [pm.last_known_rank, t]
			self_summary_label.add_theme_color_override("font_color", SELF_COLOR)
		else:
			self_summary_label.text = "SEU MELHOR TEMPO LOCAL: %s" % t
			self_summary_label.add_theme_color_override("font_color", SILVER_COLOR)
	else:
		self_summary_label.text = "CONCLUA AS 3 FASES PARA ENTRAR NO RANKING"
		self_summary_label.add_theme_color_override("font_color", MUTED_COLOR)


func _format_date(iso_str: String) -> String:
	if iso_str.length() >= 10:
		var ymd := iso_str.substr(0, 10).split("-")
		if ymd.size() == 3:
			return "%s/%s/%s" % [ymd[2], ymd[1], ymd[0].substr(2, 2)]
	return "--/--/--"


func _clear_rows() -> void:
	if rows_container == null:
		return
	for c in rows_container.get_children():
		c.queue_free()


func _on_refresh_btn_pressed() -> void:
	request_refresh()


func _on_back_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
