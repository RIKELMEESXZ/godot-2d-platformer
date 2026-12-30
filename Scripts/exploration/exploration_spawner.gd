class_name ExplorationSpawner
extends RefCounted


static func attach_to_stage(stage: Node, player: CharacterBody2D) -> void:
	if stage == null or stage.get_node_or_null("ExplorationLayer") != null:
		return
	var path: String = stage.scene_file_path
	if path.is_empty() or path.contains("boss_arena") or path.contains("christmas") or path.contains("procedural") or path.contains("special_challenge"):
		return

	# Se o jogador estiver retornando de um Desafio Especial acessado por portal nesta fase, restaura a posicao segura
	var em := ExplorationManager.ensure(stage.get_tree())
	if em != null and is_instance_valid(player):
		var ret_pos := em.consume_challenge_return_pos(path)
		if ret_pos != Vector2.INF:
			player.set_deferred("global_position", ret_pos)

	var container := Node2D.new()
	container.name = "ExplorationLayer"
	stage.call_deferred("add_child", container)

	# Reconstrucao Controlada:
	# - ZERO baus, ZERO barreiras artificiais, ZERO plataformas artificiais suspensas, ZERO blocos de poderes.
	# - Todos os exploradores posicionados atras do protagonista (esquerda), virados para a direita, sem bloqueio.
	# - Reliquias, areas secretas e portais de desafio posicionados diretamente sobre terrenos e pontes naturais ja existentes.
	match path:
		"res://Scenes/Main.tscn":
			# Mundo 1 - Fase 1 (Caverna Azul): Anciao atras do spawn; reliquia, segredo e desafio sobre terreno natural
			_add_npc(container, "npc_lumen", Vector2(28.0, 272.0))
			_add_secret(container, "secret_w1_1", Vector2(736.0, 178.0), Color("#38bdf8"))
			_add_relic(container, "relic_w1_prism", Vector2(760.0, 184.0))
			_add_portal(container, "challenge_cavern_precision", path, Vector2(960.0, 178.0))

		"res://Scenes/world2_stage1.tscn":
			# Mundo 2 - Fase 2-1 (Crateras da Lua): Exploradora atras do spawn; itens sobre pontes lunares naturais existentes
			_add_npc(container, "npc_lyra", Vector2(44.0, 272.0))
			_add_secret(container, "secret_w2_1", Vector2(560.0, 168.0), Color("#c084fc"))
			_add_relic(container, "relic_w2_fragment", Vector2(588.0, 172.0))
			_add_portal(container, "challenge_lunar_combat", path, Vector2(1200.0, 190.0))

		"res://Scenes/world3_stage1.tscn":
			# Mundo 3 - Fase 3-1 (Cavernas de Lava): Ferreiro atras do spawn; itens sobre pontes vulcanicas naturais existentes
			_add_npc(container, "npc_ignis", Vector2(44.0, 272.0))
			_add_secret(container, "secret_w3_1", Vector2(536.0, 196.0), Color("#f97316"))
			_add_relic(container, "relic_w3_ember", Vector2(560.0, 200.0))
			_add_portal(container, "challenge_core_survival", path, Vector2(1172.0, 200.0))

		"res://Scenes/world4_stage1.tscn":
			# Mundo 4 - Fase 4-1 (Recife Submerso): Guardia atras do spawn; itens em areas naturais de coral
			_add_npc(container, "npc_maris", Vector2(44.0, 288.0))
			_add_secret(container, "secret_w4_1", Vector2(584.0, 120.0), Color("#06b6d4"))
			_add_relic(container, "relic_w4_pearl", Vector2(612.0, 126.0))
			_add_portal(container, "challenge_aquatic_dive", path, Vector2(1304.0, 140.0))


static func _add_secret(parent: Node, secret_id: String, pos: Vector2, col: Color) -> void:
	var z := SecretZone.new()
	z.name = "SecretZone_" + secret_id
	z.secret_id = secret_id
	z.accent_color = col
	z.position = pos
	parent.add_child(z)


static func _add_relic(parent: Node, relic_id: String, pos: Vector2) -> void:
	var r := RelicPickup.new()
	r.name = "Relic_" + relic_id
	r.relic_id = relic_id
	r.position = pos
	parent.add_child(r)


static func _add_npc(parent: Node, npc_id: String, pos: Vector2) -> void:
	var n := ExplorerNPC.new()
	n.name = "NPC_" + npc_id
	n.npc_id = npc_id
	n.position = pos
	parent.add_child(n)


static func _add_portal(parent: Node, challenge_id: String, return_scene: String, pos: Vector2) -> void:
	var p := ChallengePortal.new()
	p.name = "ChallengePortal_" + challenge_id
	p.challenge_id = challenge_id
	p.return_scene_path = return_scene
	p.position = pos
	parent.add_child(p)
