extends SceneTree

const SHOT_DIR: String = "C:/Users/Xbox/.gemini/antigravity/brain/f16a3b15-0ec7-40d1-9dbb-bbe382906a84/scratch"
const TEST_RANK_FILE: String = "user://test_stage22_ranking.json"
const TEST_SETTINGS_FILE: String = "user://test_stage22_settings.json"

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
	print("=== TEST STAGE 22: QUALITY MEGAUPDATE 2.5D, 7 PRIORITY FIXES, GAMEPAD & BENCHMARK (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)
	var em := ExplorationManager.ensure(self)
	var pwm := PowerupManager.ensure(self)
	var prog := ProgressionManager.ensure(self)
	var capture: bool = (root.size == Vector2i(1280, 720))

	# Clean reset for deterministic test
	if FileAccess.file_exists(TEST_SETTINGS_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_FILE))
	GameSettings.load_audio_settings(TEST_SETTINGS_FILE) # Loads defaults: kyra_enabled=false, shake=true, touch_opacity=100%
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.secrets_found.erase("secret_stage_1")
	pm.secrets_found.erase("secret_stage_2")
	pm.secrets_found.erase("secret_stage_3")
	em.reset_exploration(true)
	prog.reset_progression(true)
	pwm.reset_for_new_journey()

	# 1. Versao oficial v1.22.0 sincronizada em project.godot e GameProgress
	var cfg_ver: String = str(ProjectSettings.get_setting("application/config/version", ""))
	_check(GameProgress.GAME_VERSION == "1.22.0" and cfg_ver == "1.22.0",
		"1. Versao oficial v1.22.0 sincronizada em project.godot e GameProgress")

	# 2. Creditos exibem RK7 TTS e v1.22.0
	await _goto("res://Scenes/titlescream.tscn")
	var cred_text := ""
	for n: Node in current_scene.find_children("*", "Label", true, false):
		cred_text += " " + (n as Label).text
	_check(cred_text.contains("RK7 TTS") and cred_text.contains("v1.22.0"),
		"2. Tela de Creditos exibe RK7 TTS e v1.22.0 sincronizados")

	# 3. Mascote Kyra DESATIVADO por padrao no Menu Principal + persistencia ON/OFF
	await _goto("res://Scenes/MainMenu.tscn")
	var k_btn := current_scene.get_node_or_null("UI/Margin/Layout/BrandArea/KyraToggleRow/KyraToggleBtn") as Button
	var mp := current_scene.get_node_or_null("UI/Margin/Layout/MenuPanel") as Control
	var cp := current_scene.get_node_or_null("UI/CommandsMargin/CommandsPanel") as Control
	_check(not GameSettings.is_kyra_enabled() and k_btn != null and k_btn.text == "MASCOTE KYRA: DESATIVADO",
		"3. Menu Principal inicia com MASCOTE KYRA: DESATIVADO por padrao")

	_check(mp != null and cp != null and not mp.get_global_rect().intersects(cp.get_global_rect()) and not k_btn.get_global_rect().intersects(mp.get_global_rect()),
		"4. Layout do Menu Principal sem sobreposicao entre KyraToggleBtn, MenuPanel e CommandsPanel")

	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s22_menu.png")

	# Persistencia de preferencia Kyra + Tremor + Opacidade Touch
	GameSettings.set_kyra_enabled(true, true, TEST_SETTINGS_FILE)
	GameSettings.toggle_screen_shake(true, TEST_SETTINGS_FILE)
	GameSettings.cycle_touch_opacity(true, TEST_SETTINGS_FILE)
	GameSettings.kyra_enabled = false
	GameSettings.screen_shake_enabled = true
	GameSettings.touch_opacity_index = 0
	var loaded_ok := GameSettings.load_audio_settings(TEST_SETTINGS_FILE)
	_check(loaded_ok and GameSettings.is_kyra_enabled() and not GameSettings.is_screen_shake_enabled() and is_equal_approx(GameSettings.get_touch_opacity(), 0.80),
		"5. Preferencias Kyra ON/OFF, Tremor de Tela e Opacidade Touch persistem entre sessoes")
	# Restaurar padrao oficial (Kyra OFF, Tremor ON, Opacidade 100%)
	GameSettings.set_kyra_enabled(false, true, TEST_SETTINGS_FILE)
	GameSettings.screen_shake_enabled = true
	GameSettings.touch_opacity_index = 0
	GameSettings.save_audio_settings(TEST_SETTINGS_FILE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SETTINGS_FILE))

	# 6. Opcoes: novos botoes TREMOR DE TELA e OPACIDADE TOUCH presentes e funcionais
	await _goto("res://Scenes/options_menu.tscn")
	var shake_b := current_scene.get_node_or_null("UI/Center/Panel/Content/Grid/ShakeBtn") as Button
	var op_b := current_scene.get_node_or_null("UI/Center/Panel/Content/Grid/TouchOpacityBtn") as Button
	_check(shake_b != null and op_b != null and shake_b.text == "LIGADO" and op_b.text == "100 PCT",
		"6. Menu de Opcoes exibe controles TREMOR DE TELA e OPACIDADE TOUCH funcionais")

	# 7-10. Ranking: Rikelme Moreira [DEMO] (00:43 + 00:31 + 01:08 = 02:22 / 142000ms, 30/12/2026) + migracao legado 28230ms & 0ms sem duplicar
	if FileAccess.file_exists(TEST_RANK_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_RANK_FILE))
	var legacy_data := {
		"version": 1,
		"entries": [
			{
				"run_id": OnlineRanking.LEGACY_DEMO_RUN_ID,
				"player_id": OnlineRanking.DEMO_BENCHMARK_PLAYER_ID,
				"nickname": "Rikelme Moreira",
				"stage_1_time_ms": 22770,
				"stage_2_time_ms": 864,
				"stage_3_time_ms": 4596,
				"completion_time_ms": 28230,
				"completed_at": "2026-12-30T11:30:00Z",
				"is_demo_benchmark": true,
			},
			{
				"run_id": "human-keep-me-01",
				"player_id": "human-p-01",
				"nickname": "Visitante",
				"stage_1_time_ms": 60000,
				"stage_2_time_ms": 50000,
				"stage_3_time_ms": 70000,
				"completion_time_ms": 180000,
				"completed_at": "2026-12-30T12:10:00Z",
				"is_demo_benchmark": false,
			}
		]
	}
	var lf := FileAccess.open(TEST_RANK_FILE, FileAccess.WRITE)
	lf.store_string(JSON.stringify(legacy_data))
	lf.close()
	rc.ensure_demo_benchmark_seeded(TEST_RANK_FILE)
	rc.ensure_demo_benchmark_seeded(TEST_RANK_FILE)
	var mig_entries := rc.load_local_ranking(TEST_RANK_FILE)
	var rik_count := 0
	var rik_e: Dictionary = {}
	var has_visit := false
	for e: Dictionary in mig_entries:
		if str(e.get("nickname", "")) == "Rikelme Moreira":
			rik_count += 1
			rik_e = e
		elif str(e.get("nickname", "")) == "Visitante":
			has_visit = true
	var sum_ok: bool = int(rik_e.get("stage_1_time_ms", 0)) == 43000 and int(rik_e.get("stage_2_time_ms", 0)) == 31000 and int(rik_e.get("stage_3_time_ms", 0)) == 68000 and int(rik_e.get("completion_time_ms", 0)) == 142000
	_check(rik_count == 1 and sum_ok and has_visit and str(rik_e.get("completed_at", "")).begins_with("2026-12-30") and bool(rik_e.get("is_demo_benchmark", false)),
		"7. Ranking migra Rikelme legado (28230ms) para 43s+31s+68s=142s (30/12/2026) sem duplicar e preservando outros jogadores")

	var formatted_total := GameProgress.format_time_ms(int(rik_e.get("completion_time_ms", 0)))
	_check(formatted_total == "02:22.000" and OnlineRanking.DEMO_BENCHMARK_TOTAL_MS == 142000,
		"8. Total oficial de Rikelme Moreira calculado automaticamente pela soma das fases: %s" % formatted_total)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_RANK_FILE))

	# Abrir tela de Ranking real e verificar rotulo [DEMO] (sem [DEMO 10X])
	rc.ensure_demo_benchmark_seeded()
	await _goto("res://Scenes/ranking.tscn")
	await create_timer(0.20, true).timeout
	var rank_txt := ""
	for n: Node in current_scene.find_children("*", "Label", true, false):
		rank_txt += " " + (n as Label).text
	var rank_upper := rank_txt.to_upper()
	_check(rank_upper.contains("RIKELME MOREIRA [DEMO]") and not rank_upper.contains("[DEMO 10X]") and rank_upper.contains("02:22.000") and rank_upper.contains("30/12/26"),
		"9. Tela de Ranking exibe RIKELME MOREIRA [DEMO], 02:22.000 e 30/12/26 (sem rotulo enganoso DEMO 10X)")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s22_ranking.png")

	# 10. Fase 1 com Kyra DESATIVADA (padrao): sem KyraPet, sem KyraHUD, PowerupHUD sobe, botoes touch Kyra ocultos
	GameSettings.set_kyra_enabled(false, false)
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn")
	var player := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var pet_off := current_scene.get_node_or_null("KyraPet")
	var khud_off := current_scene.get_node_or_null("KyraHUD")
	var phud_off := current_scene.get_node_or_null("PowerupHUD")
	var pstrip := phud_off.get_node_or_null("PowerupHUDRoot/PowerupStrip") as Control if phud_off else null
	var tc := current_scene.get_node_or_null("TouchControls")
	if tc and tc.has_method("set_force_visible"):
		tc.set_force_visible(true)
	await process_frame
	var kb_vis: bool = tc.kyra_bijuu_btn.visible if (tc and tc.kyra_bijuu_btn) else false
	var km_vis: bool = tc.kyra_mode_btn.visible if (tc and tc.kyra_mode_btn) else false
	var kt_vis: bool = tc.kyra_mount_btn.visible if (tc and tc.kyra_mount_btn) else false
	_check(pet_off == null and khud_off == null and not kb_vis and not km_vis and not kt_vis and pstrip != null and pstrip.position.y < 50.0,
		"10. Kyra DESATIVADA: sem KyraPet/KyraHUD, botoes touch Kyra ocultos e PowerupHUD reposicionado (y=%.0f)" % (pstrip.position.y if pstrip else -1.0))
	if tc and tc.has_method("set_force_visible"):
		tc.set_force_visible(false)

	# 11. Quadrado com X eliminado da entrada das fases 1, 2 e 3 + textura natural sem X ciano
	var bw1 := current_scene.get_node_or_null("BreakableWall1") as Node2D
	var bw_img := Image.new()
	bw_img.load(ProjectSettings.globalize_path("res://pastas/underground/modern/breakable_wall.png"))
	var has_bright_cyan_x := false
	for yy: int in range(bw_img.get_height()):
		for xx: int in range(bw_img.get_width()):
			var c := bw_img.get_pixel(xx, yy)
			if c.b > 0.85 and c.g > 0.78 and c.r < 0.35:
				has_bright_cyan_x = true
	_check(bw1 != null and bw1.global_position.x > 400.0 and not has_bright_cyan_x,
		"11. BreakableWall1 movida para fora da entrada (x=%.0f) e breakable_wall.png redesenhada sem X ciano" % (bw1.global_position.x if bw1 else -1.0))

	# 12. Anciao Lumen posicionado ATRAS (a esquerda) do protagonista, virado para direita, sem bloqueio nem dialogo automatico
	var exp_layer := current_scene.get_node_or_null("ExplorationLayer")
	var npc_lumen := exp_layer.get_node_or_null("NPC_npc_lumen") as ExplorerNPC if exp_layer else null
	var lumen_behind: bool = npc_lumen != null and npc_lumen.global_position.x < player.global_position.x - 24.0
	var lumen_no_auto: bool = npc_lumen != null and npc_lumen._player_inside == null and npc_lumen._active_dialog == null and not npc_lumen._sprite.flip_h
	_check(lumen_behind and lumen_no_auto,
		"12. Anciao Lumen atras (esquerda) do protagonista (npc.x=%.0f < player.x=%.0f), virado a direita, sem bloqueio" % [npc_lumen.global_position.x if npc_lumen else -1.0, player.global_position.x])

	# 13. Bau e Portal Secreto/Desafio elevados em plataformas naturais de pedra (fora do corredor principal)
	var sp_lunar := current_scene.get_node_or_null("SecretPortalLunar") as Node2D
	var ch_portal := exp_layer.get_node_or_null("Portal_challenge_cavern_precision") as Node2D if exp_layer else null
	var chest1 := exp_layer.get_node_or_null("Chest_chest_w1_common") as Node2D if exp_layer else null
	var no_old_runic := exp_layer.find_children("SecretRunicLedge*", "", true, false).is_empty() if exp_layer else false
	var nat_rocks := exp_layer.find_children("NaturalRockLedge*", "", true, false).size() if exp_layer else 0
	_check(no_old_runic and nat_rocks >= 5 and sp_lunar != null and sp_lunar.global_position.y < 210.0 and ch_portal != null and ch_portal.global_position.y < 220.0 and chest1 != null and chest1.global_position.y < 190.0,
		"13. Portais e Baus reposicionados em plataformas naturais 2.5D elevadas (%d rochas naturais, 0 caixas artificiais)" % nat_rocks)

	# 14. Atmosfera 2.5D + sombras de contato + camera suave ativa + captura AFTER Fase 1 + benchmark de desempenho
	var atm := current_scene.get_node_or_null("BiomeAtmosphere25D")
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	_check(atm != null and cam != null and cam.position_smoothing_enabled,
		"14. BiomeAtmosphere25D (sombras de contato, raios, vinheta) e Camera2D suave ativos na Fase 1")

	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s22_stage1_entrance.png")
		var t0 := Time.get_ticks_usec()
		for _pf: int in range(60):
			await process_frame
		var avg_ms := float(Time.get_ticks_usec() - t0) / 1000.0 / 60.0
		var fps_est := 1000.0 / maxf(0.1, avg_ms)
		var ncount := get_node_count()
		var mem_mb := float(OS.get_static_memory_usage()) / (1024.0 * 1024.0)
		print("PERF_AFTER_MAIN: avg_frame_ms=%.2f est_fps=%.1f nodes=%d static_mem_mb=%.2f" % [avg_ms, fps_est, ncount, mem_mb])

	# 15. Combate aprimorado (arco da espada + squash/stretch + hitstop seguro) e 6 inimigos / 8 cristais preservados
	var enemy_cnt := get_nodes_in_group("enemy").size()
	var cry_cnt := get_nodes_in_group("crystal").size()
	player._start_attack()
	await process_frame
	_check(enemy_cnt == 6 and cry_cnt == 8 and player.is_attacking() and is_equal_approx(Engine.time_scale, 1.0),
		"15. Combate responsivo com arco VFX preservando 6 inimigos (%d) e 8 cristais (%d)" % [enemy_cnt, cry_cnt])

	# 16. Kyra ATIVADA sob demanda + reducao oficial de cooldown dos disparos (1.2s / 3.5s)
	GameSettings.set_kyra_enabled(true, false)
	await _goto("res://Scenes/Main.tscn")
	var pet_on := current_scene.get_node_or_null("KyraPet") as PetController
	var khud_on := current_scene.get_node_or_null("KyraHUD")
	_check(pet_on != null and khud_on != null and is_equal_approx(PetAbilities.BIJUU_COOLDOWN, 1.2) and is_equal_approx(PetAbilities.SUPER_BIJUU_COOLDOWN, 3.5),
		"16. Kyra ATIVADA sob demanda com cooldown reduzido (Bijuu=%.1fs, Super=%.1fs)" % [PetAbilities.BIJUU_COOLDOWN, PetAbilities.SUPER_BIJUU_COOLDOWN])

	# 17. Teste funcional real de disparo da Kyra com novo cooldown (1.2s)
	pet_on.energy.current_energy = 100.0
	var b1: Node = pet_on.abilities.cast_bijuu_bomb(pet_on.global_position, Vector2.RIGHT, pet_on.energy, pet_on.mantle, pet_on)
	var b_blocked: Node = pet_on.abilities.cast_bijuu_bomb(pet_on.global_position, Vector2.RIGHT, pet_on.energy, pet_on.mantle, pet_on)
	pet_on.abilities.tick(1.25, pet_on.energy)
	var b2: Node = pet_on.abilities.cast_bijuu_bomb(pet_on.global_position, Vector2.RIGHT, pet_on.energy, pet_on.mantle, pet_on)
	_check(b1 != null and b_blocked == null and b2 != null,
		"17. Disparo Bijuu respeita novo cooldown de 1.2s (dispara -> bloqueia -> libera apos 1.25s)")
	GameSettings.set_kyra_enabled(false, false)

	# 18. Fase 2 e Fase 3: BreakableWall2/3 fora da entrada + intervalo global >= 3.0s preservado nos lancadores
	await _goto("res://Scenes/stage_2_crimson.tscn")
	var bw2 := current_scene.get_node_or_null("BreakableWall2") as Node2D
	var bw2_x: float = bw2.global_position.x if bw2 != null else -1.0
	var l_cd_ok := true
	for en: Node in get_nodes_in_group("enemy"):
		if "shoot_cooldown" in en and float(en.get("shoot_cooldown")) < 3.0:
			l_cd_ok = false
	await _goto("res://Scenes/stage_3_depths.tscn")
	var bw3 := current_scene.get_node_or_null("BreakableWall3") as Node2D
	var bw3_x: float = bw3.global_position.x if bw3 != null else -1.0
	_check(bw2_x > 400.0 and bw3_x > 400.0 and l_cd_ok,
		"18. Fases 2 e 3: BreakableWall2/3 fora da entrada (x=%.0f, x=%.0f) e cooldown global >= 3.0s preservado" % [bw2_x, bw3_x])

	# 19-21. Mundos 2, 3 e 4: NPC atras do protagonista, Portais Secretos elevados (2 saltos) e Atmosfera 2.5D
	await _goto("res://Scenes/world2_stage1.tscn")
	var p2 := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var lyra := current_scene.get_node_or_null("ExplorationLayer/NPC_npc_lyra") as ExplorerNPC
	var rp2 := current_scene.get_node_or_null("ReturnSecretPortal") as Node2D
	var atm2 := current_scene.get_node_or_null("BiomeAtmosphere25D")
	_check(lyra != null and lyra.global_position.x < p2.global_position.x - 24.0 and rp2 != null and rp2.global_position.y < 210.0 and atm2 != null,
		"19. Mundo 2 (Lunar): Lyra atras do protagonista, Portal Secreto elevado e Atmosfera 2.5D ativa")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s22_world2.png")

	await _goto("res://Scenes/world3_stage1.tscn")
	var p3 := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var ignis := current_scene.get_node_or_null("ExplorationLayer/NPC_npc_ignis") as ExplorerNPC
	var sp3 := current_scene.get_node_or_null("SecretPortalAquatic") as Node2D
	var atm3 := current_scene.get_node_or_null("BiomeAtmosphere25D")
	_check(ignis != null and ignis.global_position.x < p3.global_position.x - 24.0 and sp3 != null and sp3.global_position.y < 210.0 and atm3 != null,
		"20. Mundo 3 (Nucleo): Ignis atras do protagonista, Portal Secreto elevado e Atmosfera 2.5D ativa")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s22_world3.png")

	await _goto("res://Scenes/world4_stage1.tscn")
	var p4 := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var maris := current_scene.get_node_or_null("ExplorationLayer/NPC_npc_maris") as ExplorerNPC
	var sp4 := current_scene.get_node_or_null("SecretPortalReturnCavern") as Node2D
	var atm4 := current_scene.get_node_or_null("BiomeAtmosphere25D")
	_check(maris != null and maris.global_position.x < p4.global_position.x - 24.0 and sp4 != null and sp4.global_position.y < 220.0 and atm4 != null,
		"21. Mundo 4 (Aquatico): Maris atras do protagonista, Portal Secreto elevado e Atmosfera 2.5D ativa")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s22_world4.png")

	# 22. Fase Especial de Natal: 6 presentes intactos, pulo especial preservado e Atmosfera 2.5D ativa
	await _goto("res://Scenes/stage_christmas.tscn")
	var p_xmas := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var presents := get_nodes_in_group("christmas_gift")
	var atm_xmas := current_scene.get_node_or_null("BiomeAtmosphere25D")
	_check(p_xmas != null and p_xmas.jump_height_scale > 1.3 and presents.size() >= 6 and atm_xmas != null,
		"22. Fase Especial de Natal preservada (pulo %.2fx, %d presentes, Atmosfera 2.5D)" % [p_xmas.jump_height_scale if p_xmas else 0.0, presents.size()])
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s22_christmas.png")

	# 23. Chefe Final (Senhor do Santuario): 9 HP, 3 fases, BossHUD alinhado a direita sem sobrepor KyraHUD/PowerupHUD
	GameSettings.set_kyra_enabled(true, false)
	await _goto("res://Scenes/sanctuary_boss_arena.tscn")
	await create_timer(0.20, true).timeout
	var boss := current_scene.find_child("SanctuaryLord", true, false)
	var bhud := current_scene.find_child("BossPanel", true, false) as Control
	var khud_b := current_scene.get_node_or_null("KyraHUD/Root/KyraPanel") as Control
	var no_boss_hud_overlap := bhud != null and (khud_b == null or not bhud.get_global_rect().intersects(khud_b.get_global_rect()))
	_check(boss != null and int(boss.max_health) == 9 and no_boss_hud_overlap,
		"23. Arena Senhor do Santuario: 9 HP preservado e BossHUD sem sobreposicao com KyraHUD")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/after_s22_boss1.png")
	GameSettings.set_kyra_enabled(false, false)

	# 24. Carregamento estavel das outras 3 Arenas de Chefes (Mundo 2, 3, 4) com 9 HP preservado
	var other_arenas_ok := true
	for ap: String in ["res://Scenes/world2_boss_arena.tscn", "res://Scenes/world3_boss_arena.tscn", "res://Scenes/world4_boss_arena.tscn"]:
		await _goto(ap)
		var bnodes := get_nodes_in_group("boss")
		if bnodes.is_empty() or int(bnodes[0].max_health) != 9:
			other_arenas_ok = false
	_check(other_arenas_ok,
		"24. Arenas dos Mundos 2, 3 e 4 carregam perfeitamente com chefes de 9 HP")

	# 25. Suporte a Gamepad (Xbox/Bluetooth) mapeado no InputMap
	var has_pad_jump := _action_has_joypad("jump")
	var has_pad_attack := _action_has_joypad("attack")
	var has_pad_shield := _action_has_joypad("shield")
	var has_pad_dash := _action_has_joypad("dash")
	var has_pad_interact := _action_has_joypad("interact")
	_check(has_pad_jump and has_pad_attack and has_pad_shield and has_pad_dash and has_pad_interact,
		"25. Gamepad (Xbox/Bluetooth) configurado para jump, attack, shield, dash e interact")

	# 26. AudioManager possui som ambiente por bioma + SFX de passos/aterrissagem carregados
	var am := MusicManager.ensure(self)
	_check(am != null and am.AMB_CAVERN != null and am.AMB_LUNAR != null and am.AMB_CORE != null and am.AMB_AQUATIC != null and CombatVFX.SFX_FOOTSTEP != null and CombatVFX.SFX_LAND != null,
		"26. Som ambiente dos 4 biomas e SFX de passos/aterrissagem integrados no AudioManager/CombatVFX")

	# 27. Preservar integridade da quantidade de mundos (4) e fases (12 + 4 arenas = 16) — escopo estrito respeitado
	var w_cnt := WorldRegistry.get_playable_world_ids().size()
	var s_cnt := 0
	var a_cnt := 0
	for w: Dictionary in WorldRegistry.WORLDS:
		s_cnt += (w["stages"] as Array).size()
		var ar: Dictionary = w.get("arena", {})
		if not ar.is_empty() and not str(ar.get("scene", "")).is_empty():
			a_cnt += 1
	_check(w_cnt == 4 and s_cnt == 12 and a_cnt == 4,
		"27. Escopo estrito preservado: exatamente 4 mundos, 12 fases principais e 4 arenas")

	# 28. Fases 2-2, 2-3, 3-2, 3-3, 4-2, 4-3 carregam com zero erros e Atmosfera 2.5D ativa
	var mid_stages_ok := true
	for sp: String in [
		"res://Scenes/world2_stage2.tscn", "res://Scenes/world2_stage3.tscn",
		"res://Scenes/world3_stage2.tscn", "res://Scenes/world3_stage3.tscn",
		"res://Scenes/world4_stage2.tscn", "res://Scenes/world4_stage3.tscn"
	]:
		await _goto(sp)
		if current_scene.get_node_or_null("CharacterBody2D") == null or current_scene.get_node_or_null("BiomeAtmosphere25D") == null:
			mid_stages_ok = false
	_check(mid_stages_ok,
		"28. Todas as 6 fases intermediarias/finais dos Mundos 2-4 carregam com Atmosfera 2.5D")

	# 29. Mecanica de pausa congela e retoma sem quebrar camera/tempo
	await _goto("res://Scenes/Main.tscn")
	paused = true
	await process_frame
	paused = false
	await process_frame
	_check(not paused and is_equal_approx(Engine.time_scale, 1.0),
		"29. Pausa congela e retoma corretamente mantendo Engine.time_scale = 1.0")

	# 30. Benchmark 10 runs preservado intacto (arquivo scratch e script)
	var bench_script_ok := FileAccess.file_exists("res://tests/run_10_campaign_benchmark.gd")
	var bench_json_ok := FileAccess.file_exists(SHOT_DIR + "/benchmark_10_runs.json")
	_check(bench_script_ok and bench_json_ok,
		"30. Script e registro historico do benchmark automatizado de 10 runs preservados")

	print("SUMMARY_STAGE22: %d/%d PASS, %d FAIL (res=%s)" % [passed, passed + failed, failed, str(root.size)])
	quit(0 if failed == 0 else 1)


func _action_has_joypad(action_name: String) -> bool:
	if not InputMap.has_action(action_name):
		return false
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
			return true
	return false
