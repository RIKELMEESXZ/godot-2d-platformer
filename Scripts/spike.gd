extends Area2D

func _on_body_entered(body: Node2D) -> void:
	if body.name !="CharacterBody2D":
		return
	if "health" in body:
		body.health -= 1
		if body.health > 0.0:
			return
	get_tree().call_deferred("reload_current_scene")
