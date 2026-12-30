class_name PowerupSpawner
extends RefCounted


static func attach_to_stage(stage: Node, _player: CharacterBody2D) -> void:
	if stage == null:
		return
	var path: String = stage.scene_file_path
	if path.is_empty() or path.contains("christmas") or path.contains("special_challenge"):
		return

	# Etapa 23: Mantemos a PowerupHUD limpa para acompanhar evolucao natural por moedas (25M/50M) e combos,
	# mas NAO instanciamos mais blocos de poderes, blocos de ampliacao, pickups artificiais nem plataformas extras nas fases.
	if stage.get_node_or_null("PowerupHUD") == null:
		var phud := PowerupHUD.new()
		phud.name = "PowerupHUD"
		stage.call_deferred("add_child", phud)
