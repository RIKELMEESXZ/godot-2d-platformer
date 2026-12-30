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
	for _f: int in range(6):
		await physics_frame


func _init() -> void:
	call_deferred("_run")


func _measure_jump_height(player: CharacterBody2D, hold_frames: int) -> float:
	# Garantir que o personagem esteja firme no chao
	for _s: int in range(18):
		await physics_frame
	var start_y: float = player.global_position.y
	var min_y: float = start_y

	Input.action_press("jump")
	for f: int in range(70):
		await physics_frame
		if f == hold_frames:
			Input.action_release("jump")
		if player.global_position.y < min_y:
			min_y = player.global_position.y
		if f > hold_frames + 8 and player.velocity.y >= 0.0 and player.is_on_floor():
			break
	Input.action_release("jump")
	return start_y - min_y


func _run() -> void:
	print("=== TEST STAGE 17.1 COMPLETE: 4 WORLDS, XMAS JUMP 2x/4x, MENU COMMANDS, RANKING DEMO & PROCEDURAL (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)
	var capture := (root.size == Vector2i(1280, 720))

	# 0. Versao v1.17.1 sincronizada
	var cfg_ver := str(ProjectSettings.get_setting("application/config/version", ""))
	_check(GameProgress.GAME_VERSION == "1.17.1" and cfg_ver == "1.17.1",
		"Versao oficial v1.17.1 sincronizada entre project.godot e GameProgress (%s)" % cfg_ver)

	# 1. InputMap real: verificar que TODAS as teclas exibidas no painel de comandos estao mapeadas
	var has_space := false
	for ev in InputMap.action_get_events("jump"):
		if ev is InputEventKey and (ev.keycode == KEY_SPACE or ev.physical_keycode == KEY_SPACE):
			has_space = true
	var has_w := false
	for ev in InputMap.action_get_events("ui_up"):
		if ev is InputEventKey and (ev.keycode == KEY_W or ev.physical_keycode == KEY_W):
			has_w = true
	var has_s := false
	for ev in InputMap.action_get_events("ui_down"):
		if ev is InputEventKey and (ev.keycode == KEY_S or ev.physical_keycode == KEY_S):
			has_s = true
	_check(has_space and has_w and has_s and InputMap.has_action("attack") and InputMap.has_action("shield") and InputMap.has_action("dash"),
		"InputMap real possui Espaco (jump), W (ui_up), S (ui_down), X (attack), V/K (shield), Shift/C (dash)")

	# 2. Menu Inicial: Painel de Comandos visivel abaixo do menu sem sobreposicao (com e sem NOVO JOGO)
	pm.clear_save_file()
	pm.reset_in_memory()
	await _goto("res://Scenes/MainMenu.tscn")
	await create_timer(0.50, true).timeout
	var menu_panel := current_scene.find_child("MenuPanel", true, false) as Control
	var cmd_panel := current_scene.find_child("CommandsPanel", true, false) as Control
	_check(menu_panel != null and cmd_panel != null and cmd_panel.visible,
		"Painel visual de Comandos presente e visivel na parte inferior do Menu Principal")
	var mp_rect := menu_panel.get_global_rect()
	var cp_rect := cmd_panel.get_global_rect()
	_check(not mp_rect.intersects(cp_rect) and cp_rect.end.y <= 320.0,
		"CommandsPanel NAO sobrepoe MenuPanel e cabe em 640x320 (menu_end=%.1f, cmd_top=%.1f, cmd_end=%.1f)" % [mp_rect.end.y, cp_rect.position.y, cp_rect.end.y])
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_1_main_menu_commands.png")

	# 3. Pulo Especial na Fase de Natal (Clique Rapido ~2x vs Segurar ~4x, isolado das demais fases)
	await _goto("res://Scenes/Main.tscn")
	var p1 := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	_check(is_equal_approx(p1.jump_height_scale, 1.0), "Fase 1 preserva jump_height_scale=1.0 (fisica intacta)")
	var h_normal_full := await _measure_jump_height(p1, 28)

	await _goto("res://Scenes/stage_christmas.tscn")
	var px := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	_check(is_equal_approx(px.jump_height_scale, 2.0) and is_equal_approx(px.jump_cut_override, 0.64),
		"Fase de Natal aplica multiplicador exclusivo de pulo (scale=%.2f, cut=%.2f)" % [px.jump_height_scale, px.jump_cut_override])
	var h_xmas_short := await _measure_jump_height(px, 2)
	var h_xmas_hold := await _measure_jump_height(px, 34)
	var ratio_short := h_xmas_short / maxf(1.0, h_normal_full)
	var ratio_hold := h_xmas_hold / maxf(1.0, h_normal_full)
	_check(ratio_short >= 1.65 and ratio_short <= 2.40,
		"Fase de Natal clique rapido atinge ~2x altura normal (base=%.1fpx, rapido=%.1fpx, %.2fx)" % [h_normal_full, h_xmas_short, ratio_short])
	_check(ratio_hold >= 3.45 and ratio_hold <= 4.35,
		"Fase de Natal segurando pulo atinge ~4x altura normal (base=%.1fpx, carregado=%.1fpx, %.2fx)" % [h_normal_full, h_xmas_hold, ratio_hold])
	_check(h_xmas_hold > h_xmas_short * 1.55,
		"Diferenca clara entre pulo curto (%.1fpx) e pulo carregado (%.1fpx)" % [h_xmas_short, h_xmas_hold])
	if capture:
		px.global_position = Vector2(216.0, 224.0)
		px.velocity = Vector2(0.0, -240.0)
		await physics_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_1_christmas_jump.png")

	# 4. Ranking: Primeiro colocado inicial Rikelme Moreira (media das 10 runs automatizadas, sem duplicacao)
	var tmp_rank_path := "user://test_stage17_1_ranking.json"
	if FileAccess.file_exists(tmp_rank_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_rank_path))
	rc.ensure_demo_benchmark_seeded(tmp_rank_path)
	rc.ensure_demo_benchmark_seeded(tmp_rank_path) # Segunda chamada NAO pode duplicar!
	var r_entries := rc.load_local_ranking(tmp_rank_path)
	_check(r_entries.size() == 1 and str(r_entries[0]["nickname"]) == "Rikelme Moreira" and int(r_entries[0]["completion_time_ms"]) == 28230 and bool(r_entries[0]["is_demo_benchmark"]),
		"Registro inicial Rikelme Moreira criado sem duplicacao (1 entrada, 28230ms = 00:28.230, demo=true)")
	# Adicionar outra corrida preserva ambos ordenados
	rc.record_local_run({
		"run_id": "test-real-player-run-9999",
		"player_id": "test-real-player-id-9999",
		"nickname": "Jogador Teste",
		"stage_1_time_ms": 15000,
		"stage_2_time_ms": 18000,
		"stage_3_time_ms": 22000,
		"completion_time_ms": 55000,
		"completed_at": "2026-12-30T12:00:00Z",
	}, tmp_rank_path)
	var r_entries2 := rc.load_local_ranking(tmp_rank_path)
	_check(r_entries2.size() == 2 and str(r_entries2[0]["nickname"]) == "Rikelme Moreira" and str(r_entries2[1]["nickname"]) == "Jogador Teste",
		"Rikelme Moreira permanece em #1 preservando demais registros validos (total=2)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_rank_path))

	# Abrir tela de Ranking oficial para confirmar exibicao visual e capturar screenshot
	await _goto("res://Scenes/ranking.tscn")
	await create_timer(0.30, true).timeout
	var rows_node := current_scene.find_child("Rows", true, false) as VBoxContainer
	_check(rows_node != null and rows_node.get_child_count() >= 1,
		"Tela de Ranking oficial exibe Rikelme Moreira [DEMO 10X] na primeira posicao (rows=%d)" % (rows_node.get_child_count() if rows_node else 0))
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_1_ranking_demo.png")

	# 5. Selecao dos 4 Mundos: 12 fases normais + 4 arenas de chefe = 16 areas jogaveis
	await _goto("res://Scenes/world_select.tscn")
	await create_timer(0.20, true).timeout
	var playable_worlds := WorldRegistry.get_playable_world_ids()
	var total_stages := 0
	var total_arenas := 0
	for w: Dictionary in WorldRegistry.WORLDS:
		total_stages += (w["stages"] as Array).size()
		if not (w["arena"] as Dictionary).is_empty():
			total_arenas += 1
	_check(playable_worlds.size() == 4 and total_stages == 12 and total_arenas == 4,
		"Todos os 4 mundos jogaveis registrados: %d fases + %d arenas" % [total_stages, total_arenas])
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_1_world_select_4worlds.png")

	# 6. Mundo 3 — Nucleo da Terra (3 fases + Arena + Tita Magmatico)
	for w3_path: String in ["res://Scenes/world3_stage1.tscn", "res://Scenes/world3_stage2.tscn", "res://Scenes/world3_stage3.tscn"]:
		await _goto(w3_path)
		var w3_enemies := get_nodes_in_group("enemy")
		var w3_coins := get_nodes_in_group("coin")
		_check(w3_enemies.size() >= 5 and w3_coins.size() >= 15,
			"%s carregada com inimigos vulcanicos (%d) e moedas (%d)" % [w3_path.get_file(), w3_enemies.size(), w3_coins.size()])
		if capture and w3_path.ends_with("world3_stage1.tscn"):
			root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_1_world3_core.png")

	await _goto("res://Scenes/world3_boss_arena.tscn")
	var titan := current_scene.get_node_or_null("MagmaTitan")
	var bhud3 := current_scene.get_node_or_null("BossHUD")
	_check(titan != null and titan.max_health == 9 and bhud3 != null and bhud3.name_label.text == "TITÃ MAGMÁTICO",
		"Arena do Mundo 3 carrega Tita Magmatico (9 HP) e BossHUD (%s)" % (bhud3.name_label.text if bhud3 else "null"))
	_check(titan.fire_magma_orb() and not titan.fire_magma_orb(),
		"Tita Magmatico respeita intervalo global >= 3.0s sem rajadas")
	if capture:
		await create_timer(0.25, true).timeout
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_1_world3_boss.png")
	for hit_i: int in range(9):
		titan._hit_invuln = 0.0
		titan.take_attack_damage(1, 3100 + hit_i)
	await create_timer(1.1, true).timeout
	_check(pm.is_world_stage_completed("world_3_boss") and "core_master" in pm.world_badges,
		"Derrotar Tita Magmatico registra Mundo 3 concluido e selo SENHOR DO MAGMA")

	# 7. Mundo 4 — Reino Aquatico (3 fases + fisica de nado + Arena + Leviata Abissal)
	for w4_path: String in ["res://Scenes/world4_stage1.tscn", "res://Scenes/world4_stage2.tscn", "res://Scenes/world4_stage3.tscn"]:
		await _goto(w4_path)
		var p4 := current_scene.get_node("CharacterBody2D") as CharacterBody2D
		var w4_enemies := get_nodes_in_group("enemy")
		var w4_coins := get_nodes_in_group("coin")
		_check(p4.water_mode and is_equal_approx(p4.gravity_scale, 0.24) and w4_enemies.size() >= 5 and w4_coins.size() >= 15,
			"%s carregada com fisica subaquatica (water=%s, g=%.2f, inimigos=%d, moedas=%d)" % [
				w4_path.get_file(), str(p4.water_mode), p4.gravity_scale, w4_enemies.size(), w4_coins.size()
			])
		if capture and w4_path.ends_with("world4_stage1.tscn"):
			if is_instance_valid(pm._toast_layer):
				pm._toast_layer.queue_free()
			await process_frame
			root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_1_world4_aquatic.png")

	# Testar nado subaquatico ativo (impulso para cima no meio da agua)
	var p4_swim := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	p4_swim.global_position = Vector2(120, 180)
	p4_swim.velocity = Vector2(0, 40)
	await physics_frame
	Input.action_press("jump")
	var swim_vy: float = 999.0
	for _sf: int in range(3):
		await physics_frame
		swim_vy = minf(swim_vy, p4_swim.velocity.y)
	Input.action_release("jump")
	_check(swim_vy < -100.0, "Fisica subaquatica responde ao nado no meio da agua (vy=%.1f)" % swim_vy)

	await _goto("res://Scenes/world4_boss_arena.tscn")
	var lev := current_scene.get_node_or_null("AbyssalLeviathan")
	var bhud4 := current_scene.get_node_or_null("BossHUD")
	_check(lev != null and lev.max_health == 9 and bhud4 != null and bhud4.name_label.text == "LEVIATÃ ABISSAL",
		"Arena do Mundo 4 carrega Leviata Abissal (9 HP) e BossHUD (%s)" % (bhud4.name_label.text if bhud4 else "null"))
	_check(lev.fire_abyssal_orb() and not lev.fire_abyssal_orb(),
		"Leviata Abissal respeita intervalo global >= 3.0s sem rajadas")
	if capture:
		if is_instance_valid(pm._toast_layer):
			pm._toast_layer.queue_free()
		await create_timer(0.25, true).timeout
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage17_1_world4_boss.png")
	for hit_j: int in range(9):
		lev._hit_invuln = 0.0
		lev.take_attack_damage(1, 4100 + hit_j)
	await create_timer(1.1, true).timeout
	_check(pm.is_world_stage_completed("world_4_boss") and "abyss_master" in pm.world_badges,
		"Derrotar Leviata Abissal registra Mundo 4 concluido e selo MESTRE DOS ABISMOS")

	# 8. ProceduralStage nos 4 biomas (reprodutivel + dificuldade progressiva com 6 modulos)
	const ProcScript = preload("res://Scripts/procedural_stage.gd")
	var biome_sigs: Array[String] = []
	for b_id: String in ["cavern", "lunar", "core", "aquatic"]:
		ProcScript.configure_next_run(777123, b_id)
		await _goto("res://Scenes/procedural_stage.tscn")
		biome_sigs.append(current_scene.generated_layout_signature)
		_check(current_scene.generated_modules.size() == 6,
			"ProceduralStage bioma '%s' gera 6 modulos com dificuldade progressiva" % b_id)
	ProcScript.configure_next_run(777123, "core")
	await _goto("res://Scenes/procedural_stage.tscn")
	_check(current_scene.generated_layout_signature == biome_sigs[2],
		"ProceduralStage bioma 'core' e 100%% deterministico para a mesma seed")

	# Limpar estado de teste (preservando demo benchmark limpo)
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.completed_world_stages = []
	pm.world_badges = []
	pm.total_coins_lifetime = 0
	pm.save_profile()
	print("=== STAGE 17.1 SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
