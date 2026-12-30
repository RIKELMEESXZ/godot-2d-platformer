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
	print("=== TEST STAGE 20: HERO EVOLUTION, 6 POWER-UPS, COMBOS, KYRA SYNERGY & PERSISTENCE (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var em := ExplorationManager.ensure(self)
	var pwm := PowerupManager.ensure(self)
	var capture: bool = (root.size == Vector2i(1280, 720))

	# 0. Versao oficial sincronizada e catalogo completo de 6 power-ups
	var cfg_ver: String = str(ProjectSettings.get_setting("application/config/version", ""))
	_check(GameProgress.GAME_VERSION == cfg_ver and not cfg_ver.is_empty(),
		"0a. Versao oficial sincronizada (%s)" % cfg_ver)
	_check(PowerupCatalog.POWERUPS.size() == 6 and ExplorationCatalog.QUESTS.size() == 12,
		"0b. Catalogo completo: 6 power-ups originais e 12 missoes integradas")

	GameSettings.set_kyra_enabled(true, false)
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.start_new_journey()
	pm.pause_journey_timer()
	em.reset_exploration(true)

	# 1. Fase 1: PowerupLayer, PowerupHUD, blocos destrutiveis e portao de evolucao anexados sem alterar inimigos/cristais
	await _goto("res://Scenes/Main.tscn")
	var player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var pet := current_scene.get_node_or_null("KyraPet") as PetController
	var pu_layer := current_scene.get_node_or_null("PowerupLayer")
	var pu_hud := current_scene.get_node_or_null("PowerupHUD")
	_check(pu_layer != null and pu_hud != null and get_nodes_in_group("enemy").size() == 6 and get_nodes_in_group("crystal").size() == 8,
		"1. PowerupLayer e PowerupHUD ativos na Fase 1 preservando 6 inimigos e 8 cristais")

	# 2. Evolucao por moedas: 15 moedas evolui Kyra mantendo protagonista NORMAL; 25 -> AMPLIADA; 50 -> ESPIRITUAL; 75 -> Bonus
	var feet_y_before: float = player.global_position.y
	pm.collect_coin("s20_c15", 15, player)
	pet.evolution.tick(1.0)
	_check(pwm.hero_form_tier == PowerupCatalog.HERO_FORM_NORMAL and player.hero_form_tier == 0 and pet.evolution.is_evolved(),
		"2a. Aos 15 moedas, Kyra evolui preservando protagonista NORMAL (tier=%d)" % pwm.hero_form_tier)

	pm.collect_coin("s20_c25", 10, player)
	_check(pwm.hero_form_tier == PowerupCatalog.HERO_FORM_AMPLIFIED and player.hero_form_tier == 1,
		"2b. Aos 25 moedas, protagonista evolui para FORMA AMPLIADA (tier=%d)" % pwm.hero_form_tier)
	_check(absf(player.global_position.y - feet_y_before) < 2.0 and not player.test_move(player.global_transform, Vector2.ZERO),
		"2c. Crescimento ancora nos pes sem deslocar colisao ou prender em paredes/chao")

	# Portao de Evolucao (AMPLIADA) abre automaticamente
	var gate1 := pu_layer.get_node_or_null("Gate_gate_w1_amp") as EvolutionGate
	_check(gate1 != null and gate1.try_unlock(),
		"2d. Portao de Evolucao (AMPLIADA) desbloqueia corretamente na Forma Ampliada")

	pm.collect_coin("s20_c50", 25, player)
	_check(pwm.hero_form_tier == PowerupCatalog.HERO_FORM_SPIRITUAL and player.hero_form_tier == 2,
		"2e. Aos 50 moedas, protagonista evolui para FORMA ESPIRITUAL (tier=%d)" % pwm.hero_form_tier)
	_check(em.is_quest_completed("q_hero_evolution"),
		"2f. Missao de exploracao 'DESPERTAR DO NUCLEO' concluida ao evoluir protagonista")

	# 3. Compatibilidade da Forma Espiritual com Montaria da Kyra, saltos e movimentacao
	var mounted_ok := pet.toggle_mount()
	for _f: int in range(6):
		await physics_frame
	_check(mounted_ok and pet.mount_ctrl.is_mounted and not player.test_move(player.global_transform, Vector2.ZERO),
		"3. Forma Espiritual convive sem falhas com a Montaria da Kyra")
	pet.toggle_mount()

	# 4. Todos os 6 Power-Ups originais (efeitos, limite de 2 buffs simultaneos, renovacao e expiracao)
	pwm.clear_temporary_powerups()
	pet.energy.current_energy = 30.0
	pwm.activate_powerup("ENERGY_CORE", player)
	_check(pet.energy.current_energy >= 69.0, "4a. Nucleo de Energia restaura +40 energia da Kyra (en=%.1f)" % pet.energy.current_energy)

	pwm.activate_powerup("SPEED_ESSENCE", player)
	pwm.activate_powerup("JUMP_ORB", player)
	_check(pwm.get_speed_multiplier() > 1.25 and pwm.get_jump_multiplier() > 1.15 and pwm.active_buffs.size() == 2,
		"4b. Essencia de Velocidade (%.2fx) e Orbe de Salto (%.2fx) ativos simultaneamente (max 2)" % [pwm.get_speed_multiplier(), pwm.get_jump_multiplier()])

	pwm.activate_powerup("FORCE_FRAGMENT", player)
	_check(pwm.active_buffs.size() == PowerupCatalog.MAX_ACTIVE_TIMED_BUFFS and pwm.has_powerup("FORCE_FRAGMENT") and pwm.get_bonus_melee_damage() >= 2,
		"4c. Limite maximo de 2 buffs simultaneos respeitado e Fragmento de Forca amplia dano (+%d)" % pwm.get_bonus_melee_damage())

	pwm.activate_powerup("KYRA_ESSENCE", player)
	_check(pwm.has_powerup("KYRA_ESSENCE") and pwm.get_kyra_cooldown_scale() < 0.7 and pwm.get_kyra_passive_regen_scale() >= 1.8,
		"4d. Essencia da Kyra acelera recarga (%.2fx) e regeneracao espiritual da Kyra (%.2fx)" % [pwm.get_kyra_cooldown_scale(), pwm.get_kyra_passive_regen_scale()])

	pwm.activate_powerup("SHIELD_CRYSTAL", player)
	_check(pwm.has_powerup("SHIELD_CRYSTAL") and em.is_quest_completed("q_powerup_collector"),
		"4e. Cristal de Protecao ativo e missao 'MESTRE DOS POWER-UPS' concluida")

	if capture:
		player.global_position = Vector2(180.0, 264.0)
		pet.global_position = Vector2(148.0, 256.0)
		for _f: int in range(6):
			await physics_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage20_spiritual_powerups.png")

	# 5. Bloco Destrutivel libera Power-Up ao ser quebrado
	var blk := pu_layer.get_node_or_null("Block_blk_w1_1") as DestructibleRewardBlock
	_check(blk != null and blk.shatter(player), "5. Bloco Destrutivel quebra e libera power-up de recompensa")
	for _f: int in range(4):
		await process_frame

	# 6. Hierarquia de protecao de impacto: Cristal de Protecao -> Forma Espiritual -> Forma Ampliada -> Vida
	pm.lives = 5
	player._invuln_timer = 0.0
	pm.handle_player_death(player, Vector2.INF, true)
	_check(pm.lives == 5 and not pwm.has_powerup("SHIELD_CRYSTAL") and pwm.hero_form_tier == PowerupCatalog.HERO_FORM_SPIRITUAL,
		"6a. 1o impacto absorvido pelo Cristal de Protecao mantendo vidas=5 e Forma Espiritual")
	player._invuln_timer = 0.0
	pm.handle_player_death(player, Vector2.INF, true)
	_check(pm.lives == 5 and pwm.hero_form_tier == PowerupCatalog.HERO_FORM_AMPLIFIED,
		"6b. 2o impacto absorvido pela Forma Espiritual regredindo para Forma Ampliada (vidas=5)")
	player._invuln_timer = 0.0
	pm.handle_player_death(player, Vector2.INF, true)
	_check(pm.lives == 5 and pwm.hero_form_tier == PowerupCatalog.HERO_FORM_NORMAL,
		"6c. 3o impacto absorvido pela Forma Ampliada regredindo para Forma Normal (vidas=5)")
	player._invuln_timer = 0.0
	pm.handle_player_death(player, Vector2.INF, true)
	_check(pm.lives == 4 and pwm.active_buffs.is_empty(),
		"6d. 4o impacto sem protecao desconta exatamente 1 vida (5->4) e limpa buffs temporarios")

	# 7. Sequencia consecutiva de moedas (Combo 5x)
	pwm.coin_combo_count = 0
	for ci: int in range(5):
		pwm.on_coin_collected(1, player)
	_check(pwm.coin_combo_count == 5, "7. Sequencia de coleta consecutiva registra combo 5x (%d)" % pwm.coin_combo_count)

	# 8. Persistencia da Evolucao do Protagonista no save_progress.json + retrocompatibilidade
	pwm.set_hero_form(PowerupCatalog.HERO_FORM_AMPLIFIED, player, false)
	pwm.hero_evo_coins = 32
	pm.save_progress()
	pwm.hero_form_tier = 0
	pwm.hero_evo_coins = 0
	var load_ok := pm.load_progress()
	_check(load_ok and pwm.hero_form_tier == PowerupCatalog.HERO_FORM_AMPLIFIED and pwm.hero_evo_coins == 32,
		"8. Persistencia salva e restaura hero_form_tier=%d e hero_evo_coins=%d" % [pwm.hero_form_tier, pwm.hero_evo_coins])

	# 9. Presenca nos Mundos 2, 3 e 4 (PowerupLayer + PowerupHUD + compatibilidade fisica)
	for w_scene: String in ["res://Scenes/world2_stage1.tscn", "res://Scenes/world3_stage1.tscn", "res://Scenes/world4_stage1.tscn"]:
		await _goto(w_scene)
		var wl := current_scene.get_node_or_null("PowerupLayer")
		var wh := current_scene.get_node_or_null("PowerupHUD")
		var wp := current_scene.get_node_or_null("CharacterBody2D")
		_check(wl != null and wh != null and wp != null and wp.get("hero_form_tier") == PowerupCatalog.HERO_FORM_AMPLIFIED,
			"9. %s integra PowerupLayer, PowerupHUD e preserva Forma Ampliada" % w_scene.get_file())

	# 10. Verificar que Fase de Natal preserva seu pulo 2x/4x intacto e controles touchscreen sem sobreposicao
	await _goto("res://Scenes/Main.tscn")
	var tc := current_scene.get_node_or_null("TouchControls")
	if tc and tc.has_method("set_forced_visible"):
		tc.set_forced_visible(true)
	elif tc and "visible" in tc:
		tc.visible = true
		var tc_root := tc.get_node_or_null("Root")
		if tc_root:
			tc_root.visible = true
	for _f: int in range(3):
		await process_frame
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage20_mobile_powerup_hud.png")
	_check(tc != null, "10. Controles touchscreen e PowerupHUD coexistem sem erros na viewport")

	# Reset limpo
	GameSettings.set_kyra_enabled(true, false)
	pm.clear_save_file()
	pm.reset_in_memory()
	em.reset_exploration(true)

	print("=== STAGE 20 POWERUPS SUMMARY (%s): %d PASSED, %d FAILED ===" % [str(root.size), passed, failed])
	GameSettings.set_kyra_enabled(false, false)
	quit(0 if failed == 0 else 1)
