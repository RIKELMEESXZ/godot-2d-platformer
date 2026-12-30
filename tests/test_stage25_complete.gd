extends SceneTree

const EXPECTED_2D_BODY: String = "res://pastas/player/android/android_player.png"
const EXPECTED_2D_SLASH: String = "res://pastas/player/android/android_slash.png"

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


func _goto(path: String, wait_phys: int = 6) -> void:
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
	for _i in range(5):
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


func _reset_clean_profile(pm: GameProgress) -> void:
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.coin_wallet = 0
	pm.total_coins_lifetime = 0
	pm.owned_skins = ["classic_green"]
	pm.selected_skin_id = "classic_green"
	pm.owned_mascots = ["kyra"]
	pm.selected_mascot_id = "none"
	pm.unlocked_achievements = []
	pm.personal_best_ms = 142000
	pm.save_profile()


func _collect_all_label_texts(node: Node) -> String:
	var acc := ""
	if node is Label:
		acc += (node as Label).text + "\n"
	for ch in node.get_children():
		acc += _collect_all_label_texts(ch)
	return acc


func _run() -> void:
	var win_sz := DisplayServer.window_get_size()
	var is_1280 := win_sz.x == 1280 and do_capture
	var is_mobile_844 := win_sz.x == 844 and win_sz.y == 390 and do_capture
	print("=== TEST STAGE 25 (v1.25.0): COMPLETE SUITE (win=%s, capture=%s) ===" % [str(win_sz), str(do_capture)])

	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)
	_reset_clean_profile(pm)

	# 1. Versao oficial sincronizada entre project.godot e GameProgress
	var cfg_ver := str(ProjectSettings.get_setting("application/config/version", ""))
	var expected_disp := "v" + cfg_ver
	_check(not cfg_ver.is_empty() and cfg_ver == GameProgress.GAME_VERSION and GameProgress.get_display_version() == expected_disp,
		"S25-01: Versao oficial %s sincronizada entre project.godot e GameProgress" % expected_disp)

	# 2. Menu Principal: LOJA, MASCOTE: NENHUM (padrao), Carteira e Android 2D
	await _goto("res://Scenes/MainMenu.tscn", 5)
	var shop_btn := current_scene.get_node_or_null("UI/Margin/Layout/MenuPanel/MenuButtons/shop_btn") as Button
	var mascot_btn := current_scene.get_node_or_null("UI/Margin/Layout/BrandArea/QuickStatusRow/MascotBtn") as Button
	var menu_hero := current_scene.find_child("AndroidHero", true, false) as Sprite2D
	var cmds_panel := current_scene.get_node_or_null("UI/CommandsMargin/CommandsPanel") as Control
	var menu_panel := current_scene.get_node_or_null("UI/Margin/Layout/MenuPanel") as Control
	var no_menu_overlap := menu_panel != null and cmds_panel != null and menu_panel.get_global_rect().end.y <= cmds_panel.get_global_rect().position.y + 1.0
	_check(shop_btn != null and shop_btn.visible and mascot_btn != null and mascot_btn.text == "MASCOTE: NENHUM" and menu_hero != null and menu_hero.texture.resource_path == EXPECTED_2D_BODY and no_menu_overlap,
		"S25-02: Menu Principal exibe LOJA, MASCOTE: NENHUM, Android 2D e zero sobreposicao")
	if is_1280:
		await _save_shot("s25_menu.png")

	# 3. Nova Tela de Creditos Humoristicos ('A REALIDADE DOS DESENVOLVEDORES')
	await _goto("res://Scenes/titlescream.tscn", 5)
	await create_timer(0.55, true).timeout
	var all_cred := _collect_all_label_texts(current_scene)
	var cred_texts_ok := (
		all_cred.contains("ANDROID CAVERN")
		and all_cred.contains(expected_disp)
		and all_cred.contains("A REALIDADE DOS DESENVOLVEDORES")
		and all_cred.contains("RK7 TTS & MR. MAGOO")
		and all_cred.contains("Vozes da nossa cabeça")
		and all_cred.contains("Mr. Magoo")
		and all_cred.contains("RK7 TTS")
		and all_cred.contains("Java e café - acabou dinheiro do monster")
		and all_cred.contains("Você, neste momento")
		and all_cred.contains("R$ 0,00 e muita fé")
		and all_cred.contains("2% restante")
		and all_cred.contains("CC BY 3.0")
	)
	var sanity_bar := current_scene.find_child("SanityBar", true, false) as ProgressBar
	var sanity_style := sanity_bar.get_theme_stylebox("fill") as StyleBoxFlat if sanity_bar != null else null
	var sanity_red := sanity_bar != null and is_equal_approx(sanity_bar.value, 2.0) and sanity_style != null and sanity_style.bg_color.r > 0.7 and sanity_style.bg_color.g < 0.4
	var cred_layout := current_scene.get_node("UI/Margin/Layout") as Control
	var cred_fits := cred_layout != null and cred_layout.size.y <= 316.0
	_check(cred_texts_ok and sanity_red and cred_fits,
		"S25-03: Creditos exibem todos os textos humoristicos exatos, RK7 TTS & MR. MAGOO, v1.25.0, barra vermelha 2%% e CC BY 3.0")
	if is_1280:
		await _save_shot("s25_credits_humor.png")

	# 4. Economia Dual (Moedas da Campanha x Carteira Permanente) + Anti-Duplicacao
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn", 6)
	var player := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	for i in range(15):
		pm.collect_coin("s25_test_c_%d" % i, 1, player)
	var dup_res := pm.collect_coin("s25_test_c_0", 1, player)
	var grown_solo: bool = bool(player.get("is_grown"))
	var wallet_15 := pm.coin_wallet == 15 and pm.coins == 15 and not bool(dup_res.get("collected", true))
	# 100 moedas = +1 vida extra SEM reduzir a carteira permanente!
	pm.lives = 4
	for i in range(100):
		pm.collect_coin("s25_extra_c_%d" % i, 1, player)
	var life_recovered := pm.lives == 5 and pm.coins == 15 and pm.coin_wallet == 115
	_check(grown_solo and wallet_15 and life_recovered,
		"S25-04: Economia dual validada (solo cresce com 15 moedas, anti-dup, 100 moedas=+1 vida, carteira=%d, campanha=%d)" % [pm.coin_wallet, pm.coins])

	# 5. Loja de Personalizacao (somente 2 abas: SKINS e MASCOTES) + Protecoes + Persistencia
	await _goto("res://Scenes/shop_menu.tscn", 5)
	var tabs_row := current_scene.get_node("UI/Margin/Layout/TabsRow") as HBoxContainer
	var tab_btn_count := 0
	for ch in tabs_row.get_children():
		if ch is Button:
			tab_btn_count += 1
	var unowned_equip_blocked := not pm.equip_skin("glacial_blue") and not pm.equip_mascot("ignis")
	var insuf_buy := pm.buy_skin("golden_royal")
	var buy_glacial := pm.buy_skin("glacial_blue", true)
	var dup_buy := pm.buy_skin("glacial_blue")
	# Comprar na loja deduz SOMENTE carteira permanente e NUNCA afeta moedas da campanha!
	var wallet_deducted_only := bool(buy_glacial.get("ok", false)) and pm.coin_wallet == 15 and pm.coins == 15 and not bool(insuf_buy.get("ok", true)) and not bool(dup_buy.get("ok", true)) and pm.coin_wallet >= 0
	_check(tab_btn_count == 2 and unowned_equip_blocked and wallet_deducted_only and CustomizationCatalog.SKINS.size() == 6 and CustomizationCatalog.MASCOTS.size() == 4,
		"S25-05: Loja tem exatamente 2 abas (6 skins 2D + 4 mascotes), protege contra duplicacao/saldo negativo e preserva moedas da fase")

	# Financiar carteira para validar compras de mascotes e skins + capturas da Loja
	pm.coin_wallet = 2000
	pm.save_profile()
	if is_instance_valid(pm._toast_layer):
		pm._toast_layer.queue_free()
	current_scene._refresh_wallet()
	current_scene._rebuild_catalog()
	current_scene._refresh_preview()
	if is_1280:
		await _save_shot("s25_shop_skins.png")

	var buy_ignis := pm.buy_mascot("ignis")
	var buy_boreal := pm.buy_mascot("boreal")
	var buy_astral := pm.buy_mascot("astral")
	var buy_gold := pm.buy_skin("golden_royal", true)
	current_scene._select_tab("mascots", false)
	if is_1280:
		await _save_shot("s25_shop_mascots.png")

	# Verificar persistencia de compras em disco
	var expected_wallet := pm.coin_wallet
	pm.load_profile()
	var persist_ok := (
		bool(buy_ignis.get("ok", false))
		and bool(buy_boreal.get("ok", false))
		and bool(buy_astral.get("ok", false))
		and bool(buy_gold.get("ok", false))
		and pm.coin_wallet == expected_wallet
		and pm.is_skin_owned("golden_royal")
		and pm.selected_skin_id == "golden_royal"
		and pm.is_mascot_owned("ignis")
		and pm.is_mascot_owned("boreal")
		and pm.is_mascot_owned("astral")
		and pm.is_mascot_owned("kyra")
	)
	_check(persist_ok, "S25-06: Compras de skins/mascotes e saldo da carteira persistem apos recarregamento do perfil (wallet=%d)" % pm.coin_wallet)

	# 6. Skins 2D puramente cosmeticas em gameplay + Modo Solo (NENHUM) sem HUD espiritual
	pm.equip_mascot("none")
	pm.equip_skin("glacial_blue")
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn", 8)
	var p_skin := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var sp_skin := p_skin.get_node("Sprite2D") as Sprite2D
	var col_skin := p_skin.get_node("CollisionShape2D") as CollisionShape2D
	var skin_2d_ok := (
		sp_skin.texture.resource_path == EXPECTED_2D_BODY
		and sp_skin.material is ShaderMaterial
		and sp_skin.hframes == 4
		and sp_skin.vframes == 5
		and (col_skin.shape as RectangleShape2D).size == Vector2(7, 7)
		and is_equal_approx(p_skin.MAX_SPEED, 150.0)
	)
	var solo_no_mascot := current_scene.get_node_or_null("KyraPet") == null and current_scene.get_node_or_null("KyraHUD") == null
	var tc_solo := current_scene.find_child("TouchControls", true, false)
	var touch_mascot_hidden: bool = tc_solo == null or tc_solo.get("kyra_bijuu_btn") == null or not bool((tc_solo.get("kyra_bijuu_btn") as Control).visible)
	_check(skin_2d_ok and solo_no_mascot and touch_mascot_hidden,
		"S25-07: Skin 2D aplicada sobre Android classico sem alterar atributos/colisao, e MASCOTE: NENHUM oculta pet/HUD/botoes")
	if is_1280:
		await _save_shot("s25_skin_gameplay.png")

	# 7. Sistema de Mascotes Opcionais: Kyra (gratuita) + Evolucao (15 moedas) + Montaria + Manto + Cooldowns 1.2s / 3.5s + Baryon exclusivo
	pm.equip_mascot("kyra")
	pm.equip_skin("classic_green")
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn", 10)
	var p_kyra := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var pet := current_scene.get_node_or_null("KyraPet") as PetController
	var khud := current_scene.get_node_or_null("KyraHUD")
	var no_pedestals := current_scene.get_node_or_null("SpiritEnergyNode_1") == null
	var kyra_ok := pet != null and khud != null and no_pedestals and pet.mascot_id == "kyra"
	var bijuu_ok := false
	var super_ok := false
	var baryon_excl_ok := false
	var evo_mount_mantle_ok := false
	if kyra_ok:
		pet.energy.current_energy = 100.0
		var orb1 := pet.abilities.cast_bijuu_bomb(pet.global_position, Vector2.RIGHT, pet.energy, pet.mantle, pet)
		var orb2_blocked := pet.abilities.cast_bijuu_bomb(pet.global_position, Vector2.RIGHT, pet.energy, pet.mantle, pet)
		bijuu_ok = orb1 != null and orb2_blocked == null and is_equal_approx(pet.abilities.bijuu_cd, 1.2)
		pet.energy.current_energy = 100.0
		var sup1 := pet.abilities.cast_super_bijuu(pet.global_position, Vector2.RIGHT, pet.energy, pet.mantle, pet)
		var sup2_blocked := pet.abilities.cast_super_bijuu(pet.global_position, Vector2.RIGHT, pet.energy, pet.mantle, pet)
		super_ok = sup1 != null and sup2_blocked == null and is_equal_approx(pet.abilities.super_cd, 3.5)
		# Transformacao especial na forma pequena (antes da evolucao) e bloqueio do Manto
		pet.energy.current_energy = 100.0
		var b_on := pet.activate_special_mode()
		var m_blocked := pet.mantle.activate(pet.evolution, pet.energy, pet.abilities.is_baryon_active)
		baryon_excl_ok = b_on and pet.abilities.is_baryon_active and not m_blocked
		if is_1280:
			await _save_shot("s25_kyra_gameplay.png")
		if is_mobile_844 and tc_solo == null:
			var tc_m := current_scene.find_child("TouchControls", true, false)
			if tc_m != null:
				tc_m.set_force_visible(true)
				await _save_shot("s25_mobile_844x390.png")
		elif is_mobile_844:
			var tc_m2 := current_scene.find_child("TouchControls", true, false)
			if tc_m2 != null:
				tc_m2.set_force_visible(true)
				await _save_shot("s25_mobile_844x390.png")
		# 15 moedas evoluem Kyra (e NAO crescem protagonista!); Baryon desativa; Montaria + Manto funcionam; Baryon bloqueado apos evolucao
		for i in range(15):
			pm.collect_coin("kyra_evo_c_%d" % i, 1, p_kyra)
		for _f in range(60):
			await physics_frame
		pet.energy.current_energy = 100.0
		var mounted := pet.toggle_mount()
		var mantle_on := pet.activate_special_mode()
		var baryon_blocked_after := pet.abilities.activate_baryon(pet.evolution, pet.energy, pet.mantle, pet)
		evo_mount_mantle_ok = (
			pet.evolution.is_evolved()
			and not p_kyra.is_grown
			and not pet.abilities.is_baryon_active
			and mounted
			and pet.mount_ctrl.is_mounted
			and mantle_on
			and pet.mantle.is_active
			and not baryon_blocked_after
		)
		pet.force_safe_dismount()
	_check(kyra_ok and bijuu_ok and super_ok and baryon_excl_ok and evo_mount_mantle_ok,
		"S25-08: Kyra funcional (sem pedestais, cd 1.2s/3.5s, Baryon exclusivo pequena, 15 moedas evoluem pet e nao heroi, Montaria + Manto OK)")

	# 8. Mascotes adicionais (Ignis, Boreal com lentidao glacial, Astral) + Desativacao sem perder desbloqueios
	var all_extra_ok := true
	var boreal_slow_ok := false
	for mid in ["ignis", "boreal", "astral"]:
		pm.equip_mascot(mid)
		pm.start_new_journey()
		pm.pause_journey_timer()
		await _goto("res://Scenes/Main.tscn", 8)
		var mpet := current_scene.get_node_or_null("KyraPet") as PetController
		if mpet == null or mpet.mascot_id != mid:
			all_extra_ok = false
			continue
		mpet.energy.current_energy = 100.0
		var morb := mpet.abilities.cast_bijuu_bomb(mpet.global_position, Vector2.RIGHT, mpet.energy, mpet.mantle, mpet)
		var msw := mpet.abilities.cast_shockwave(mpet.global_position, mpet.energy, mpet.mantle, mpet)
		if morb == null or not bool(msw.get("ok", false)):
			all_extra_ok = false
		if mid == "boreal":
			var enemies := get_nodes_in_group("enemy")
			if not enemies.is_empty():
				const OrbScript = preload("res://Scripts/kyra/bijuu_orb.gd")
				OrbScript.apply_frost_slow(enemies[0], 2.0)
				await physics_frame
				boreal_slow_ok = enemies[0].get_meta("frost_slowed", false) == true
	pm.equip_mascot("none")
	var disable_keeps_owned := pm.selected_mascot_id == "none" and pm.is_mascot_owned("kyra") and pm.is_mascot_owned("ignis") and pm.is_mascot_owned("boreal") and pm.is_mascot_owned("astral")
	_check(all_extra_ok and boreal_slow_ok and disable_keeps_owned,
		"S25-09: Mascotes Ignis, Boreal (lentidao glacial=%s) e Astral funcionam e desativar para NENHUM preserva todos desbloqueios" % str(boreal_slow_ok))

	# 9. Nova Regra de Game Over: perder 1 vida retorna ao checkpoint; perder 5 vidas mostra GAME OVER e reinicia AUTOMATICAMENTE na Fase 1 preservando carteira/loja!
	pm.equip_skin("golden_royal")
	pm.equip_mascot("ignis")
	pm.coin_wallet = 450
	pm.save_profile()
	pm.start_new_journey()
	pm.completed_stages = ["stage_1"]
	pm.current_stage_id = "stage_2"
	pm.current_checkpoint_id = "stage_2_start"
	pm.respawn_position = GameProgress.STAGES["stage_2"]["initial_spawn"]
	pm.activated_checkpoints = ["stage_1_start", "stage_2_start"]
	pm.coins = 33
	pm.save_progress()
	await _goto("res://Scenes/stage_2_crimson.tscn", 8)
	var p2 := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	p2._invuln_timer = 0.0
	pm._death_locked = false
	pm.handle_player_death(p2)
	await physics_frame
	await physics_frame
	var lost_one_stayed_s2 := pm.lives == 4 and current_scene.scene_file_path.ends_with("stage_2_crimson.tscn")

	# Perder as 4 vidas restantes -> GAME OVER -> reinicio automatico na Fase 1 (Main.tscn)
	for _d in range(4):
		p2._invuln_timer = 0.0
		pm._death_locked = false
		pm.handle_player_death(p2)
		await process_frame
	for _i in range(60):
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with("gameover.tscn"):
			break
	var reached_gameover := current_scene != null and current_scene.scene_file_path.ends_with("gameover.tscn")
	var no_retry_bypass: bool = reached_gameover and (current_scene.get("retry_stage3_btn") == null or not bool((current_scene.get("retry_stage3_btn") as Control).visible))
	if is_1280 and reached_gameover:
		if is_instance_valid(pm._toast_layer):
			pm._toast_layer.queue_free()
		current_scene.set("auto_restart_enabled", false)
		await create_timer(0.55, true).timeout
		await _save_shot("s25_gameover.png")
		current_scene.set("auto_restart_enabled", true)
	# Acelerar contagem para validar o reinicio automatico real para Fase 1 (Main.tscn)
	if reached_gameover:
		current_scene._countdown = 0.08
	for _i in range(90):
		await process_frame
		if current_scene != null and current_scene.scene_file_path.ends_with("Main.tscn"):
			break
	var auto_restarted_stage1 := (
		current_scene != null
		and current_scene.scene_file_path.ends_with("Main.tscn")
		and pm.lives == 5
		and pm.current_stage_id == "stage_1"
		and pm.coins == 0
		and pm.completed_stages.is_empty()
		and not pm.is_player_grown
		and not pm.kyra_evolved
		and pm.last_completed_run.is_empty()
	)
	var permanent_survived := (
		pm.coin_wallet == 450
		and pm.selected_skin_id == "golden_royal"
		and pm.selected_mascot_id == "ignis"
		and pm.is_mascot_owned("ignis")
		and pm.personal_best_ms == 142000
	)
	_check(lost_one_stayed_s2 and reached_gameover and no_retry_bypass and auto_restarted_stage1 and permanent_survived,
		"S25-10: Game Over validado (lost1=%s, go=%s, no_retry=%s, auto_s1=%s, perm=%s)" % [str(lost_one_stayed_s2), str(reached_gameover), str(no_retry_bypass), str(auto_restarted_stage1), str(permanent_survived)])

	# 10. Movimentacao, Combate (Pulo Duplo, Combo 3 Hits, Golpe Carregado, Guarda Perfeita + Reflexao) e Gamepad InputMap
	pm.equip_mascot("none")
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn", 8)
	var p_mov := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	# Pulo duplo no ar (2 physics_frames para move_and_slide atualizar is_on_floor=false antes do pulo aereo)
	p_mov.velocity = Vector2(0.0, -30.0)
	p_mov.global_position += Vector2(64.0, -28.0)
	await physics_frame
	await physics_frame
	p_mov.set("_coyote_timer", 0.0)
	p_mov.set("_air_jumps_left", 1)
	p_mov.set("_jump_buffer_timer", 0.10)
	await physics_frame
	await physics_frame
	var dbl_jump_ok: bool = int(p_mov.get("_air_jumps_left")) == 0 and p_mov.velocity.y < -100.0
	# Combo 3 hits + Golpe Carregado
	p_mov.call("_start_attack", false)
	var c1: int = int(p_mov.get("_combo_step"))
	p_mov.call("_start_attack", false)
	var c2: int = int(p_mov.get("_combo_step"))
	p_mov.call("_start_attack", false)
	var c3: int = int(p_mov.get("_combo_step"))
	p_mov.call("_start_attack", true)
	var charged_ok: bool = bool(p_mov.get("_attack_is_charged")) and int(p_mov.get("_combo_step")) == 3
	# Guarda Perfeita + Reflexao de projetil inimigo
	p_mov.set("_shield_active", true)
	p_mov.set("_shield_raise_timer", 0.05)
	p_mov.call("on_shield_blocked")
	var perfect_guard_ok: bool = bool(p_mov.get("last_guard_was_perfect"))
	# Gamepad InputMap
	var joy_ok := true
	var missing_joy: Array[String] = []
	for act in ["ui_left", "ui_right", "ui_up", "ui_down", "jump", "attack", "shield", "dash", "interact", "ui_cancel", "kyra_bijuu", "kyra_super", "kyra_mode", "kyra_mount"]:
		var has_joy := false
		for ev in InputMap.action_get_events(act):
			if ev is InputEventJoypadButton or ev is InputEventJoypadMotion:
				has_joy = true
				break
		if not has_joy:
			joy_ok = false
			missing_joy.append(act)
	_check(dbl_jump_ok and c1 == 1 and c2 == 2 and c3 == 3 and charged_ok and perfect_guard_ok and joy_ok,
		"S25-11: Movimentacao/Combate/Gamepad validados (dbl=%s, c=%d/%d/%d, chg=%s, pg=%s, joy=%s missing=%s)" % [str(dbl_jump_ok), c1, c2, c3, str(charged_ok), str(perfect_guard_ok), str(joy_ok), str(missing_joy)])

	# 11. Fases limpas (zero baus/blocos/pedestais), Fase de Natal (pulo 2x) e Ranking Rikelme 02:22 preservado
	var has_demo_rikelme := false
	for row in rc.load_local_ranking():
		if str(row.get("nickname", "")).contains("Rikelme") and int(row.get("completion_time_ms", 0)) == 142000:
			has_demo_rikelme = true
			break
	await _goto("res://Scenes/stage_christmas.tscn", 6)
	var px := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var xmas_ok := px != null and is_equal_approx(float(px.get("jump_height_scale")), 2.0)
	var no_polluted_nodes := (
		get_nodes_in_group("reward_block").is_empty()
		and get_nodes_in_group("spirit_barrier").is_empty()
	)
	_check(has_demo_rikelme and xmas_ok and no_polluted_nodes,
		"S25-12: Ranking Rikelme 02:22 preservado, Fase de Natal pulo 2x intacto e fases limpas sem blocos/pedestais artificiais")

	# 12. Polimento v1.25.1: Paridade de escudo/mascote nos Mundos 3 e 4, recuperacao apos morte, multitouch simultaneo e transicoes 4 mundos
	pm.equip_mascot("kyra")
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/world3_stage1.tscn", 6)
	var p3 := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var pet3 := current_scene.get_node_or_null("KyraPet") as PetController
	var w3_lives_before: int = int(current_scene.get("local_lives"))
	p3.set("_invuln_timer", 0.0)
	p3.set("look_dir", Vector2.RIGHT)
	p3.set("_shield_active", true)
	p3.set("_shield_energy", 1.6)
	current_scene.call("handle_special_stage_death", p3, p3.global_position + Vector2(30.0, 0.0))
	var w3_shield_ok: bool = int(current_scene.get("local_lives")) == w3_lives_before
	# Recuperacao do mascote ao respawnar o jogador
	if pet3 != null:
		pet3.global_position = Vector2(999.0, 999.0)
	p3.call("respawn_at", Vector2(90.0, 220.0))
	var pet_recovered_ok: bool = pet3 != null and pet3.global_position.distance_to(p3.global_position) < 60.0

	await _goto("res://Scenes/world4_stage1.tscn", 6)
	var p4 := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var w4_lives_before: int = int(current_scene.get("local_lives"))
	p4.set("_invuln_timer", 0.0)
	p4.set("look_dir", Vector2.RIGHT)
	p4.set("_shield_active", true)
	p4.set("_shield_energy", 1.6)
	current_scene.call("handle_special_stage_death", p4, p4.global_position + Vector2(30.0, 0.0))
	var w4_shield_ok: bool = int(current_scene.get("local_lives")) == w4_lives_before
	# Multitouch simultaneo (mover + pular + atacar + mascote sem sobreposicao)
	var tc4 := current_scene.find_child("TouchControls", true, false)
	var touch_no_overlap := true
	var multitouch_ok := false
	if tc4 != null:
		tc4.call("set_force_visible", true)
		await process_frame
		var rects: Array[Rect2] = []
		for bname in ["left_btn", "right_btn", "up_btn", "down_btn", "attack_btn", "shield_btn", "jump_btn", "dash_btn", "pause_btn", "kyra_bijuu_btn", "kyra_mode_btn", "kyra_mount_btn"]:
			var b := tc4.get(bname) as Control
			if b != null and b.visible:
				rects.append(b.get_global_rect())
		for a in range(rects.size()):
			for b_idx in range(a + 1, rects.size()):
				if rects[a].intersects(rects[b_idx]):
					touch_no_overlap = false
		tc4._dpad_finger = 0
		tc4._dpad_dir_state = {"dir": "right", "vec": Vector2i(1, 0), "left": false, "right": true, "up": false, "down": false}
		tc4._active_touches[1] = "jump"
		tc4._active_touches[2] = "attack"
		tc4._active_touches[3] = "kyra_bijuu"
		tc4._touch_order.assign([1, 2, 3])
		tc4.call("_sync_input_actions")
		var th: Dictionary = tc4.get("_touch_holding")
		multitouch_ok = bool(th.get("ui_right", false)) and bool(th.get("jump", false)) and bool(th.get("attack", false)) and bool(th.get("kyra_bijuu", false))
		tc4.call("_release_all_gameplay_touches")
	var st := PortalTransition.ensure(self)
	var trans_4w_ok := (
		str(st._style_for_target("res://Scenes/world2_stage1.tscn").get("text", "")).contains("MUNDO 2")
		and str(st._style_for_target("res://Scenes/world3_stage1.tscn").get("text", "")).contains("MUNDO 3")
		and str(st._style_for_target("res://Scenes/world4_stage1.tscn").get("text", "")).contains("MUNDO 4")
	)
	_check(w3_shield_ok and w4_shield_ok and pet_recovered_ok and touch_no_overlap and multitouch_ok and trans_4w_ok,
		"S25-13: Polimento v1.25.1 OK (escudo M3=%s/M4=%s, mascote_respawn=%s, touch_limpo=%s, multitouch=%s, transicoes_4M=%s)" % [str(w3_shield_ok), str(w4_shield_ok), str(pet_recovered_ok), str(touch_no_overlap), str(multitouch_ok), str(trans_4w_ok)])

	# Restaurar estado limpo ao finalizar
	_reset_clean_profile(pm)
	print("=== STAGE 25 SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
