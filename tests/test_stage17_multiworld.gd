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
	for _i: int in range(70):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for _f: int in range(6):
		await physics_frame


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== TEST STAGE 17: MULTI-WORLD, COINS, GROWTH, SHIELD, STOMP, D-PAD & PROCEDURAL (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var capture := (root.size == Vector2i(1280, 720))

	# 0. Reset limpo de teste
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.unlocked_worlds = ["world_1", "world_2"]
	pm.completed_world_stages = []
	pm.world_badges = []
	pm.total_coins_lifetime = 0
	pm.save_profile()

	# 1. Versao oficial sincronizada
	var cfg_ver := str(ProjectSettings.get_setting("application/config/version", ""))
	_check(GameProgress.GAME_VERSION == cfg_ver and not cfg_ver.is_empty(),
		"Versao oficial sincronizada entre project.godot e GameProgress (%s)" % cfg_ver)

	# 2. Menu Principal: botao MUNDOS presente e MenuPanel cabe em 640x320 sem corte
	await _goto("res://Scenes/MainMenu.tscn")
	var menu_panel := current_scene.find_child("MenuPanel", true, false) as Control
	var worlds_btn := current_scene.find_child("worlds_btn", true, false) as Button
	_check(worlds_btn != null and worlds_btn.visible, "Botao MUNDOS presente e visivel no Menu Principal")
	_check(menu_panel != null and menu_panel.size.y <= 316.0,
		"MenuPanel com MUNDOS cabe em 640x320 (h=%.1f)" % (menu_panel.size.y if menu_panel else -1.0))
	if capture:
		await create_timer(0.5, true).timeout
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_main_menu.png")

	# 3. Tela MUNDOS (WorldSelect): Mundo 1 e 2 jogaveis, Mundo 3 e 4 marcados honestamente Em Breve
	worlds_btn.pressed.emit()
	for _i: int in range(60):
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with("world_select.tscn"):
			break
	await create_timer(0.25, true).timeout
	_check(current_scene != null and current_scene.scene_file_path.ends_with("world_select.tscn"),
		"Botao MUNDOS abre Scenes/world_select.tscn")
	var playable_ids := WorldRegistry.get_playable_world_ids()
	_check(playable_ids == ["world_1", "world_2", "world_3", "world_4"] and WorldRegistry.WORLDS.size() == 4,
		"WorldRegistry registra todos os 4 mundos jogaveis (%s)" % str(playable_ids))
	var grid := current_scene.get_node_or_null("UI/Margin/RootVBox/WorldsGrid") as GridContainer
	_check(grid != null and grid.get_child_count() == 4, "WorldSelect renderiza 4 cards de mundo")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_world_select.png")

	# 4. Fase 1: Moedas (100 = +1 vida com sobra preservada), Forma Ampliada + teto + absorcao, Escudo, Pulo sobre inimigo (Stomp), Portal Secreto
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn")
	var player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var hud := current_scene.get_node("HUD")
	var coins_in_s1 := get_nodes_in_group("coin")
	_check(coins_in_s1.size() >= 10, "Fase 1 contem moedas douradas colecionaveis (%d)" % coins_in_s1.size())
	_check(hud.get("_coin_label") != null, "HUD exibe contador de moedas separado dos 24 cristais")

	# 4a. Economia de moedas: 100 moedas = +1 vida preservando excedente, e bloqueado em modo treino/revanche
	pm.lives = 3
	pm.coins = 0
	pm.stage_coins_earned = 0
	pm.is_player_grown = false
	var res_105 := pm.collect_coin("test_coin_105", 105, player)
	_check(pm.lives == 4 and pm.coins == 5 and int(res_105["extra_lives"]) == 1,
		"105 moedas concedem +1 vida (3->4) e preservam 5 moedas excedentes (lives=%d, coins=%d)" % [pm.lives, pm.coins])

	# Deduplicacao de coin_id
	var dup_res := pm.collect_coin("test_coin_105", 50, player)
	_check(not bool(dup_res["collected"]) and pm.coins == 5, "Coin ID duplicado nao e contabilizado duas vezes")

	# Bloqueio de vida extra em modo practice / rematch
	pm.practice_mode = "boss_rematch"
	pm.lives = 3
	pm.coins = 95
	var prac_res := pm.collect_coin("test_coin_rematch", 10, player)
	_check(pm.lives == 3 and int(prac_res["extra_lives"]) == 0,
		"Moedas em modo Revanche/Treino NAO concedem vidas extras (lives=%d)" % pm.lives)
	pm.practice_mode = ""

	# 4b. Forma Ampliada direta (API try_grow preservada) + absorcao de 1 impacto sem perder vida
	player.try_grow(true)
	await create_timer(0.08, true).timeout
	_check(player.is_grown and absf(player.sprite_2d.scale.y - player._base_sprite_scale.y * 1.25) < 0.05,
		"Personagem cresceu para Forma Ampliada via try_grow (sprite_scale=%s)" % str(player.sprite_2d.scale))
	var lives_before_absorb := pm.lives
	player._invuln_timer = 0.0
	pm._death_locked = false
	pm.handle_player_death(player, player.global_position + Vector2(-40, 0), true)
	_check(pm.lives == lives_before_absorb and not player.is_grown and player.is_invulnerable(),
		"Forma Ampliada absorve 1 impacto, encolhe e aplica invulnerabilidade sem descontar vida")

	# 4c. Escudo frontal: bloqueia ataque frontal, tem energia finita e NAO e invulnerabilidade permanente
	player._invuln_timer = 0.0
	player.look_dir = Vector2.RIGHT
	player._shield_active = true
	player._shield_energy = player.SHIELD_MAX_ENERGY
	var blocked_front: bool = player.is_shield_blocking_from(player.global_position + Vector2(36, 0))
	var blocked_back: bool = player.is_shield_blocking_from(player.global_position + Vector2(-36, 0))
	_check(blocked_front and not blocked_back, "Escudo bloqueia impactos frontais e deixa costas vulneraveis")
	var e_before: float = float(player._shield_energy)
	pm._death_locked = false
	pm.handle_player_death(player, player.global_position + Vector2(32, 0), true)
	_check(pm.lives == lives_before_absorb and player._shield_energy < e_before,
		"Impacto bloqueado pelo Escudo nao desconta vida e consome energia (%.2f -> %.2f)" % [e_before, player._shield_energy])
	# Quebra de guarda gera lockout
	player._shield_energy = 0.1
	player.on_shield_blocked()
	_check(player._shield_lockout_timer > 0.0 and not player._shield_active,
		"Escudo esgotado entra em recarga/lockout (%.2fs) — nunca invulneravel permanentemente" % player._shield_lockout_timer)

	# 4d. Stomp (pulo sobre inimigo pisavel) vs nao-pisavel
	var patroller := current_scene.get_node_or_null("GroundPatroller1")
	_check(patroller != null, "GroundPatroller1 encontrado na Fase 1 para teste de stomp")
	var pat_hp_before: int = patroller.health
	player._invuln_timer = 0.0
	player.global_position = patroller.global_position + Vector2(0, -24)
	player.velocity.y = 140.0
	var stomped: bool = player.try_stomp_enemy(patroller)
	_check(stomped and patroller.health == pat_hp_before - 1 and player.velocity.y < -150.0,
		"Stomp sobre Patrulheiro causa 1 dano (%d->%d) e aplica quique (vy=%.1f)" % [pat_hp_before, patroller.health, player.velocity.y])

	# 4e. Controles Touch 4-Way D-Pad + Espada + Escudo + Pulo + Dash sem sobreposicao
	var tc := current_scene.get_node("TouchControls")
	tc.set_touch_enabled(true)
	await process_frame
	var btns: Array[Control] = [
		tc.left_btn, tc.right_btn, tc.up_btn, tc.down_btn,
		tc.attack_btn, tc.shield_btn, tc.jump_btn, tc.dash_btn, tc.pause_btn
	]
	var overlap_found := false
	for a: int in range(btns.size()):
		for b: int in range(a + 1, btns.size()):
			var ra: Rect2 = btns[a].get_global_rect()
			var rb: Rect2 = btns[b].get_global_rect()
			if ra.intersects(rb):
				overlap_found = true
				printerr("Overlap entre %s %s e %s %s" % [btns[a].name, str(ra), btns[b].name, str(rb)])
	_check(not overlap_found, "Todos os 9 botoes touchscreen (D-Pad 4-direcoes + Espada/Escudo/Pulo/Dash/Pausa) sem sobreposicao")
	if capture:
		player.global_position = Vector2(180, 250)
		player._shield_active = true
		player._shield_energy = player.SHIELD_MAX_ENERGY
		player._shield_lockout_timer = 0.0
		player._update_shield_visual()
		await physics_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_controls_dpad_shield.png")
	tc.set_touch_enabled(false)

	# 4f. Portal Secreto na Fase 1 leva ao Mundo 2 preservando moedas e cristais
	var sportal := current_scene.get_node_or_null("SecretPortalLunar")
	_check(sportal != null, "Portal Secreto para Superficie Lunar presente na Fase 1")

	# 5. Mundo 2 — Superficie Lunar: todas as 3 fases jogaveis + gravidade baixa + 3 inimigos novos
	for stage_path: String in ["res://Scenes/world2_stage1.tscn", "res://Scenes/world2_stage2.tscn", "res://Scenes/world2_stage3.tscn"]:
		await _goto(stage_path)
		var l_player := current_scene.get_node_or_null("CharacterBody2D") as CharacterBody2D
		var l_enemies := get_nodes_in_group("enemy")
		var l_coins := get_nodes_in_group("coin")
		_check(l_player != null and absf(l_player.gravity_scale - 0.56) < 0.02,
			"%s carregada com baixa gravidade lunar (%.2f)" % [stage_path.get_file(), l_player.gravity_scale if l_player else -1.0])
		_check(l_enemies.size() >= 4 and l_coins.size() >= 15,
			"%s possui inimigos lunares (%d) e moedas (%d)" % [stage_path.get_file(), l_enemies.size(), l_coins.size()])
		if capture and stage_path.ends_with("world2_stage1.tscn"):
			if is_instance_valid(pm._toast_layer):
				pm._toast_layer.queue_free()
			await process_frame
			root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_world2_lunar.png")

	# Verificar stomp em LunarJumper (pisavel) vs CosmicSentinel (nao pisavel)
	await _goto("res://Scenes/world2_stage1.tscn")
	var w2_player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var jumper_ok := false
	var cosmic_blocked := false
	for e in get_nodes_in_group("enemy"):
		if e.name.contains("LunarJumper") and not jumper_ok:
			w2_player.global_position = e.global_position + Vector2(0, -24)
			w2_player.velocity.y = 130.0
			jumper_ok = w2_player.try_stomp_enemy(e)
		elif e.name.contains("CosmicSentinel") and not cosmic_blocked:
			w2_player.global_position = e.global_position + Vector2(0, -24)
			w2_player.velocity.y = 130.0
			cosmic_blocked = not w2_player.try_stomp_enemy(e)
	_check(jumper_ok and cosmic_blocked,
		"Mundo 2: Saltador Alienigena e pisavel e Sentinela Cosmica blindada bloqueia stomp")

	# 6. Arena Lunar — Chefe Guardiao Orbital (9 HP, 3 fases, cooldown 3.0s, derrota salva selo CONQUISTADOR LUNAR)
	await _goto("res://Scenes/world2_boss_arena.tscn")
	var og := current_scene.get_node_or_null("OrbitalGuardian")
	var bhud := current_scene.get_node_or_null("BossHUD")
	_check(og != null and og.max_health == 9 and bhud != null and bhud.name_label.text == "GUARDIÃO ORBITAL",
		"Arena Lunar carrega Guardiao Orbital com 9 HP e BossHUD integrado (%s)" % (bhud.name_label.text if bhud else "null"))
	var fired_first: bool = og.fire_orbital_orb()
	var fired_dup: bool = og.fire_orbital_orb()
	_check(fired_first and not fired_dup,
		"Guardiao Orbital respeita intervalo minimo global de 3.0s sem disparos duplicados")
	if capture:
		if is_instance_valid(pm._toast_layer):
			pm._toast_layer.queue_free()
		await create_timer(0.25, true).timeout
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_world2_boss.png")

	# Derrotar o chefe (9 de dano) e verificar conclusao do Mundo 2
	for hit_idx: int in range(9):
		og._hit_invuln = 0.0
		og.take_attack_damage(1, 900 + hit_idx)
	await create_timer(1.15, true).timeout
	_check(pm.is_world_stage_completed("world_2_boss") and "lunar_conqueror" in pm.world_badges,
		"Derrotar Guardiao Orbital registra conclusao do Mundo 2 e selo CONQUISTADOR LUNAR")

	# 7. Fase Procedural com Seed Reprodutivel (Caverna e Lunar)
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	ProcScript.configure_next_run(424242, "lunar")
	await _goto("res://Scenes/procedural_stage.tscn")
	var sig_a: String = current_scene.generated_layout_signature
	if capture:
		if is_instance_valid(pm._toast_layer):
			pm._toast_layer.queue_free()
		await process_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_procedural.png")

	ProcScript.configure_next_run(424242, "lunar")
	await _goto("res://Scenes/procedural_stage.tscn")
	var sig_b: String = current_scene.generated_layout_signature

	ProcScript.configure_next_run(987654, "cavern")
	await _goto("res://Scenes/procedural_stage.tscn")
	var sig_c: String = current_scene.generated_layout_signature

	_check(not sig_a.is_empty() and sig_a == sig_b and sig_a != sig_c,
		"Gerador Procedural e 100%% deterministico para a mesma seed e distinto entre seeds")

	# 8. Documento de Analise do Ranking Global presente
	_check(FileAccess.file_exists("res://docs/RANKING_GLOBAL_ANALISE.md"),
		"Analise tecnica do Ranking Global presente em docs/RANKING_GLOBAL_ANALISE.md")

	# Limpar estado de teste
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.completed_world_stages = []
	pm.world_badges = []
	pm.total_coins_lifetime = 0
	pm.save_profile()
	print("=== STAGE 17 SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
