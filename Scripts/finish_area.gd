extends Area2D

@export var stage_id: String = "stage_1"
@export_file("*.tscn") var next_scene: String = "res://Scenes/titlescream.tscn"

var _triggered: bool = false


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	var target := next_scene
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if not pm.is_stage_unlocked(stage_id):
			return
		target = pm.complete_stage(stage_id)
		if target.is_empty():
			return
	_triggered = true
	if not target.is_empty():
		get_tree().call_deferred("change_scene_to_file", target)
