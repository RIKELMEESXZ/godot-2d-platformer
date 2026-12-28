extends Area2D

@export var stage_id: String = "stage_1"
@export_file("*.tscn") var next_scene: String = "res://Scenes/titlescream.tscn"

var _triggered: bool = false


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	_triggered = true

	var target := next_scene
	var pm := GameProgress.ensure(get_tree())
	if pm:
		target = pm.complete_stage(stage_id)
	if not target.is_empty():
		get_tree().call_deferred("change_scene_to_file", target)
