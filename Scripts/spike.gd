extends Area2D

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if "health" in body:
		body.health -= 1
		if body.health > 0.0:
			return
	get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
