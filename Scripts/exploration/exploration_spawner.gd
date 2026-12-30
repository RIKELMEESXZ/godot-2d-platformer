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
			# Etapa 22: Anciao Lumen atras (a esquerda) do protagonista (spawn x=92, chao y=272), virado para direita
			_add_npc(container, "npc_lumen", Vector2(50.0, 272.0))
			# Escalonamento natural em 2 saltos para Portal Desafio (fora do corredor principal, 100% alcancavel solo)
			_add_natural_stone_platform(container, Vector2(268.0, 240.0), 58.0, "cavern")
			_add_natural_stone_platform(container, Vector2(332.0, 208.0), 74.0, "cavern")
			_add_portal(container, "challenge_cavern_precision", path, Vector2(332.0, 202.0))
			# Alcova rochosa elevada para Bau Comum e Reliquia (1 salto a partir da plataforma do portal)
			_add_natural_stone_platform(container, Vector2(414.0, 178.0), 92.0, "cavern")
			_add_secret(container, "secret_w1_1", Vector2(408.0, 160.0), Color("#38bdf8"))
			_add_chest(container, "chest_w1_common", "COMMON", Vector2(400.0, 172.0))
			_add_relic(container, "relic_w1_prism", Vector2(436.0, 158.0))
			# Escalonamento natural em 2 saltos para SecretPortalLunar (em (524, 188) sobre deck (524, 208))
			_add_natural_stone_platform(container, Vector2(476.0, 240.0), 52.0, "cavern")
			_add_natural_stone_platform(container, Vector2(524.0, 208.0), 68.0, "cavern")

		"res://Scenes/stage_2_crimson.tscn":
			# Mundo 1 - Fase 2 (Gruta Carmesim): Alcova rochosa elevada com degrau intermediario natural
			_add_natural_stone_platform(container, Vector2(248.0, 282.0), 56.0, "crimson")
			_add_natural_stone_platform(container, Vector2(342.0, 252.0), 132.0, "crimson")
			_add_barrier(container, "barrier_w1", Vector2(292.0, 244.0))
			_add_secret(container, "secret_w1_2", Vector2(354.0, 224.0), Color("#c084fc"))
			_add_chest(container, "chest_w1_spiritual", "SPIRITUAL", Vector2(350.0, 244.0))
			_add_relic(container, "relic_w1_seal", Vector2(384.0, 224.0))

		"res://Scenes/world2_stage1.tscn":
			# Mundo 2 - Fase 1 (Superficie Lunar): Astronoma Lyra atras do protagonista (spawn x=96, chao y=272)
			_add_npc(container, "npc_lyra", Vector2(44.0, 272.0))
			# Escalonamento natural lunar em 2 saltos para Portal Desafio 2
			_add_natural_stone_platform(container, Vector2(268.0, 240.0), 58.0, "lunar")
			_add_natural_stone_platform(container, Vector2(332.0, 208.0), 74.0, "lunar")
			_add_portal(container, "challenge_lunar_combat", path, Vector2(332.0, 202.0))
			# Alcova elevada natural lunar para Bau Raro e Reliquia 3
			_add_natural_stone_platform(container, Vector2(540.0, 178.0), 108.0, "lunar")
			_add_secret(container, "secret_w2_1", Vector2(534.0, 158.0), Color("#c084fc"))
			_add_chest(container, "chest_w2_rare", "RARE", Vector2(526.0, 172.0))
			_add_relic(container, "relic_w2_fragment", Vector2(564.0, 158.0))

		"res://Scenes/world2_stage2.tscn":
			# Mundo 2 - Fase 2: Cofre Orbital elevado com degrau intermediario
			_add_natural_stone_platform(container, Vector2(226.0, 238.0), 58.0, "lunar")
			_add_natural_stone_platform(container, Vector2(328.0, 206.0), 138.0, "lunar")
			_add_barrier(container, "barrier_w2", Vector2(276.0, 198.0))
			_add_secret(container, "secret_w2_2", Vector2(342.0, 178.0), Color("#c084fc"))
			_add_chest(container, "chest_w2_spiritual", "SPIRITUAL", Vector2(338.0, 198.0))
			_add_relic(container, "relic_w2_astrolabe", Vector2(374.0, 178.0))

		"res://Scenes/world3_stage1.tscn":
			# Mundo 3 - Fase 1 (Nucleo da Terra): Ferreiro Ignis atras do protagonista (spawn x=96, chao y=272)
			_add_npc(container, "npc_ignis", Vector2(44.0, 272.0))
			# Escalonamento natural de basalto em 2 saltos para Portal Desafio 3
			_add_natural_stone_platform(container, Vector2(268.0, 240.0), 58.0, "core")
			_add_natural_stone_platform(container, Vector2(332.0, 208.0), 74.0, "core")
			_add_portal(container, "challenge_core_survival", path, Vector2(332.0, 202.0))
			# Alcova vulcanica elevada para Bau Raro e Reliquia 5
			_add_natural_stone_platform(container, Vector2(540.0, 180.0), 108.0, "core")
			_add_secret(container, "secret_w3_1", Vector2(534.0, 160.0), Color("#f97316"))
			_add_chest(container, "chest_w3_rare", "RARE", Vector2(526.0, 174.0))
			_add_relic(container, "relic_w3_ember", Vector2(564.0, 160.0))

		"res://Scenes/world3_stage2.tscn":
			# Mundo 3 - Fase 2: Altar da Forja elevado
			_add_natural_stone_platform(container, Vector2(226.0, 240.0), 58.0, "core")
			_add_natural_stone_platform(container, Vector2(328.0, 208.0), 138.0, "core")
			_add_barrier(container, "barrier_w3", Vector2(276.0, 200.0))
			_add_secret(container, "secret_w3_2", Vector2(342.0, 180.0), Color("#fbbf24"))
			_add_chest(container, "chest_w3_legendary", "LEGENDARY", Vector2(338.0, 200.0))
			_add_relic(container, "relic_w3_anvil", Vector2(374.0, 180.0))

		"res://Scenes/world4_stage1.tscn":
			# Mundo 4 - Fase 1 (Reino Aquatico): Oraculo Maris atras do protagonista (spawn x=96, chao y=288)
			_add_npc(container, "npc_maris", Vector2(44.0, 288.0))
			# Escalonamento natural de recife em 2 niveis para Portal Desafio 4
			_add_natural_stone_platform(container, Vector2(268.0, 256.0), 58.0, "aquatic")
			_add_natural_stone_platform(container, Vector2(332.0, 224.0), 74.0, "aquatic")
			_add_portal(container, "challenge_aquatic_kyra", path, Vector2(332.0, 218.0))
			# Gruta Coral elevada para Bau Comum e Perola Abissal
			_add_natural_stone_platform(container, Vector2(540.0, 174.0), 108.0, "aquatic")
			_add_secret(container, "secret_w4_1", Vector2(534.0, 154.0), Color("#06b6d4"))
			_add_chest(container, "chest_w4_common", "COMMON", Vector2(526.0, 168.0))
			_add_relic(container, "relic_w4_pearl", Vector2(564.0, 154.0))

		"res://Scenes/world4_stage2.tscn":
			# Mundo 4 - Fase 2: Templo Abissal elevado
			_add_natural_stone_platform(container, Vector2(328.0, 176.0), 138.0, "aquatic")
			_add_barrier(container, "barrier_w4", Vector2(276.0, 168.0))
			_add_secret(container, "secret_w4_2", Vector2(342.0, 148.0), Color("#06b6d4"))
			_add_chest(container, "chest_w4_legendary", "LEGENDARY", Vector2(338.0, 168.0))
			_add_relic(container, "relic_w4_trident", Vector2(374.0, 148.0))

		"res://Scenes/stage_3_depths.tscn":
			# Mundo 1 - Fase 3: Alcova elevada natural para Barreira Espiritual bonus
			_add_natural_stone_platform(container, Vector2(262.0, 276.0), 54.0, "depths")
			_add_natural_stone_platform(container, Vector2(342.0, 246.0), 108.0, "depths")
			_add_barrier(container, "barrier_w1_bonus", Vector2(312.0, 238.0))


static func add_two_step_portal_platforms(parent: Node, portal_pos: Vector2, biome: String) -> void:
	# Helper reutilizavel por lunar/core/aquatic_stage para criar escada natural de 2 saltos ate um portal elevado
	var deck_y: float = portal_pos.y + 18.0
	var step1_pos := Vector2(portal_pos.x - 62.0, deck_y + 32.0)
	var upper_pos := Vector2(portal_pos.x, deck_y)
	_add_natural_stone_platform(parent, step1_pos, 56.0, biome)
	_add_natural_stone_platform(parent, upper_pos, 72.0, biome)


static func _add_natural_stone_platform(parent: Node, pos: Vector2, width: float, biome: String = "cavern") -> void:
	var body := StaticBody2D.new()
	body.name = "NaturalRockLedge_%d_%d" % [int(pos.x), int(pos.y)]
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 14.0)
	col.shape = sh
	col.one_way_collision = true
	body.add_child(col)

	# Paleta natural 2.5D especifica do bioma (chanfro iluminado, face rochosa, sombra inferior e detalhe organico)
	var top_col := Color(0.28, 0.42, 0.60, 1.0)
	var body_col := Color(0.11, 0.16, 0.27, 0.98)
	var under_col := Color(0.05, 0.08, 0.14, 0.96)
	var rim_col := Color(0.38, 0.64, 0.86, 0.72)
	match biome:
		"crimson":
			top_col = Color(0.42, 0.22, 0.30, 1.0)
			body_col = Color(0.18, 0.09, 0.15, 0.98)
			under_col = Color(0.08, 0.04, 0.08, 0.96)
			rim_col = Color(0.84, 0.35, 0.48, 0.68)
		"depths":
			top_col = Color(0.26, 0.28, 0.48, 1.0)
			body_col = Color(0.10, 0.11, 0.22, 0.98)
			under_col = Color(0.04, 0.05, 0.11, 0.96)
			rim_col = Color(0.56, 0.52, 0.92, 0.68)
		"lunar":
			top_col = Color(0.46, 0.48, 0.64, 1.0)
			body_col = Color(0.18, 0.20, 0.31, 0.98)
			under_col = Color(0.08, 0.09, 0.16, 0.96)
			rim_col = Color(0.75, 0.58, 0.98, 0.72)
		"core":
			top_col = Color(0.38, 0.24, 0.18, 1.0)
			body_col = Color(0.16, 0.10, 0.09, 0.98)
			under_col = Color(0.08, 0.04, 0.04, 0.96)
			rim_col = Color(0.98, 0.48, 0.16, 0.76)
		"aquatic":
			top_col = Color(0.18, 0.44, 0.54, 1.0)
			body_col = Color(0.07, 0.20, 0.28, 0.98)
			under_col = Color(0.03, 0.10, 0.16, 0.96)
			rim_col = Color(0.16, 0.80, 0.88, 0.72)

	var half_w := width * 0.5
	# Sombra de profundidade 2.5D abaixo da plataforma
	var drop := ColorRect.new()
	drop.size = Vector2(width - 6.0, 5.0)
	drop.position = Vector2(-half_w + 3.0, 6.0)
	drop.color = Color(0.0, 0.0, 0.0, 0.34)
	body.add_child(drop)

	# Corpo principal da rocha
	var base := ColorRect.new()
	base.size = Vector2(width, 13.0)
	base.position = Vector2(-half_w, -6.0)
	base.color = body_col
	body.add_child(base)

	# Face inferior escurecida (espessura 2.5D)
	var under := ColorRect.new()
	under.size = Vector2(width - 4.0, 4.0)
	under.position = Vector2(-half_w + 2.0, 4.0)
	under.color = under_col
	body.add_child(under)

	# Chanfro superior iluminado
	var top := ColorRect.new()
	top.size = Vector2(width, 4.0)
	top.position = Vector2(-half_w, -6.0)
	top.color = top_col
	body.add_child(top)

	# Friso mineral sutil no topo
	var rim := ColorRect.new()
	rim.size = Vector2(width - 6.0, 1.0)
	rim.position = Vector2(-half_w + 3.0, -6.0)
	rim.color = rim_col
	body.add_child(rim)

	# Pedras/fissuras verticais sutis para visual organico (nunca caixa lisa)
	var segs: int = maxi(2, int(width / 24.0))
	for i: int in range(1, segs):
		var seam := ColorRect.new()
		var sx := -half_w + (width * float(i) / float(segs))
		seam.size = Vector2(1.0, 7.0)
		seam.position = Vector2(sx, -2.0)
		seam.color = Color(under_col.r, under_col.g, under_col.b, 0.72)
		body.add_child(seam)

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
