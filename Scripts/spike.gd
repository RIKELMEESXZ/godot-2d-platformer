extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.handle_player_death(body)
	else:
		get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
