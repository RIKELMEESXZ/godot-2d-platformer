extends Control

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var stage1_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/Stage1Btn
@onready var stage2_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/Stage2Btn
@onready var stage3_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/Stage3Btn
@onready var boss_btn: Button = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/BossRematchBtn
@onready var boss_best_lbl: Label = $UI/Margin/RootVBox/Columns/LeftPanel/LeftVBox/BossBestLbl
@onready var ach_header: Label = $UI/Margin/RootVBox/Columns/RightPanel/RightVBox/AchHeader
@onready var ach_list: VBoxContainer = $UI/Margin/RootVBox/Columns/RightPanel/RightVBox/AchList
@onready var back_btn: Button = $UI/Margin/RootVBox/BottomRow/BackBtn


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if pm.is_practice_mode():
			pm.exit_practice_mode()
		pm.pause_journey_timer()
	_refresh_ui()
	if stage1_btn:
		stage1_btn.grab_focus()


func _process(delta: float) -> void:
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 12.0 * delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func _refresh_ui() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm == null:
		return

	var s2_open := pm.is_stage_unlocked_in_profile("stage_2")
	var s3_open := pm.is_stage_unlocked_in_profile("stage_3")

	stage2_btn.disabled = not s2_open
	stage2_btn.text = "FASE 2 — GRUTA CARMESIM" if s2_open else "FASE 2 — [BLOQUEADA]"

	stage3_btn.disabled = not s3_open
	stage3_btn.text = "FASE 3 — PROFUNDEZAS" if s3_open else "FASE 3 — [BLOQUEADA]"

	if pm.best_boss_rematch_ms > 0:
		boss_best_lbl.text = "RECORDE REVANCHE: %s" % GameProgress.format_time_ms(pm.best_boss_rematch_ms)
	else:
		boss_best_lbl.text = "TREINO LIVRE (NÃO AFETA RANKING)"

	var total_ach := GameProgress.ACHIEVEMENTS.size()
	var done_ach := pm.unlocked_achievements.size()
	ach_header.text = "CONQUISTAS (%d/%d)" % [done_ach, total_ach]

	for c in ach_list.get_children():
		c.queue_free()

	for item in GameProgress.ACHIEVEMENTS:
		var aid: String = str(item["id"])
		var title: String = str(item["title"])
		var unlocked := pm.is_achievement_unlocked(aid)
		var lbl := Label.new()
		lbl.text = ("[+] " + title) if unlocked else ("[ ] " + title)
		lbl.add_theme_color_override("font_color", Color("#3ddc84") if unlocked else Color("#64748b"))
		ach_list.add_child(lbl)


func _on_stage1_btn_pressed() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm:
		get_tree().change_scene_to_file(pm.start_practice_stage("stage_1"))


func _on_stage2_btn_pressed() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm and pm.is_stage_unlocked_in_profile("stage_2"):
		get_tree().change_scene_to_file(pm.start_practice_stage("stage_2"))


func _on_stage3_btn_pressed() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm and pm.is_stage_unlocked_in_profile("stage_3"):
		get_tree().change_scene_to_file(pm.start_practice_stage("stage_3"))


func _on_boss_rematch_btn_pressed() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm:
		get_tree().change_scene_to_file(pm.start_boss_rematch())


func _on_back_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
