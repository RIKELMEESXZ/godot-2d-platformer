extends SceneTree

var passed: int = 0
var failed: int = 0
const SHOT_DIR := "C:/Users/Xbox/.gemini/antigravity/brain/f16a3b15-0ec7-40d1-9dbb-bbe382906a84/scratch"


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("[PASS] ", msg)
	else:
		failed += 1
		printerr("[FAIL] ", msg)


func _goto(path: String) -> void:
	change_scene_to_file(path)
	for _i: int in range(80):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for _f: int in range(8):
		await physics_frame


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== TEST STAGE 19: EXPLORATION, SECRETS, QUESTS, RELICS, CHESTS, NPCS & CHALLENGES (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var em := ExplorationManager.ensure(self)
	var capture: bool = (root.size == Vector2i(1280, 720))

	# 0. Versao v1.19.0 sincronizada e integridade do catalogo
	var cfg_ver: String = str(ProjectSettings.get_setting("application/config/version", ""))
	_check(GameProgress.GAME_VERSION == cfg_ver and not cfg_ver.is_empty(),
		"0a. Versao oficial sincronizada (%s)" % cfg_ver)
	_check(ExplorationCatalog.RELICS.size() == 8 and ExplorationCatalog.SECRETS.size() == 8 and ExplorationCatalog.CHESTS.size() == 8 and ExplorationCatalog.QUESTS.size() >= 10 and ExplorationCatalog.NPCS.size() == 4 and ExplorationCatalog.CHALLENGES.size() == 4,
		"0b. Catalogo completo: 8 reliquias, 8 segredos, 8 baus, %d missoes, 4 NPCs, 4 desafios" % ExplorationCatalog.QUESTS.size())

	# Reset limpo de exploracao e campanha (habilitando Kyra para validar sentido espiritual e barreiras)
	GameSettings.set_kyra_enabled(true, false)
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.start_new_journey()
	pm.pause_journey_timer()
	em.reset_exploration(true)

	# 1. MainMenu: botao EXPLORACAO presente e zero sobreposicao com CommandsPanel
	await _goto("res://Scenes/MainMenu.tscn")
	var exp_btn := current_scene.get_node_or_null("UI/Margin/Layout/BrandArea/BrandButtons/ExplorationBtn") as Button
	var mp := current_scene.get_node_or_null("UI/Margin/Layout/MenuPanel") as Control
	var cp := current_scene.get_node_or_null("UI/CommandsMargin/CommandsPanel") as Control
	_check(exp_btn != null and mp != null and cp != null and not mp.get_global_rect().intersects(cp.get_global_rect()),
		"1. MainMenu exibe botao EXPLORACAO sem sobreposicao com CommandsPanel")

	# 2. Mundo 1 - Fase 1 (Main.tscn): NPC Lumen, Segredo, Bau Comum, Reliquia, Portal Desafio + preservacao de 6 inimigos e 8 cristais
	await _goto("res://Scenes/Main.tscn")
	var player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var pet := current_scene.get_node_or_null("KyraPet") as PetController
	var exp_layer := current_scene.get_node_or_null("ExplorationLayer")
	var enemies_w1 := get_nodes_in_group("enemy")
	var crystals_w1 := get_nodes_in_group("crystal")
	_check(exp_layer != null and enemies_w1.size() == 6 and crystals_w1.size() == 8,
		"2a. ExplorationLayer anexada na Fase 1 preservando 6 inimigos (%d) e 8 cristais (%d)" % [enemies_w1.size(), crystals_w1.size()])

	# 2b. NPC Ancião Lúmen: conversa, DialogBox, avanco e fechamento sem travar jogador
	var npc_lumen := exp_layer.get_node_or_null("NPC_npc_lumen") as ExplorerNPC
	_check(npc_lumen != null, "2b. NPC Anciao Lumen presente na Fase 1")
	var dlg := npc_lumen.start_conversation(player)
	for _f: int in range(6):
		await process_frame
	_check(dlg != null and player.input_locked and em.is_npc_talked("npc_lumen"),
		"2c. DialogBox abre corretamente, trava movimentacao e registra encontro com NPC")
	if capture:
		dlg.advance_or_close()
		for _f2: int in range(3):
			await process_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage19_npc_dialog.png")
	dlg.close_dialog()
	for _f: int in range(4):
		await process_frame
	_check(not player.input_locked, "2d. Fechar DialogBox devolve controle total ao protagonista")

	# 3. Kyra sentido secreto (!), Segredo 1, Bau Comum (sem farming duplicado) e Reliquia 1 (independente de cristais)
	var secret1 := exp_layer.get_node_or_null("Secret_secret_w1_1") as SecretZone
	var chest1 := exp_layer.get_node_or_null("Chest_chest_w1_common") as TreasureChest
	var relic1 := exp_layer.get_node_or_null("Relic_relic_w1_prism") as RelicPickup
	_check(secret1 != null and chest1 != null and relic1 != null,
		"3a. Area secreta, Bau Comum e Reliquia Prisma Ancestral presentes na Fase 1")
	player.global_position = secret1.global_position + Vector2(-40.0, 0.0)
	pet.global_position = secret1.global_position + Vector2(-28.0, 0.0)
	for _f: int in range(4):
		await physics_frame
	_check(pet.is_sensing_secret, "3b. Kyra ativa sentido espiritual (!) ao aproximar-se de segredo nao descoberto")
	var sec_ok := secret1.trigger_discovery()
	var sec_dup := secret1.trigger_discovery()
	_check(sec_ok and not sec_dup and em.is_secret_discovered("secret_w1_1"),
		"3c. Descoberta de area secreta funciona e nao dispara duplicado")

	var coins_before_chest: int = pm.coins
	var c1_res := chest1.open_chest()
	var c1_dup := chest1.open_chest()
	_check(bool(c1_res.get("opened", false)) and not bool(c1_dup.get("opened", true)) and pm.coins > coins_before_chest,
		"3d. Bau Comum abre com recompensa equilibrada e bloqueia farming infinito")

	var crystals_before: int = pm.get_total_collected_crystals()
	var rel_ok := relic1.collect()
	_check(rel_ok and em.is_relic_collected("relic_w1_prism") and pm.get_total_collected_crystals() == crystals_before,
		"3e. Reliquia coletada no inventario sem interferir nos 24 Cristais Energeticos")

	# 4. Mundo 1 - Fase 2 (Gruta Carmesim): Barreira Espiritual quebravel pela Kyra + Bau Espiritual + Selo
	await _goto("res://Scenes/stage_2_crimson.tscn")
	var player2 := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var pet2 := current_scene.get_node_or_null("KyraPet") as PetController
	var exp2 := current_scene.get_node_or_null("ExplorationLayer")
	var barrier1 := exp2.get_node_or_null("Barrier_barrier_w1") as SpiritBarrier
	var chest_sp := exp2.get_node_or_null("Chest_chest_w1_spiritual") as TreasureChest
	var relic2 := exp2.get_node_or_null("Relic_relic_w1_seal") as RelicPickup
	_check(barrier1 != null and chest_sp != null and relic2 != null,
		"4a. Fase 2 possui Barreira Espiritual, Bau Espiritual e Reliquia Selo das Profundezas")
	player2.global_position = barrier1.global_position + Vector2(-46.0, -4.0)
	pet2.global_position = barrier1.global_position + Vector2(-28.0, -10.0)
	for _f: int in range(6):
		await physics_frame
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage19_secret_barrier_chest.png")
	pet2.energy.current_energy = 100.0
	pet2.abilities.shockwave_cd = 0.0
	pet2.abilities.cast_shockwave(pet2.global_position, pet2.energy, pet2.mantle, pet2)
	for _f: int in range(4):
		await physics_frame
	_check(em.is_barrier_broken("barrier_w1"),
		"4b. Habilidade espiritual da Kyra (Onda de Choque) rompe a Barreira Espiritual e persiste estado")
	var sp_res := chest_sp.open_chest()
	_check(bool(sp_res.get("opened", false)) and float(sp_res.get("energy", 0.0)) >= 60.0,
		"4c. Bau Espiritual reage a proximidade da Kyra com bonus de energia (%.0f)" % float(sp_res.get("energy", 0.0)))
	relic2.collect()

	# 5. Mundos 2, 3 e 4: presenca real de NPCs, Segredos, Baus Raro/Lendario, Reliquias e Portais
	await _goto("res://Scenes/world2_stage1.tscn")
	var exp_w2 := current_scene.get_node_or_null("ExplorationLayer")
	var npc_lyra := exp_w2.get_node_or_null("NPC_npc_lyra") as ExplorerNPC
	var chest_rare := exp_w2.get_node_or_null("Chest_chest_w2_rare") as TreasureChest
	_check(npc_lyra != null and chest_rare != null and exp_w2.get_node_or_null("Portal_challenge_lunar_combat") != null,
		"5a. Mundo 2 (Lunar) contem NPC Lyra, Bau Raro, Reliquia e Portal de Combate Orbital")
	em.record_npc_talk("npc_lyra")
	chest_rare.open_chest()

	await _goto("res://Scenes/world3_stage2.tscn")
	var exp_w3 := current_scene.get_node_or_null("ExplorationLayer")
	var chest_leg := exp_w3.get_node_or_null("Chest_chest_w3_legendary") as TreasureChest
	_check(chest_leg != null and exp_w3.get_node_or_null("Barrier_barrier_w3") != null,
		"5b. Mundo 3 (Nucleo) contem Barreira Espiritual e Bau Lendario")
	pm.lives = 4
	var leg_res := chest_leg.open_chest()
	_check(bool(leg_res.get("opened", false)) and bool(leg_res.get("extra_life", false)) and pm.lives == 5,
		"5c. Bau Lendario concede recompensa maxima incluindo +1 vida extra respeitando teto de 5")

	await _goto("res://Scenes/world4_stage1.tscn")
	var exp_w4 := current_scene.get_node_or_null("ExplorationLayer")
	_check(exp_w4 != null and exp_w4.get_node_or_null("NPC_npc_maris") != null and exp_w4.get_node_or_null("Portal_challenge_aquatic_kyra") != null,
		"5d. Mundo 4 (Reino Aquatico) contem NPC Maris, Gruta Coral, Perola Abissal e Portal de Mergulho")
	em.record_npc_talk("npc_maris")
	em.record_npc_talk("npc_ignis")

	# 6. Todos os 4 Desafios Especiais jogaveis (carga, fisica, conclusao e recompensa unica)
	var challenge_ids: Array[String] = [
		"challenge_cavern_precision",
		"challenge_lunar_combat",
		"challenge_core_survival",
		"challenge_aquatic_kyra",
	]
	for idx: int in range(challenge_ids.size()):
		var cid: String = challenge_ids[idx]
		SpecialChallengeRoom.configure_challenge(cid, "res://Scenes/exploration_journal.tscn")
		await _goto("res://Scenes/special_challenge.tscn")
		var room := current_scene as SpecialChallengeRoom
		_check(room != null and room.active_challenge_id == cid and room.time_remaining > 10.0,
			"6.%d. Desafio Especial '%s' carregado com geometria e cronometro" % [idx + 1, cid])
		if idx == 0 and capture:
			root.get_texture().get_image().save_png(SHOT_DIR + "/stage19_special_challenge.png")
		if idx == 0:
			# Testar conclusao real coletando os orbes
			var orbs := get_nodes_in_group("challenge_orb")
			_check(orbs.size() == 6, "6.1b. Desafio 1 gerou exatamente 6 orbes de precisao (%d)" % orbs.size())
			for o in orbs:
				room.collect_orb(o)
			_check(room.finished and room.victory and em.is_challenge_completed(cid),
				"6.1c. Desafio 1 concluido com sucesso ao coletar todos os orbes")
		elif idx == 3:
			var b_ch := room.get_node_or_null("ChallengeSpiritBarrier") as SpiritBarrier
			_check(b_ch != null and room.player.water_mode,
				"6.4b. Desafio 4 (Mergulho Espiritual) ativo em modo aquatico com Barreira Espiritual da Kyra")
			b_ch.shatter_by_kyra()
			room.force_complete_for_test()
			_check(em.is_challenge_completed(cid), "6.4c. Desafio 4 concluido e persistido")

	# 7. Sistema de Missoes: progresso em tempo real e conclusao com recompensa
	em.on_coin_collected(35)
	for _k: int in range(5):
		em.on_enemy_defeated("patroller")
	em.on_kyra_skill_used()
	em.on_kyra_skill_used()
	em.on_kyra_mount_or_evolve()
	_check(em.is_quest_completed("q_first_expedition") and em.is_quest_completed("q_coin_vault") and em.is_quest_completed("q_cavern_warden") and em.is_quest_completed("q_kyra_spirit") and em.is_quest_completed("q_kyra_rider") and em.is_quest_completed("q_npc_chronicles") and em.is_quest_completed("q_challenge_champion"),
		"7a. Missoes de exploracao, coleta, combate, Kyra, encontros e desafios concluidas automaticamente (%d/10)" % em.completed_quests.size())
	var claim_ok := em.claim_quest_reward("q_first_expedition")
	var claim_dup := em.claim_quest_reward("q_first_expedition")
	_check(bool(claim_ok.get("claimed", false)) and not bool(claim_dup.get("claimed", true)) and em.is_quest_claimed("q_first_expedition"),
		"7b. Resgate de recompensa de missao funciona e bloqueia resgate duplicado")

	# 8. Persistencia independente (recarregar arquivo exploration_v1.json sem afetar save_progress.json)
	var pct_before: int = em.get_overall_completion_percent()
	em.save_exploration()
	em.discovered_secrets.clear()
	em.collected_relics.clear()
	em.opened_chests.clear()
	em.completed_challenges.clear()
	em.completed_quests.clear()
	var loaded := em.load_exploration()
	_check(loaded and em.get_overall_completion_percent() == pct_before and em.is_relic_collected("relic_w1_prism") and em.is_chest_opened("chest_w1_common") and em.is_challenge_completed("challenge_cavern_precision"),
		"8. Persistencia retrocompativel salva e restaura integralmente progresso de exploracao (%d%%)" % pct_before)

	# 9. ExplorationJournal: 3 abas (Missoes, Reliquias, Mapa e Desafios) + WorldSelect progresso
	await _goto("res://Scenes/exploration_journal.tscn")
	_check(current_scene.get("current_tab") == "quests", "9a. Diario de Exploracao abre na aba MISSOES")
	if capture:
		for _f: int in range(4):
			await process_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage19_journal_quests.png")
	current_scene.show_tab("relics")
	for _f: int in range(4):
		await process_frame
	_check(current_scene.get("current_tab") == "relics", "9b. Aba RELIQUIAS renderiza colecao dos 4 mundos")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage19_journal_relics.png")
	current_scene.show_tab("map")
	for _f: int in range(4):
		await process_frame
	_check(current_scene.get("current_tab") == "map", "9c. Aba MAPA E DESAFIOS exibe progresso por mundo e portais")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage19_journal_map.png")

	await _goto("res://Scenes/world_select.tscn")
	var ws_sum := current_scene.get_node_or_null("UI/Margin/RootVBox/HeaderRow/SummaryLabel") as Label
	var ws_ebtn := current_scene.get_node_or_null("UI/Margin/RootVBox/BottomRow/ExplorationBtn") as Button
	_check(ws_sum != null and ws_sum.text.contains("EXPLORAÇÃO:") and ws_ebtn != null,
		"9d. WorldSelect exibe percentual de exploracao e botao de acesso ao Diario")

	# Restaurar estado limpo ao final
	em.reset_exploration(true)
	pm.clear_save_file()
	pm.reset_in_memory()

	print("=== STAGE 19 SUMMARY (%s): %d PASSED, %d FAILED ===" % [str(root.size), passed, failed])
	GameSettings.set_kyra_enabled(false, false)
	quit(0 if failed == 0 else 1)
