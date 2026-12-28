extends Control

func _ready():
	$AnimationPlayer.play("new_animation")

func _on_back_btn_pressed():
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
