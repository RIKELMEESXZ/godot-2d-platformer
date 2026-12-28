extends Area2D

@export var damage: int = 1


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
	elif body.has_method("take_damage"):
		body.take_damage(damage)
