extends Area2D

var speed: float = 100
var direction: Vector2 = Vector2.ZERO

func _physics_process(delta: float) -> void:
	position += speed * direction * delta


func _on_body_entered(body: Node2D) -> void:
	if body.name !="CharacterBody2D":
		return
	if "health" in body:
		body.health -= 1
		if body.health > 0.0:
			return
	get_tree().call_deferred("reload_current_scene")
		
func _on_visible_on_screen_enabler_2d_screen_exited() -> void:
	queue_free()
