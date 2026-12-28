extends Area2D

@export var damage: int = 1


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		if "health" in body:
			body.health -= damage
			if body.health > 0:
				return
		get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
	elif body.has_method("take_damage"):
		body.take_damage(damage)
