extends CanvasLayer

@onready var overlay: Control = $Overlay
@onready var resume_btn: Button = $Overlay/Center/Panel/Content/Buttons/ResumeBtn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false


func _exit_tree() -> void:
	if get_tree().paused:
		get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		toggle_pause()


func toggle_pause() -> void:
	if get_tree().paused:
		resume_game()
	else:
		pause_game()


func pause_game() -> void:
	get_tree().paused = true
	overlay.visible = true
	if resume_btn:
		resume_btn.grab_focus()


func resume_game() -> void:
	get_tree().paused = false
	overlay.visible = false


func _on_resume_btn_pressed() -> void:
	resume_game()


func _on_restart_btn_pressed() -> void:
	overlay.visible = false
	var cur := get_tree().current_scene
	if cur != null and cur.get("is_special_stage") == true:
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.restart_current_stage()
	else:
		get_tree().paused = false
		get_tree().reload_current_scene()


func _on_menu_btn_pressed() -> void:
	get_tree().paused = false
	overlay.visible = false
	var cur := get_tree().current_scene
	if cur == null or cur.get("is_special_stage") != true:
		var pm := GameProgress.ensure(get_tree())
		if pm:
			if pm.is_practice_mode():
				pm.exit_practice_mode()
			else:
				pm.pause_journey_timer()
				pm.save_progress()
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
