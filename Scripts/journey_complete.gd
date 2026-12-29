extends Control

@onready var anim_player: AnimationPlayer = $anim
@onready var hero_anim: AnimationPlayer = $UI/Center/Panel/Content/HeaderRow/HeroBox/HeroHolder/AndroidHero/HeroAnim
@onready var time_label: Label = $UI/Center/Panel/Content/TimeLabel
@onready var phase_times_label: Label = $UI/Center/Panel/Content/PhaseTimesLabel
@onready var summary_label: Label = $UI/Center/Panel/Content/SummaryLabel
@onready var rank_label: Label = $UI/Center/Panel/Content/RankLabel
@onready var nick_box: VBoxContainer = $UI/Center/Panel/Content/NickSection
@onready var nick_input: LineEdit = $UI/Center/Panel/Content/NickSection/NickRow/NickInput
@onready var submit_btn: Button = $UI/Center/Panel/Content/NickSection/NickRow/SubmitBtn
@onready var preview_label: Label = $UI/Center/Panel/Content/NickSection/PreviewLabel
@onready var feedback_label: Label = $UI/Center/Panel/Content/FeedbackLabel
@onready var ranking_btn: Button = $UI/Center/Panel/Content/Buttons/ranking_btn
@onready var new_journey_btn: Button = $UI/Center/Panel/Content/Buttons/new_journey_btn

var _active_run: Dictionary = {}
var _is_submitting: bool = false


func _ready() -> void:
	get_tree().paused = false
	if anim_player and anim_player.has_animation("fade_in"):
		anim_player.play("fade_in")
	if hero_anim and hero_anim.has_animation("idle"):
		hero_anim.play("idle")

	var pm := GameProgress.ensure(get_tree())
	var rc := OnlineRanking.ensure(get_tree())
	if rc and not rc.run_submitted.is_connected(_on_run_submitted):
		rc.run_submitted.connect(_on_run_submitted)

	if pm:
		_active_run = pm.get_active_run_for_submission().duplicate(true)
		var run_ms := int(_active_run.get("completion_time_ms", pm.get_journey_time_ms()))
		var best_ms := pm.personal_best_ms if pm.personal_best_ms > 0 else run_ms

		if time_label:
			time_label.text = "TEMPO TOTAL: %s" % GameProgress.format_time_ms(run_ms)
		if phase_times_label:
			var s1_ms := int(_active_run.get("stage_1_time_ms", pm.get_stage_time_ms("stage_1")))
			var s2_ms := int(_active_run.get("stage_2_time_ms", pm.get_stage_time_ms("stage_2")))
			var s3_ms := int(_active_run.get("stage_3_time_ms", pm.get_stage_time_ms("stage_3")))
			phase_times_label.text = "FASE 1: %s  |  FASE 2: %s  |  FASE 3: %s" % [
				GameProgress.format_time_short_ms(s1_ms),
				GameProgress.format_time_short_ms(s2_ms),
				GameProgress.format_time_short_ms(s3_ms),
			]
		if summary_label:
			var crystals_got := int(_active_run.get("collected_crystals", pm.get_total_collected_crystals()))
			summary_label.text = "RECORDE: %s  |  CRISTAIS: %d/%d  |  VIDAS: %d" % [
				GameProgress.format_time_ms(best_ms),
				crystals_got,
				GameProgress.TOTAL_JOURNEY_CRYSTALS,
				pm.lives,
			]
		if rank_label:
			if pm.last_known_rank > 0 and bool(_active_run.get("submitted", false)):
				rank_label.text = "SUA POSIÇÃO: %dº LUGAR" % pm.last_known_rank
				rank_label.add_theme_color_override("font_color", Color("#fbbf24"))
			else:
				rank_label.text = "SUA POSIÇÃO: AGUARDANDO ENVIO AO RANKING"
				rank_label.add_theme_color_override("font_color", Color("#94a3b8"))

		if nick_input:
			nick_input.text = pm.player_nickname
			_update_nickname_preview(nick_input.text)

		var already_sent := _active_run.is_empty() or bool(_active_run.get("submitted", false))
		if submit_btn:
			submit_btn.visible = not already_sent
		if already_sent and feedback_label:
			feedback_label.text = "RESULTADO JÁ REGISTRADO NO RANKING GLOBAL."
			feedback_label.add_theme_color_override("font_color", Color("#3ddc84"))

	if nick_input and nick_input.visible and submit_btn and submit_btn.visible:
		nick_input.grab_focus()
	elif ranking_btn:
		ranking_btn.grab_focus()


func _exit_tree() -> void:
	var rc := OnlineRanking.current
	if rc and rc.run_submitted.is_connected(_on_run_submitted):
		rc.run_submitted.disconnect(_on_run_submitted)


func _on_nick_input_text_changed(new_text: String) -> void:
	_update_nickname_preview(new_text)


func _on_nick_input_text_submitted(_text: String) -> void:
	_on_submit_btn_pressed()


func _update_nickname_preview(raw_text: String) -> void:
	var check := OnlineRanking.validate_nickname(raw_text)
	if preview_label:
		if check["valid"]:
			preview_label.text = "PRÉVIA NO RANKING: %s" % check["sanitized"]
			preview_label.add_theme_color_override("font_color", Color("#7dd3fc"))
		else:
			preview_label.text = check["error"]
			preview_label.add_theme_color_override("font_color", Color("#fb7185"))
	if submit_btn and not _is_submitting:
		submit_btn.disabled = not check["valid"] or _active_run.is_empty()


func _on_submit_btn_pressed() -> void:
	if _is_submitting or _active_run.is_empty():
		return
	var raw := nick_input.text if nick_input else ""
	var check := OnlineRanking.validate_nickname(raw)
	if not check["valid"]:
		_set_feedback(check["error"], Color("#fb7185"))
		return

	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.set_player_nickname(check["sanitized"])
		_active_run["nickname"] = check["sanitized"]

	_is_submitting = true
	if submit_btn:
		submit_btn.disabled = true
		submit_btn.text = "ENVIANDO..."
	_set_feedback("ENVIANDO RESULTADO PARA O SERVIDOR...", Color("#7dd3fc"))

	var rc := OnlineRanking.ensure(get_tree())
	if rc:
		rc.submit_run(_active_run)


func _on_run_submitted(ok: bool, result: Dictionary, error_msg: String) -> void:
	_is_submitting = false
	if not ok:
		if submit_btn:
			submit_btn.disabled = false
			submit_btn.text = "TENTAR ENVIAR"
		_set_feedback(error_msg if not error_msg.is_empty() else "FALHA DE CONEXÃO. RESULTADO PRESERVADO LOCALMENTE.", Color("#fb7185"))
		if rank_label:
			rank_label.text = "ENVIO PENDENTE — TENTE NOVAMENTE"
			rank_label.add_theme_color_override("font_color", Color("#fb923c"))
		return

	_active_run["submitted"] = true
	if submit_btn:
		submit_btn.visible = false
	if nick_input:
		nick_input.editable = false

	var server_rank := int(result.get("rank", 0))
	var best_ms := int(result.get("best_time_ms", int(_active_run.get("completion_time_ms", 0))))
	var improved := bool(result.get("improved_personal_best", false))
	var duplicate := bool(result.get("duplicate", false))

	if rank_label and server_rank > 0:
		rank_label.text = "SUA POSIÇÃO: %dº LUGAR" % server_rank
		rank_label.add_theme_color_override("font_color", Color("#fbbf24"))

	var pm := GameProgress.ensure(get_tree())
	if summary_label and pm:
		var crystals_got := int(_active_run.get("collected_crystals", pm.get_total_collected_crystals()))
		summary_label.text = "RECORDE: %s  |  CRISTAIS: %d/%d  |  VIDAS: %d" % [
			GameProgress.format_time_ms(best_ms),
			crystals_got,
			GameProgress.TOTAL_JOURNEY_CRYSTALS,
			pm.lives,
		]

	if improved:
		_set_feedback("RECORDE PESSOAL MELHORADO E ENVIADO!", Color("#3ddc84"))
	elif duplicate:
		_set_feedback("RESULTADO JÁ CONFIRMADO NO RANKING.", Color("#7dd3fc"))
	else:
		_set_feedback("RESULTADO ENVIADO! RECORDE ANTERIOR PRESERVADO.", Color("#7dd3fc"))

	if ranking_btn:
		ranking_btn.grab_focus()


func _set_feedback(msg: String, col: Color) -> void:
	if feedback_label:
		feedback_label.text = msg
		feedback_label.add_theme_color_override("font_color", col)


func _on_ranking_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/ranking.tscn")


func _on_new_journey_btn_pressed() -> void:
	var target := "res://Scenes/Main.tscn"
	var pm := GameProgress.ensure(get_tree())
	if pm:
		target = pm.start_new_journey()
	get_tree().change_scene_to_file(target)


func _on_menu_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
