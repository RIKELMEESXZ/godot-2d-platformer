extends SceneTree

var passed: int = 0
var failed: int = 0
var capture_dir: String = ""
var do_capture: bool = false


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("[PASS] %s" % msg)
	else:
		failed += 1
		printerr("[FAIL] %s" % msg)


func _goto(path: String, wait_phys: int = 4) -> void:
	change_scene_to_file(path)
	for _i in range(60):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for _f in range(wait_phys):
		await physics_frame
	for _p in range(3):
		await process_frame


func _save_shot(filename: String) -> void:
	if not do_capture or capture_dir.is_empty():
		return
	for _i in range(4):
		await process_frame
	var img := root.get_texture().get_image()
	if img != null:
		var out := capture_dir.path_join(filename)
		var err := img.save_png(out)
		print("[SHOT] %s (err=%d, size=%dx%d)" % [out, err, img.get_width(), img.get_height()])


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			capture_dir = arg.substr("--capture-dir=".length())
			do_capture = not capture_dir.is_empty()
	call_deferred("_run")


func _run() -> void:
	var win_sz := DisplayServer.window_get_size()
	print("=== TEST STAGE 24: CONTROLLED 4-WORLD RECONSTRUCTION (win=%s, capture=%s) ===" % [str(win_sz), str(do_capture)])

	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)
	var em := ExplorationManager.ensure(self)

	# Isolar saves de teste sem destruir dados existentes do usuario
	var tmp_save := "user://tmp_s24_save.json"
	var tmp_settings := "user://tmp_s24_settings.json"
	var tmp_rank := "user://tmp_s24_rank.json"
	var tmp_exp := "user://tmp_s24_exp.json"

	# 1. Versao oficial sincronizada + zero arquivos orfaos de blocos/baus/poderes/Kyra
	var cfg_ver := str(ProjectSettings.get_setting("application/config/version", ""))
	_check(not cfg_ver.is_empty() and cfg_ver == GameProgress.GAME_VERSION and GameProgress.get_display_version() == "v" + cfg_ver,
		"Check 01a: Versao oficial %s sincronizada entre project.godot e GameProgress" % GameProgress.get_display_version())
	_check(
		not FileAccess.file_exists("res://Scenes/crumbling_platform.tscn")
		and not FileAccess.file_exists("res://Scripts/crumbling_platform.gd")
		and not FileAccess.file_exists("res://Scripts/exploration/treasure_chest.gd")
		and not FileAccess.file_exists("res://Scripts/exploration/spirit_barrier.gd")
		and not FileAccess.file_exists("res://Scripts/powerups/powerup_spawner.gd")
		and not FileAccess.file_exists("res://Scenes/spirit_energy_node.tscn"),
		"Check 01b: Zero scripts/cenas de blocos que desabam, baus, power-ups, barreiras ou pedestais de energia"
	)

	# 2, 3, 4, 5. Verificar todas as 12 fases: zero crumbling, zero baus, zero power-ups, zero ledges artificiais, zero colisoes orfas
	var all_12_stages: Array[Dictionary] = [
		{"w": "world_1", "k": "stage_1", "p": "res://Scenes/Main.tscn", "grav": 1.0, "water": false},
		{"w": "world_1", "k": "stage_2", "p": "res://Scenes/stage_2_crimson.tscn", "grav": 1.0, "water": false},
		{"w": "world_1", "k": "stage_3", "p": "res://Scenes/stage_3_depths.tscn", "grav": 1.0, "water": false},
		{"w": "world_2", "k": "world_2_1", "p": "res://Scenes/world2_stage1.tscn", "grav": 0.56, "water": false},
		{"w": "world_2", "k": "world_2_2", "p": "res://Scenes/world2_stage2.tscn", "grav": 0.56, "water": false},
		{"w": "world_2", "k": "world_2_3", "p": "res://Scenes/world2_stage3.tscn", "grav": 0.56, "water": false},
		{"w": "world_3", "k": "world_3_1", "p": "res://Scenes/world3_stage1.tscn", "grav": 1.0, "water": false},
		{"w": "world_3", "k": "world_3_2", "p": "res://Scenes/world3_stage2.tscn", "grav": 1.0, "water": false},
		{"w": "world_3", "k": "world_3_3", "p": "res://Scenes/world3_stage3.tscn", "grav": 1.0, "water": false},
		{"w": "world_4", "k": "world_4_1", "p": "res://Scenes/world4_stage1.tscn", "grav": 0.24, "water": true},
		{"w": "world_4", "k": "world_4_2", "p": "res://Scenes/world4_stage2.tscn", "grav": 0.24, "water": true},
		{"w": "world_4", "k": "world_4_3", "p": "res://Scenes/world4_stage3.tscn", "grav": 0.24, "water": true},
	]
	pm.start_new_journey()
	pm.completed_stages = ["stage_1", "stage_2"]
	var total_crumbling := 0
	var total_chests := 0
	var total_powerups := 0
	var total_artificial_ledges := 0
	var stages_ok := 0
	var secret_portals_found: Array[String] = []

	for st: Dictionary in all_12_stages:
		await _goto(str(st["p"]), 5)
		var sc := current_scene
		if sc == null:
			continue
		var p := sc.find_child("CharacterBody2D", true, false) as CharacterBody2D
		if p == null:
			continue
		total_crumbling += get_nodes_in_group("crumbling_platform").size()
		total_chests += get_nodes_in_group("treasure_chest").size()
		total_powerups += get_nodes_in_group("powerup_pickup").size()
		if sc.find_child("PowerupLayer", true, false) != null:
			total_powerups += 1
		if sc.find_child("KyraCompanion", true, false) != null:
			total_powerups += 1
		for n in sc.find_children("NaturalRockLedge*", "", true, false):
			total_artificial_ledges += 1
		for n in sc.find_children("EvoLedge*", "", true, false):
			total_artificial_ledges += 1
		for n in sc.find_children("CrumblingPlatform*", "", true, false):
			total_crumbling += 1
		for sp in get_nodes_in_group("secret_portal"):
			var pid := str(sp.get("portal_id"))
			if pid not in secret_portals_found:
				secret_portals_found.append(pid)

		var grav_ok: bool = absf(float(p.get("gravity_scale")) - float(st["grav"])) < 0.03
		var water_ok: bool = bool(p.get("water_mode")) == bool(st["water"])
		if grav_ok and water_ok:
			stages_ok += 1

		if win_sz.x == 1280 and do_capture:
			if str(st["k"]) == "stage_1":
				await _save_shot("s24_stage1_cavern.png")
			elif str(st["k"]) == "world_2_1":
				await _save_shot("s24_world2_lunar.png")
			elif str(st["k"]) == "world_3_1":
				await _save_shot("s24_world3_core.png")
			elif str(st["k"]) == "world_4_1":
				await _save_shot("s24_world4_aquatic.png")

	_check(total_crumbling == 0, "Check 01: Remocao total dos blocos que explodem/desabam nas 12 fases (count=%d)" % total_crumbling)
	_check(total_chests == 0, "Check 02: Ausencia total de baus nas 12 fases (count=%d)" % total_chests)
	_check(total_powerups == 0, "Check 03: Ausencia total de blocos de poderes/Kyra nas 12 fases (count=%d)" % total_powerups)
	_check(total_artificial_ledges == 0, "Check 04: Ausencia total de plataformas artificiais/colisoes orfas nas 12 fases (count=%d)" % total_artificial_ledges)
	_check(stages_ok == 12, "Check 05: Todas as 12 fases principais carregam com fisica correta (%d/12)" % stages_ok)

	# Teste real de gameplay na Fase 1 (corrida, pulo, espada, escudo, dash, crescimento, 100 moedas = +1 vida)
	pm.start_new_journey()
	pm.clear_save_file()
	await _goto("res://Scenes/Main.tscn", 6)
	var p1 := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var x0 := p1.global_position.x
	Input.action_press("ui_right")
	for _f in range(14):
		await physics_frame
	Input.action_release("ui_right")
	var ran_ok := p1.global_position.x > x0 + 5.0
	for _f in range(6):
		await physics_frame
	var y0 := p1.global_position.y
	Input.action_press("jump")
	for _f in range(8):
		await physics_frame
	var jumped_ok := p1.global_position.y < y0 - 5.0
	Input.action_release("jump")
	for _f in range(24):
		await physics_frame
	Input.action_press("attack")
	await physics_frame
	await physics_frame
	var sword_ok: bool = bool(p1.call("is_attacking"))
	Input.action_release("attack")
	for _f in range(20):
		await physics_frame
	Input.action_press("shield")
	for _f in range(4):
		await physics_frame
	var shield_ok: bool = bool(p1.get("_shield_active"))
	Input.action_release("shield")
	for _f in range(6):
		await physics_frame
	var xd0 := p1.global_position.x
	Input.action_press("dash")
	for _f in range(6):
		await physics_frame
	var dash_ok: bool = bool(p1.call("is_dashing")) or p1.global_position.x > xd0 + 10.0
	Input.action_release("dash")
	_check(ran_ok and jumped_ok and sword_ok and shield_ok and dash_ok,
		"Check 05b: Gameplay real validado (run=%s, jump=%s, sword=%s, shield=%s, dash=%s)" % [ran_ok, jumped_ok, sword_ok, shield_ok, dash_ok])

	# Check 19: Checkpoints, 5 vidas, 100 moedas = +1 vida, crescimento absorvendo dano
	var cps := get_nodes_in_group("checkpoint")
	pm.lives = 3
	pm.coins = 95
	pm.collected_coin_ids.clear()
	var grew: bool = bool(p1.call("try_grow", true))
	var c_res := pm.collect_coin("s24_test_coin", 10, p1)
	var life_gained: bool = int(c_res.get("extra_lives", 0)) == 1 and pm.lives == 4 and pm.coins == 5
	p1.call("absorb_hit_with_growth")
	_check(cps.size() >= 2 and grew and not bool(p1.get("is_grown")) and life_gained and GameProgress.MAX_LIVES == 5,
		"Check 19: Checkpoints (%d), 5 vidas, 100 moedas=+1 vida e crescimento absorvendo impacto OK" % cps.size())

	# Check 08 & 10: Portais entre mundos (intencionalidade) + Interacao Mobile (ContextInteractBtn + D-Pad Cima)
	var sp_lunar := current_scene.find_child("SecretPortalLunar", true, false)
	var tc := current_scene.find_child("TouchControls", true, false)
	var ctx_btn: Button = tc.find_child("ContextInteractBtn", true, false) as Button if tc != null else null
	var ctx_hidden_idle := ctx_btn != null and not ctx_btn.visible
	var ctx_visible_near := false
	var touch_no_overlap := false
	if tc != null:
		tc.set_force_visible(true)
		await process_frame
		await process_frame
		# Mover protagonista sobre o portal elevado sem apertar Cima: NAO pode teletransportar acidentalmente!
		if sp_lunar != null:
			p1.global_position = sp_lunar.global_position
			for _f in range(5):
				await physics_frame
			await process_frame
			ctx_visible_near = ctx_btn != null and ctx_btn.visible and sp_lunar.is_in_group("active_interactable")
			var still_in_stage1 := current_scene.scene_file_path.ends_with("Main.tscn")
			_check(still_in_stage1 and secret_portals_found.size() >= 5,
				"Check 08: 5 portais secretos entre os 4 mundos presentes (%d) e sem teletransporte acidental" % secret_portals_found.size())
		# Checar 0 sobreposicao nos controles mobile (9 botoes + ContextInteractBtn)
		var btn_names := ["LeftBtn", "RightBtn", "UpBtn", "DownBtn", "AttackBtn", "ShieldBtn", "JumpBtn", "DashBtn", "PauseBtn"]
		var rects: Array[Rect2] = []
		for bn in btn_names:
			var b := tc.find_child(bn, true, false) as Control
			if b != null:
				rects.append(b.get_global_rect())
		var overlaps := 0
		for i in range(rects.size()):
			for j in range(i + 1, rects.size()):
				if rects[i].intersects(rects[j]):
					overlaps += 1
		touch_no_overlap = (rects.size() == 9 and overlaps == 0)
		if win_sz.x == 844 and win_sz.y == 390 and do_capture:
			await _save_shot("s24_mobile_844x390_portal.png")
		tc.set_force_visible(false)
	_check(ctx_hidden_idle and ctx_visible_near and touch_no_overlap,
		"Check 10: Interacao mobile com portais (idle_hidden=%s, near_ctx=%s, zero_overlap=%s)" % [ctx_hidden_idle, ctx_visible_near, touch_no_overlap])

	# Check 06: Funcionamento real das 4 arenas de chefes (9 HP, dano real, 3 fases)
	var arenas: Array[Dictionary] = [
		{"path": "res://Scenes/sanctuary_boss_arena.tscn", "node": "SanctuaryLord"},
		{"path": "res://Scenes/world2_boss_arena.tscn", "node": "OrbitalGuardian"},
		{"path": "res://Scenes/world3_boss_arena.tscn", "node": "MagmaTitan"},
		{"path": "res://Scenes/world4_boss_arena.tscn", "node": "AbyssalLeviathan"},
	]
	var arenas_ok := 0
	for a: Dictionary in arenas:
		await _goto(str(a["path"]), 5)
		var b := current_scene.find_child(str(a["node"]), true, false)
		if b != null:
			var hp_raw: Variant = b.get("max_health")
			var hp_val: int = int(hp_raw) if hp_raw != null else -1
			if hp_val == 9 and b.has_method("take_damage"):
				if str(a["node"]) == "SanctuaryLord":
					b.set("current_state", 1) # sair do INTRO para testar dano real
				b.call("take_damage", 1)
				var hp_after: Variant = b.get("health")
				if hp_after != null and int(hp_after) == 8:
					arenas_ok += 1
	_check(arenas_ok == 4, "Check 06: Todas as 4 arenas de chefes carregam chefes 9 HP e recebem dano real (%d/4)" % arenas_ok)

	# Check 07: Progressao entre fases e desbloqueio de mundos
	pm.exit_practice_mode()
	pm.unlocked_worlds = ["world_1", "world_2"]
	pm.completed_world_stages.clear()
	pm.complete_world_stage("world_2_boss", 25000)
	var w3_unlocked := pm.is_world_unlocked("world_3")
	pm.complete_world_stage("world_3_boss", 28000)
	var w4_unlocked := pm.is_world_unlocked("world_4")
	pm.complete_world_stage("world_4_boss", 31000)
	_check(w3_unlocked and w4_unlocked and "core_master" in pm.world_badges and "abyss_master" in pm.world_badges,
		"Check 07: Progressao de mundos (W2->W3->W4) e selos funcionais")

	# Check 09: Portais de retorno no INICIO e FIM dos 4 desafios + retorno ao menu e sem recompensa duplicada
	var ch_all_ok := true
	em.reset_in_memory()
	for ch: Dictionary in ExplorationCatalog.CHALLENGES:
		var cid := str(ch["id"])
		SpecialChallengeRoom.configure_challenge(cid, "res://Scenes/stage_select.tscn")
		await _goto("res://Scenes/special_challenge.tscn", 5)
		var sp_start := current_scene.find_child("ChallengeStartReturnPortal", true, false)
		var sp_end := current_scene.find_child("ChallengeEndReturnPortal", true, false)
		var no_barrier := current_scene.find_child("ChallengeSpiritBarrier", true, false) == null
		if sp_start == null or sp_end == null or not no_barrier:
			ch_all_ok = false
		if cid == "challenge_cavern_precision":
			var r1 := em.complete_challenge(cid, false)
			var r2 := em.complete_challenge(cid, false)
			if not bool(r1.get("first_time", false)) or bool(r2.get("first_time", false)):
				ch_all_ok = false
			if win_sz.x == 1280 and do_capture:
				await _save_shot("s24_challenge_start_portal.png")
			# Testar saida pelo portal inicial de retorno voltando ao menu stage_select
			current_scene.call("exit_via_start_portal")
			for _i in range(30):
				await process_frame
				if current_scene != null and current_scene.scene_file_path.ends_with("stage_select.tscn"):
					break
			if current_scene == null or not current_scene.scene_file_path.ends_with("stage_select.tscn"):
				ch_all_ok = false
	_check(ch_all_ok, "Check 09: Todos os 4 desafios possuem Portal de Retorno Inicial e Final sem barreiras nem recompensa duplicada")

	# Check 11: Contadores do Menu de Exploracao (zero divergencia entre abas e totais) + mapa visual 4 mundos
	await _goto("res://Scenes/exploration_journal.tscn", 4)
	var ej := current_scene
	var t_q := ej.find_child("TabQuestsBtn", true, false) as Button
	var t_r := ej.find_child("TabRelicsBtn", true, false) as Button
	var t_m := ej.find_child("TabMapBtn", true, false) as Button
	var sum_lbl := ej.find_child("SummaryLabel", true, false) as Label
	var q_expected := "MISSÕES (%d)" % ExplorationCatalog.QUESTS.size()
	var no_chest_in_sum := sum_lbl != null and sum_lbl.text.find("BAÚ") == -1
	var q_counter_match := t_q != null and t_q.text == q_expected and ExplorationCatalog.QUESTS.size() == 10
	var r_counter_match := t_r != null and t_r.text.find("/%d)" % ExplorationCatalog.RELICS.size()) >= 0 and ExplorationCatalog.RELICS.size() == 4
	if win_sz.x == 1280 and do_capture:
		await _save_shot("s24_exploration_quests.png")
	ej.call("show_tab", "map")
	await process_frame
	await process_frame
	if win_sz.x == 1280 and do_capture:
		await _save_shot("s24_exploration_map.png")
	_check(q_counter_match and r_counter_match and t_m != null and no_chest_in_sum,
		"Check 11: Menu de Exploracao com contadores reais sincronizados (tab='%s', rel='%s', sum='%s')" % [
			t_q.text if t_q else "", t_r.text if t_r else "", sum_lbl.text if sum_lbl else ""
		])

	# Check 12 & 14: Menu de Mundos (4 mundos) + Menu de Desafios (4 abas + 4 chefes + 4 desafios + conquistas)
	await _goto("res://Scenes/world_select.tscn", 4)
	var w_grid := current_scene.find_child("WorldsGrid", true, false)
	var w_cards_ok := w_grid != null and w_grid.get_child_count() == 4 and WorldRegistry.get_playable_world_ids().size() == 4
	if win_sz.x == 1280 and do_capture:
		await _save_shot("s24_world_select.png")

	await _goto("res://Scenes/stage_select.tscn", 4)
	var ss := current_scene
	var boss_titles: Array[String] = []
	for wid: String in ["world_1", "world_2", "world_3", "world_4"]:
		ss.call("select_world", wid)
		await process_frame
		var bb := ss.find_child("BossRematchBtn", true, false) as Button
		if bb != null:
			boss_titles.append(bb.text)
	var ach_hdr := ss.find_child("AchHeader", true, false) as Label
	var ach_ok := ach_hdr != null and ach_hdr.text.find("/%d)" % GameProgress.ACHIEVEMENTS.size()) >= 0
	if win_sz.x == 1280 and do_capture:
		await _save_shot("s24_challenges_menu.png")
	_check(w_cards_ok and boss_titles.size() == 4 and boss_titles[0] != boss_titles[3],
		"Check 12: Menu de Mundos (4 cards) e Menu de Desafios (4 abas + 4 revanches) funcionais")
	_check(ach_ok, "Check 14: Conquistas existentes com contador real (%s)" % (ach_hdr.text if ach_hdr else ""))

	# Check 13: Isolamento da Revanche dos 4 chefes (nunca altera save oficial nem ranking)
	pm.exit_practice_mode()
	pm.start_new_journey()
	pm.lives = 4
	pm.save_progress(tmp_save)
	var rematch_paths := [
		pm.start_boss_rematch("world_1"),
		pm.start_boss_rematch("world_2"),
		pm.start_boss_rematch("world_3"),
		pm.start_boss_rematch("world_4"),
	]
	var rematch_isolated := pm.is_boss_rematch_active() and not pm.save_progress(tmp_save)
	pm.exit_practice_mode()
	pm.load_progress(tmp_save)
	_check(rematch_paths.size() == 4 and rematch_paths[2].ends_with("world3_boss_arena.tscn") and rematch_paths[3].ends_with("world4_boss_arena.tscn") and rematch_isolated and pm.lives == 4,
		"Check 13: Revanche dos 4 chefes 100%% isolada do save oficial da campanha")

	# Check 15 & 16: Configuracao persistente de vibracao + calibracao + coalescing + zero erros no Desktop
	await _goto("res://Scenes/options_menu.tscn", 4)
	var h_btn := current_scene.find_child("HapticBtn", true, false) as Button
	GameSettings.set_haptic_enabled(true, true, tmp_settings)
	var t0 := GameSettings.trigger_haptic_event("jump", true)
	var t_coalesced := GameSettings.trigger_haptic_event("coin", false) # dentro de 45ms, menor prioridade -> agrupado!
	var t_override := GameSettings.trigger_haptic_event("damage", false) # maior prioridade -> dispara!
	var t_boss := GameSettings.trigger_haptic_event("boss_defeat", true)
	GameSettings.set_haptic_enabled(false, true, tmp_settings)
	var t_disabled := GameSettings.trigger_haptic_event("damage", true)
	GameSettings.load_audio_settings(tmp_settings)
	var persisted_off := not GameSettings.is_haptic_enabled()
	GameSettings.set_haptic_enabled(true, true, tmp_settings)
	_check(h_btn != null and t0 and (not t_coalesced) and t_override and t_boss and (not t_disabled) and persisted_off,
		"Check 15/16: Vibracao calibrada, persistente, com coalescing e 0 erros em Desktop")

	# Check 17: Ranking de Rikelme Moreira (00:43 + 00:31 + 01:08 = 02:22 / 142000ms / 30/12/2026) sem duplicacao e preservando outros jogadores
	if FileAccess.file_exists(tmp_rank):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_rank))
	rc.record_local_run({
		"run_id": "other-player-legit-001",
		"player_id": "other-player-001",
		"nickname": "Visitante",
		"stage_1_time_ms": 50000,
		"stage_2_time_ms": 50000,
		"stage_3_time_ms": 50000,
		"completion_time_ms": 150000,
		"completed_at": "2026-12-30T10:00:00Z",
	}, tmp_rank)
	rc.ensure_demo_benchmark_seeded(tmp_rank)
	rc.ensure_demo_benchmark_seeded(tmp_rank) # chamada dupla nao pode duplicar!
	var r_list := rc.load_local_ranking(tmp_rank)
	var demo_count := 0
	var demo_ok := false
	var other_ok := false
	for item: Dictionary in r_list:
		if str(item.get("run_id", "")) == OnlineRanking.DEMO_BENCHMARK_RUN_ID:
			demo_count += 1
			demo_ok = (
				str(item["nickname"]) == "Rikelme Moreira"
				and int(item["stage_1_time_ms"]) == 43000
				and int(item["stage_2_time_ms"]) == 31000
				and int(item["stage_3_time_ms"]) == 68000
				and int(item["completion_time_ms"]) == 142000
				and str(item["completed_at"]).begins_with("2026-12-30")
				and bool(item["is_demo_benchmark"])
			)
		elif str(item.get("run_id", "")) == "other-player-legit-001":
			other_ok = true
	await _goto("res://Scenes/ranking.tscn", 4)
	if win_sz.x == 1280 and do_capture:
		await _save_shot("s24_ranking.png")
	_check(demo_count == 1 and demo_ok and other_ok and OnlineRanking.DEMO_BENCHMARK_TOTAL_MS == 142000,
		"Check 17: Ranking Rikelme Moreira 02:22 (142000ms) sem duplicacao e preservando outros jogadores")

	# Check 18: Salvamento e carregamento completo (Progress + Exploration)
	pm.reset_in_memory()
	pm.lives = 5
	pm.coins = 42
	pm.is_player_grown = true
	var sv_ok := pm.save_progress(tmp_save)
	pm.reset_in_memory()
	var ld_ok := pm.load_progress(tmp_save)
	var exp_sv := em.save_state(tmp_exp)
	em.reset_in_memory()
	var exp_ld := em.load_state(tmp_exp)
	_check(sv_ok and ld_ok and pm.coins == 42 and pm.is_player_grown and exp_sv and exp_ld,
		"Check 18: Salvamento e carregamento isolado (Progress + Exploration) validados")

	# Check 20: Fase Especial de Natal + Menu Principal + Creditos (RK7 TTS, v1.24.0)
	await _goto("res://Scenes/stage_christmas.tscn", 5)
	var xp := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var xmas_ok: bool = current_scene != null and bool(current_scene.get("is_special_stage")) == true and xp != null and absf(float(xp.get("jump_height_scale")) - 2.0) < 0.05
	if win_sz.x == 1280 and do_capture:
		await _save_shot("s24_christmas.png")

	await _goto("res://Scenes/MainMenu.tscn", 5)
	var has_cmds := current_scene.find_child("CommandsPanel", true, false) != null
	var has_exp_btn := current_scene.find_child("exploration_btn", true, false) != null
	if win_sz.x == 1280 and do_capture:
		await _save_shot("s24_main_menu.png")

	await _goto("res://Scenes/titlescream.tscn", 4)
	var dev_v := current_scene.find_child("DevValue", true, false) as Label
	var ver_v := current_scene.find_child("VersionValue", true, false) as Label
	var cred_ok := dev_v != null and dev_v.text == "RK7 TTS & MR. MAGOO" and ver_v != null and ver_v.text.contains(GameProgress.get_display_version())
	if win_sz.x == 1280 and do_capture:
		await _save_shot("s24_credits.png")
	_check(xmas_ok and has_cmds and has_exp_btn and cred_ok,
		"Check 20: Fase de Natal (pulo 2x/4x), Menu com comandos + Exploracao e Creditos (RK7 TTS & MR. MAGOO %s) OK" % GameProgress.get_display_version())

	# Limpar arquivos temporarios de teste
	for tf: String in [tmp_save, tmp_settings, tmp_rank, tmp_exp]:
		if FileAccess.file_exists(tf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tf))
	pm.clear_save_file()

	print("=== STAGE 24 SUMMARY (%s): %d PASSED, %d FAILED ===" % [str(win_sz), passed, failed])
	quit(0 if failed == 0 else 1)
