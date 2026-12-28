extends Control

func _ready():
	$AnimationPlayer.play("new_animation")

func _on_start_btn_pressed():
	# Altera para a cena principal do jogo original
	get_tree().change_scene_to_file("res://Scenes/Main.tscn")

func _on_creditos_btn_pressed():
	# Altera para a cena de créditos do George
	get_tree().change_scene_to_file("res://Scenes/titlescream.tscn") # Usando titlescream como créditos temporariamente, ou criar uma nova cena de créditos se necessário.

func _on_sair_btn_pressed():
	get_tree().quit()
