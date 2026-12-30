class_name ExplorationSpawner
extends RefCounted


static func attach_to_stage(stage: Node, _player: CharacterBody2D) -> void:
	if stage == null or stage.get_node_or_null("ExplorationLayer") != null:
		return
	var path: String = stage.scene_file_path
	if path.is_empty() or path.contains("boss_arena") or path.contains("christmas") or path.contains("procedural") or path.contains("special_challenge"):
		return

	var container := Node2D.new()
	container.name = "ExplorationLayer"
	stage.call_deferred("add_child", container)

	match path:
		"res://Scenes/Main.tscn":
			# Mundo 1 - Fase 1 (Caverna Azul): NPC Ancio Lumen + Segredo 1 + Bau Comum + Reliquia 1 + Barreira Espiritual na plataforma superior + Portal Desafio 1
			_add_npc(container, "npc_lumen", Vector2(114.0, 288.0))
			_add_portal(container, "challenge_cavern_precision", path, Vector2(174.0, 288.0))
			_add_secret_ledge(container, Vector2(262.0, 218.0), 124.0, Color("#38bdf8"))
			_add_secret(container, "secret_w1_1", Vector2(240.0, 194.0), Color("#38bdf8"))
			_add_chest(container, "chest_w1_common", "COMMON", Vector2(256.0, 210.0))
			_add_relic(container, "relic_w1_prism", Vector2(292.0, 194.0))

		"res://Scenes/stage_2_crimson.tscn":
			# Mundo 1 - Fase 2 (Gruta Carmesim): Segredo 2 atras de Barreira Espiritual da Kyra + Bau Espiritual + Reliquia 2
			_add_secret_ledge(container, Vector2(228.0, 252.0), 144.0, Color("#c084fc"))
			_add_barrier(container, "barrier_w1", Vector2(184.0, 244.0))
			_add_secret(container, "secret_w1_2", Vector2(244.0, 224.0), Color("#c084fc"))
			_add_chest(container, "chest_w1_spiritual", "SPIRITUAL", Vector2(240.0, 244.0))
			_add_relic(container, "relic_w1_seal", Vector2(274.0, 224.0))

		"res://Scenes/world2_stage1.tscn":
			# Mundo 2 - Fase 1 (Superficie Lunar): Astronoma Lyra + Portal Desafio 2 + Segredo Lunar + Bau Raro + Reliquia 3
			_add_npc(container, "npc_lyra", Vector2(138.0, 288.0))
			_add_portal(container, "challenge_lunar_combat", path, Vector2(210.0, 288.0))
			_add_secret_ledge(container, Vector2(310.0, 196.0), 130.0, Color("#c084fc"))
			_add_secret(container, "secret_w2_1", Vector2(298.0, 172.0), Color("#c084fc"))
			_add_chest(container, "chest_w2_rare", "RARE", Vector2(304.0, 188.0))
			_add_relic(container, "relic_w2_fragment", Vector2(340.0, 172.0))

		"res://Scenes/world2_stage2.tscn":
			# Mundo 2 - Fase 2: Cofre Orbital com Barreira Espiritual + Bau Espiritual + Astrolabio Estelar
			_add_secret_ledge(container, Vector2(260.0, 196.0), 148.0, Color("#c084fc"))
			_add_barrier(container, "barrier_w2", Vector2(212.0, 188.0))
			_add_secret(container, "secret_w2_2", Vector2(274.0, 168.0), Color("#c084fc"))
			_add_chest(container, "chest_w2_spiritual", "SPIRITUAL", Vector2(270.0, 188.0))
			_add_relic(container, "relic_w2_astrolabe", Vector2(306.0, 168.0))

		"res://Scenes/world3_stage1.tscn":
			# Mundo 3 - Fase 1 (Nucleo da Terra): Ferreiro Ignis + Portal Desafio 3 + Galeria de Magma + Bau Raro + Reliquia 5
			_add_npc(container, "npc_ignis", Vector2(138.0, 288.0))
			_add_portal(container, "challenge_core_survival", path, Vector2(210.0, 288.0))
			_add_secret_ledge(container, Vector2(310.0, 206.0), 130.0, Color("#f97316"))
			_add_secret(container, "secret_w3_1", Vector2(298.0, 182.0), Color("#f97316"))
			_add_chest(container, "chest_w3_rare", "RARE", Vector2(304.0, 198.0))
			_add_relic(container, "relic_w3_ember", Vector2(340.0, 182.0))

		"res://Scenes/world3_stage2.tscn":
			# Mundo 3 - Fase 2: Altar da Forja com Barreira Espiritual + Bau Lendario + Runa da Forja
			_add_secret_ledge(container, Vector2(260.0, 206.0), 148.0, Color("#fbbf24"))
			_add_barrier(container, "barrier_w3", Vector2(212.0, 198.0))
			_add_secret(container, "secret_w3_2", Vector2(274.0, 178.0), Color("#fbbf24"))
			_add_chest(container, "chest_w3_legendary", "LEGENDARY", Vector2(270.0, 198.0))
			_add_relic(container, "relic_w3_anvil", Vector2(306.0, 178.0))

		"res://Scenes/world4_stage1.tscn":
			# Mundo 4 - Fase 1 (Reino Aquatico): Oraculo Maris + Portal Desafio 4 + Gruta Coral + Bau Comum + Perola Abissal
			_add_npc(container, "npc_maris", Vector2(138.0, 288.0))
			_add_portal(container, "challenge_aquatic_kyra", path, Vector2(210.0, 288.0))
			_add_secret_ledge(container, Vector2(310.0, 172.0), 130.0, Color("#06b6d4"))
			_add_secret(container, "secret_w4_1", Vector2(298.0, 148.0), Color("#06b6d4"))
			_add_chest(container, "chest_w4_common", "COMMON", Vector2(304.0, 164.0))
			_add_relic(container, "relic_w4_pearl", Vector2(340.0, 148.0))

		"res://Scenes/world4_stage2.tscn":
			# Mundo 4 - Fase 2: Templo Abissal com Barreira Espiritual + Bau Lendario + Coroa das Mares
			_add_secret_ledge(container, Vector2(260.0, 172.0), 148.0, Color("#06b6d4"))
			_add_barrier(container, "barrier_w4", Vector2(212.0, 164.0))
			_add_secret(container, "secret_w4_2", Vector2(274.0, 144.0), Color("#06b6d4"))
			_add_chest(container, "chest_w4_legendary", "LEGENDARY", Vector2(270.0, 164.0))
			_add_relic(container, "relic_w4_trident", Vector2(306.0, 144.0))

		"res://Scenes/stage_3_depths.tscn":
			# Mundo 1 - Fase 3: Barreira Espiritual bonus + Portal para relembrar exploracao
			_add_secret_ledge(container, Vector2(246.0, 246.0), 110.0, Color("#38bdf8"))
			_add_barrier(container, "barrier_w1_bonus", Vector2(216.0, 238.0))


static func _add_secret_ledge(parent: Node2D, pos: Vector2, width: float, accent: Color) -> void:
	var body := StaticBody2D.new()
	body.name = "SecretRunicLedge_%d" % int(pos.x)
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 12.0)
	col.shape = sh
	col.one_way_collision = true
	body.add_child(col)

	var base := ColorRect.new()
	base.size = Vector2(width, 12.0)
	base.position = Vector2(-width * 0.5, -6.0)
	base.color = Color(0.08, 0.13, 0.24, 0.94)
	body.add_child(base)

	var top_bar := ColorRect.new()
	top_bar.size = Vector2(width, 3.0)
	top_bar.position = Vector2(-width * 0.5, -6.0)
	top_bar.color = accent
	body.add_child(top_bar)
	parent.add_child(body)


static func _add_npc(parent: Node2D, npc_id: String, pos: Vector2) -> void:
	var npc := ExplorerNPC.new()
	npc.name = "NPC_%s" % npc_id
	npc.npc_id = npc_id
	npc.position = pos
	parent.add_child(npc)


static func _add_portal(parent: Node2D, challenge_id: String, return_path: String, pos: Vector2) -> void:
	var p := ChallengePortal.new()
	p.name = "Portal_%s" % challenge_id
	p.challenge_id = challenge_id
	p.return_scene_path = return_path
	p.position = pos
	parent.add_child(p)


static func _add_secret(parent: Node2D, secret_id: String, pos: Vector2, accent: Color) -> void:
	var sz := SecretZone.new()
	sz.name = "Secret_%s" % secret_id
	sz.secret_id = secret_id
	sz.accent_color = accent
	sz.position = pos
	parent.add_child(sz)


static func _add_chest(parent: Node2D, chest_id: String, tier: String, pos: Vector2) -> void:
	var ch := TreasureChest.new()
	ch.name = "Chest_%s" % chest_id
	ch.chest_id = chest_id
	ch.tier = tier
	ch.position = pos
	parent.add_child(ch)


static func _add_relic(parent: Node2D, relic_id: String, pos: Vector2) -> void:
	var rel := RelicPickup.new()
	rel.name = "Relic_%s" % relic_id
	rel.relic_id = relic_id
	rel.position = pos
	parent.add_child(rel)


static func _add_barrier(parent: Node2D, barrier_id: String, pos: Vector2) -> void:
	var b := SpiritBarrier.new()
	b.name = "Barrier_%s" % barrier_id
	b.barrier_id = barrier_id
	b.position = pos
	parent.add_child(b)
