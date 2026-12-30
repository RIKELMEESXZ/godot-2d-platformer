extends SceneTree

var passed: int = 0
var failed: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("[PASS] ", msg)
	else:
		failed += 1
		printerr("[FAIL] ", msg)

func _goto(path: String) -> void:
	change_scene_to_file(path)
	for _i in range(60):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for _f in range(4):
		await physics_frame

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== TEST STAGE 16: CREDITS, VERSION v1.16.0 & REMATCH ISOLATION (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)

	# 1. Fonte unica de versao sincronizada com project.godot
	var cfg_ver := str(ProjectSettings.get_setting("application/config/version", ""))
	var expected_display := "v" + cfg_ver
	_check(not GameProgress.GAME_VERSION.is_empty() and GameProgress.get_display_version() == expected_display,
		"Constante unica GameProgress.GAME_VERSION sincronizada (display=%s)" % GameProgress.get_display_version())
	_check(cfg_ver == GameProgress.GAME_VERSION,
		"project.godot application/config/version sincronizado com GAME_VERSION (%s)" % cfg_ver)

	# 2. Menu Principal -> CREDITOS -> Validacao completa + captura + VOLTAR
	await _goto("res://Scenes/MainMenu.tscn")
	var cred_btn := current_scene.get_node_or_null("UI/Margin/Layout/MenuPanel/MenuButtons/creditos_btn") as Button
	_check(cred_btn != null and cred_btn.visible, "Botao CREDITOS presente no Menu Principal")
	cred_btn.pressed.emit()
	for _i in range(60):
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with("titlescream.tscn"):
			break
	await create_timer(0.55, true).timeout
	_check(current_scene != null and current_scene.scene_file_path.ends_with("titlescream.tscn"),
		"Botao CREDITOS abre Scenes/titlescream.tscn")

	var cr := current_scene
	_check(cr.developer_value.text == "RK7 TTS",
		"Secao Desenvolvedor exibe exatamente 'RK7 TTS' (got='%s')" % cr.developer_value.text)
	_check(cr.version_value.text == expected_display and cr.version_value.text == GameProgress.get_display_version(),
		"Tela de Creditos exibe versao oficial '%s' da fonte unica (got='%s')" % [expected_display, cr.version_value.text])
	var all_blank: bool = (
		cr.name_slot_1.text == ""
		and cr.name_slot_2.text == ""
		and cr.name_slot_3.text == ""
		and cr.name_slot_4.text == ""
	)
	_check(all_blank, "Todos os campos de nomes da equipe estao em branco conforme solicitado")
	_check(FileAccess.file_exists("res://pastas/letras.png"),
		"Asset original pastas/letras.png preservado em disco")
	var layout_box := cr.get_node("UI/Margin/Layout") as Control
	_check(layout_box.size.y <= 300.0, "Layout da tela de Creditos cabe integralmente em 640x320 (h=%.1f)" % layout_box.size.y)

	if root.size == Vector2i(1280, 720):
		root.get_texture().get_image().save_png("C:/Users/Xbox/.gemini/antigravity/brain/f16a3b15-0ec7-40d1-9dbb-bbe382906a84/scratch/stage16_credits.png")

	cr.back_btn.pressed.emit()
	for _i in range(60):
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with("MainMenu.tscn"):
			break
	_check(current_scene != null and current_scene.scene_file_path.ends_with("MainMenu.tscn"),
		"Botao VOLTAR dos Creditos retorna corretamente ao Menu Principal")

	# 3. Isolamento total da Revanche do Senhor do Santuario (NAO desbloqueia Fase 3, NAO apaga save ao morrer 5x)
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.unlocked_achievements = []
	pm.unlocked_stages_ever = ["stage_1"]
	pm.secrets_found = []
	pm.best_boss_rematch_ms = 0
	pm.save_profile()

	pm.start_new_journey()
	pm.pause_journey_timer()
	pm.lives = 4
	pm.stage_times_ms = {"stage_1": 38000, "stage_2": 0, "stage_3": 0}
	pm.collected_crystals = ["stage_1_c1", "stage_1_c2"]
	pm.completed_stages = []
	pm.save_progress()
	var rank_before: int = rc.load_local_ranking().size()

	# 3a. Entrar na Revanche -> verificar que Fase 2 e Fase 3 continuam BLOQUEADAS no perfil!
	var rematch_scene := pm.start_boss_rematch()
	await _goto(rematch_scene)
	_check(pm.is_boss_rematch_active(), "Revanche do Chefe iniciada em modo boss_rematch")
	_check(not pm.is_stage_unlocked_in_profile("stage_2") and not pm.is_stage_unlocked_in_profile("stage_3"),
		"Entrar na Revanche NAO desbloqueia Fase 2 nem Fase 3 (unlocked=%s)" % str(pm.unlocked_stages_ever))

	# 3b. Perder todas as 5 vidas durante a Revanche NAO apaga o save oficial da campanha!
	var player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	for _d in range(5):
		player._invuln_timer = 0.0
		pm._death_locked = false
		pm.handle_player_death(player)
		await process_frame
	for _i in range(60):
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with("stage_select.tscn"):
			break
	_check(current_scene != null and current_scene.scene_file_path.ends_with("stage_select.tscn"),
		"Perder todas as vidas na Revanche retorna a StageSelect sem acionar Game Over da campanha")
	_check(not pm.is_practice_mode() and pm.has_valid_save() and pm.lives == 4 and pm.collected_crystals.size() == 2,
		"Save oficial da campanha preservado apos derrota total na Revanche (lives=%d, crystals=%d)" % [pm.lives, pm.collected_crystals.size()])
	_check(current_scene.stage2_btn.disabled and current_scene.stage3_btn.disabled,
		"StageSelect mantem Fase 2 e Fase 3 BLOQUEADAS apos derrota na Revanche")

	# 3c. Vencer a Revanche grava recorde proprio + conquistas, mas continua SEM desbloquear Fase 3 nem alterar ranking/campanha!
	await _goto(pm.start_boss_rematch())
	var boss := current_scene.get_node("SanctuaryLord") as CharacterBody2D
	boss.boss_defeated.emit()
	await create_timer(1.15, true).timeout
	_check(pm.best_boss_rematch_ms > 0, "Vitoria na Revanche registra recorde proprio (%dms)" % pm.best_boss_rematch_ms)
	_check(pm.is_achievement_unlocked("sanctuary_victor") and pm.is_achievement_unlocked("boss_no_damage"),
		"Conquistas legitimas da Revanche desbloqueadas (LENDA DO SANTUARIO + INTOCAVEL)")
	pm.exit_practice_mode()
	await _goto("res://Scenes/stage_select.tscn")
	_check(current_scene.stage2_btn.disabled and current_scene.stage3_btn.disabled,
		"Mesmo apos vencer a Revanche, Fase 2 e Fase 3 permanecem BLOQUEADAS na campanha")
	_check(pm.lives == 4 and pm.collected_crystals.size() == 2 and int(pm.stage_times_ms.get("stage_1", 0)) == 38000 and pm.completed_stages.is_empty(),
		"Progresso oficial da campanha 100% intacto apos vencer a Revanche")
	_check(rc.load_local_ranking().size() == rank_before,
		"Ranking oficial 100% intacto sem entradas indevidas da Revanche")

	if root.size == Vector2i(1280, 720):
		root.get_texture().get_image().save_png("C:/Users/Xbox/.gemini/antigravity/brain/f16a3b15-0ec7-40d1-9dbb-bbe382906a84/scratch/stage16_stage_select_locked.png")

	# 4. Verificar shell Web responsivo (correcao de sobreposicao mobile)
	var shell_txt := FileAccess.get_file_as_string("res://web/index_shell.html")
	_check(shell_txt.contains("updateFullscreenPlacement") and shell_txt.contains("fs-compact") and shell_txt.contains("__acGetFullscreenLayout"),
		"Shell Web contem posicionamento responsivo anti-sobreposicao do botao TELA CHEIA")

	# Limpar estado de teste
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.unlocked_achievements = []
	pm.unlocked_stages_ever = ["stage_1"]
	pm.secrets_found = []
	pm.best_boss_rematch_ms = 0
	pm.save_profile()
	print("=== STAGE 16 SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
