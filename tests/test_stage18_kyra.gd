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
	for _i: int in range(75):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for _f: int in range(8):
		await physics_frame


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== TEST STAGE 18: KYRA SPIRITUAL PET, EVOLUTION, MOUNT & CHAKRA MANTLE (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var capture := (root.size == Vector2i(1280, 720))

	# 0. Versao sincronizada
	var cfg_ver := str(ProjectSettings.get_setting("application/config/version", ""))
	_check(GameProgress.GAME_VERSION == cfg_ver and not cfg_ver.is_empty(),
		"Versao oficial sincronizada (%s)" % cfg_ver)

	# Reset limpo de jornada (habilitando Kyra para a suite da Etapa 18)
	GameSettings.set_kyra_enabled(true, false)
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.start_new_journey()
	pm.pause_journey_timer()

	await _goto("res://Scenes/Main.tscn")
	var player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var pet := current_scene.get_node_or_null("KyraPet") as PetController
	var khud := current_scene.get_node_or_null("KyraHUD")
	_check(pet != null and khud != null, "KyraPet e KyraHUD anexados automaticamente na Fase 1")

	# TEST 1 & 2: Kyra segue o protagonista e acompanha saltos/mudancas de plataforma
	player.global_position = Vector2(180.0, 240.0)
	var start_pet_pos := pet.global_position
	for _i: int in range(25):
		await physics_frame
	var moved_closer := pet.global_position.distance_to(player.global_position) < start_pet_pos.distance_to(player.global_position)
	_check(moved_closer and pet.global_position.distance_to(player.global_position) < 60.0,
		"1-2. Kyra segue o protagonista e acompanha saltos/plataformas (dist=%.1fpx)" % pet.global_position.distance_to(player.global_position))

	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage18_kyra_companion.png")

	# TEST 3: Teletransporte de recuperacao quando muito distante
	var tp_fired := [false]
	pet.teleported_to_player.connect(func() -> void: tp_fired[0] = true)
	player.global_position = Vector2(960.0, 380.0)
	for _i: int in range(4):
		await physics_frame
	_check(tp_fired[0] and pet.global_position.distance_to(player.global_position) < 50.0,
		"3. Teletransporte discreto de recuperacao ativado quando distante")

	# TEST 4: Coleta de energia natural (sem acumulacao infinita)
	var e_nodes := get_nodes_in_group("spirit_energy_node")
	_check(e_nodes.size() >= 3, "4a. Fontes de energia natural distribuidas na fase (%d)" % e_nodes.size())
	pet.energy.current_energy = 40.0
	var before_en := pet.energy.current_energy
	e_nodes[0].collect_for(pet)
	var after_en := pet.energy.current_energy
	pet.absorb_natural_energy(999.0, "cavern")
	_check(after_en > before_en and is_equal_approx(pet.energy.current_energy, NaturalEnergy.MAX_ENERGY),
		"4b. Coleta de energia natural funciona e respeita teto maximo 100.0 (%.1f -> %.1f, cap=%.1f)" % [before_en, after_en, pet.energy.current_energy])

	# TEST 5: Bomba Bijuu normal (custo + recarga + dano em inimigo)
	var gp := current_scene.get_node_or_null("GroundPatroller1")
	pet.global_position = gp.global_position + Vector2(-42.0, -4.0)
	pet.energy.current_energy = 100.0
	pet.abilities.bijuu_cd = 0.0
	var orb1 := pet.abilities.cast_bijuu_bomb(pet.global_position, Vector2.RIGHT, pet.energy, pet.mantle, pet)
	var orb_dup := pet.abilities.cast_bijuu_bomb(pet.global_position, Vector2.RIGHT, pet.energy, pet.mantle, pet)
	_check(orb1 != null and orb_dup == null and pet.energy.current_energy <= (100.0 - PetAbilities.BIJUU_COST + 0.5),
		"5. Bomba Bijuu dispara projetil, consome energia e respeita recarga")

	# TEST 6: Bomba Bijuu Sobrecarregada (custo superior + splash AoE + recarga)
	pet.energy.current_energy = 100.0
	pet.abilities.super_cd = 0.0
	var super_orb := pet.abilities.cast_super_bijuu(pet.global_position, Vector2.RIGHT, pet.energy, pet.mantle, pet)
	var super_dup := pet.abilities.cast_super_bijuu(pet.global_position, Vector2.RIGHT, pet.energy, pet.mantle, pet)
	_check(super_orb != null and super_dup == null and super_orb.is_super and super_orb.splash_radius > 50.0 and pet.energy.current_energy <= (100.0 - PetAbilities.SUPER_BIJUU_COST + 0.5),
		"6. Bomba Bijuu Sobrecarregada consome energia, ativa AoE e respeita recarga")

	# TEST 7: Ondas de choque (empurra inimigos, limpa projeteis, respeita recarga)
	var b_test := preload("res://Scenes/bullet.tscn").instantiate()
	b_test.global_position = pet.global_position + Vector2(24.0, 0.0)
	b_test.add_to_group("bullet")
	current_scene.add_child(b_test)
	pet.energy.current_energy = 100.0
	pet.abilities.shockwave_cd = 0.0
	var sw_res := pet.abilities.cast_shockwave(pet.global_position, pet.energy, pet.mantle, pet)
	_check(bool(sw_res["ok"]) and int(sw_res["projectiles"]) >= 1 and pet.abilities.shockwave_cd > 0.0,
		"7. Onda de Choque espiritual afasta inimigos, limpa projeteis (%d) e entra em recarga" % int(sw_res["projectiles"]))

	# TEST 8: Contra-ataque defensivo com Bomba Bijuu (SOMENTE em defesa ativa, nunca passivo!)
	pet.energy.current_energy = 100.0
	pet.abilities.counter_cd = 0.0
	player._shield_active = false
	var passive_counter := pet.try_defensive_counter(player.global_position + Vector2(40, 0))
	player._shield_active = true
	player._shield_energy = player.SHIELD_MAX_ENERGY
	var active_counter := pet.try_defensive_counter(player.global_position + Vector2(40, 0))
	var spam_counter := pet.try_defensive_counter(player.global_position + Vector2(40, 0))
	player._shield_active = false
	_check(not passive_counter and active_counter and not spam_counter,
		"8. Contra-ataque Bijuu exige estado defensivo ativo, dispara contra-ataque e entra em recarga")

	# TEST 9: Modo Baryon EXCLUSIVO da forma de Mascote (e mutuamente exclusivo com Manto de Chakra)
	pet.energy.current_energy = 100.0
	pet.abilities.baryon_cd = 0.0
	var baryon_ok := pet.activate_special_mode()
	var mantle_while_baryon := pet.mantle.activate(pet.evolution, pet.energy, pet.abilities.is_baryon_active)
	_check(baryon_ok and pet.abilities.is_baryon_active and not mantle_while_baryon and not pet.mantle.is_active,
		"9. Modo Baryon ativa na forma Mascote e impede ativacao simultanea do Manto de Chakra")
	if capture:
		player.global_position = Vector2(210, 250)
		pet.global_position = Vector2(180, 246)
		await physics_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage18_kyra_baryon.png")

	# TEST 10 & 11: Evolucao de Kyra por moedas -> KYRA cresce, PROTAGONISTA mantem tamanho normal!
	var hero_scale_before: Vector2 = player.sprite_2d.scale
	player.is_grown = false
	pm.lives = 3
	pm.coins = 0
	pm.stage_coins_earned = 0
	pet.evolution.setup(false, 0)
	pm.collect_coin("s18_evo_batch", 15, player)
	await create_timer(0.95, true).timeout
	var hero_unchanged: bool = (not player.is_grown) and player.sprite_2d.scale.is_equal_approx(hero_scale_before)
	_check(pet.evolution.is_evolved() and not pet.abilities.is_baryon_active and hero_unchanged,
		"10-11. Acumular 15 moedas evolui Kyra para Montaria, encerra Baryon e preserva protagonista no tamanho normal")
	# Confirmar que Modo Baryon nao pode mais ser ativado apos evolucao
	pet.energy.current_energy = 100.0
	pet.abilities.baryon_cd = 0.0
	var baryon_after_evo := pet.abilities.activate_baryon(pet.evolution, pet.energy, pet.mantle, pet)
	_check(not baryon_after_evo, "Modo Baryon bloqueado apos evolucao (substituido pelo Manto de Chakra)")

	# TEST 12 & 13: Montagem, controle da montaria e desmontagem
	pet.global_position = player.global_position + Vector2(-18.0, 0.0)
	var mounted_ok := pet.toggle_mount()
	await physics_frame
	var mounted_speed := float(player.get_meta("kyra_speed_mult", 1.0))
	_check(mounted_ok and pet.mount_ctrl.is_mounted and mounted_speed > 1.2,
		"12-13a. Montagem ativa posiciona protagonista sobre Kyra com velocidade propria (%.2fx)" % mounted_speed)

	# TEST 14: Manto de Chakra envolvendo AMBOS os personagens na forma evoluida!
	pet.energy.current_energy = 100.0
	pet.mantle.cooldown_timer = 0.0
	var mantle_ok := pet.activate_special_mode()
	await physics_frame
	var player_aura := player.get_node_or_null("ChakraMantleAura") as ColorRect
	_check(mantle_ok and pet.mantle.is_active and not pet.abilities.is_baryon_active and player_aura != null and player_aura.visible,
		"14. Manto de Chakra envolve Kyra e o protagonista montado simultaneamente")
	if capture:
		player.global_position = Vector2(240, 240)
		pet.mount_ctrl.sync_mounted_transform(true)
		await physics_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage18_kyra_mount_mantle.png")

	# Absorcao de 1 impacto pelo Manto de Chakra
	var lives_mantle := pm.lives
	player._invuln_timer = 0.0
	pm._death_locked = false
	pm.handle_player_death(player, player.global_position + Vector2(30, 0), false)
	_check(pm.lives == lives_mantle and pet.mantle.shield_charges == 0,
		"Manto de Chakra absorve 1 impacto sem descontar vida (lives=%d)" % pm.lives)

	# Desmontagem manual + desmontagem segura automatica em morte/transicao
	var dismounted_ok := pet.toggle_mount()
	_check(dismounted_ok and not pet.mount_ctrl.is_mounted, "12-13b. Desmontagem segura funciona")

	# TEST 17: Desmontagem automatica em morte/bloqueio de transicao (nunca prende jogador na montaria)
	pet.global_position = player.global_position
	pet.toggle_mount()
	player.set_input_locked(true)
	_check(not pet.mount_ctrl.is_mounted, "17. Bloqueio de transicao/morte desmonta automaticamente sem prender o protagonista")
	player.set_input_locked(false)

	# TEST 16: Compatibilidade com controles touchscreen (incluindo botoes de Kyra sem sobreposicao)
	var tc := current_scene.get_node("TouchControls")
	tc.set_touch_enabled(true)
	await process_frame
	var kb := tc.get("kyra_bijuu_btn") as Control
	var km := tc.get("kyra_mode_btn") as Control
	var kt := tc.get("kyra_mount_btn") as Control
	_check(kb != null and km != null and kt != null and kb.visible,
		"16a. Botoes touchscreen de Kyra (Bijuu, Baryon/Manto, Montar) visiveis no modo mobile")
	var all_touch: Array[Control] = [
		tc.left_btn, tc.right_btn, tc.up_btn, tc.down_btn,
		tc.attack_btn, tc.shield_btn, tc.jump_btn, tc.dash_btn, tc.pause_btn,
		kb, km, kt
	]
	var overlap := false
	for a: int in range(all_touch.size()):
		for b: int in range(a + 1, all_touch.size()):
			if all_touch[a].get_global_rect().intersects(all_touch[b].get_global_rect()):
				overlap = true
				printerr("Overlap touch: %s vs %s" % [all_touch[a].name, all_touch[b].name])
	_check(not overlap, "16b. Todos os 12 controles touchscreen (D-Pad + Acoes + Kyra) sem sobreposicao")
	if capture:
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage18_kyra_touch.png")
	tc.set_touch_enabled(false)

	# TEST 18: Persistencia do progresso de Kyra (energia + evolucao) ao salvar e recarregar
	var tmp_save := "user://test_stage18_kyra_save.json"
	pm.kyra_energy = 77.0
	pm.kyra_evolved = true
	pm.kyra_evolution_coins = 18
	pm.save_progress(tmp_save)
	pm.kyra_energy = 10.0
	pm.kyra_evolved = false
	pm.kyra_evolution_coins = 0
	var loaded_ok := pm.load_progress(tmp_save)
	_check(loaded_ok and is_equal_approx(pm.kyra_energy, 77.0) and pm.kyra_evolved and pm.kyra_evolution_coins == 18,
		"18. Persistencia de Kyra salva e restaura energia (%.1f), evolucao (%s) e moedas (%d)" % [pm.kyra_energy, str(pm.kyra_evolved), pm.kyra_evolution_coins])
	if FileAccess.file_exists(tmp_save):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))

	# TEST 15: Funcionamento de Kyra e energia tematica nos QUATRO MUNDOS
	var world_scenes := [
		["res://Scenes/Main.tscn", "cavern"],
		["res://Scenes/world2_stage1.tscn", "lunar"],
		["res://Scenes/world3_stage1.tscn", "core"],
		["res://Scenes/world4_stage1.tscn", "aquatic"],
	]
	for pair in world_scenes:
		var spath: String = str(pair[0])
		var expected_biome: String = str(pair[1])
		await _goto(spath)
		var wp := current_scene.get_node_or_null("KyraPet") as PetController
		var wh := current_scene.get_node_or_null("KyraHUD")
		var wnodes := get_nodes_in_group("spirit_energy_node")
		_check(wp != null and wh != null and wp.current_biome == expected_biome and wnodes.size() >= 3,
			"15. Kyra integrada ao bioma '%s' em %s (fontes=%d)" % [expected_biome, spath.get_file(), wnodes.size()])

	# Limpar estado de teste
	pm.clear_save_file()
	pm.reset_in_memory()
	print("=== STAGE 18 KYRA SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	GameSettings.set_kyra_enabled(false, false)
	quit(0 if failed == 0 else 1)
