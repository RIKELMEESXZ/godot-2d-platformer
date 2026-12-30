extends Control

const GOLD_COLOR := Color("#fbbf24")
const SILVER_COLOR := Color("#7dd3fc")
const BRONZE_COLOR := Color("#fb923c")
const SELF_COLOR := Color("#3ddc84")
const NORMAL_COLOR := Color("#e2e8f0")
const MUTED_COLOR := Color("#94a3b8")
const STAGE1_COLOR := Color("#7dd3fc")
const STAGE2_COLOR := Color("#fda4af")
const STAGE3_COLOR := Color("#d8b4fe")

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var header_panel: PanelContainer = $UI/Margin/Panel/Content/HeaderPanel
@onready var status_label: Label = $UI/Margin/Panel/Content/StatusLabel
@onready var rows_container: VBoxContainer = $UI/Margin/Panel/Content/ListFrame/Scroll/Rows
@onready var self_summary_label: Label = $UI/Margin/Panel/Content/Footer/SelfSummaryLabel
@onready var refresh_btn: Button = $UI/Margin/Panel/Content/Footer/Actions/RefreshBtn
@onready var back_btn: Button = $UI/Margin/Panel/Content/Footer/Actions/BackBtn

var compact_mode: bool = false
var _cached_entries: Array = []
var _cached_player_entry: Dictionary = {}
var _category_filter: String = "all"
var _difficulty_filter: String = "all"
var _competitive_only: bool = false
var _server_lbl: Label = null
var _diff_filter_btn: Button = null


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()

	var rc := OnlineRanking.ensure(get_tree())
	if rc:
		if not rc.ranking_loaded.is_connected(_on_ranking_loaded):
			rc.ranking_loaded.connect(_on_ranking_loaded)

	if get_viewport() and not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)
	_build_filter_bar()
	_update_layout_mode()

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


func _on_viewport_resized() -> void:
	var prev := compact_mode
	_update_layout_mode()
	if prev != compact_mode and not _cached_entries.is_empty():
		_render_entries(_cached_entries)


func _update_layout_mode() -> void:
	var win_size := DisplayServer.window_get_size()
	var is_portrait := win_size.x > 0 and win_size.y > 0 and win_size.x < win_size.y
	var is_very_narrow := win_size.x > 0 and win_size.x < 620
	compact_mode = is_portrait or is_very_narrow
	if header_panel:
		header_panel.visible = not compact_mode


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
	_cached_entries = entries.duplicate(true)
	_cached_player_entry = player_entry.duplicate(true)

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

	_render_entries(entries)


func _render_entries(entries: Array) -> void:
	_clear_rows()
	var pm := GameProgress.ensure(get_tree())
	var local_pid := pm.player_id if pm else ""
	var filtered := OnlineRanking.filter_entries(entries, _category_filter, _difficulty_filter, _competitive_only)
	if _server_lbl and OnlineRanking.current:
		_server_lbl.text = OnlineRanking.current.get_server_status_text()
	if filtered.is_empty():
		if status_label:
			status_label.visible = true
			status_label.add_theme_color_override("font_color", MUTED_COLOR)
			status_label.text = "NENHUM REGISTRO NESTE FILTRO AINDA."
		return
	if status_label:
		status_label.visible = false
	var max_rows := mini(filtered.size(), 100)
	for i in range(max_rows):
		var item = filtered[i]
		if typeof(item) == TYPE_DICTIONARY:
			var norm := OnlineRanking.normalize_entry(item)
			if OnlineRanking.is_valid_ranking_entry(norm):
				_add_ranking_row(norm, local_pid)


func _build_filter_bar() -> void:
	var content := get_node_or_null("UI/Margin/Panel/Content") as VBoxContainer
	if content == null or content.get_node_or_null("FilterBar") != null:
		return
	var bar := HBoxContainer.new()
	bar.name = "FilterBar"
	bar.add_theme_constant_override("separation", 4)
	content.add_child(bar)
	content.move_child(bar, 1)

	var cats: Array[Array] = [
		["TODOS", "all", false],
		["COMPETITIVO", "campaign", true],
		["MUNDOS", "world", false],
		["CHEFES", "boss", false],
		["SEED", "procedural", false],
	]
	for cfg: Array in cats:
		var b := Button.new()
		b.text = str(cfg[0])
		b.pressed.connect(func() -> void:
			_category_filter = str(cfg[1])
			_competitive_only = bool(cfg[2])
			_render_entries(_cached_entries)
		)
		bar.add_child(b)

	_diff_filter_btn = Button.new()
	_diff_filter_btn.text = "DIF: TODAS"
	_diff_filter_btn.add_theme_color_override("font_color", GOLD_COLOR)
	_diff_filter_btn.pressed.connect(_cycle_difficulty_filter)
	bar.add_child(_diff_filter_btn)

	_server_lbl = Label.new()
	_server_lbl.name = "ServerStatusLabel"
	_server_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_server_lbl.add_theme_color_override("font_color", MUTED_COLOR)
	_server_lbl.text = OnlineRanking.current.get_server_status_text() if OnlineRanking.current else "MODO LOCAL"
	content.add_child(_server_lbl)
	content.move_child(_server_lbl, 2)


func _cycle_difficulty_filter() -> void:
	var order: Array[String] = ["all", "explorador", "normal", "veterano"]
	var idx := order.find(_difficulty_filter)
	_difficulty_filter = order[(idx + 1) % order.size()]
	if _diff_filter_btn:
		_diff_filter_btn.text = "DIF: %s" % ("TODAS" if _difficulty_filter == "all" else _difficulty_filter.to_upper())
	_render_entries(_cached_entries)


func _add_ranking_row(entry: Dictionary, local_pid: String) -> void:
	var rank_num := int(entry.get("rank", 0))
	var nick := str(entry.get("nickname", "---"))
	var s1_ms := int(entry.get("stage_1_time_ms", -1))
	var s2_ms := int(entry.get("stage_2_time_ms", -1))
	var s3_ms := int(entry.get("stage_3_time_ms", -1))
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

	var s1_txt := GameProgress.format_time_short_ms(s1_ms)
	var s2_txt := GameProgress.format_time_short_ms(s2_ms)
	var s3_txt := GameProgress.format_time_short_ms(s3_ms)
	var total_txt := GameProgress.format_time_ms(time_ms) if time_ms > 0 else "--:--.---"
	var is_demo: bool = bool(entry.get("is_demo_benchmark", false))
	var display_nick := ("%s [DEMO 10X]" % nick) if is_demo else (("%s *" % nick) if is_self else nick)

	if compact_mode:
		# Apresentacao adaptavel em 2 linhas para telas estreitas/retrato
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)
		panel.add_child(vbox)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 6)
		vbox.add_child(top_row)

		var pos_lbl := Label.new()
		pos_lbl.text = "#%d" % rank_num
		pos_lbl.add_theme_color_override("font_color", text_col)
		top_row.add_child(pos_lbl)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = display_nick
		name_lbl.add_theme_color_override("font_color", SELF_COLOR if is_self else text_col)
		top_row.add_child(name_lbl)

		var tot_lbl := Label.new()
		tot_lbl.text = "TOT %s" % total_txt
		tot_lbl.add_theme_color_override("font_color", GOLD_COLOR if rank_num == 1 else text_col)
		top_row.add_child(tot_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = "F1: %s  |  F2: %s  |  F3: %s  |  %s" % [s1_txt, s2_txt, s3_txt, date_str]
		sub_lbl.add_theme_color_override("font_color", MUTED_COLOR)
		vbox.add_child(sub_lbl)
	else:
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 5)
		panel.add_child(hbox)

		var pos_lbl := Label.new()
		pos_lbl.custom_minimum_size = Vector2(32, 0)
		pos_lbl.text = "#%d" % rank_num
		pos_lbl.add_theme_color_override("font_color", text_col)
		hbox.add_child(pos_lbl)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = display_nick
		name_lbl.clip_text = true
		name_lbl.add_theme_color_override("font_color", SELF_COLOR if is_self else text_col)
		hbox.add_child(name_lbl)

		var s1_lbl := Label.new()
		s1_lbl.custom_minimum_size = Vector2(56, 0)
		s1_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s1_lbl.text = s1_txt
		s1_lbl.add_theme_color_override("font_color", STAGE1_COLOR if s1_ms > 0 else MUTED_COLOR)
		hbox.add_child(s1_lbl)

		var s2_lbl := Label.new()
		s2_lbl.custom_minimum_size = Vector2(56, 0)
		s2_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s2_lbl.text = s2_txt
		s2_lbl.add_theme_color_override("font_color", STAGE2_COLOR if s2_ms > 0 else MUTED_COLOR)
		hbox.add_child(s2_lbl)

		var s3_lbl := Label.new()
		s3_lbl.custom_minimum_size = Vector2(56, 0)
		s3_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s3_lbl.text = s3_txt
		s3_lbl.add_theme_color_override("font_color", STAGE3_COLOR if s3_ms > 0 else MUTED_COLOR)
		hbox.add_child(s3_lbl)

		var time_lbl := Label.new()
		time_lbl.custom_minimum_size = Vector2(72, 0)
		time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		time_lbl.text = total_txt
		time_lbl.add_theme_color_override("font_color", GOLD_COLOR if rank_num == 1 else text_col)
		hbox.add_child(time_lbl)

		var date_lbl := Label.new()
		date_lbl.custom_minimum_size = Vector2(58, 0)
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
		self_summary_label.text = "DEMO 10X: MÉDIA DE 10 RUNS AUTOMATIZADAS | CONCLUA AS 3 FASES"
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
