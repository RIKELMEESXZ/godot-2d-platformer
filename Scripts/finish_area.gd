extends Area2D

@export var stage_id: String = "stage_1"
@export_file("*.tscn") var next_scene: String = "res://Scenes/titlescream.tscn"
@export var is_boss_gate: bool = false

var _triggered: bool = false


func _on_body_entered(body: Node2D) -> void:
	if _triggered or not body.is_in_group("player"):
		return
	var st := PortalTransition.ensure(get_tree())
	if st != null and st.is_transitioning:
		return

	var target := next_scene
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if not pm.is_stage_unlocked(stage_id):
			return
		if is_boss_gate:
			# Encaminha para a arena do chefe dentro da propria Fase 3 (sem encerrar a fase ainda)
			pm.pause_journey_timer()
			target = next_scene
		else:
			target = pm.complete_stage(stage_id)
		if target.is_empty():
			return

	_triggered = true
	set_deferred("monitoring", false)

	if not target.is_empty():
		if st != null:
			st.begin_stage_transition(stage_id, target, body, global_position)
		else:
			get_tree().call_deferred("change_scene_to_file", target)
