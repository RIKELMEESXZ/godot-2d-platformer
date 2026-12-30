extends Area2D

var speed: float = 100
var direction: Vector2 = Vector2.ZERO


func _physics_process(delta: float) -> void:
	position += speed * direction * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		var hit_pos := global_position
		queue_free()
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body, hit_pos)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
		return
	queue_free()


func _on_visible_on_screen_enabler_2d_screen_exited() -> void:
	queue_free()
