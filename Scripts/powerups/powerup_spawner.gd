class_name PowerupSpawner
extends RefCounted


static func attach_to_stage(stage: Node, _player: CharacterBody2D) -> void:
	if stage == null or stage.get_node_or_null("PowerupLayer") != null:
		return
	var path: String = stage.scene_file_path
	if path.is_empty() or path.contains("christmas") or path.contains("special_challenge"):
		return

	if stage.get_node_or_null("PowerupHUD") == null:
		var phud := PowerupHUD.new()
		phud.name = "PowerupHUD"
		stage.call_deferred("add_child", phud)

	if path.contains("boss_arena") or path.contains("procedural"):
		return

	var container := Node2D.new()
	container.name = "PowerupLayer"
	stage.call_deferred("add_child", container)

	match path:
		"res://Scenes/Main.tscn":
			# Fase 1: Essencia de Velocidade + Bloco Destrutivel com Nucleo de Energia + Orbe de Salto + Portao de Evolucao opcional no alto
			_add_pickup(container, "SPEED_ESSENCE", Vector2(148.0, 266.0))
			_add_block(container, "blk_w1_1", "ENERGY_CORE", Vector2(210.0, 240.0), false)
			_add_pickup(container, "JUMP_ORB", Vector2(360.0, 264.0))
			_add_evo_alcove(container, "gate_w1_amp", PowerupCatalog.HERO_FORM_AMPLIFIED, "KYRA_ESSENCE", Vector2(440.0, 204.0))

		"res://Scenes/stage_2_crimson.tscn":
			_add_pickup(container, "SHIELD_CRYSTAL", Vector2(150.0, 290.0))
			_add_block(container, "blk_w1_2", "FORCE_FRAGMENT", Vector2(290.0, 260.0), false)
			_add_pickup(container, "KYRA_ESSENCE", Vector2(420.0, 290.0))

		"res://Scenes/stage_3_depths.tscn":
			_add_pickup(container, "FORCE_FRAGMENT", Vector2(160.0, 290.0))
			_add_block(container, "blk_w1_3", "SHIELD_CRYSTAL", Vector2(280.0, 256.0), true)
			_add_evo_alcove(container, "gate_w1_spi", PowerupCatalog.HERO_FORM_SPIRITUAL, "KYRA_ESSENCE", Vector2(390.0, 224.0))

		"res://Scenes/world2_stage1.tscn":
			_add_pickup(container, "JUMP_ORB", Vector2(174.0, 264.0))
			_add_block(container, "blk_w2_1", "KYRA_ESSENCE", Vector2(260.0, 238.0), false)
			_add_pickup(container, "SPEED_ESSENCE", Vector2(420.0, 264.0))

		"res://Scenes/world2_stage2.tscn":
			_add_pickup(container, "SHIELD_CRYSTAL", Vector2(165.0, 264.0))
			_add_evo_alcove(container, "gate_w2_amp", PowerupCatalog.HERO_FORM_AMPLIFIED, "FORCE_FRAGMENT", Vector2(410.0, 196.0))

		"res://Scenes/world3_stage1.tscn":
			_add_pickup(container, "SHIELD_CRYSTAL", Vector2(174.0, 264.0))
			_add_block(container, "blk_w3_1", "FORCE_FRAGMENT", Vector2(260.0, 238.0), false)
			_add_pickup(container, "ENERGY_CORE", Vector2(420.0, 264.0))

		"res://Scenes/world3_stage2.tscn":
			_add_pickup(container, "FORCE_FRAGMENT", Vector2(165.0, 264.0))
			_add_evo_alcove(container, "gate_w3_spi", PowerupCatalog.HERO_FORM_SPIRITUAL, "SHIELD_CRYSTAL", Vector2(410.0, 206.0))

		"res://Scenes/world4_stage1.tscn":
			_add_pickup(container, "KYRA_ESSENCE", Vector2(174.0, 220.0))
			_add_block(container, "blk_w4_1", "SPEED_ESSENCE", Vector2(260.0, 210.0), false)
			_add_pickup(container, "ENERGY_CORE", Vector2(420.0, 220.0))

		"res://Scenes/world4_stage2.tscn":
			_add_pickup(container, "SHIELD_CRYSTAL", Vector2(165.0, 220.0))
			_add_evo_alcove(container, "gate_w4_spi", PowerupCatalog.HERO_FORM_SPIRITUAL, "KYRA_ESSENCE", Vector2(410.0, 172.0))


static func _add_pickup(parent: Node2D, powerup_id: String, pos: Vector2) -> void:
	var pu := PowerupPickup.new()
	pu.name = "Powerup_%s_%d" % [powerup_id, int(pos.x)]
	pu.powerup_id = powerup_id
	pu.position = pos
	parent.add_child(pu)


static func _add_block(parent: Node2D, block_id: String, drop_id: String, pos: Vector2, needs_amp: bool) -> void:
	var blk := DestructibleRewardBlock.new()
	blk.name = "Block_%s" % block_id
	blk.block_id = block_id
	blk.reward_powerup_id = drop_id
	blk.requires_amplified = needs_amp
	blk.position = pos
	parent.add_child(blk)


static func _add_evo_alcove(parent: Node2D, gate_id: String, req_tier: int, reward_id: String, pos: Vector2) -> void:
	var ledge := StaticBody2D.new()
	ledge.name = "EvoLedge_%s" % gate_id
	ledge.position = pos
	ledge.collision_layer = 1
	ledge.collision_mask = 0
	var lcol := CollisionShape2D.new()
	var lsh := RectangleShape2D.new()
	lsh.size = Vector2(96.0, 10.0)
	lcol.shape = lsh
	lcol.one_way_collision = true
	ledge.add_child(lcol)
	var rect := ColorRect.new()
	rect.size = Vector2(96.0, 10.0)
	rect.position = Vector2(-48.0, -5.0)
	rect.color = Color(0.08, 0.16, 0.24, 0.92)
	ledge.add_child(rect)
	var bar := ColorRect.new()
	bar.size = Vector2(96.0, 2.0)
	bar.position = Vector2(-48.0, -5.0)
	bar.color = PowerupCatalog.get_form_color(req_tier)
	ledge.add_child(bar)
	parent.add_child(ledge)

	var gate := EvolutionGate.new()
	gate.name = "Gate_%s" % gate_id
	gate.gate_id = gate_id
	gate.required_tier = req_tier
	gate.position = pos + Vector2(-24.0, -5.0)
	parent.add_child(gate)

	_add_pickup(parent, reward_id, pos + Vector2(22.0, -20.0))
