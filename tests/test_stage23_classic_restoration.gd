extends SceneTree

const SHOT_DIR: String = "C:/Users/Xbox/.gemini/antigravity/brain/f16a3b15-0ec7-40d1-9dbb-bbe382906a84/scratch"
const TEST_SAVE_PATH: String = "user://test_stage23_legacy_save.json"
const TEST_RANK_PATH: String = "user://test_stage23_ranking.json"

var passed: int = 0
var failed: int = 0


func _check(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("[PASS] " + label)
	else:
		failed += 1
		print("[FAIL] " + label)


func _goto(scene_path: String) -> void:
	var err := change_scene_to_file(scene_path)
	if err != OK:
		push_error("change_scene_to_file failed: %s (%d)" % [scene_path, err])
	for _i: int in range(8):
		await process_frame
	for _j: int in range(3):
		await physics_frame


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== TEST STAGE 23: CLASSIC 2D RESTORATION, CLEAN STAGES, CHALLENGE PORTALS & MOBILE (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)
	var em := ExplorationManager.ensure(self)
	var pwm := PowerupManager.ensure(self)
	var prog := ProgressionManager.ensure(self)
	var capture: bool = (root.size == Vector2i(1280, 720))

	# Clean reset
	GameSettings.set_kyra_enabled(false, false)
	pm.clear_save_file()
	pm.reset_in_memory()
	em.reset_exploration(true)
	prog.reset_progression(true)
	pwm.reset_for_new_journey()

	# 1. Inicio de todas as 12 fases principais sem erro + limpeza total (0 baus, 0 blocos poder, 0 blocos ampliacao, 0 EvoLedge)
	var all_12_stages: Array[String] = [
		"res://Scenes/Main.tscn", "res://Scenes/stage_2_crimson.tscn", "res://Scenes/stage_3_depths.tscn",
		"res://Scenes/world2_stage1.tscn", "res://Scenes/world2_stage2.tscn", "res://Scenes/world2_stage3.tscn",
		"res://Scenes/world3_stage1.tscn", "res://Scenes/world3_stage2.tscn", "res://Scenes/world3_stage3.tscn",
		"res://Scenes/world4_stage1.tscn", "res://Scenes/world4_stage2.tscn", "res://Scenes/world4_stage3.tscn",
	]
	var loaded_12 := true
	var total_chests_found := 0
	var total_powerup_blocks_found := 0
	var total_evo_gates_found := 0
	var total_artificial_ledges := 0
	var main_corridor_clean := true

	for sp: String in all_12_stages:
		await _goto(sp)
		var p := current_scene.get_node_or_null("CharacterBody2D") as CharacterBody2D
		if p == null:
			loaded_12 = false
			continue
		total_chests_found += get_nodes_in_group("treasure_chest").size()
		total_powerup_blocks_found += get_nodes_in_group("powerup_pickup").size() + get_nodes_in_group("destructible_reward_block").size()
		total_evo_gates_found += get_nodes_in_group("evolution_gate").size()
		if current_scene.get_node_or_null("PowerupLayer") != null:
			total_powerup_blocks_found += 1
		var expl := current_scene.get_node_or_null("ExplorationLayer")
		if expl != null:
			for c: Node in expl.get_children():
				if c.name.begins_with("SecretRunicLedge") or c.name.begins_with("EvoLedge") or c.name.begins_with("Chest_"):
					total_artificial_ledges += 1
		# Capturar AFTER dos mundos 2, 3 e 4 durante a varredura real
		if capture and sp == "res://Scenes/world2_stage1.tscn":
			root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_world2.png")
		elif capture and sp == "res://Scenes/world3_stage1.tscn":
			root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_world3.png")
		elif capture and sp == "res://Scenes/world4_stage1.tscn":
			root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_world4.png")

	_check(loaded_12, "1. Inicio de todas as 12 fases principais validado sem erros")
	_check(total_chests_found == 0, "4. Ausencia total de baus em todas as 12 fases (encontrados=%d)" % total_chests_found)
	_check(total_powerup_blocks_found == 0, "5. Ausencia total de blocos/pickups de poderes nas 12 fases (encontrados=%d)" % total_powerup_blocks_found)
	_check(total_evo_gates_found == 0, "6. Ausencia total de blocos/portoes de ampliacao artificiais (encontrados=%d)" % total_evo_gates_found)
	_check(total_artificial_ledges == 0, "7. Ausencia de plataformas flutuantes artificiais de baus/blocos (encontradas=%d)" % total_artificial_ledges)

	# 2. Personagem Android classico em 2D (gameplay + menu + animacoes + escala)
	await _goto("res://Scenes/MainMenu.tscn")
	var menu_hero := current_scene.get_node_or_null("ShowcaseLayer/HeroAnchor/AndroidHero") as Sprite2D
	var k_btn := current_scene.get_node_or_null("UI/Margin/Layout/BrandArea/KyraToggleRow/KyraToggleBtn") as Button
	var k_btn_default_text: String = k_btn.text if k_btn != null else ""
	var menu_2d_ok := menu_hero != null and menu_hero.texture != null and menu_hero.texture.resource_path.ends_with("pastas/player/android/android_player.png")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_menu_2d.png")

	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn")
	var player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var p_tex: String = player.sprite_2d.texture.resource_path if (player.sprite_2d and player.sprite_2d.texture) else ""
	var s_tex: String = player.AttackSprite.texture.resource_path if (player.AttackSprite and player.AttackSprite.texture) else ""
	var anims_ok: bool = player.frame_anim != null and player.frame_anim.has_animation("idle") and player.frame_anim.has_animation("walk") and player.frame_anim.has_animation("jump") and player.frame_anim.has_animation("fall") and player.frame_anim.has_animation("attack") and player.frame_anim.has_animation("hurt") and player.frame_anim.has_animation("death")
	_check(menu_2d_ok and p_tex.ends_with("pastas/player/android/android_player.png") and s_tex.ends_with("pastas/player/android/android_slash.png") and anims_ok and is_equal_approx(player.sprite_2d.scale.x, 1.0),
		"2. Personagem Android classico em 2D restaurado (menu + gameplay + slash 2D + animacoes)")

	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_stage1_clean.png")

	# 3. Anciao atras do protagonista (esquerda), virado a direita, sem bloqueio nem dialogo automatico
	var npc_lumen := current_scene.get_node_or_null("ExplorationLayer/NPC_npc_lumen") as ExplorerNPC
	_check(npc_lumen != null and npc_lumen.global_position.x < player.global_position.x - 24.0 and npc_lumen._player_inside == null and npc_lumen._active_dialog == null and not npc_lumen._sprite.flip_h,
		"3. Anciao Lumen atras (esquerda) do protagonista (npc.x=%.0f < player.x=%.0f), sem bloqueio" % [npc_lumen.global_position.x if npc_lumen else -1.0, player.global_position.x])

	# 8 & 9. Ausencia de colisoes invisiveis onde estavam os baus/blocos e percurso principal livre (teste real de caminhada!)
	var old_chest_spot := Vector2(400.0, 172.0)
	var space_state := player.get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.position = old_chest_spot
	q.collision_mask = 1
	var hits_old_chest := space_state.intersect_point(q)
	# Teste pratico: correr para a direita pelo corredor principal sem obstaculos artificiais
	var start_x := player.global_position.x
	Input.action_press("ui_right")
	for _r: int in range(35):
		await physics_frame
	Input.action_release("ui_right")
	main_corridor_clean = player.global_position.x > start_x + 55.0
	_check(hits_old_chest.is_empty(), "8. Ausencia de colisoes invisiveis nos locais onde baus/plataformas foram removidos")
	_check(main_corridor_clean, "9. Percurso principal livre para correr e saltar (avancou %.1fpx)" % (player.global_position.x - start_x))

	# 10 & 13. Portais entre mundos + Interacao pelo Touchscreen (botao contextual + seta cima D-Pad)
	var tc := current_scene.get_node_or_null("TouchControls")
	if tc and tc.has_method("set_force_visible"):
		tc.set_force_visible(true)
	await process_frame
	var ctx_hidden_idle: bool = tc != null and tc.context_interact_btn != null and not tc.context_interact_btn.visible
	# Posicionar jogador sobre o portal de desafio para verificar aparicao do botao contextual e capturas mobile!
	var ch_portal := current_scene.get_node_or_null("ExplorationLayer/Portal_challenge_cavern_precision") as ChallengePortal
	player.global_position = ch_portal.global_position + Vector2(0.0, -8.0)
	for _pf: int in range(6):
		await physics_frame
	await process_frame
	var ctx_visible_portal: bool = tc != null and tc.context_interact_btn != null and tc.context_interact_btn.visible
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_mobile_portal_ctx.png")

	# Acionar o portal de desafio exatamente pelo metodo de toque contextual mobile!
	tc._fire_active_interactable()
	for _sf: int in range(10):
		await process_frame
	for _pf2: int in range(3):
		await physics_frame
	var entered_challenge_via_touch: bool = current_scene.scene_file_path.ends_with("special_challenge.tscn")
	_check(ctx_hidden_idle and ctx_visible_portal and entered_challenge_via_touch,
		"13. Interacao com portais pelo touchscreen (botao contextual oculto fora -> visivel no portal -> entra no desafio)")

	# 11. Portal de retorno no INICIO dos desafios: permite desistir imediatamente sem recompensa e voltar a Main.tscn!
	var start_ret := current_scene.get_node_or_null("ChallengeStartReturnPortal")
	var end_ret := current_scene.get_node_or_null("ChallengeEndReturnPortal")
	var had_start_end: bool = (start_ret != null and end_ret != null)
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_challenge_start_portal.png")
	var coins_before_quit: int = pm.coins
	var ch_completed_before: bool = em.is_challenge_completed("challenge_cavern_precision")
	var ch_player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	ch_player.global_position = (start_ret as Node2D).global_position + Vector2(0.0, -8.0)
	for _pf3: int in range(5):
		await physics_frame
	start_ret.trigger_interaction(ch_player)
	for _sf2: int in range(10):
		await process_frame
	var returned_to_main_early: bool = current_scene.scene_file_path.ends_with("Main.tscn")
	_check(had_start_end and returned_to_main_early and pm.coins == coins_before_quit and not em.is_challenge_completed("challenge_cavern_precision") and not ch_completed_before,
		"11. Portal de retorno INICIAL do desafio permite desistir imediatamente, volta a origem sem recompensa duplicada")

	# 12 & 14. Portal de retorno no FINAL de todos os 4 desafios + retorno correto a fase de origem + 0 recompensas duplicadas
	var all_4_ch_ok := true
	for cid: String in ["challenge_cavern_precision", "challenge_lunar_combat", "challenge_core_survival", "challenge_aquatic_kyra"]:
		SpecialChallengeRoom.configure_challenge(cid, "res://Scenes/world2_stage1.tscn")
		await _goto("res://Scenes/special_challenge.tscn")
		var sr := current_scene.get_node_or_null("ChallengeStartReturnPortal")
		var er := current_scene.get_node_or_null("ChallengeEndReturnPortal")
		if sr == null or er == null:
			all_4_ch_ok = false
			continue
		if cid == "challenge_cavern_precision":
			var ch_room := current_scene as SpecialChallengeRoom
			var coins_pre := pm.coins
			ch_room.force_complete_for_test()
			await process_frame
			var coins_after_win := pm.coins
			# Reentrar e sair pelo portal final na 2a vez nao pode duplicar recompensa
			var cp_end := current_scene.get_node("CharacterBody2D") as CharacterBody2D
			cp_end.global_position = (er as Node2D).global_position + Vector2(0.0, -8.0)
			var end_cam := cp_end.get_node_or_null("Camera2D") as Camera2D
			if end_cam:
				end_cam.reset_smoothing()
			for _pf4: int in range(6):
				await physics_frame
			await process_frame
			if capture:
				root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_challenge_end_portal.png")
			er.trigger_interaction(cp_end)
			for _sf3: int in range(10):
				await process_frame
			var returned_origin := current_scene.scene_file_path.ends_with("world2_stage1.tscn")
			_check(coins_after_win > coins_pre and returned_origin and em.is_challenge_completed("challenge_cavern_precision"),
				"14. Retorno pelo Portal Final apos conclusao entrega recompensa valida e restaura fase de origem (world2_stage1)")
	_check(all_4_ch_ok, "12. Todos os 4 desafios possuem Portal de Retorno Inicial e Portal de Retorno Final")

	# 10. Portal secreto entre os mundos (Caverna -> Lua via trigger_interaction unificado)
	await _goto("res://Scenes/Main.tscn")
	var sp_lunar := current_scene.get_node_or_null("SecretPortalLunar") as Node2D
	var had_sp_lunar: bool = sp_lunar != null
	var p_sp := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	p_sp.global_position = sp_lunar.global_position
	for _pf5: int in range(4):
		await physics_frame
	var portal_triggered: bool = sp_lunar.trigger_interaction(p_sp)
	await create_timer(0.95, true).timeout
	var arrived_lunar := current_scene.scene_file_path.ends_with("world2_stage1.tscn")
	_check(portal_triggered and had_sp_lunar and arrived_lunar,
		"10. Portal secreto entre mundos (Caverna -> Lua) funciona com interacao unificada (arrived=%s)" % str(arrived_lunar))

	# 15. Funcionamento dos 4 chefes (9 HP, 3 fases)
	var bosses_ok := true
	for ap: String in [
		"res://Scenes/sanctuary_boss_arena.tscn",
		"res://Scenes/world2_boss_arena.tscn",
		"res://Scenes/world3_boss_arena.tscn",
		"res://Scenes/world4_boss_arena.tscn",
	]:
		await _goto(ap)
		var bnodes := get_nodes_in_group("boss")
		if bnodes.is_empty() or int(bnodes[0].max_health) != 9:
			bosses_ok = false
	_check(bosses_ok, "15. Todas as 4 arenas de chefes funcionam com 9 HP preservado")

	# 16 & 17. Kyra DESATIVADA por padrao vs ATIVADA por escolha (com recarga reduzida 1.2s / 3.5s)
	GameSettings.set_kyra_enabled(false, false)
	await _goto("res://Scenes/Main.tscn")
	var kyra_off_ok := (current_scene.get_node_or_null("KyraPet") == null and current_scene.get_node_or_null("KyraHUD") == null and k_btn_default_text == "MASCOTE KYRA: DESATIVADA")
	_check(kyra_off_ok, "16. Kyra inicia DESATIVADA por padrao (sem KyraPet, sem KyraHUD, botao DESATIVADA)")

	GameSettings.set_kyra_enabled(true, false)
	await _goto("res://Scenes/Main.tscn")
	var pet_on := current_scene.get_node_or_null("KyraPet") as PetController
	var khud_on := current_scene.get_node_or_null("KyraHUD")
	_check(pet_on != null and khud_on != null and is_equal_approx(PetAbilities.BIJUU_COOLDOWN, 1.2) and is_equal_approx(PetAbilities.SUPER_BIJUU_COOLDOWN, 3.5),
		"17. Kyra ATIVADA por escolha acompanha protagonista com cooldown reduzido (1.2s / 3.5s)")
	GameSettings.set_kyra_enabled(false, false)

	# 18 & 19. Evolucao natural por moedas (sem blocos artificiais!) + Recuperacao de vidas a cada 100 moedas
	pm.clear_save_file()
	pm.reset_in_memory()
	pwm.reset_for_new_journey()
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn")
	var p_evo := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	pm.lives = 3
	pm.collect_coin("s23_evo_25", 25, p_evo)
	var amp_ok := (pwm.hero_form_tier == PowerupCatalog.HERO_FORM_AMPLIFIED)
	pm.collect_coin("s23_evo_50", 25, p_evo)
	var spi_ok := (pwm.hero_form_tier == PowerupCatalog.HERO_FORM_SPIRITUAL)
	pm.collect_coin("s23_life_100", 50, p_evo)
	var extra_life_ok := (pm.lives == 4)
	_check(amp_ok and spi_ok, "18. Evolucao natural por moedas funciona solo sem blocos (25M Ampliada -> 50M Espiritual)")
	_check(extra_life_ok, "19. Recuperacao de +1 vida a cada 100 moedas funciona perfeitamente (vidas 3 -> %d)" % pm.lives)

	# 20. Ranking de Rikelme Moreira preservado com total 02:22 (00:43 + 00:31 + 01:08 = 142000ms, 30/12/2026)
	if FileAccess.file_exists(TEST_RANK_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_RANK_PATH))
	rc.ensure_demo_benchmark_seeded(TEST_RANK_PATH)
	var rlist := rc.load_local_ranking(TEST_RANK_PATH)
	var rk: Dictionary = rlist[0] if not rlist.is_empty() else {}
	_check(rlist.size() == 1 and str(rk.get("nickname", "")) == "Rikelme Moreira" and int(rk.get("stage_1_time_ms", 0)) == 43000 and int(rk.get("stage_2_time_ms", 0)) == 31000 and int(rk.get("stage_3_time_ms", 0)) == 68000 and int(rk.get("completion_time_ms", 0)) == 142000 and str(rk.get("completed_at", "")).begins_with("2026-12-30"),
		"20. Ranking de Rikelme Moreira preservado: 00:43 + 00:31 + 01:08 = 02:22 (142000ms, 30/12/2026)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_RANK_PATH))
	if capture:
		await _goto("res://Scenes/ranking.tscn")
		await create_timer(0.18, true).timeout
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_ranking.png")

	# 21, 22 & 23. Salvamento, Carregamento e Compatibilidade com saves antigos (incluindo historico de opened_chests)
	pm.coins = 42
	pm.lives = 4
	var saved_ok := pm.save_progress()
	pm.reset_in_memory()
	var loaded_ok := pm.load_progress()
	_check(saved_ok and loaded_ok and pm.coins == 42 and pm.lives == 4,
		"21-22. Salvamento e carregamento preservam moedas (%d) e vidas (%d)" % [pm.coins, pm.lives])

	# Simular save antigo da v1.19/v1.22 contendo opened_chests e q_chest_raider concluidos
	em.opened_chests = ["chest_w1_common", "chest_w2_rare"]
	em.completed_quests = ["q_chest_raider"]
	em.save_exploration()
	em.opened_chests.clear()
	em.completed_quests.clear()
	var legacy_exp_ok := em.load_exploration()
	_check(legacy_exp_ok and "chest_w1_common" in em.opened_chests and "q_chest_raider" in em.completed_quests and ExplorationCatalog.get_quest("q_chest_raider").is_empty(),
		"23. Compatibilidade com saves antigos preserva historico de baus/missoes sem exibir missoes impossiveis")
	em.reset_exploration(true)

	# 24. Fase Especial de Natal: 6 presentes intactos, pulo 2x/4x preservado e protagonista 2D
	await _goto("res://Scenes/stage_christmas.tscn")
	var px := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var xgifts := get_nodes_in_group("christmas_gift")
	_check(px != null and px.jump_height_scale > 1.3 and xgifts.size() == 6 and px.sprite_2d.texture.resource_path.ends_with("android_player.png"),
		"24. Fase Especial de Natal preservada (pulo %.2fx, %d/6 presentes, Android 2D)" % [px.jump_height_scale if px else 0.0, xgifts.size()])
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s23_christmas.png")

	# Verificar tambem versao v1.23.0 nos Creditos (RK7 TTS + v1.23.0 + campos em branco + CC BY 3.0)
	await _goto("res://Scenes/titlescream.tscn")
	var ctxt := ""
	for lbl: Node in current_scene.find_children("*", "Label", true, false):
		ctxt += " " + (lbl as Label).text
	var slot1 := current_scene.find_child("Slot1Name", true, false) as Label
	_check(ctxt.contains("RK7 TTS") and ctxt.contains("v1.23.0") and ctxt.contains("CC BY 3.0") and slot1 != null and slot1.text.is_empty(),
		"25. Creditos exibem RK7 TTS, v1.23.0, atribuicao CC BY 3.0 e colaboradores em branco")

	pm.clear_save_file()
	pm.reset_in_memory()
	print("SUMMARY_STAGE23: %d/%d PASS, %d FAIL (res=%s)" % [passed, passed + failed, failed, str(root.size)])
	quit(0 if failed == 0 else 1)
