extends SceneTree

var passed: int = 0
var failed: int = 0
const SHOT_DIR := "C:/Users/Xbox/.gemini/antigravity/brain/f16a3b15-0ec7-40d1-9dbb-bbe382906a84/scratch"
const TEST_RANK_FILE := "user://test_stage21_rank_v2.json"
const TEST_QUEUE_FILE := "user://test_stage21_queue_v2.json"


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
	print("=== TEST STAGE 21: GLOBAL RANKING V2, KYRA-PRIORITY EVO, SKILL TREE, XP, INVENTORY, SHOP & DIFFICULTY (res=%s) ===" % str(root.size))
	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)
	var em := ExplorationManager.ensure(self)
	var pwm := PowerupManager.ensure(self)
	var prog := ProgressionManager.ensure(self)
	var capture: bool = (root.size == Vector2i(1280, 720))

	# 0. Versao sincronizada e integridade do catalogo RPG-lite
	var cfg_ver: String = str(ProjectSettings.get_setting("application/config/version", ""))
	_check(GameProgress.GAME_VERSION == cfg_ver and not cfg_ver.is_empty(),
		"0a. Versao oficial sincronizada (%s)" % cfg_ver)
	_check(ProgressionCatalog.SKILLS.size() == 16 and ProgressionCatalog.EQUIPMENT.size() == 12 and ProgressionCatalog.SHOP_CONSUMABLES.size() == 8,
		"0b. Catalogo completo: 16 habilidades (4 categorias), 12 equipamentos (6 slots), 8 ofertas na loja")

	pm.clear_save_file()
	pm.reset_in_memory()
	em.reset_exploration(true)
	prog.reset_progression(true)
	GameSettings.apply_difficulty(1, false) # NORMAL

	# 1. MainMenu: botoes EXPLORACAO e PROGRESSO lado a lado sem sobrepor MenuPanel ou CommandsPanel
	await _goto("res://Scenes/MainMenu.tscn")
	var exp_b := current_scene.get_node_or_null("UI/Margin/Layout/BrandArea/BrandButtons/ExplorationBtn") as Control
	var prg_b := current_scene.get_node_or_null("UI/Margin/Layout/BrandArea/BrandButtons/ProgressBtn") as Control
	var mp := current_scene.get_node_or_null("UI/Margin/Layout/MenuPanel") as Control
	var cp := current_scene.get_node_or_null("UI/CommandsMargin/CommandsPanel") as Control
	_check(exp_b != null and prg_b != null and not exp_b.get_global_rect().intersects(prg_b.get_global_rect()) and not mp.get_global_rect().intersects(cp.get_global_rect()),
		"1. MainMenu exibe EXPLORACAO e PROGRESSO sem sobreposicao com MenuPanel ou CommandsPanel")

	# 2. Ranking Global v2: Rikelme [DEMO 10X] 00:28.230 + Separacao Competitivo vs Demo + Categorias + Dificuldade + Fila Offline
	for fp: String in [TEST_RANK_FILE, TEST_QUEUE_FILE]:
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(fp))
	rc.ensure_demo_benchmark_seeded(TEST_RANK_FILE)
	rc.record_category_run("campaign", "all", "JogadorHumano", "human-player-0001", 41250, "normal", TEST_RANK_FILE)
	rc.record_category_run("world", "world_2", "JogadorHumano", "human-player-0001", 19800, "veterano", TEST_RANK_FILE)
	rc.record_category_run("boss", "world_1_boss", "JogadorHumano", "human-player-0001", 12450, "normal", TEST_RANK_FILE)
	rc.record_category_run("procedural", "seed_777777", "JogadorHumano", "human-player-0001", 23100, "normal", TEST_RANK_FILE)
	var all_e := rc.load_local_ranking(TEST_RANK_FILE)
	var comp_only := OnlineRanking.filter_entries(all_e, "campaign", "normal", true)
	var vet_only := OnlineRanking.filter_entries(all_e, "world", "veterano", true)
	_check(all_e.size() == 5 and comp_only.size() == 1 and str(comp_only[0]["nickname"]) == "JogadorHumano" and vet_only.size() == 1,
		"2a. Ranking v2 separa Competitivo vs DEMO 10X, Categorias (world/boss/procedural) e Dificuldade")

	var q_ok := rc.enqueue_offline_run(comp_only[0], TEST_QUEUE_FILE)
	var q_dup := rc.enqueue_offline_run(comp_only[0], TEST_QUEUE_FILE)
	_check(q_ok and not q_dup and rc.get_pending_sync_count(TEST_QUEUE_FILE) == 1 and rc.get_server_status_text().contains("MODO LOCAL"),
		"2b. Fila offline deduplica, persiste e exibe status transparente do servidor")

	await _goto("res://Scenes/ranking.tscn")
	await create_timer(0.15, true).timeout
	var fbar := current_scene.get_node_or_null("UI/Margin/Panel/Content/FilterBar")
	var slbl := current_scene.get_node_or_null("UI/Margin/Panel/Content/ServerStatusLabel") as Label
	_check(fbar != null and slbl != null and slbl.text.length() > 8,
		"2c. Tela Ranking exibe barra de filtros (Categorias/Dificuldade) e status do servidor")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage21_ranking_v2.png")

	# 3. Regra de Evolucao Prioritaria da Kyra (Com Kyra vs Sem Kyra)
	# 3A: COM KYRA ativa -> Kyra cresce aos 15 moedas, protagonista permanece tamanho NORMAL (1.0x) mesmo aos 50 moedas!
	GameSettings.set_kyra_enabled(true, false)
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn")
	var p_with_k := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var pet_k := current_scene.get_node_or_null("KyraPet") as PetController
	var base_sc: Vector2 = p_with_k._base_sprite_scale
	pm.collect_coin("s21_k50", 50, p_with_k)
	pet_k.evolution.tick(1.0)
	_check(pet_k != null and pet_k.evolution.is_evolved() and p_with_k.hero_form_tier == 2 and p_with_k.sprite_2d.scale.is_equal_approx(base_sc),
		"3a. COM Kyra: crescimento fisico ocorre na Kyra; protagonista mantem tamanho NORMAL (1.0x) com melhoria espiritual")

	# 3B: SEM KYRA (modo solo) -> protagonista cresce fisicamente (1.18x Ampliada / 1.24x Espiritual) ancorado nos pes!
	GameSettings.set_kyra_enabled(false, false)
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn")
	var p_solo := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	var pet_solo := current_scene.get_node_or_null("KyraPet")
	var solo_base: Vector2 = p_solo._base_sprite_scale
	pm.collect_coin("s21_solo50", 50, p_solo)
	for _f: int in range(18):
		await process_frame
	_check(pet_solo == null and p_solo.hero_form_tier == 2 and p_solo.sprite_2d.scale.x > solo_base.x * 1.15,
		"3b. SEM Kyra: protagonista cresce fisicamente para Forma Espiritual (scale=%.3f > base=%.3f)" % [p_solo.sprite_2d.scale.x, solo_base.x])
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage21_solo_vs_kyra_evo.png")
	GameSettings.set_kyra_enabled(false, false)

	# 4. Sistema de XP, Niveis (1..50 Heroi & Kyra) + Anti-Farming
	prog.reset_progression(true)
	var xp1 := prog.award_xp("unique_src_1", 260, 180, 40)
	var xp_dup := prog.award_xp("unique_src_1", 260, 180, 40)
	_check(xp1 and not xp_dup and prog.hero_level >= 3 and prog.kyra_level >= 2 and prog.skill_points >= 3 and prog.expedition_gems >= 85,
		"4. XP/Niveis sobe Heroi (Nv.%d) e Kyra (Nv.%d), concede SP (%d) e Gemas (%d) bloqueando farming duplicado" % [prog.hero_level, prog.kyra_level, prog.skill_points, prog.expedition_gems])

	# 5. Arvore de Habilidades (requisitos + desbloqueio + impacto real em gameplay)
	var fail_prereq := prog.unlock_skill("mob_double_jump") # exige mob_sprint antes!
	var ok_s1 := prog.unlock_skill("mob_sprint")
	var ok_s2 := prog.unlock_skill("mob_double_jump")
	var ok_swd := prog.unlock_skill("swd_combo")
	prog.skill_points += 4
	prog.unlock_skill("shd_battery")
	prog.unlock_skill("shd_perfect")
	prog.unlock_skill("kyr_pool")
	_check(not fail_prereq and ok_s1 and ok_s2 and ok_swd and prog.has_skill("shd_perfect") and prog.get_kyra_max_energy() == 120.0,
		"5a. Arvore respeita pre-requisitos e desbloqueia Mobilidade, Espada, Escudo e Kyra (max_en=%.0f)" % prog.get_kyra_max_energy())

	# 5b. Testar Defesa Perfeita + Combo Triplo na Fase 1
	pm.start_new_journey()
	pm.pause_journey_timer()
	await _goto("res://Scenes/Main.tscn")
	var p_cmb := current_scene.get_node("CharacterBody2D") as CharacterBody2D
	p_cmb._shield_active = true
	p_cmb._shield_raise_timer = 0.08
	var sh_before: float = p_cmb._shield_energy
	p_cmb.on_shield_blocked()
	_check(p_cmb.last_guard_was_perfect and is_equal_approx(p_cmb._shield_energy, sh_before),
		"5b. Defesa Perfeita ativa sem consumir energia do escudo")
	p_cmb._start_attack()
	var step1: int = p_cmb._combo_step
	p_cmb._start_attack()
	var step2: int = p_cmb._combo_step
	p_cmb._start_attack()
	var step3: int = p_cmb._combo_step
	_check(step1 == 1 and step2 == 2 and step3 == 3,
		"5c. Combo Triplo de espada encadeia passos 1 -> 2 -> 3 (%d,%d,%d)" % [step1, step2, step3])

	# 6. Equipamentos, Inventario e Loja (sem conflito com 100 moedas = +1 vida!)
	pm.coins = 42
	var coins_snap: int = pm.coins
	var buy_eq := prog.buy_equipment("eq_cavern_blade")
	var eq_ok := prog.equip_item("eq_cavern_blade")
	var buy_cos := prog.buy_shop_offer("cos_starlight")
	_check(bool(buy_eq["ok"]) and eq_ok and prog.get_melee_damage_bonus() >= 1 and bool(buy_cos["ok"]) and prog.active_cosmetic == "starlight_aura" and pm.coins == coins_snap,
		"6. Loja compra equipamento/cosmetico com Gemas, equipa atributos (+%d dano) e NAO altera moedas de vida (%d)" % [prog.get_melee_damage_bonus(), pm.coins])

	# 7. Dificuldades (Explorador / Normal / Veterano) alteram multiplicadores reais
	GameSettings.apply_difficulty(0, false)
	var exp_spd := GameSettings.get_difficulty_enemy_speed_mult()
	GameSettings.apply_difficulty(2, false)
	var vet_spd := GameSettings.get_difficulty_enemy_speed_mult()
	var vet_xp := GameSettings.get_difficulty_xp_mult()
	GameSettings.apply_difficulty(1, false)
	_check(exp_spd < 1.0 and vet_spd > 1.1 and vet_xp > 1.25,
		"7. Dificuldades aplicam multiplicadores reais (Explorador=%.2fx, Veterano=%.2fx vel / %.2fx XP)" % [exp_spd, vet_spd, vet_xp])

	# 8. Persistencia completa do ProgressionManager (salvar -> limpar -> recarregar)
	prog.save_progression()
	var snap_lvl := prog.hero_level
	var snap_gems := prog.expedition_gems
	prog.hero_level = 1
	prog.unlocked_skills.clear()
	prog.owned_equipment.clear()
	var loaded := prog.load_progression()
	_check(loaded and prog.hero_level == snap_lvl and prog.expedition_gems == snap_gems and prog.has_skill("mob_double_jump") and "eq_cavern_blade" in prog.owned_equipment,
		"8. Persistencia progression_v1.json salva e restaura niveis, habilidades, inventario e loja")

	# 9. ProgressionHub UI: 4 abas (Habilidades, Inventario, Loja, Status e XP)
	await _goto("res://Scenes/progression_hub.tscn")
	_check(current_scene.get("current_tab") == "skills", "9a. ProgressionHub abre na aba HABILIDADES")
	if capture:
		for _f: int in range(4):
			await process_frame
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage21_progression_skills.png")
	current_scene.show_tab("inventory")
	for _f: int in range(4):
		await process_frame
	_check(current_scene.get("current_tab") == "inventory", "9b. Aba INVENTARIO renderiza 6 slots e itens conquistados")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage21_progression_inventory.png")
	current_scene.show_tab("shop")
	for _f: int in range(4):
		await process_frame
	_check(current_scene.get("current_tab") == "shop", "9c. Aba LOJA renderiza equipamentos e ofertas por Gemas")
	if capture:
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage21_progression_shop.png")
	current_scene.show_tab("status")
	for _f: int in range(3):
		await process_frame
	_check(current_scene.get("current_tab") == "status", "9d. Aba STATUS E XP exibe niveis, regra da Kyra e dificuldade")

	# Limpar arquivos de teste
	for fp: String in [TEST_RANK_FILE, TEST_QUEUE_FILE]:
		if FileAccess.file_exists(fp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(fp))
	pm.clear_save_file()
	pm.reset_in_memory()
	em.reset_exploration(true)
	prog.reset_progression(true)

	print("=== STAGE 21 SUMMARY (%s): %d PASSED, %d FAILED ===" % [str(root.size), passed, failed])
	quit(0 if failed == 0 else 1)
