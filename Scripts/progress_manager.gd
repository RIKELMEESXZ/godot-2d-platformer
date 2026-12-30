class_name GameProgress
extends Node

static var current: GameProgress = null

signal lives_changed(new_lives: int)
signal checkpoint_activated(checkpoint_id: String, stage_id: String)
signal stage_completed(stage_id: String)
signal journey_completed(run_data: Dictionary)
signal crystals_changed(total_collected: int)
signal coins_changed(total_coins: int)
signal wallet_changed(new_wallet: int)
signal customization_changed(skin_id: String, mascot_id: String)
signal mascot_coin_fed(amount: int)
signal extra_life_earned(new_lives: int)
signal achievement_unlocked(achievement_id: String, title: String)

const SAVE_PATH: String = "user://save_progress.json"
const SAVE_TMP_PATH: String = "user://save_progress.tmp"
const WEB_STORAGE_KEY: String = "android_cavern_save_v1"

const PROFILE_PATH: String = "user://player_profile.json"
const PROFILE_TMP_PATH: String = "user://player_profile.tmp"
const WEB_PROFILE_KEY: String = "android_cavern_profile_v1"

const SAVE_VERSION: int = 1
const PROFILE_VERSION: int = 3
const GAME_VERSION: String = "1.25.3"
const MAX_LIVES: int = 5
const COINS_PER_EXTRA_LIFE: int = 100
const COINS_FOR_GROWTH: int = 15
const DEV_COIN_GRANT_AMOUNT: int = 5000

const WORLD_FIRST_STAGES: Dictionary = {
	"world_1": "res://Scenes/Main.tscn",
	"world_2": "res://Scenes/world2_stage1.tscn",
	"world_3": "res://Scenes/world3_stage1.tscn",
	"world_4": "res://Scenes/world4_stage1.tscn",
}

const WORLD_STAGE1_LABELS: Dictionary = {
	"world_1": "MUNDO 1 - FASE 1 (CAVERNA AZUL)",
	"world_2": "MUNDO 2 - FASE 1 (CRATERAS DA LUA)",
	"world_3": "MUNDO 3 - FASE 1 (CAVERNAS DE LAVA)",
	"world_4": "MUNDO 4 - FASE 1 (RECIFE SUBMERSO)",
}


static func get_display_version() -> String:
	return "v" + GAME_VERSION
const TOTAL_JOURNEY_CRYSTALS: int = 24
const DEFAULT_STAGE_ID: String = "stage_1"

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_dash", "title": "IMPULSO SÔNICO", "desc": "USE O DASH ENERGÉTICO"},
	{"id": "overcharge_master", "title": "SOBRECARGA", "desc": "COLETE 4 CRISTAIS ENERGÉTICOS"},
	{"id": "sentinel_slayer", "title": "QUEBRA-ESCUDO", "desc": "DERROTE UMA SENTINELA ESCUDADA"},
	{"id": "secret_finder", "title": "CAÇADOR DE SEGREDOS", "desc": "QUEBRE UMA PAREDE SECRETA"},
	{"id": "crystal_collector", "title": "MESTRE DOS CRISTAIS", "desc": "COLETE TODOS OS 24 CRISTAIS"},
	{"id": "sanctuary_victor", "title": "LENDA DO SANTUÁRIO", "desc": "DERROTE O SENHOR DO SANTUÁRIO"},
	{"id": "boss_no_damage", "title": "INTOCÁVEL", "desc": "VENÇA O CHEFE SEM PERDER VIDA"},
	{"id": "christmas_spirit", "title": "ESPÍRITO NATALINO", "desc": "CONCLUA O NATAL COM 6/6 PRESENTES"},
]

const STAGE_ORDER: Array[String] = ["stage_1", "stage_2", "stage_3"]

const STAGES: Dictionary = {
	"stage_1": {
		"scene_path": "res://Scenes/Main.tscn",
		"initial_checkpoint_id": "stage_1_start",
		"initial_spawn": Vector2(49.0, 264.0),
		"next_stage_id": "stage_2",
		"required_stage_id": "",
		"completion_scene": "res://Scenes/stage_2_crimson.tscn",
		"region_name": "FASE 1 - CAVERNA AZUL",
		"theme_key": "blue",
	},
	"stage_2": {
		"scene_path": "res://Scenes/stage_2_crimson.tscn",
		"initial_checkpoint_id": "stage_2_start",
		"initial_spawn": Vector2(80.0, 312.0),
		"next_stage_id": "stage_3",
		"required_stage_id": "stage_1",
		"completion_scene": "res://Scenes/stage_3_depths.tscn",
		"region_name": "FASE 2 - GRUTA CARMESIM",
		"theme_key": "crimson",
	},
	"stage_3": {
		"scene_path": "res://Scenes/stage_3_depths.tscn",
		"initial_checkpoint_id": "stage_3_start",
		"initial_spawn": Vector2(80.0, 312.0),
		"next_stage_id": "",
		"required_stage_id": "stage_2",
		"completion_scene": "res://Scenes/journey_complete.tscn",
		"region_name": "FASE 3 - PROFUNDEZAS SUBTERRÂNEAS",
		"theme_key": "depths",
	},
}

# Estado da jornada atual
var lives: int = MAX_LIVES
var current_stage_id: String = DEFAULT_STAGE_ID
var current_checkpoint_id: String = "stage_1_start"
var respawn_position: Vector2 = Vector2(49.0, 264.0)
var activated_checkpoints: Array[String] = ["stage_1_start"]
var completed_stages: Array[String] = []
var collected_crystals: Array[String] = []
var coins: int = 0
var stage_coins_earned: int = 0
var collected_coin_ids: Array[String] = []
var is_player_grown: bool = false
var kyra_energy: float = 35.0
var kyra_evolved: bool = false
var kyra_evolution_coins: int = 0
var has_saved_progress: bool = false

# Cronometro geral e por fase de speedrun (referencia temporal monotonica em milissegundos)
var current_run_id: String = ""
var journey_elapsed_ms: int = 0
var stage_times_ms: Dictionary = {
	"stage_1": 0,
	"stage_2": 0,
	"stage_3": 0,
}
var last_completed_run: Dictionary = {}

# Perfil persistente do jogador (sobrevive a Game Over e Nova Jornada)
var player_id: String = ""
var player_nickname: String = ""
var personal_best_ms: int = 0
var last_known_rank: int = 0
var pending_submission: Dictionary = {}
var unlocked_achievements: Array[String] = []
var unlocked_stages_ever: Array[String] = ["stage_1"]
var unlocked_worlds: Array[String] = ["world_1", "world_2", "world_3", "world_4"]
var completed_world_stages: Array[String] = []
var world_best_times_ms: Dictionary = {}
var world_badges: Array[String] = []
var total_coins_lifetime: int = 0
var coin_wallet: int = 0
var owned_skins: Array[String] = ["classic_green"]
var selected_skin_id: String = "classic_green"
var owned_mascots: Array[String] = ["kyra"]
var selected_mascot_id: String = "none"
var secrets_found: Array[String] = []
var best_boss_rematch_ms: int = 0
var dev_grant_redeemed: bool = false
var dev_grant_nonce: String = ""

# Controle de mundo ativo, Game Over por mundo e modo CHEFE+
var active_world_id: String = "world_1"
var last_gameover_world_id: String = "world_1"
var world_lives: Dictionary = {
	"world_2": MAX_LIVES,
	"world_3": MAX_LIVES,
	"world_4": MAX_LIVES,
}
var boss_plus_active: bool = false

# Isolamento de Modo Treino / Selecao de Fases / Revanche do Chefe (nunca altera save/ranking da campanha)
var practice_mode: String = ""
var _rematch_start_msec: int = 0
var _toast_layer: CanvasLayer = null

var _death_locked: bool = false
var _timer_running: bool = false
var _timer_anchor_msec: int = 0
var _timer_finished: bool = false
var _timer_paused_by_tree: bool = false
var _active_stage_timer_id: String = DEFAULT_STAGE_ID
var _pending_stage_entry_id: String = ""
var _restored_stage_ids: Array[String] = []
var last_gameover_stage_id: String = ""
var _saved_stage_times_before_gameover: Dictionary = {}
var _saved_crystals_before_gameover: Array[String] = []


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


static func ensure(tree: SceneTree = null) -> GameProgress:
	if is_instance_valid(current):
		return current
	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("ProgressManager") as GameProgress
		if existing != null:
			current = existing
			return current
		var created := GameProgress.new()
		created.name = "ProgressManager"
		tree.root.add_child(created)
		current = created
		return current
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var tree := get_tree()
	if tree != null:
		# Impedir encerramento nativo imediato ao pressionar o botao Voltar no Android
		tree.quit_on_go_back = false
	GameSettings.load_audio_settings()
	load_profile()
	load_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		# Android nativo: persistir carteira/skins/mascotes e pausar fase ativa ao suspender app
		pause_journey_timer()
		save_profile()
		save_progress()
		if OS.has_feature("android"):
			var tree := get_tree()
			if tree != null and not tree.paused and tree.current_scene != null:
				var pm_node := tree.current_scene.get_node_or_null("PauseMenu")
				if pm_node != null and pm_node.has_method("pause_game"):
					pm_node.call_deferred("pause_game")
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Botao/gesto Voltar nativo do Android tratado por tela sem encerrar o jogo acidentalmente
		handle_android_back_request()


func handle_android_back_request() -> String:
	var tree := get_tree()
	if tree == null:
		return "no_tree"
	# Bloquear encerramento ou navegacao durante transicoes de portal/fase
	if PortalTransition.current != null and PortalTransition.current.is_transitioning:
		return "blocked_transition"
	var scene := tree.current_scene
	if scene == null:
		return "no_scene"

	# 1. Menu Principal ou telas com manipulador dedicado de Voltar (ex.: Creditos com modal dev)
	if scene.has_method("handle_back_request"):
		var res = scene.call("handle_back_request")
		return str(res) if res != null else "handled_custom"

	# 2. Telas de jogo com PauseMenu (fases, arenas, natal, procedural, desafios)
	var pause_menu := scene.get_node_or_null("PauseMenu")
	if pause_menu != null and pause_menu.has_method("toggle_pause"):
		# Se houver overlay de vitoria aberto na fase de Natal, voltar ao menu principal
		var xmas_victory := scene.get_node_or_null("ChristmasHUD/VictoryOverlay")
		if xmas_victory != null and xmas_victory.visible:
			tree.paused = false
			tree.change_scene_to_file("res://Scenes/MainMenu.tscn")
			return "back_from_christmas_victory"
		if tree.paused:
			if pause_menu.has_method("resume_game"):
				pause_menu.resume_game()
			else:
				pause_menu.toggle_pause()
			return "resumed_from_pause"
		else:
			if pause_menu.has_method("pause_game"):
				pause_menu.pause_game()
			else:
				pause_menu.toggle_pause()
			return "opened_pause"

	# 3. Submenus (Loja, Opcoes, Creditos, Ranking, Exploracao, Desafios, Mundos)
	if scene.has_method("_on_back_btn_pressed"):
		scene.call("_on_back_btn_pressed")
		return "back_to_previous_menu"

	# 4. Telas finais (Game Over / Jornada Concluida)
	if scene.has_method("_on_menu_btn_pressed"):
		scene.call("_on_menu_btn_pressed")
		return "back_to_main_menu"

	tree.paused = false
	tree.change_scene_to_file("res://Scenes/MainMenu.tscn")
	return "fallback_main_menu"


func save_all_before_exit() -> void:
	pause_journey_timer()
	save_profile()
	save_progress()
	GameSettings.save_audio_settings()


func _process(_delta: float) -> void:
	var tree := get_tree()
	if tree == null or _timer_finished:
		return
	if tree.paused:
		if _timer_running:
			pause_journey_timer()
			_timer_paused_by_tree = true
	else:
		if _timer_paused_by_tree:
			_timer_paused_by_tree = false
			resume_journey_timer()


# ============================================================================
# CRONOMETRO GERAL DE SPEEDRUN (MILISSEGUNDOS MONOTONICOS)
# ============================================================================

static func generate_uuid_v4() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var bytes := PackedByteArray()
	bytes.resize(16)
	for i in range(16):
		bytes[i] = rng.randi_range(0, 255)
	bytes[6] = (bytes[6] & 0x0F) | 0x40
	bytes[8] = (bytes[8] & 0x3F) | 0x80
	var hex := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [
		hex.substr(0, 8),
		hex.substr(8, 4),
		hex.substr(12, 4),
		hex.substr(16, 4),
		hex.substr(20, 12),
	]


static func format_time_ms(total_ms: int) -> String:
	var clamped := maxi(0, total_ms)
	var mins := clamped / 60000
	var secs := (clamped % 60000) / 1000
	var ms := clamped % 1000
	return "%02d:%02d.%03d" % [mins, secs, ms]


static func format_time_short_ms(total_ms: int) -> String:
	if total_ms < 0:
		return "--:--"
	var mins := total_ms / 60000
	var secs := (total_ms % 60000) / 1000
	return "%02d:%02d" % [mins, secs]


static func format_time_tenths_ms(total_ms: int) -> String:
	if total_ms < 0:
		return "--:--.-"
	var mins := total_ms / 60000
	var secs := (total_ms % 60000) / 1000
	var tenths := (total_ms % 1000) / 100
	return "%02d:%02d.%d" % [mins, secs, tenths]


func get_stage_time_ms(stage_id: String) -> int:
	var base := maxi(0, int(stage_times_ms.get(stage_id, 0)))
	if _timer_running and not _timer_finished and _active_stage_timer_id == stage_id:
		var now := Time.get_ticks_msec()
		return base + maxi(0, now - _timer_anchor_msec)
	return base


func get_journey_time_ms() -> int:
	return get_stage_time_ms("stage_1") + get_stage_time_ms("stage_2") + get_stage_time_ms("stage_3")


func is_journey_timer_running() -> bool:
	return _timer_running and not _timer_finished


func resume_journey_timer() -> void:
	if _timer_finished or lives <= 0:
		return
	if _active_stage_timer_id.is_empty() or not STAGES.has(_active_stage_timer_id):
		_active_stage_timer_id = current_stage_id if STAGES.has(current_stage_id) else DEFAULT_STAGE_ID
	if not _timer_running:
		_timer_anchor_msec = Time.get_ticks_msec()
		_timer_running = true


func begin_stage_timer(stage_id: String) -> void:
	if not STAGES.has(stage_id) or _timer_finished or lives <= 0:
		return
	if _timer_running:
		_commit_timer_snapshot()
	_active_stage_timer_id = stage_id
	resume_journey_timer()


func pause_journey_timer() -> void:
	if _timer_running:
		_commit_timer_snapshot()
		_timer_running = false


func _commit_timer_snapshot() -> void:
	if _timer_running:
		var now := Time.get_ticks_msec()
		var delta_ms := maxi(0, now - _timer_anchor_msec)
		_timer_anchor_msec = now
		var sid := _active_stage_timer_id if STAGES.has(_active_stage_timer_id) else current_stage_id
		if STAGES.has(sid):
			stage_times_ms[sid] = maxi(0, int(stage_times_ms.get(sid, 0))) + delta_ms
		journey_elapsed_ms = maxi(0, int(stage_times_ms.get("stage_1", 0))) + maxi(0, int(stage_times_ms.get("stage_2", 0))) + maxi(0, int(stage_times_ms.get("stage_3", 0)))


func _finish_journey_timer() -> int:
	pause_journey_timer()
	_timer_finished = true
	_timer_paused_by_tree = false
	return journey_elapsed_ms


# ============================================================================
# PROGRESSAO, VIDAS E CHECKPOINTS
# ============================================================================

func has_valid_save() -> bool:
	return has_saved_progress and lives > 0 and STAGES.has(current_stage_id) and is_stage_unlocked(current_stage_id)


func is_stage_unlocked(stage_id: String) -> bool:
	if not STAGES.has(stage_id):
		return false
	if not practice_mode.is_empty():
		return true
	var req: String = STAGES[stage_id].get("required_stage_id", "")
	if req.is_empty():
		return true
	return req in completed_stages


func is_stage_unlocked_in_profile(stage_id: String) -> bool:
	if stage_id == "stage_1":
		return true
	if stage_id in unlocked_stages_ever:
		return true
	if not STAGES.has(stage_id):
		return false
	var req: String = STAGES[stage_id].get("required_stage_id", "")
	return (not req.is_empty()) and (req in completed_stages)


func mark_stage_unlocked_in_profile(stage_id: String) -> void:
	if stage_id.is_empty() or is_practice_mode():
		return
	if stage_id not in unlocked_stages_ever:
		unlocked_stages_ever.append(stage_id)
		save_profile()


func is_practice_mode() -> bool:
	return not practice_mode.is_empty()


func is_boss_rematch_active() -> bool:
	return practice_mode == "boss_rematch"


func is_boss_plus_active() -> bool:
	return boss_plus_active


func set_boss_plus_active(enabled: bool) -> void:
	boss_plus_active = enabled


func is_world_boss_defeated(world_id: String) -> bool:
	match world_id:
		"world_1":
			return is_achievement_unlocked("sanctuary_victor")
		"world_2":
			return is_world_stage_completed("world_2_boss")
		"world_3":
			return is_world_stage_completed("world_3_boss")
		"world_4":
			return is_world_stage_completed("world_4_boss")
		_:
			return false


func set_active_world(world_id: String) -> void:
	if WORLD_FIRST_STAGES.has(world_id):
		active_world_id = world_id


func get_world_first_stage_scene(world_id: String) -> String:
	return str(WORLD_FIRST_STAGES.get(world_id, "res://Scenes/Main.tscn"))


func get_world_stage1_label(world_id: String) -> String:
	return str(WORLD_STAGE1_LABELS.get(world_id, WORLD_STAGE1_LABELS["world_1"]))


func get_world_lives(world_id: String) -> int:
	if world_id == "world_1":
		return lives
	return clampi(int(world_lives.get(world_id, MAX_LIVES)), 0, MAX_LIVES)


func set_world_lives(world_id: String, value: int) -> void:
	var clamped := clampi(value, 0, MAX_LIVES)
	if world_id == "world_1":
		lives = clamped
		lives_changed.emit(lives)
		return
	world_lives[world_id] = clamped
	lives_changed.emit(clamped)


func reset_world_lives(world_id: String) -> void:
	set_world_lives(world_id, MAX_LIVES)


func start_practice_stage(stage_id: String) -> String:
	if not STAGES.has(stage_id):
		return ""
	boss_plus_active = false
	practice_mode = "stage_select"
	var stage_data: Dictionary = STAGES[stage_id]
	lives = MAX_LIVES
	current_stage_id = stage_id
	current_checkpoint_id = stage_data["initial_checkpoint_id"]
	respawn_position = stage_data["initial_spawn"]
	activated_checkpoints = [current_checkpoint_id]
	_death_locked = false
	_timer_running = false
	_timer_finished = false
	lives_changed.emit(lives)
	return stage_data["scene_path"]


func start_practice_world_stage(world_id: String, stage_key: String, scene_path: String) -> String:
	if world_id == "world_1" and STAGES.has(stage_key):
		return start_practice_stage(stage_key)
	boss_plus_active = false
	practice_mode = "stage_select"
	lives = MAX_LIVES
	_death_locked = false
	_timer_running = false
	_timer_finished = false
	lives_changed.emit(lives)
	return scene_path


func start_boss_rematch(world_id: String = "world_1", enable_boss_plus: bool = false) -> String:
	practice_mode = "boss_rematch"
	boss_plus_active = enable_boss_plus
	lives = MAX_LIVES
	_death_locked = false
	_timer_running = false
	_timer_finished = false
	_rematch_start_msec = Time.get_ticks_msec()
	lives_changed.emit(lives)
	match world_id:
		"world_2":
			return "res://Scenes/world2_boss_arena.tscn"
		"world_3":
			return "res://Scenes/world3_boss_arena.tscn"
		"world_4":
			return "res://Scenes/world4_boss_arena.tscn"
		_:
			current_stage_id = "stage_3"
			current_checkpoint_id = "stage_3_start"
			respawn_position = Vector2(104.0, 252.0)
			return "res://Scenes/sanctuary_boss_arena.tscn"


func finish_boss_rematch(world_id: String = "world_1") -> int:
	var elapsed := maxi(1, Time.get_ticks_msec() - _rematch_start_msec)
	if world_id == "world_1":
		if best_boss_rematch_ms <= 0 or elapsed < best_boss_rematch_ms:
			best_boss_rematch_ms = elapsed
	var rk := "rematch_" + world_id
	var prev := int(world_best_times_ms.get(rk, 0))
	if prev <= 0 or elapsed < prev:
		world_best_times_ms[rk] = elapsed
	save_profile()
	return elapsed


func get_boss_rematch_best_ms(world_id: String = "world_1") -> int:
	if world_id == "world_1":
		return maxi(best_boss_rematch_ms, int(world_best_times_ms.get("rematch_world_1", 0)))
	return int(world_best_times_ms.get("rematch_" + world_id, 0))


func exit_practice_mode() -> void:
	boss_plus_active = false
	if practice_mode.is_empty():
		return
	practice_mode = ""
	load_progress()


func is_achievement_unlocked(ach_id: String) -> bool:
	return ach_id in unlocked_achievements


func unlock_achievement(ach_id: String) -> bool:
	if ach_id.is_empty() or ach_id in unlocked_achievements:
		return false
	var found_title := ""
	for item in ACHIEVEMENTS:
		if str(item["id"]) == ach_id:
			found_title = str(item["title"])
			break
	if found_title.is_empty():
		return false
	unlocked_achievements.append(ach_id)
	save_profile()
	achievement_unlocked.emit(ach_id, found_title)
	_show_achievement_toast(found_title)
	return true


func is_secret_found(secret_id: String) -> bool:
	return not secret_id.is_empty() and secret_id in secrets_found


func record_secret_found(secret_id: String) -> void:
	if secret_id.is_empty():
		return
	if secret_id not in secrets_found:
		secrets_found.append(secret_id)
		save_profile()
	unlock_achievement("secret_finder")


func record_enemy_defeat(enemy_kind: String) -> void:
	if enemy_kind == "shielded_sentinel":
		unlock_achievement("sentinel_slayer")
	if ExplorationManager.current != null:
		ExplorationManager.current.on_enemy_defeated()


func _show_achievement_toast(title: String) -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_toast_layer):
		_toast_layer.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "AchievementToastLayer"
	layer.layer = 30
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_toast_layer = layer

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.11, 0.18, 0.92)
	style.border_color = Color("#fbbf24")
	style.set_border_width_all(1)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -128.0
	panel.offset_right = 128.0
	panel.offset_top = 56.0
	panel.offset_bottom = 76.0
	layer.add_child(panel)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "[+] CONQUISTA: %s" % title
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color("#fef08a"))
	lbl.add_theme_font_size_override("font_size", 10)
	panel.add_child(lbl)

	panel.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.20)
	tw.tween_interval(2.2)
	tw.tween_property(panel, "modulate:a", 0.0, 0.35)
	tw.tween_callback(layer.queue_free)


func get_stage_id_for_scene(scene_path: String) -> String:
	if scene_path == "res://Scenes/sanctuary_boss_arena.tscn":
		return "stage_3"
	for sid in STAGE_ORDER:
		if STAGES[sid]["scene_path"] == scene_path:
			return sid
	return ""


func get_respawn_for_stage(stage_id: String) -> Vector2:
	if not STAGES.has(stage_id):
		return Vector2(49.0, 264.0)
	if current_stage_id == stage_id and current_checkpoint_id.begins_with(stage_id + "_"):
		return respawn_position
	return STAGES[stage_id]["initial_spawn"]


func try_enter_stage(stage_id: String) -> String:
	if not is_stage_unlocked(stage_id):
		return ""
	return STAGES[stage_id]["scene_path"]


func is_journey_completed() -> bool:
	for sid in STAGE_ORDER:
		if sid not in completed_stages:
			return false
	return true


func reset_in_memory() -> void:
	var stage_data: Dictionary = STAGES[DEFAULT_STAGE_ID]
	lives = MAX_LIVES
	current_stage_id = DEFAULT_STAGE_ID
	current_checkpoint_id = stage_data["initial_checkpoint_id"]
	respawn_position = stage_data["initial_spawn"]
	activated_checkpoints = [current_checkpoint_id]
	completed_stages = []
	collected_crystals = []
	coins = 0
	stage_coins_earned = 0
	collected_coin_ids = []
	is_player_grown = false
	kyra_energy = 35.0
	kyra_evolved = false
	kyra_evolution_coins = 0
	current_run_id = generate_uuid_v4()
	journey_elapsed_ms = 0
	stage_times_ms = {
		"stage_1": 0,
		"stage_2": 0,
		"stage_3": 0,
	}
	_active_stage_timer_id = DEFAULT_STAGE_ID
	last_completed_run = {}
	_death_locked = false
	_timer_running = false
	_timer_finished = false
	_timer_paused_by_tree = false
	_pending_stage_entry_id = ""
	_restored_stage_ids = []


func start_new_journey() -> String:
	practice_mode = ""
	boss_plus_active = false
	active_world_id = "world_1"
	last_gameover_world_id = "world_1"
	reset_in_memory()
	clear_save_file()
	resume_journey_timer()
	save_progress()
	lives_changed.emit(lives)
	crystals_changed.emit(collected_crystals.size())
	return STAGES[current_stage_id]["scene_path"]


func continue_journey() -> String:
	practice_mode = ""
	boss_plus_active = false
	active_world_id = "world_1"
	_death_locked = false
	if not has_valid_save():
		return start_new_journey()
	if current_run_id.is_empty():
		current_run_id = generate_uuid_v4()
	_active_stage_timer_id = current_stage_id
	_timer_finished = is_journey_completed()
	if not _timer_finished:
		resume_journey_timer()
	lives_changed.emit(lives)
	crystals_changed.emit(collected_crystals.size())
	return STAGES[current_stage_id]["scene_path"]


func trigger_world_gameover(world_id: String, defer_scene_change: bool = true) -> void:
	var target_world := world_id if WORLD_FIRST_STAGES.has(world_id) else "world_1"
	active_world_id = target_world
	last_gameover_world_id = target_world
	boss_plus_active = false
	pause_journey_timer()

	# Zerar apenas estado temporario da tentativa (vidas, crescimento, energia/evolucao temporaria do mascote)
	# Preservar integralmente carteira permanente, skins, mascotes, mundos desbloqueados, conquistas e recordes!
	coins = 0
	stage_coins_earned = 0
	is_player_grown = false
	kyra_energy = 35.0
	kyra_evolved = false
	kyra_evolution_coins = 0

	if target_world == "world_1":
		lives = 0
		last_gameover_stage_id = current_stage_id
		_saved_stage_times_before_gameover = {}
		_saved_crystals_before_gameover = []
		last_completed_run = {}
		_timer_finished = true
		clear_save_file()
	else:
		world_lives[target_world] = 0

	save_profile()
	lives_changed.emit(0)
	if defer_scene_change and get_tree() != null:
		get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")


func restart_world_after_gameover(world_id: String = "") -> String:
	var target_world := world_id if WORLD_FIRST_STAGES.has(world_id) else last_gameover_world_id
	if not WORLD_FIRST_STAGES.has(target_world):
		target_world = "world_1"
	practice_mode = ""
	boss_plus_active = false
	active_world_id = target_world
	_death_locked = false

	if target_world == "world_1":
		return start_new_journey()

	# Mundos 2, 3 e 4: reinicia na Fase 1 do mundo atual com 5 vidas e tentativa limpa, preservando perfil e carteira
	world_lives[target_world] = MAX_LIVES
	coins = 0
	stage_coins_earned = 0
	is_player_grown = false
	kyra_energy = 35.0
	kyra_evolved = false
	kyra_evolution_coins = 0
	save_profile()
	lives_changed.emit(MAX_LIVES)
	return get_world_first_stage_scene(target_world)


func redeem_dev_coin_grant(raw_password: String, override_hash: String = "") -> Dictionary:
	if player_id.is_empty():
		player_id = generate_uuid_v4()
		save_profile()
	if dev_grant_redeemed:
		return {"ok": false, "reason": "already_redeemed", "error": "RESGATE JÁ REALIZADO NESTE PERFIL."}
	var check := DevAuthorization.verify_password(raw_password, override_hash)
	if not bool(check.get("valid", false)):
		return {
			"ok": false,
			"reason": str(check.get("reason", "wrong_password")),
			"error": "SENHA INCORRETA.",
		}
	var grant_amount := clampi(int(check.get("amount", DEV_COIN_GRANT_AMOUNT)), 1, DEV_COIN_GRANT_AMOUNT)
	coin_wallet += grant_amount
	total_coins_lifetime += grant_amount
	dev_grant_redeemed = true
	dev_grant_nonce = "v1253_" + player_id.substr(0, mini(8, player_id.length()))
	save_profile()
	wallet_changed.emit(coin_wallet)
	return {
		"ok": true,
		"amount": grant_amount,
		"wallet": coin_wallet,
		"message": "SENHA CORRETA! +5.000 MOEDAS CREDITADAS.",
	}


func is_crystal_collected(crystal_id: String) -> bool:
	return not crystal_id.is_empty() and crystal_id in collected_crystals


func collect_crystal(crystal_id: String, stage_id: String) -> bool:
	if crystal_id.is_empty() or not STAGES.has(stage_id):
		return false
	if crystal_id in collected_crystals:
		return false
	collected_crystals.append(crystal_id)
	if has_active_mascot():
		kyra_energy = minf(100.0, kyra_energy + 15.0)
		var tree := get_tree()
		if tree != null:
			var pet := tree.get_first_node_in_group("kyra_pet")
			if is_instance_valid(pet) and pet.has_method("absorb_natural_energy"):
				pet.absorb_natural_energy(15.0)
	save_progress()
	crystals_changed.emit(collected_crystals.size())
	if collected_crystals.size() >= 4:
		unlock_achievement("overcharge_master")
	if collected_crystals.size() >= TOTAL_JOURNEY_CRYSTALS:
		unlock_achievement("crystal_collector")
	return true


func get_stage_collected_crystals(stage_id: String) -> int:
	if stage_id.is_empty():
		return 0
	var prefix := stage_id + "_"
	var count := 0
	for cid in collected_crystals:
		if cid.begins_with(prefix):
			count += 1
	return count


func get_total_collected_crystals() -> int:
	return collected_crystals.size()


func is_coin_collected(coin_id: String) -> bool:
	return not coin_id.is_empty() and coin_id in collected_coin_ids


func collect_coin(coin_id: String = "", value: int = 1, collector: Node = null) -> Dictionary:
	var amount := maxi(1, value)
	if not coin_id.is_empty():
		if coin_id in collected_coin_ids:
			return {"collected": false, "extra_lives": 0, "grew": false}
		collected_coin_ids.append(coin_id)

	coins += amount
	stage_coins_earned += amount
	coin_wallet += amount
	total_coins_lifetime += amount
	GameSettings.trigger_haptic_event("coin")
	if ExplorationManager.current != null:
		ExplorationManager.current.on_coins_gained(amount)

	var gained_lives := 0
	var grew := false
	var mascot_active := has_active_mascot()

	# 100 moedas da campanha = +1 vida extra (NUNCA altera a carteira permanente da loja!)
	if not is_practice_mode():
		while coins >= COINS_PER_EXTRA_LIFE:
			coins -= COINS_PER_EXTRA_LIFE
			if lives < MAX_LIVES:
				lives = clampi(lives + 1, 1, MAX_LIVES)
				gained_lives += 1
				lives_changed.emit(lives)
			elif not mascot_active:
				if is_instance_valid(collector) and collector.has_method("try_grow"):
					if collector.try_grow():
						grew = true
						is_player_grown = true
			if is_instance_valid(collector):
				CombatVFX.play_extra_life_sfx(collector)
			extra_life_earned.emit(lives)

	# Regra de evolucao por moedas:
	# - Com mascote ativo: moedas alimentam a evolucao do mascote (15 moedas) e o protagonista mantem tamanho normal.
	# - Sem mascote (NENHUM): 15 moedas ampliam o protagonista normalmente.
	if mascot_active:
		mascot_coin_fed.emit(amount)
		var tree := get_tree()
		var pet := tree.get_first_node_in_group("kyra_pet") if tree != null else null
		if is_instance_valid(pet) and pet.has_method("on_coin_collected"):
			pet.on_coin_collected(amount)
		else:
			kyra_energy = minf(100.0, kyra_energy + float(amount) * 2.5)
			kyra_evolution_coins += amount
			if kyra_evolution_coins >= 15:
				kyra_evolved = true
	else:
		if not is_player_grown and stage_coins_earned >= COINS_FOR_GROWTH:
			if is_instance_valid(collector) and collector.has_method("try_grow"):
				if collector.try_grow():
					grew = true
					is_player_grown = true

	if total_coins_lifetime >= 100:
		award_world_badge("coin_tycoon")

	coins_changed.emit(coins)
	wallet_changed.emit(coin_wallet)
	if not is_practice_mode():
		save_progress()
	save_profile()
	return {"collected": true, "extra_lives": gained_lives, "grew": grew, "wallet": coin_wallet}


# ============================================================================
# CARTEIRA PERMANENTE, LOJA DE SKINS E SELECAO OPCIONAL DE MASCOTES
# ============================================================================

func has_active_mascot() -> bool:
	return not selected_mascot_id.is_empty() and selected_mascot_id != "none" and selected_mascot_id in owned_mascots


func get_active_mascot_id() -> String:
	return selected_mascot_id if has_active_mascot() else "none"


func is_skin_owned(skin_id: String) -> bool:
	return skin_id in owned_skins


func is_mascot_owned(mascot_id: String) -> bool:
	return mascot_id in owned_mascots


func can_afford(price: int) -> bool:
	return price >= 0 and coin_wallet >= price


func buy_skin(skin_id: String, auto_equip: bool = false) -> Dictionary:
	if not CustomizationCatalog.has_skin(skin_id):
		return {"ok": false, "reason": "invalid_skin"}
	if skin_id in owned_skins:
		return {"ok": false, "reason": "already_owned"}
	var info := CustomizationCatalog.get_skin(skin_id)
	var price := maxi(0, int(info.get("price", 0)))
	if coin_wallet < price:
		return {"ok": false, "reason": "insufficient_coins", "needed": price - coin_wallet}
	coin_wallet -= price
	owned_skins.append(skin_id)
	if auto_equip:
		selected_skin_id = skin_id
	save_profile()
	wallet_changed.emit(coin_wallet)
	customization_changed.emit(selected_skin_id, selected_mascot_id)
	return {"ok": true, "skin_id": skin_id, "wallet": coin_wallet}


func equip_skin(skin_id: String) -> bool:
	if not CustomizationCatalog.has_skin(skin_id) or skin_id not in owned_skins:
		return false
	if selected_skin_id == skin_id:
		return true
	selected_skin_id = skin_id
	save_profile()
	customization_changed.emit(selected_skin_id, selected_mascot_id)
	return true


func buy_mascot(mascot_id: String, auto_equip: bool = false) -> Dictionary:
	if not CustomizationCatalog.has_mascot(mascot_id):
		return {"ok": false, "reason": "invalid_mascot"}
	if mascot_id in owned_mascots:
		return {"ok": false, "reason": "already_owned"}
	var info := CustomizationCatalog.get_mascot(mascot_id)
	var price := maxi(0, int(info.get("price", 0)))
	if coin_wallet < price:
		return {"ok": false, "reason": "insufficient_coins", "needed": price - coin_wallet}
	coin_wallet -= price
	owned_mascots.append(mascot_id)
	if auto_equip:
		selected_mascot_id = mascot_id
	save_profile()
	wallet_changed.emit(coin_wallet)
	customization_changed.emit(selected_skin_id, selected_mascot_id)
	return {"ok": true, "mascot_id": mascot_id, "wallet": coin_wallet}


func equip_mascot(mascot_id: String) -> bool:
	var target := mascot_id.strip_edges()
	if target.is_empty() or target == "none":
		selected_mascot_id = "none"
		save_profile()
		customization_changed.emit(selected_skin_id, selected_mascot_id)
		return true
	if not CustomizationCatalog.has_mascot(target) or target not in owned_mascots:
		return false
	selected_mascot_id = target
	save_profile()
	customization_changed.emit(selected_skin_id, selected_mascot_id)
	return true


func cycle_selected_mascot() -> String:
	var options: Array[String] = ["none"]
	for m: Dictionary in CustomizationCatalog.MASCOTS:
		var mid := str(m["id"])
		if mid in owned_mascots:
			options.append(mid)
	var idx := options.find(selected_mascot_id)
	var next_id: String = options[(idx + 1) % options.size()] if idx >= 0 else "none"
	equip_mascot(next_id)
	return selected_mascot_id


func is_world_unlocked(world_id: String) -> bool:
	return world_id in unlocked_worlds


func unlock_world(world_id: String) -> void:
	if world_id.is_empty():
		return
	if world_id not in unlocked_worlds:
		unlocked_worlds.append(world_id)
		save_profile()


func is_world_stage_completed(stage_key: String) -> bool:
	return stage_key in completed_world_stages


func is_world_stage_unlocked(world_id: String, stage_index: int) -> bool:
	if not is_world_unlocked(world_id):
		return false
	if stage_index <= 1:
		return true
	var prev_key := "%s_%d" % [world_id, stage_index - 1]
	return prev_key in completed_world_stages


func complete_world_stage(stage_key: String, elapsed_ms: int = 0) -> void:
	if stage_key.is_empty() or is_practice_mode():
		return
	if stage_key not in completed_world_stages:
		completed_world_stages.append(stage_key)
	if elapsed_ms > 0:
		var prev := int(world_best_times_ms.get(stage_key, 0))
		if prev <= 0 or elapsed_ms < prev:
			world_best_times_ms[stage_key] = elapsed_ms
	if stage_key == "world_2_boss":
		award_world_badge("lunar_conqueror")
		unlock_world("world_3")
		if ExplorationManager.current != null:
			ExplorationManager.current.on_boss_defeated("world_2_boss")
	elif stage_key == "world_3_boss":
		award_world_badge("core_master")
		unlock_world("world_4")
		if ExplorationManager.current != null:
			ExplorationManager.current.on_boss_defeated("world_3_boss")
	elif stage_key == "world_4_boss":
		award_world_badge("abyss_master")
		if ExplorationManager.current != null:
			ExplorationManager.current.on_boss_defeated("world_4_boss")
	save_profile()


func award_world_badge(badge_id: String) -> bool:
	if badge_id.is_empty() or badge_id in world_badges:
		return false
	world_badges.append(badge_id)
	save_profile()
	var titles := {
		"lunar_conqueror": "CONQUISTADOR LUNAR",
		"core_master": "SENHOR DO MAGMA",
		"abyss_master": "MESTRE DOS ABISMOS",
		"coin_tycoon": "COLECIONADOR DE MOEDAS",
		"secret_traveler": "VIAJANTE DE PORTAIS",
	}
	_show_achievement_toast(str(titles.get(badge_id, badge_id.to_upper())))
	return true


func is_checkpoint_activated(checkpoint_id: String) -> bool:
	return checkpoint_id in activated_checkpoints


func is_current_checkpoint(checkpoint_id: String) -> bool:
	return checkpoint_id == current_checkpoint_id


func activate_checkpoint(checkpoint_id: String, stage_id: String, spawn_pos: Vector2) -> bool:
	if checkpoint_id.is_empty() or not STAGES.has(stage_id):
		return false
	if not is_stage_unlocked(stage_id):
		return false
	if not checkpoint_id.begins_with(stage_id + "_"):
		return false

	var is_new_activation := not is_checkpoint_activated(checkpoint_id)
	var is_same_active := (current_stage_id == stage_id and current_checkpoint_id == checkpoint_id)

	if is_same_active and not is_new_activation:
		return false

	current_stage_id = stage_id
	current_checkpoint_id = checkpoint_id
	respawn_position = spawn_pos
	if is_new_activation:
		activated_checkpoints.append(checkpoint_id)

	save_progress()
	checkpoint_activated.emit(checkpoint_id, stage_id)
	return true


func handle_player_death(player: Node, source_pos: Vector2 = Vector2.INF, allow_growth_absorb: bool = true) -> bool:
	if get_tree().paused or _death_locked:
		return false
	if is_instance_valid(player) and player.has_method("is_invulnerable") and player.is_invulnerable():
		return false

	# 1. Bloqueio ativo pelo Escudo frontal do protagonista (sem invulnerabilidade permanente)
	if source_pos != Vector2.INF and is_instance_valid(player) and player.has_method("is_shield_blocking_from"):
		if player.is_shield_blocking_from(source_pos):
			player.on_shield_blocked()
			var kpet := get_tree().get_first_node_in_group("kyra_pet")
			if is_instance_valid(kpet) and kpet.has_method("try_defensive_counter"):
				kpet.try_defensive_counter(source_pos)
			return false

	# 1b. Escudo do Manto do Mascote evoluido (absorve 1 impacto enquanto ativo)
	var active_pet := get_tree().get_first_node_in_group("kyra_pet")
	if is_instance_valid(active_pet) and active_pet.has_method("try_mantle_absorb"):
		if active_pet.try_mantle_absorb():
			if is_instance_valid(player) and player.has_method("grant_brief_invuln"):
				player.grant_brief_invuln(0.55)
			return false

	# 2. Protecao da Forma Ampliada: absorve 1 impacto e reverte para Forma Normal sem perder vida
	if allow_growth_absorb and is_instance_valid(player) and player.has_method("absorb_hit_with_growth"):
		if player.get("is_grown") == true:
			player.absorb_hit_with_growth()
			is_player_grown = false
			if not is_practice_mode():
				save_progress()
			return false

	var active_scene := get_tree().current_scene if get_tree() else null
	if active_scene != null and active_scene.has_method("handle_special_stage_death"):
		active_scene.handle_special_stage_death(player)
		return true

	_death_locked = true
	GameSettings.trigger_haptic_event("damage")
	lives = clampi(lives - 1, 0, MAX_LIVES)
	lives_changed.emit(lives)

	if lives > 0:
		# Cronometro continua contando apos morte/respawn (salva tempo acumulado)
		save_progress()
		var target_pos := respawn_position
		var cur_scene := get_tree().current_scene
		if cur_scene != null and cur_scene.scene_file_path == "res://Scenes/sanctuary_boss_arena.tscn":
			target_pos = Vector2(104.0, 248.0)
		if is_instance_valid(player) and player.has_method("respawn_at"):
			player.call_deferred("respawn_at", target_pos)
		call_deferred("_unlock_death")
	else:
		# Em modo Treino / Revanche do Chefe, nunca apagar o save oficial da campanha!
		if is_practice_mode():
			exit_practice_mode()
			call_deferred("_unlock_death")
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/stage_select.tscn")
			return true
		# Game Over no Mundo 1: encerra tentativa, NUNCA registra ranking e reinicia em Mundo 1 - Fase 1 preservando carteira/loja
		trigger_world_gameover("world_1", true)
		call_deferred("_unlock_death")

	return true


func _unlock_death() -> void:
	_death_locked = false


func restart_current_stage() -> void:
	_death_locked = false
	get_tree().paused = false
	if lives <= 0:
		lives = MAX_LIVES
	# Reiniciar fase preserva tempo acumulado, vidas e ultimo checkpoint
	save_progress()
	get_tree().reload_current_scene()


func retry_stage_3_checkpoint() -> String:
	# Etapa 25: Game Over reinicia sempre na Fase 1 do Mundo 1 (Caverna Azul)
	return start_new_journey()


func on_stage_loaded(stage_id: String) -> void:
	if not STAGES.has(stage_id) or not is_stage_unlocked(stage_id):
		return
	if practice_mode.is_empty():
		mark_stage_unlocked_in_profile(stage_id)

	var stage_data: Dictionary = STAGES[stage_id]
	var init_cp: String = stage_data["initial_checkpoint_id"]
	var init_spawn: Vector2 = stage_data["initial_spawn"]

	if _pending_stage_entry_id == stage_id:
		_pending_stage_entry_id = ""
		current_stage_id = stage_id
		current_checkpoint_id = init_cp
		respawn_position = init_spawn
		if init_cp not in activated_checkpoints:
			activated_checkpoints.append(init_cp)
		if stage_id not in _restored_stage_ids:
			_restored_stage_ids.append(stage_id)
			lives = MAX_LIVES
			lives_changed.emit(lives)
		save_progress()
		checkpoint_activated.emit(init_cp, stage_id)
		return

	# Garantir que o checkpoint ativo pertenca sempre a fase carregada (nunca usar checkpoint de fase anterior)
	if current_stage_id != stage_id or not current_checkpoint_id.begins_with(stage_id + "_"):
		current_stage_id = stage_id
		current_checkpoint_id = init_cp
		respawn_position = init_spawn
		if init_cp not in activated_checkpoints:
			activated_checkpoints.append(init_cp)
		save_progress()
		checkpoint_activated.emit(init_cp, stage_id)


func complete_stage(stage_id: String) -> String:
	if not STAGES.has(stage_id):
		return ""
	# Em modo treino (Selecao de Fases), nao alterar progressao oficial nem ranking da campanha
	if practice_mode == "stage_select":
		exit_practice_mode()
		return "res://Scenes/stage_select.tscn"
	if not is_stage_unlocked(stage_id):
		return ""
	if stage_id in completed_stages:
		return ""

	pause_journey_timer()
	completed_stages.append(stage_id)

	var stage_data: Dictionary = STAGES[stage_id]
	var next_id: String = stage_data.get("next_stage_id", "")
	var target_scene: String = stage_data.get("completion_scene", "res://Scenes/journey_complete.tscn")

	if not next_id.is_empty() and STAGES.has(next_id):
		# Checkpoint e restauracao para 5 vidas ocorrem em on_stage_loaded() somente apos a nova fase carregar
		_pending_stage_entry_id = next_id
		target_scene = STAGES[next_id]["scene_path"]
		save_progress()
	elif is_journey_completed():
		# Jornada completa (Fase 3 concluida): finalizar cronometro e preparar registro no ranking
		var final_ms := _finish_journey_timer()
		var s1_ms := maxi(0, int(stage_times_ms.get("stage_1", 0)))
		var s2_ms := maxi(0, int(stage_times_ms.get("stage_2", 0)))
		var s3_ms := maxi(0, int(stage_times_ms.get("stage_3", 0)))
		final_ms = s1_ms + s2_ms + s3_ms
		journey_elapsed_ms = final_ms
		if current_run_id.is_empty():
			current_run_id = generate_uuid_v4()
		if player_id.is_empty():
			player_id = generate_uuid_v4()

		var completed_iso := Time.get_datetime_string_from_system(true, true) + "Z"
		last_completed_run = {
			"run_id": current_run_id,
			"player_id": player_id,
			"nickname": player_nickname,
			"stage_1_time_ms": s1_ms,
			"stage_2_time_ms": s2_ms,
			"stage_3_time_ms": s3_ms,
			"completion_time_ms": final_ms,
			"completed_stages": completed_stages.duplicate(),
			"collected_crystals": collected_crystals.size(),
			"completed_at": completed_iso,
			"game_version": GAME_VERSION,
			"submitted": false,
		}
		if personal_best_ms <= 0 or final_ms < personal_best_ms:
			personal_best_ms = final_ms
		pending_submission = last_completed_run.duplicate(true)
		save_profile()
		save_progress()
		journey_completed.emit(last_completed_run)
	else:
		save_progress()

	stage_completed.emit(stage_id)
	return target_scene


# ============================================================================
# PERFIL DO JOGADOR E PENDENCIAS DO RANKING
# ============================================================================

func set_player_nickname(nick: String) -> void:
	player_nickname = nick.strip_edges()
	if not last_completed_run.is_empty():
		last_completed_run["nickname"] = player_nickname
	if not pending_submission.is_empty():
		pending_submission["nickname"] = player_nickname
	save_profile()


func mark_run_submitted(run_id: String, server_best_ms: int, server_rank: int) -> void:
	if server_best_ms > 0:
		if personal_best_ms <= 0 or server_best_ms < personal_best_ms:
			personal_best_ms = server_best_ms
	if server_rank > 0:
		last_known_rank = server_rank
	if not last_completed_run.is_empty() and str(last_completed_run.get("run_id", "")) == run_id:
		last_completed_run["submitted"] = true
	if not pending_submission.is_empty() and str(pending_submission.get("run_id", "")) == run_id:
		pending_submission = {}
	save_profile()


func has_pending_submission() -> bool:
	return not pending_submission.is_empty() and not bool(pending_submission.get("submitted", false))


func get_active_run_for_submission() -> Dictionary:
	if not last_completed_run.is_empty():
		return last_completed_run
	if not pending_submission.is_empty():
		return pending_submission
	return {}


func save_profile(custom_path: String = PROFILE_PATH) -> bool:
	if player_id.is_empty():
		player_id = generate_uuid_v4()
	var data := {
		"version": PROFILE_VERSION,
		"player_id": player_id,
		"nickname": player_nickname,
		"personal_best_ms": maxi(0, personal_best_ms),
		"last_known_rank": maxi(0, last_known_rank),
		"pending_submission": pending_submission.duplicate(true),
		"unlocked_achievements": unlocked_achievements.duplicate(),
		"unlocked_stages_ever": unlocked_stages_ever.duplicate(),
		"unlocked_worlds": unlocked_worlds.duplicate(),
		"completed_world_stages": completed_world_stages.duplicate(),
		"world_best_times_ms": world_best_times_ms.duplicate(true),
		"world_badges": world_badges.duplicate(),
		"total_coins_lifetime": maxi(0, total_coins_lifetime),
		"coin_wallet": maxi(0, coin_wallet),
		"owned_skins": owned_skins.duplicate(),
		"selected_skin_id": selected_skin_id,
		"owned_mascots": owned_mascots.duplicate(),
		"selected_mascot_id": selected_mascot_id,
		"secrets_found": secrets_found.duplicate(),
		"best_boss_rematch_ms": maxi(0, best_boss_rematch_ms),
		"dev_grant_redeemed": dev_grant_redeemed,
		"dev_grant_nonce": dev_grant_nonce,
	}
	var json_text := JSON.stringify(data, "\t")
	if json_text.is_empty():
		return false
	return _write_json_file(custom_path, PROFILE_TMP_PATH, WEB_PROFILE_KEY, custom_path == PROFILE_PATH, json_text)


func load_profile(custom_path: String = PROFILE_PATH) -> bool:
	var raw_text := _read_json_file(custom_path, WEB_PROFILE_KEY, custom_path == PROFILE_PATH)
	if raw_text.is_empty():
		player_id = generate_uuid_v4()
		player_nickname = ""
		personal_best_ms = 0
		last_known_rank = 0
		pending_submission = {}
		save_profile(custom_path)
		return false

	var json := JSON.new()
	if json.parse(raw_text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		player_id = generate_uuid_v4()
		player_nickname = ""
		personal_best_ms = 0
		last_known_rank = 0
		pending_submission = {}
		save_profile(custom_path)
		return false

	var dict: Dictionary = json.data
	player_id = str(dict.get("player_id", "")).strip_edges()
	if player_id.length() < 8:
		player_id = generate_uuid_v4()
	player_nickname = str(dict.get("nickname", "")).strip_edges()
	personal_best_ms = maxi(0, int(dict.get("personal_best_ms", 0)))
	last_known_rank = maxi(0, int(dict.get("last_known_rank", 0)))
	var pend = dict.get("pending_submission", {})
	pending_submission = pend if typeof(pend) == TYPE_DICTIONARY else {}
	unlocked_achievements = []
	var raw_ach = dict.get("unlocked_achievements", [])
	if typeof(raw_ach) == TYPE_ARRAY:
		for a in raw_ach:
			var a_str := str(a).strip_edges()
			if not a_str.is_empty() and a_str not in unlocked_achievements:
				unlocked_achievements.append(a_str)
	unlocked_stages_ever = ["stage_1"]
	var raw_us = dict.get("unlocked_stages_ever", [])
	if typeof(raw_us) == TYPE_ARRAY:
		for s in raw_us:
			var s_str := str(s).strip_edges()
			if not s_str.is_empty() and s_str not in unlocked_stages_ever:
				unlocked_stages_ever.append(s_str)
	secrets_found = []
	var raw_sec = dict.get("secrets_found", [])
	if typeof(raw_sec) == TYPE_ARRAY:
		for sc in raw_sec:
			var sc_str := str(sc).strip_edges()
			if not sc_str.is_empty() and sc_str not in secrets_found:
				secrets_found.append(sc_str)
	best_boss_rematch_ms = maxi(0, int(dict.get("best_boss_rematch_ms", 0)))
	unlocked_worlds = ["world_1", "world_2", "world_3", "world_4"]
	var raw_uw = dict.get("unlocked_worlds", [])
	if typeof(raw_uw) == TYPE_ARRAY and not raw_uw.is_empty():
		for w in raw_uw:
			var ws := str(w).strip_edges()
			if not ws.is_empty() and ws not in unlocked_worlds:
				unlocked_worlds.append(ws)
	completed_world_stages = []
	var raw_cws = dict.get("completed_world_stages", [])
	if typeof(raw_cws) == TYPE_ARRAY:
		for k in raw_cws:
			var ks := str(k).strip_edges()
			if not ks.is_empty() and ks not in completed_world_stages:
				completed_world_stages.append(ks)
	var raw_wbt = dict.get("world_best_times_ms", {})
	world_best_times_ms = raw_wbt.duplicate(true) if typeof(raw_wbt) == TYPE_DICTIONARY else {}
	world_badges = []
	var raw_wb = dict.get("world_badges", [])
	if typeof(raw_wb) == TYPE_ARRAY:
		for b in raw_wb:
			var bs := str(b).strip_edges()
			if not bs.is_empty() and bs not in world_badges:
				world_badges.append(bs)
	total_coins_lifetime = maxi(0, int(dict.get("total_coins_lifetime", 0)))
	if dict.has("coin_wallet"):
		coin_wallet = maxi(0, int(dict.get("coin_wallet", 0)))
	else:
		# Migracao segura de perfis legados: herda o saldo historico de moedas acumuladas
		coin_wallet = total_coins_lifetime
	owned_skins = ["classic_green"]
	var raw_os = dict.get("owned_skins", [])
	if typeof(raw_os) == TYPE_ARRAY:
		for sk in raw_os:
			var sk_str := str(sk).strip_edges()
			if CustomizationCatalog.has_skin(sk_str) and sk_str not in owned_skins:
				owned_skins.append(sk_str)
	var loaded_skin := str(dict.get("selected_skin_id", "classic_green")).strip_edges()
	selected_skin_id = loaded_skin if (loaded_skin in owned_skins) else "classic_green"

	owned_mascots = ["kyra"]
	var raw_om = dict.get("owned_mascots", [])
	if typeof(raw_om) == TYPE_ARRAY:
		for mc in raw_om:
			var mc_str := str(mc).strip_edges()
			if CustomizationCatalog.has_mascot(mc_str) and mc_str not in owned_mascots:
				owned_mascots.append(mc_str)
	var loaded_mascot := str(dict.get("selected_mascot_id", "none")).strip_edges()
	if loaded_mascot.is_empty() or loaded_mascot == "none":
		selected_mascot_id = "none"
	else:
		selected_mascot_id = loaded_mascot if (loaded_mascot in owned_mascots) else "none"
	dev_grant_redeemed = bool(dict.get("dev_grant_redeemed", false))
	dev_grant_nonce = str(dict.get("dev_grant_nonce", "")).strip_edges()
	return true


# ============================================================================
# SALVAMENTO AUTOMATICO DA JORNADA (DESKTOP + WEB)
# ============================================================================

func build_save_data() -> Dictionary:
	_commit_timer_snapshot()
	if current_run_id.is_empty():
		current_run_id = generate_uuid_v4()
	return {
		"version": SAVE_VERSION,
		"run_id": current_run_id,
		"current_stage_id": current_stage_id,
		"current_checkpoint_id": current_checkpoint_id,
		"respawn_position": {
			"x": respawn_position.x,
			"y": respawn_position.y,
		},
		"activated_checkpoints": activated_checkpoints.duplicate(),
		"completed_stages": completed_stages.duplicate(),
		"collected_crystals": collected_crystals.duplicate(),
		"coins": maxi(0, coins),
		"collected_coin_ids": collected_coin_ids.duplicate(),
		"is_player_grown": is_player_grown,
		"kyra_energy": clampf(kyra_energy, 0.0, 100.0),
		"kyra_evolved": kyra_evolved,
		"kyra_evolution_coins": maxi(0, kyra_evolution_coins),
		"lives": clampi(lives, 0, MAX_LIVES),
		"journey_elapsed_ms": maxi(0, journey_elapsed_ms),
		"stage_times_ms": {
			"stage_1": maxi(0, int(stage_times_ms.get("stage_1", 0))),
			"stage_2": maxi(0, int(stage_times_ms.get("stage_2", 0))),
			"stage_3": maxi(0, int(stage_times_ms.get("stage_3", 0))),
		},
	}


func save_progress(custom_path: String = SAVE_PATH) -> bool:
	if not practice_mode.is_empty():
		return false
	if lives <= 0 or not STAGES.has(current_stage_id) or current_checkpoint_id.is_empty():
		return false

	var data := build_save_data()
	var json_text := JSON.stringify(data, "\t")
	if json_text.is_empty():
		return false

	var ok := _write_json_file(custom_path, SAVE_TMP_PATH, WEB_STORAGE_KEY, custom_path == SAVE_PATH, json_text)
	if ok:
		has_saved_progress = true
	return ok


func load_progress(custom_path: String = SAVE_PATH) -> bool:
	var raw_text := _read_json_file(custom_path, WEB_STORAGE_KEY, custom_path == SAVE_PATH)
	if raw_text.is_empty():
		reset_in_memory()
		has_saved_progress = false
		return false

	var json := JSON.new()
	var parse_err := json.parse(raw_text)
	if parse_err != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("ProgressManager: arquivo de salvamento invalido ou corrompido; iniciando padrao.")
		reset_in_memory()
		has_saved_progress = false
		return false

	var dict: Dictionary = json.data
	if not _validate_save_dict(dict):
		push_warning("ProgressManager: dados de salvamento incompletos; iniciando padrao.")
		reset_in_memory()
		has_saved_progress = false
		return false

	current_stage_id = str(dict["current_stage_id"])
	current_checkpoint_id = str(dict["current_checkpoint_id"])
	var rp: Dictionary = dict["respawn_position"]
	respawn_position = Vector2(float(rp["x"]), float(rp["y"]))
	lives = clampi(int(dict["lives"]), 1, MAX_LIVES)
	var raw_st = dict.get("stage_times_ms", null)
	if typeof(raw_st) == TYPE_DICTIONARY:
		stage_times_ms = {
			"stage_1": maxi(0, int(raw_st.get("stage_1", 0))),
			"stage_2": maxi(0, int(raw_st.get("stage_2", 0))),
			"stage_3": maxi(0, int(raw_st.get("stage_3", 0))),
		}
		journey_elapsed_ms = int(stage_times_ms["stage_1"]) + int(stage_times_ms["stage_2"]) + int(stage_times_ms["stage_3"])
	else:
		journey_elapsed_ms = maxi(0, int(dict.get("journey_elapsed_ms", 0)))
		stage_times_ms = {
			"stage_1": 0,
			"stage_2": 0,
			"stage_3": 0,
		}
		if STAGES.has(current_stage_id):
			stage_times_ms[current_stage_id] = journey_elapsed_ms
	_active_stage_timer_id = current_stage_id
	current_run_id = str(dict.get("run_id", "")).strip_edges()
	if current_run_id.length() < 8:
		current_run_id = generate_uuid_v4()

	activated_checkpoints = []
	for cp in dict["activated_checkpoints"]:
		var cp_str := str(cp)
		if not cp_str.is_empty() and cp_str not in activated_checkpoints:
			activated_checkpoints.append(cp_str)
	if current_checkpoint_id not in activated_checkpoints:
		activated_checkpoints.append(current_checkpoint_id)

	completed_stages = []
	for st in dict["completed_stages"]:
		var st_str := str(st)
		if STAGES.has(st_str) and st_str not in completed_stages:
			completed_stages.append(st_str)

	collected_crystals = []
	var raw_crystals = dict.get("collected_crystals", [])
	if typeof(raw_crystals) == TYPE_ARRAY:
		for cid in raw_crystals:
			var cid_str := str(cid).strip_edges()
			if not cid_str.is_empty() and cid_str not in collected_crystals:
				collected_crystals.append(cid_str)

	coins = maxi(0, int(dict.get("coins", 0)))
	collected_coin_ids = []
	var raw_cids = dict.get("collected_coin_ids", [])
	if typeof(raw_cids) == TYPE_ARRAY:
		for cn in raw_cids:
			var cn_str := str(cn).strip_edges()
			if not cn_str.is_empty() and cn_str not in collected_coin_ids:
				collected_coin_ids.append(cn_str)
	is_player_grown = bool(dict.get("is_player_grown", false))
	kyra_energy = clampf(float(dict.get("kyra_energy", 35.0)), 0.0, 100.0)
	kyra_evolved = bool(dict.get("kyra_evolved", false))
	kyra_evolution_coins = maxi(0, int(dict.get("kyra_evolution_coins", 0)))
	coins_changed.emit(coins)

	_death_locked = false
	_timer_running = false
	_timer_finished = is_journey_completed()
	_timer_paused_by_tree = false
	has_saved_progress = true
	lives_changed.emit(lives)
	crystals_changed.emit(collected_crystals.size())
	return true


func _validate_save_dict(dict: Dictionary) -> bool:
	for req in ["version", "current_stage_id", "current_checkpoint_id", "respawn_position", "activated_checkpoints", "completed_stages", "lives"]:
		if not dict.has(req):
			return false

	var ver := int(dict["version"])
	if ver < 1 or ver > SAVE_VERSION:
		return false

	var stage_id := str(dict["current_stage_id"])
	if not STAGES.has(stage_id):
		return false

	var cp_id := str(dict["current_checkpoint_id"])
	if cp_id.is_empty():
		return false

	if typeof(dict["respawn_position"]) != TYPE_DICTIONARY:
		return false
	var rp: Dictionary = dict["respawn_position"]
	if not rp.has("x") or not rp.has("y"):
		return false
	if not (typeof(rp["x"]) in [TYPE_INT, TYPE_FLOAT]) or not (typeof(rp["y"]) in [TYPE_INT, TYPE_FLOAT]):
		return false

	if typeof(dict["activated_checkpoints"]) != TYPE_ARRAY or typeof(dict["completed_stages"]) != TYPE_ARRAY:
		return false

	var saved_lives := int(dict["lives"])
	if saved_lives < 1 or saved_lives > MAX_LIVES:
		return false

	var req_stage: String = STAGES[stage_id].get("required_stage_id", "")
	if not req_stage.is_empty():
		var has_req := false
		for st in dict["completed_stages"]:
			if str(st) == req_stage:
				has_req = true
				break
		if not has_req:
			return false

	return true


func clear_save_file(custom_path: String = SAVE_PATH) -> void:
	has_saved_progress = false
	if FileAccess.file_exists(custom_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(custom_path))
	var tmp := SAVE_TMP_PATH if custom_path == SAVE_PATH else (custom_path + ".tmp")
	if FileAccess.file_exists(tmp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	if OS.has_feature("web") and custom_path == SAVE_PATH:
		_web_storage_clear(WEB_STORAGE_KEY)


func _write_json_file(dst_path: String, default_tmp: String, web_key: String, use_web_mirror: bool, json_text: String) -> bool:
	var is_web := OS.has_feature("web")
	var use_tmp := use_web_mirror and not is_web
	var write_path := default_tmp if use_tmp else (dst_path + ".tmp")

	if use_tmp:
		var file := FileAccess.open(write_path, FileAccess.WRITE)
		if file != null:
			file.store_string(json_text)
			file.flush()
			file.close()
			var abs_tmp := ProjectSettings.globalize_path(write_path)
			var abs_dst := ProjectSettings.globalize_path(dst_path)
			if DirAccess.rename_absolute(abs_tmp, abs_dst) == OK:
				return true

	var direct := FileAccess.open(dst_path, FileAccess.WRITE)
	if direct != null:
		direct.store_string(json_text)
		direct.flush()
		direct.close()
	elif not is_web:
		push_warning("ProgressManager: nao foi possivel gravar em %s" % dst_path)
		return false

	if is_web and use_web_mirror:
		_web_storage_set(web_key, json_text)
	return true


func _read_json_file(src_path: String, web_key: String, use_web_mirror: bool) -> String:
	var raw_text: String = ""
	if FileAccess.file_exists(src_path):
		var file := FileAccess.open(src_path, FileAccess.READ)
		if file != null:
			raw_text = file.get_as_text()
			file.close()

	if raw_text.is_empty() and OS.has_feature("web") and use_web_mirror:
		raw_text = _web_storage_get(web_key)
		if not raw_text.is_empty():
			var sync_file := FileAccess.open(src_path, FileAccess.WRITE)
			if sync_file != null:
				sync_file.store_string(raw_text)
				sync_file.flush()
				sync_file.close()
	return raw_text


func _web_storage_set(key: String, json_text: String) -> void:
	if not OS.has_feature("web"):
		return
	var safe_val := JSON.stringify(json_text)
	JavaScriptBridge.eval("try { window.localStorage.setItem('%s', %s); } catch (e) {}" % [key, safe_val])


func _web_storage_get(key: String) -> String:
	if not OS.has_feature("web"):
		return ""
	var res = JavaScriptBridge.eval("(() => { try { return window.localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % key)
	return str(res) if res != null else ""


func _web_storage_clear(key: String) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("try { window.localStorage.removeItem('%s'); } catch (e) {}" % key)
