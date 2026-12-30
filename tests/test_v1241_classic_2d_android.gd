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


func _goto(path: String, wait_phys: int = 5) -> void:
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


func _is_player_2d(p: Node) -> bool:
	if p == null:
		return false
	var sp := p.get_node_or_null("Sprite2D") as Sprite2D
	var atk_sp := p.get_node_or_null("Attack/Sprite2D") as Sprite2D
	if sp == null or sp.texture == null or atk_sp == null or atk_sp.texture == null:
		return false
	var bp := sp.texture.resource_path
	var ap := atk_sp.texture.resource_path
	return bp == EXPECTED_2D_BODY and ap == EXPECTED_2D_SLASH and sp.hframes == 4 and sp.vframes == 5 and sp.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture-dir="):
			capture_dir = arg.substr("--capture-dir=".length())
			do_capture = not capture_dir.is_empty()
	call_deferred("_run")


func _run() -> void:
	var win_sz := DisplayServer.window_get_size()
	print("=== TEST v1.24.1: CLASSIC 2D ANDROID RESTORATION (win=%s, capture=%s) ===" % [str(win_sz), str(do_capture)])

	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)
	var is_1280 := win_sz.x == 1280 and do_capture
	var is_mobile_cap := win_sz.x == 844 and win_sz.y == 390 and do_capture

	# 0. Versao oficial sincronizada entre project.godot e GameProgress
	var cfg_ver := str(ProjectSettings.get_setting("application/config/version", ""))
	_check(cfg_ver == GameProgress.GAME_VERSION and GameProgress.get_display_version() == ("v" + cfg_ver),
		"Check 00: Versao oficial %s sincronizada entre project.godot e GameProgress" % GameProgress.get_display_version())

	# 1. Menu Principal, Creditos, GameOver e Victory usam Android classico 2D
	await _goto("res://Scenes/MainMenu.tscn", 4)
	var menu_hero := current_scene.find_child("AndroidHero", true, false) as Sprite2D
	var menu_2d := menu_hero != null and menu_hero.texture != null and menu_hero.texture.resource_path == EXPECTED_2D_BODY
	if is_1280:
		await _save_shot("v1241_menu_2d.png")

	await _goto("res://Scenes/titlescream.tscn", 4)
	var dev_v := current_scene.find_child("DevValue", true, false) as Label
	var ver_v := current_scene.find_child("VersionValue", true, false) as Label
	var cred_ok := dev_v != null and dev_v.text == "RK7 TTS & MR. MAGOO" and ver_v != null and ver_v.text.contains(GameProgress.get_display_version())
	if is_1280:
		await _save_shot("v1241_credits.png")

	await _goto("res://Scenes/gameover.tscn", 3)
	if current_scene != null and "auto_restart_enabled" in current_scene:
		current_scene.auto_restart_enabled = false
	var go_sp := current_scene.find_child("AndroidDefeated", true, false) as Sprite2D
	var go_2d := go_sp != null and go_sp.texture != null and go_sp.texture.resource_path == EXPECTED_2D_BODY

	await _goto("res://Scenes/journey_complete.tscn", 3)
	var jc_sp := current_scene.find_child("AndroidHero", true, false) as Sprite2D
	var jc_2d := jc_sp != null and jc_sp.texture != null and jc_sp.texture.resource_path == EXPECTED_2D_BODY
	_check(menu_2d and cred_ok and go_2d and jc_2d,
		"Check 01: Menu, Creditos (%s), Game Over e Vitoria utilizam Android 2D original" % GameProgress.get_display_version())

	# 2-8. Gameplay real na Fase 1: 2D garantido, animacoes, corrida, pulo, espada, escudo, dash, crescimento, colisoes, checkpoints
	pm.start_new_journey()
	pm.clear_save_file()
	await _goto("res://Scenes/Main.tscn", 8)
	var p1 := current_scene.find_child("CharacterBody2D", true, false) as CharacterBody2D
	var sp1 := p1.get_node("Sprite2D") as Sprite2D
	var fa := p1.get_node("Sprite2D/frame_anim") as AnimationPlayer
	var col1 := p1.get_node("CollisionShape2D") as CollisionShape2D

	var s2d_initial := _is_player_2d(p1)
	var feet_aligned := absf(sp1.offset.y - (-4.0)) < 0.05 and absf(sp1.scale.y - 1.0) < 0.05
	var col_preserved := col1 != null and col1.shape is RectangleShape2D and (col1.shape as RectangleShape2D).size == Vector2(7, 7)
	var anims_exist := fa.has_animation("idle") and fa.has_animation("walk") and fa.has_animation("jump") and fa.has_animation("fall") and fa.has_animation("attack") and fa.has_animation("hurt") and fa.has_animation("death")
	if is_1280:
		await _save_shot("v1241_world1_idle.png")

	# Corrida + direcao
	var x0 := p1.global_position.x
	Input.action_press("ui_right")
	for _f in range(14):
		await physics_frame
	var anim_walk := fa.current_animation == "walk"
	Input.action_release("ui_right")
	var ran_ok := p1.global_position.x > x0 + 5.0
	for _f in range(6):
		await physics_frame

	# Pulo + queda + aterrissagem
	var y0 := p1.global_position.y
	Input.action_press("jump")
	for _f in range(8):
		await physics_frame
	var jumped_ok := p1.global_position.y < y0 - 5.0
	var anim_jump := fa.current_animation == "jump" or fa.current_animation == "fall"
	if is_1280:
		await _save_shot("v1241_world1_jump.png")
	Input.action_release("jump")
	for _f in range(26):
		await physics_frame

	# Ataque com Espada 2D
	Input.action_press("attack")
	await physics_frame
	await physics_frame
	var atk_ok := bool(p1.call("is_attacking")) and fa.current_animation == "attack"
	var atk_still_2d := _is_player_2d(p1)
	if is_1280:
		await _save_shot("v1241_world1_attack.png")
	Input.action_release("attack")
	for _f in range(22):
		await physics_frame

	# Escudo frontal
	Input.action_press("shield")
	for _f in range(5):
		await physics_frame
	var sh_ok := bool(p1.get("_shield_active"))
	if is_1280:
		await _save_shot("v1241_world1_shield.png")
	Input.action_release("shield")
	for _f in range(6):
		await physics_frame

	# Dash Energetico (fantasmas 2D)
	var xd0 := p1.global_position.x
	Input.action_press("dash")
	for _f in range(6):
		await physics_frame
	var dash_ok := bool(p1.call("is_dashing")) or p1.global_position.x > xd0 + 10.0
	var dash_still_2d := _is_player_2d(p1)
	Input.action_release("dash")
	for _f in range(12):
		await physics_frame

	# Crescimento por moedas (mantendo 2D e pes alinhados em offset y=-5.0)
	var grew := bool(p1.call("try_grow", true))
	await process_frame
	var grown_2d := _is_player_2d(p1) and absf(sp1.scale.y - 1.25) < 0.05 and absf(sp1.offset.y - (-5.0)) < 0.05
	if is_1280:
		await _save_shot("v1241_world1_grown.png")
	p1.call("absorb_hit_with_growth")
	for _f in range(14):
		await process_frame
	var shrunk_ok := not bool(p1.get("is_grown")) and _is_player_2d(p1)

	# Mobile + Portal contextual com Android 2D
	var sp_lunar := current_scene.find_child("SecretPortalLunar", true, false)
	var tc := current_scene.find_child("TouchControls", true, false)
	var mobile_portal_ok := false
	if tc != null and sp_lunar != null:
		tc.set_force_visible(true)
		p1.global_position = sp_lunar.global_position
		for _f in range(5):
			await physics_frame
		await process_frame
		var ctx_btn := tc.find_child("ContextInteractBtn", true, false) as Button
		mobile_portal_ok = ctx_btn != null and ctx_btn.visible and _is_player_2d(p1)
		if is_mobile_cap:
			await _save_shot("v1241_mobile_portal_844x390.png")
		tc.set_force_visible(false)

	var cps := get_nodes_in_group("checkpoint")
	_check(s2d_initial and atk_still_2d and dash_still_2d and grown_2d and shrunk_ok,
		"Check 02: Ausencia total de substituicao 3D em todas as acoes (ataque/dash/crescimento/portal)")
	_check(anims_exist and anim_walk and anim_jump and atk_ok,
		"Check 03: Todas as animacoes 2D funcionais (idle/walk/jump/fall/attack/hurt/death)")
	_check(ran_ok and jumped_ok, "Check 04: Corrida e pulo preservados")
	_check(atk_ok and sh_ok, "Check 05: Espada 2D e escudo preservados")
	_check(dash_ok, "Check 06: Dash Energetico com afterimage 2D preservado")
	_check(grew and grown_2d and shrunk_ok, "Check 07: Crescimento por moedas 2D com pes alinhados")
	_check(feet_aligned and col_preserved, "Check 08: Colisoes intactas (7x7) e pes alinhados ao chao")
	_check(cps.size() >= 2, "Check 10: Checkpoints ativos preservados (%d)" % cps.size())
	_check(mobile_portal_ok, "Check 14: Controles touchscreen + portal contextual com Android 2D OK")

	# 9, 11, 17. Todos os 4 Mundos (12 fases) usando Android 2D + ZERO elementos removidos
	pm.completed_stages = ["stage_1", "stage_2"]
	var stage_paths: Array[String] = [
		"res://Scenes/Main.tscn", "res://Scenes/stage_2_crimson.tscn", "res://Scenes/stage_3_depths.tscn",
		"res://Scenes/world2_stage1.tscn", "res://Scenes/world2_stage2.tscn", "res://Scenes/world2_stage3.tscn",
		"res://Scenes/world3_stage1.tscn", "res://Scenes/world3_stage2.tscn", "res://Scenes/world3_stage3.tscn",
		"res://Scenes/world4_stage1.tscn", "res://Scenes/world4_stage2.tscn", "res://Scenes/world4_stage3.tscn",
	]
	var worlds_2d_ok := 0
	var unwanted_count := 0
	for spath: String in stage_paths:
		await _goto(spath, 5)
		var pl := current_scene.find_child("CharacterBody2D", true, false)
		if _is_player_2d(pl):
			worlds_2d_ok += 1
		unwanted_count += get_nodes_in_group("crumbling_platform").size() + get_nodes_in_group("treasure_chest").size() + get_nodes_in_group("powerup_pickup").size()
		if is_1280:
			if spath.ends_with("world2_stage1.tscn"):
				await _save_shot("v1241_world2_lunar.png")
			elif spath.ends_with("world3_stage1.tscn"):
				await _save_shot("v1241_world3_core.png")
			elif spath.ends_with("world4_stage1.tscn"):
				await _save_shot("v1241_world4_aquatic.png")
	_check(worlds_2d_ok == 12, "Check 09/11: Todas as 12 fases dos 4 mundos exibem o Android 2D classico (%d/12)" % worlds_2d_ok)
	_check(unwanted_count == 0, "Check 17: Zero blocos frageis, baus ou power-ups reintroduzidos (count=%d)" % unwanted_count)

	# 12. Todas as 4 Arenas de Chefes usando Android 2D (chefes preservados intactos!)
	var arena_paths: Array[String] = [
		"res://Scenes/sanctuary_boss_arena.tscn",
		"res://Scenes/world2_boss_arena.tscn",
		"res://Scenes/world3_boss_arena.tscn",
		"res://Scenes/world4_boss_arena.tscn",
	]
	var arenas_2d_ok := 0
	for apath: String in arena_paths:
		await _goto(apath, 5)
		var pl := current_scene.find_child("CharacterBody2D", true, false)
		if _is_player_2d(pl):
			arenas_2d_ok += 1
		if is_1280 and apath.ends_with("sanctuary_boss_arena.tscn"):
			await _save_shot("v1241_boss_combat.png")
	_check(arenas_2d_ok == 4, "Check 12: Todas as 4 arenas de chefes exibem o Android 2D classico (%d/4)" % arenas_2d_ok)

	# 13 & 15. Fase Especial de Natal, Desafios e Procedural com Android 2D
	await _goto("res://Scenes/stage_christmas.tscn", 5)
	var xmas_2d := _is_player_2d(current_scene.find_child("CharacterBody2D", true, false))
	if is_1280:
		await _save_shot("v1241_christmas_2d.png")
	_check(xmas_2d, "Check 13: Fase Especial de Natal exibe o Android 2D classico")

	SpecialChallengeRoom.configure_challenge("challenge_cavern_precision", "res://Scenes/stage_select.tscn")
	await _goto("res://Scenes/special_challenge.tscn", 5)
	var ch_2d := _is_player_2d(current_scene.find_child("CharacterBody2D", true, false))
	var ch_portals := current_scene.find_child("ChallengeStartReturnPortal", true, false) != null and current_scene.find_child("ChallengeEndReturnPortal", true, false) != null
	await _goto("res://Scenes/procedural_stage.tscn", 5)
	var proc_2d := _is_player_2d(current_scene.find_child("CharacterBody2D", true, false))
	_check(ch_2d and ch_portals and proc_2d, "Check 15: Desafios (com portais inicio/fim) e Procedural exibem o Android 2D classico")

	# 16. Persistencia do Ranking Rikelme Moreira 02:22 (142000ms)
	var tmp_rank := "user://tmp_v1241_rank.json"
	if FileAccess.file_exists(tmp_rank):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_rank))
	rc.ensure_demo_benchmark_seeded(tmp_rank)
	var rl := rc.load_local_ranking(tmp_rank)
	var rikelme_cnt := 0
	for r_item: Dictionary in rl:
		if str(r_item["nickname"]) == "Rikelme Moreira":
			rikelme_cnt += 1
	var rank_ok := rl.size() >= 1 and rikelme_cnt == 1 and str(rl[0]["nickname"]) == "Rikelme Moreira" and int(rl[0]["completion_time_ms"]) == 142000
	if FileAccess.file_exists(tmp_rank):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_rank))
	_check(rank_ok, "Check 16: Ranking Rikelme Moreira 02:22 (142000ms) preservado sem duplicacao")

	pm.clear_save_file()
	print("=== v1.24.1 SUMMARY (%s): %d PASSED, %d FAILED ===" % [str(win_sz), passed, failed])
	quit(0 if failed == 0 else 1)
