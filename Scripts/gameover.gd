extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if OS.has_feature("web"):
		var quit_btn := get_node_or_null("VBoxContainer/quitgame")
		if quit_btn:
			quit_btn.visible = false
		var sep := get_node_or_null("VBoxContainer/HSeparator2")
		if sep:
			sep.visible = false


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_restart_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")


func _on_quitgame_pressed() -> void:
	get_tree().quit()
