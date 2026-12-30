extends SceneTree

var passed: int = 0
var failed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("[PASS] %s" % msg)
	else:
		failed += 1
		printerr("[FAIL] %s" % msg)


func _goto(path: String, wait_phys: int = 5) -> void:
	change_scene_to_file(path)
	for _i in range(60):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for _f in range(wait_phys):
		await physics_frame
	for _p in range(2):
		await process_frame


func _collect_label_texts(node: Node) -> String:
	var acc := ""
	if node is Label:
		acc += (node as Label).text + "\n"
	for ch in node.get_children():
		acc += _collect_label_texts(ch)
	return acc


func _init() -> void:
	call_deferred("_run")


func _reset_profile(pm: GameProgress) -> void:
	pm.exit_practice_mode()
	pm.set_boss_plus_active(false)
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.coin_wallet = 0
	pm.total_coins_lifetime = 0
	pm.owned_skins = ["classic_green"]
	pm.selected_skin_id = "classic_green"
	pm.owned_mascots = ["kyra", "ignis", "boreal", "astral"]
	pm.selected_mascot_id = "none"
	pm.dev_grant_redeemed = false
	pm.dev_grant_nonce = ""
	pm.unlocked_achievements = []
	pm.completed_world_stages = []
	pm.world_lives = {"world_2": 5, "world_3": 5, "world_4": 5}
	pm.save_profile()


func _sign_test_token(priv_key: CryptoKey, player_id: String, amount: int, nonce: String) -> String:
	var msg := DevAuthorization.build_canonical_message(player_id, amount, nonce)
	var digest := DevAuthorization.sha256_bytes(msg)
	var crypto := Crypto.new()
	var sig := crypto.sign(HashingContext.HASH_SHA256, digest, priv_key)
	var sig_b64u := DevAuthorization.base64url_encode(sig)
	return "%s.%d.%s.%s" % [DevAuthorization.TOKEN_PREFIX, amount, nonce, sig_b64u]


func _run() -> void:
	print("=== TEST SUITE v1.25.2 — CORRECOES NATIVAS, CONTROLES, DEV AUTH, CHEFE+, RANKING E ICONES ===")
	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)
	var st := PortalTransition.ensure(self)
	_reset_profile(pm)

	# 1. Versao 1.25.2 e quit_on_go_back desativado
	var cfg_ver := str(ProjectSettings.get_setting("application/config/version", ""))
	_check(cfg_ver == "1.25.2" and GameProgress.GAME_VERSION == "1.25.2" and not quit_on_go_back,
		"V1252-01: Versao 1.25.2 sincronizada e SceneTree.quit_on_go_back = false")

	# 2. Botao Voltar do Android em TODAS as telas (gameplay, pausa, submenus, menu principal, transicao)
	await _goto("res://Scenes/MainMenu.tscn", 4)
	var r_menu_open := pm.handle_android_back_request()
	var exit_ov := current_scene.get_node_or_null("ExitConfirmOverlay") as Control
	var exit_title := current_scene.find_child("Title", true, false)
	var all_menu_lbls := _collect_label_texts(exit_ov) if exit_ov != null else ""
	var exit_modal_ok := r_menu_open == "opened_exit_confirm" and exit_ov != null and exit_ov.visible and all_menu_lbls.contains("DESEJA SAIR DO JOGO?")
	var r_menu_close := pm.handle_android_back_request()
	var exit_closed_ok := r_menu_close == "closed_exit_confirm" and exit_ov != null and not exit_ov.visible

	# Submenus retornam ao Menu Principal
	var submenus_ok := true
	for sub_path: String in [
		"res://Scenes/shop_menu.tscn",
		"res://Scenes/options_menu.tscn",
		"res://Scenes/titlescream.tscn",
		"res://Scenes/ranking.tscn",
		"res://Scenes/exploration_journal.tscn",
		"res://Scenes/stage_select.tscn",
		"res://Scenes/world_select.tscn",
	]:
		await _goto(sub_path, 3)
		pm.handle_android_back_request()
		for _w in range(30):
			await process_frame
			if current_scene != null and current_scene.scene_file_path.ends_with("MainMenu.tscn"):
				break
		if current_scene == null or not current_scene.scene_file_path.ends_with("MainMenu.tscn"):
			submenus_ok = false
			printerr("  Submenu falhou no Voltar: ", sub_path)

	# Gameplay -> abre pausa -> fecha pausa -> bloqueado durante transicao
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn", 5)
	var r_pause := pm.handle_android_back_request()
	var paused_ok := r_pause == "opened_pause" and paused
	var r_resume := pm.handle_android_back_request()
	var resumed_ok := r_resume == "resumed_from_pause" and not paused
	st.is_transitioning = true
	var r_trans := pm.handle_android_back_request()
	st.is_transitioning = false
	var trans_blocked_ok := r_trans == "blocked_transition" and not paused

	_check(exit_modal_ok and exit_closed_ok and submenus_ok and paused_ok and resumed_ok and trans_blocked_ok,
		"V1252-02: Botao Voltar Android OK em todas as telas (exit_modal=%s, close=%s, submenus=%s, pause=%s, resume=%s, trans=%s)" % [
			exit_modal_ok, exit_closed_ok, submenus_ok, paused_ok, resumed_ok, trans_blocked_ok
		])

	# 3. Game Over definitivo por Mundo (M1->1-1, M2->2-1, M3->3-1, M4->4-1) preservando carteira/loja
	pm.coin_wallet = 777
	pm.selected_skin_id = "classic_green"
	pm.save_profile()
	var world_tests := [
		{"wid": "world_1", "start": "res://Scenes/stage_2_crimson.tscn", "expected_s1": "res://Scenes/Main.tscn"},
		{"wid": "world_2", "start": "res://Scenes/world2_stage3.tscn", "expected_s1": "res://Scenes/world2_stage1.tscn"},
		{"wid": "world_3", "start": "res://Scenes/world3_stage2.tscn", "expected_s1": "res://Scenes/world3_stage1.tscn"},
		{"wid": "world_4", "start": "res://Scenes/world4_stage3.tscn", "expected_s1": "res://Scenes/world4_stage1.tscn"},
	]
	var per_world_go_ok := true
	for wt: Dictionary in world_tests:
		var wid: String = str(wt["wid"])
		var start_sc: String = str(wt["start"])
		var exp_s1: String = str(wt["expected_s1"])
		pm.exit_practice_mode()
		if wid == "world_1":
			pm.start_new_journey()
			pm.completed_stages = ["stage_1"]
			pm.current_stage_id = "stage_2"
			pm.current_checkpoint_id = "stage_2_start"
			pm.respawn_position = GameProgress.STAGES["stage_2"]["initial_spawn"]
			pm.lives = 5
		else:
			pm.reset_world_lives(wid)
		await _goto(start_sc, 6)
		var pl := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
		# Perder 5 vidas consecutivas
		for _life in range(5):
			if pl != null:
				pl.set("_invuln_timer", 0.0)
				pl.set("is_grown", false)
			pm._death_locked = false
			if wid == "world_1":
				pm.handle_player_death(pl)
			else:
				current_scene.call("handle_special_stage_death", pl)
			await process_frame
		for _w in range(50):
			await process_frame
			if current_scene != null and current_scene.scene_file_path.ends_with("gameover.tscn"):
				break
		if current_scene == null or not current_scene.scene_file_path.ends_with("gameover.tscn"):
			per_world_go_ok = false
			printerr("  Game Over nao abriu para ", wid)
			continue
		current_scene.set("_countdown", 0.05)
		for _w2 in range(80):
			await process_frame
			if current_scene != null and current_scene.scene_file_path == exp_s1:
				break
		var restarted_right := current_scene != null and current_scene.scene_file_path == exp_s1
		var lives_restored := (pm.lives == 5) if wid == "world_1" else (pm.get_world_lives(wid) == 5)
		var wallet_kept := pm.coin_wallet == 777
		if not (restarted_right and lives_restored and wallet_kept):
			per_world_go_ok = false
			printerr("  Falha reinicio %s: scene=%s expected=%s lives=%s wallet=%d" % [
				wid, current_scene.scene_file_path if current_scene else "null", exp_s1, str(lives_restored), pm.coin_wallet
			])
	_check(per_world_go_ok, "V1252-03: Game Over por mundo reinicia na Fase 1 do mundo atual (M1..M4) com 5 vidas e preserva carteira=777")

	# 4. D-Pad 8 direcoes estilo console: zona morta, 8 setores, diagonais, arrasto continuo, soltura, pausa, multitouch e CIMA != pulo
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn", 8)
	var p1 := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var tc := current_scene.find_child("TouchControls", true, false)
	tc.set_force_visible(true)
	await process_frame
	var dpad: DPad8Way = tc.get_dpad_control()
	var center := dpad.get_pad_center_global()
	var r := 28.0

	# 4a. Deadzone central -> neutral + Cima no D-Pad / teclado NAO dispara pulo automatico em terra; botao Pulo SIM!
	var dz := DPad8Way.compute_direction_from_offset(Vector2(4.0, -3.0))
	var dz_ok := str(dz["dir"]) == "neutral" and not bool(dz["left"]) and not bool(dz["right"]) and not bool(dz["up"]) and not bool(dz["down"])
	Input.action_press("ui_right")
	for _f in range(14):
		await physics_frame
	Input.action_release("ui_right")
	for _f in range(6):
		await physics_frame
	var y_before_up := p1.global_position.y
	Input.action_press("ui_up")
	for _f in range(8):
		await physics_frame
	var no_auto_jump: bool = (not bool(p1.get("input_locked"))) and absf(p1.global_position.y - y_before_up) < 1.5 and p1.is_on_floor()
	Input.action_release("ui_up")
	for _f in range(2):
		await physics_frame
	Input.action_press("jump")
	for _f in range(8):
		await physics_frame
	var dedicated_jump_ok := p1.global_position.y < y_before_up - 6.0
	Input.action_release("jump")

	# 4b. Arrasto continuo sem levantar o dedo pelas 8 direcoes via eventos reais InputEventScreenTouch/Drag
	var dir_cases := [
		{"name": "right", "off": Vector2(r, 0.0), "l": false, "r": true, "u": false, "d": false},
		{"name": "down_right", "off": Vector2(r * 0.75, r * 0.75), "l": false, "r": true, "u": false, "d": true},
		{"name": "down", "off": Vector2(0.0, r), "l": false, "r": false, "u": false, "d": true},
		{"name": "down_left", "off": Vector2(-r * 0.75, r * 0.75), "l": true, "r": false, "u": false, "d": true},
		{"name": "left", "off": Vector2(-r, 0.0), "l": true, "r": false, "u": false, "d": false},
		{"name": "up_left", "off": Vector2(-r * 0.75, -r * 0.75), "l": true, "r": false, "u": true, "d": false},
		{"name": "up", "off": Vector2(0.0, -r), "l": false, "r": false, "u": true, "d": false},
		{"name": "up_right", "off": Vector2(r * 0.75, -r * 0.75), "l": false, "r": true, "u": true, "d": false},
	]
	var all_8_ok := true
	var t_down := InputEventScreenTouch.new()
	t_down.index = 0
	t_down.pressed = true
	t_down.position = center + dir_cases[0]["off"]
	tc._input(t_down)
	for dc: Dictionary in dir_cases:
		var t_drag := InputEventScreenDrag.new()
		t_drag.index = 0
		t_drag.position = center + dc["off"]
		tc._input(t_drag)
		var th: Dictionary = tc.get("_touch_holding")
		var ok_step: bool = (
			str(tc.get_dpad_direction()) == str(dc["name"])
			and bool(th["ui_left"]) == bool(dc["l"])
			and bool(th["ui_right"]) == bool(dc["r"])
			and bool(th["ui_up"]) == bool(dc["u"])
			and bool(th["ui_down"]) == bool(dc["d"])
		)
		if not ok_step:
			all_8_ok = false
			printerr("  Falha direcao D-Pad: ", dc["name"], " got=", tc.get_dpad_direction())

	# 4c. Multitouch simultaneo: D-Pad em up_right (dedo 0) + Pulo (dedo 1) + Ataque (dedo 2)
	var jump_pos := (tc.jump_btn as Control).get_global_rect().get_center()
	var atk_pos := (tc.attack_btn as Control).get_global_rect().get_center()
	var t_jump := InputEventScreenTouch.new()
	t_jump.index = 1
	t_jump.pressed = true
	t_jump.position = jump_pos
	tc._input(t_jump)
	var t_atk := InputEventScreenTouch.new()
	t_atk.index = 2
	t_atk.pressed = true
	t_atk.position = atk_pos
	tc._input(t_atk)
	var th_mt: Dictionary = tc.get("_touch_holding")
	var mt_ok := bool(th_mt["ui_right"]) and bool(th_mt["ui_up"]) and bool(th_mt["jump"]) and bool(th_mt["attack"])

	# 4d. Soltura imediata ao levantar os dedos (anti-stuck)
	for f_idx: int in [0, 1, 2]:
		var t_up := InputEventScreenTouch.new()
		t_up.index = f_idx
		t_up.pressed = false
		tc._input(t_up)
	var th_rel: Dictionary = tc.get("_touch_holding")
	var release_ok: bool = str(tc.get_dpad_direction()) == "neutral" and not bool(th_rel["ui_right"]) and not bool(th_rel["ui_up"]) and not bool(th_rel["jump"]) and not bool(th_rel["attack"])
	tc.set_force_visible(false)

	_check(dz_ok and all_8_ok and mt_ok and release_ok and no_auto_jump and dedicated_jump_ok,
		"V1252-04: D-Pad 8 direcoes OK (dz=%s, 8dirs=%s, multitouch=%s, rel=%s, up_no_jump=%s, jump_ok=%s)" % [
			dz_ok, all_8_ok, mt_ok, release_ok, no_auto_jump, dedicated_jump_ok
		])

	# 5. Menu Secreto de Autorizacao do Desenvolvedor (7 toques na versao + RSA-2048 offline + uso unico + 5000 moedas)
	_reset_profile(pm)
	await _goto("res://Scenes/titlescream.tscn", 4)
	var dev_ov := current_scene.get_node_or_null("DevAuthOverlay") as Control
	var hidden_initially := dev_ov != null and not dev_ov.visible
	for _tap in range(6):
		current_scene.call("register_version_tap")
	var still_hidden_at_6 := dev_ov != null and not dev_ov.visible
	current_scene.call("register_version_tap")
	var opened_at_7 := dev_ov != null and dev_ov.visible

	# Par RSA-2048 efemero de teste (valida algoritmo completo sem depender de chave privada no repositorio)
	var crypto := Crypto.new()
	var test_key := crypto.generate_rsa(2048)
	var test_pub_pem := test_key.save_to_string(true)

	var bad_fmt := pm.redeem_dev_coin_grant("INVALIDO", test_pub_pem)
	var wrong_pid_tok := _sign_test_token(test_key, "outro-perfil-00000000", 5000, "nonce001")
	var bad_pid := pm.redeem_dev_coin_grant(wrong_pid_tok, test_pub_pem)
	var wrong_amt_tok := _sign_test_token(test_key, pm.player_id, 99999, "nonce002")
	var bad_amt := pm.redeem_dev_coin_grant(wrong_amt_tok, test_pub_pem)
	var valid_tok := _sign_test_token(test_key, pm.player_id, 5000, "nonce777")
	var tampered_tok := valid_tok.substr(0, valid_tok.length() - 4) + "AAAA"
	var bad_sig := pm.redeem_dev_coin_grant(tampered_tok, test_pub_pem)

	var lives_before := pm.lives
	var good_res := pm.redeem_dev_coin_grant(valid_tok, test_pub_pem)
	var dup_res := pm.redeem_dev_coin_grant(valid_tok, test_pub_pem)
	var valid_tok2 := _sign_test_token(test_key, pm.player_id, 5000, "nonce888")
	var second_res := pm.redeem_dev_coin_grant(valid_tok2, test_pub_pem)

	# Recarregar perfil e gastar na loja para provar persistencia + usabilidade real
	pm.load_profile()
	var persisted_grant := pm.coin_wallet == 5000 and pm.dev_grant_redeemed and pm.lives == lives_before
	var shop_buy := pm.buy_skin("golden_royal", true)
	var shop_worked := bool(shop_buy.get("ok", false)) and pm.coin_wallet < 5000

	_check(
		hidden_initially and still_hidden_at_6 and opened_at_7
		and not bool(bad_fmt["ok"]) and not bool(bad_pid["ok"]) and not bool(bad_amt["ok"]) and not bool(bad_sig["ok"])
		and bool(good_res["ok"]) and int(good_res["amount"]) == 5000
		and not bool(dup_res["ok"]) and not bool(second_res["ok"])
		and persisted_grant and shop_worked,
		"V1252-05: Menu Dev secreto (7 toques) + RSA-2048 offline + uso unico + 5000 moedas usaveis na Loja OK"
	)

	# 6. Balanceamento CHEFE+: 2x HP (9->18) apenas em CHEFE+, regeneracao gradual APENAS com mascote (todos os 4), 0 regen solo, pausa e morte param regen
	var arenas := [
		{"path": "res://Scenes/sanctuary_boss_arena.tscn", "node": "SanctuaryLord"},
		{"path": "res://Scenes/world2_boss_arena.tscn", "node": "OrbitalGuardian"},
		{"path": "res://Scenes/world3_boss_arena.tscn", "node": "MagmaTitan"},
		{"path": "res://Scenes/world4_boss_arena.tscn", "node": "AbyssalLeviathan"},
	]
	# 6a. Modo normal: 9 HP e SEM BossPlusController mesmo com Kyra ativa!
	pm.equip_mascot("kyra")
	pm.set_boss_plus_active(false)
	await _goto("res://Scenes/sanctuary_boss_arena.tscn", 6)
	var normal_boss := current_scene.find_child("SanctuaryLord", true, false)
	var normal_ok := normal_boss != null and int(normal_boss.get("max_health")) == 9 and normal_boss.get_node_or_null("BossPlusController") == null

	# 6b. Modo CHEFE+ nos 4 chefes: todos dobram para 18 HP!
	var all_4_doubled := true
	pm.equip_mascot("none")
	for a: Dictionary in arenas:
		pm.set_boss_plus_active(true)
		await _goto(str(a["path"]), 6)
		var b := current_scene.find_child(str(a["node"]), true, false)
		var ctrl := b.get_node_or_null("BossPlusController") as BossPlusController if b != null else null
		if b == null or int(b.get("max_health")) != 18 or int(b.get("health")) != 18 or ctrl == null:
			all_4_doubled = false
			printerr("  CHEFE+ falhou em ", a["node"])

	# 6c. Solo (MASCOTE: NENHUM) em CHEFE+: ZERO regeneracao!
	pm.equip_mascot("none")
	pm.set_boss_plus_active(true)
	await _goto("res://Scenes/world2_boss_arena.tscn", 6)
	var b_solo := current_scene.find_child("OrbitalGuardian", true, false)
	var ctrl_solo := b_solo.get_node("BossPlusController") as BossPlusController
	b_solo.call("take_damage", 6) # 18 -> 12
	for _s in range(15):
		ctrl_solo._physics_process(1.0)
	var solo_no_regen := int(b_solo.get("health")) == 12 and is_equal_approx(ctrl_solo.regen_progress, 0.0)

	# 6d. Com qualquer um dos 4 mascotes (Kyra, Ignis, Boreal, Astral): regeneracao gradual ativa (1 HP / 10s), HUD atualiza, respeita teto, para na pausa e na morte!
	var mascots_regen_ok := true
	for mid: String in ["kyra", "ignis", "boreal", "astral"]:
		pm.equip_mascot(mid)
		pm.set_boss_plus_active(true)
		await _goto("res://Scenes/world2_boss_arena.tscn", 6)
		var bm := current_scene.find_child("OrbitalGuardian", true, false)
		var bhud := current_scene.find_child("BossHUD", true, false)
		var ctrl_m := bm.get_node("BossPlusController") as BossPlusController
		bm.call("take_damage", 5) # 18 -> 13
		var ratio_before := float(bhud.get("displayed_ratio"))
		ctrl_m._physics_process(5.0) # +0.5 HP fracionario na barra
		var ratio_mid := float(bhud.get("displayed_ratio"))
		ctrl_m._physics_process(5.5) # completa +1 HP (13 -> 14)
		var healed_to_14 := int(bm.get("health")) == 14 and ratio_mid > ratio_before
		# Pausa interrompe regeneracao
		paused = true
		var prog_paused := ctrl_m.regen_progress
		ctrl_m._physics_process(10.0)
		var pause_stops_regen := int(bm.get("health")) == 14 and is_equal_approx(ctrl_m.regen_progress, prog_paused)
		paused = false
		# Nao ultrapassa max_health (18)
		for _h in range(8):
			ctrl_m._physics_process(10.0)
		var capped_at_max := int(bm.get("health")) == 18
		# Apos derrota nao regenera
		bm.health_component.apply_damage(18, -1)
		ctrl_m._physics_process(20.0)
		var dead_no_regen := int(bm.get("health")) == 0 and bool(bm.get("is_dead"))
		if not (healed_to_14 and pause_stops_regen and capped_at_max and dead_no_regen):
			mascots_regen_ok = false
			printerr("  CHEFE+ regen falhou com mascote ", mid)
	pm.set_boss_plus_active(false)
	pm.equip_mascot("none")

	_check(normal_ok and all_4_doubled and solo_no_regen and mascots_regen_ok and is_equal_approx(ProjectileCooldown.GLOBAL_MIN_INTERVAL, 3.0),
		"V1252-06: CHEFE+ validado (normal_9hp=%s, 4chefes_18hp=%s, solo_0regen=%s, 4mascotes_regen=%s, cd=3.0s)" % [
			normal_ok, all_4_doubled, solo_no_regen, mascots_regen_ok
		])

	# 7. Ranking: Rikelme Moreira (02:22.000) e Mr. Magoo (02:22.500), sem [DEMO], dinamico e sem duplicacao
	var tmp_rank := "user://tmp_v1252_rank.json"
	if FileAccess.file_exists(tmp_rank):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_rank))
	rc.ensure_demo_benchmark_seeded(tmp_rank)
	rc.ensure_demo_benchmark_seeded(tmp_rank) # chamada dupla nao duplica
	var entries := rc.load_local_ranking(tmp_rank)
	var rikelme_ok := entries.size() == 2 and str(entries[0]["nickname"]) == "Rikelme Moreira" and int(entries[0]["completion_time_ms"]) == 142000 and int(entries[0]["rank"]) == 1
	var magoo_ok := entries.size() == 2 and str(entries[1]["nickname"]) == "Mr. Magoo" and int(entries[1]["completion_time_ms"]) == 142500 and int(entries[1]["stage_3_time_ms"]) == 68500 and int(entries[1]["rank"]) == 2
	# Insercao dinamica de jogador mais rapido (02:20.000 -> #1) e intermediario (02:22.250 -> #3)
	rc.record_local_run({
		"run_id": "v1252-fast-001", "player_id": "v1252-p-fast", "nickname": "RunnerTop",
		"stage_1_time_ms": 42000, "stage_2_time_ms": 30000, "stage_3_time_ms": 68000,
		"completion_time_ms": 140000, "completed_at": "2026-12-30T13:00:00Z",
	}, tmp_rank)
	var entries_dyn := rc.load_local_ranking(tmp_rank)
	var dyn_order_ok := entries_dyn.size() == 3 and str(entries_dyn[0]["nickname"]) == "RunnerTop" and str(entries_dyn[1]["nickname"]) == "Rikelme Moreira" and str(entries_dyn[2]["nickname"]) == "Mr. Magoo"
	if FileAccess.file_exists(tmp_rank):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_rank))

	# Tela visual de Ranking sem [DEMO] e exibindo ms distintos (02:22.000 e 02:22.500)
	await _goto("res://Scenes/ranking.tscn", 5)
	for _w in range(15):
		await process_frame
	var rank_txt := _collect_label_texts(current_scene)
	var ui_rank_ok := (
		not rank_txt.contains("[DEMO]")
		and rank_txt.contains("Rikelme Moreira")
		and rank_txt.contains("Mr. Magoo")
		and rank_txt.contains("02:22.000")
		and rank_txt.contains("02:22.500")
		and rank_txt.contains("01:08.5")
	)
	_check(rikelme_ok and magoo_ok and dyn_order_ok and ui_rank_ok,
		"V1252-07: Ranking atualizado (Rikelme 02:22.000, Mr. Magoo 02:22.500, sem [DEMO], dinamico=%s)" % str(dyn_order_ok))

	# 8. Novo conjunto de icones Android (dimensoes exatas + transparencia em fg e monochrome)
	var icon_specs := [
		{"path": "res://pastas/ui/icons/icon_classic_192.png", "w": 192, "h": 192, "alpha_corner": false},
		{"path": "res://pastas/ui/icons/icon_adaptive_bg_432.png", "w": 432, "h": 432, "alpha_corner": false},
		{"path": "res://pastas/ui/icons/icon_adaptive_fg_432.png", "w": 432, "h": 432, "alpha_corner": true},
		{"path": "res://pastas/ui/icons/icon_monochrome_432.png", "w": 432, "h": 432, "alpha_corner": true},
		{"path": "res://pastas/ui/icons/icon_playstore_512.png", "w": 512, "h": 512, "alpha_corner": false},
	]
	var icons_ok := true
	for sp: Dictionary in icon_specs:
		var img := Image.load_from_file(ProjectSettings.globalize_path(str(sp["path"])))
		if img == null or img.get_width() != int(sp["w"]) or img.get_height() != int(sp["h"]):
			icons_ok = false
			printerr("  Icone invalido: ", sp["path"])
			continue
		if bool(sp["alpha_corner"]) and img.get_pixel(0, 0).a > 0.01:
			icons_ok = false
			printerr("  Icone sem transparencia no canto: ", sp["path"])
	_check(icons_ok, "V1252-08: Todos os 5 icones Android validos (192, 432 bg/fg/mono, 512) com transparencia correta")

	_reset_profile(pm)
	print("=== v1.25.2 SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
