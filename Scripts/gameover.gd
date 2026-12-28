extends Control

@onready var anim_player: AnimationPlayer = $anim
@onready var hero_anim: AnimationPlayer = $UI/Center/Panel/Content/HeroBox/HeroHolder/AndroidDefeated/DeathAnim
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
	if restart_btn:
		restart_btn.grab_focus()


func _on_restart_btn_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/Main.tscn")


func _on_menu_btn_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")


func _on_quitgame_pressed() -> void:
	get_tree().quit()
