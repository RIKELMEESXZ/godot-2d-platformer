extends Control

@onready var anim_player: AnimationPlayer = $anim
@onready var hero_anim: AnimationPlayer = $UI/Center/Panel/Content/HeroBox/HeroHolder/AndroidDefeated/DeathAnim
@onready var retry_stage3_btn: Button = $UI/Center/Panel/Content/Buttons/retry_stage3_btn
@onready var restart_btn: Button = $UI/Center/Panel/Content/Buttons/restart_btn
@onready var quit_btn: Button = $UI/Center/Panel/Content/Buttons/quitgame


func _ready() -> void:
	get_tree().paused = false
	if anim_player and anim_player.has_animation("fade_in"):
		anim_player.play("fade_in")
	if hero_anim and hero_anim.has_animation("death"):
		hero_anim.play("death")
	if OS.has_feature("web"):
		if quit_btn:
			quit_btn.visible = false
	var pm := GameProgress.ensure(get_tree())
	var can_retry_s3 := pm != null and pm.last_gameover_stage_id == "stage_3"
	if retry_stage3_btn:
		retry_stage3_btn.visible = can_retry_s3
	if can_retry_s3 and retry_stage3_btn:
		retry_stage3_btn.grab_focus()
	elif restart_btn:
		restart_btn.grab_focus()


func _on_retry_stage3_btn_pressed() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	var target_scene := pm.retry_stage_3_checkpoint() if pm else "res://Scenes/stage_3_depths.tscn"
	get_tree().change_scene_to_file(target_scene)


func _on_restart_btn_pressed() -> void:
	get_tree().paused = false
	var target_scene := "res://Scenes/Main.tscn"
	var pm := GameProgress.ensure(get_tree())
	if pm:
		target_scene = pm.start_new_journey()
	get_tree().change_scene_to_file(target_scene)


func _on_menu_btn_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")


func _on_quitgame_pressed() -> void:
	get_tree().quit()
