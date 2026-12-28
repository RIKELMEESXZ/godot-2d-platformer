class_name GameProgress
extends Node

static var current: GameProgress = null

signal lives_changed(new_lives: int)
signal checkpoint_activated(checkpoint_id: String, stage_id: String)
signal stage_completed(stage_id: String)

const SAVE_PATH: String = "user://save_progress.json"
const SAVE_TMP_PATH: String = "user://save_progress.tmp"
const WEB_STORAGE_KEY: String = "android_cavern_save_v1"
const SAVE_VERSION: int = 1
const MAX_LIVES: int = 3
const DEFAULT_STAGE_ID: String = "stage_1"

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

var lives: int = MAX_LIVES
var current_stage_id: String = DEFAULT_STAGE_ID
var current_checkpoint_id: String = "stage_1_start"
var respawn_position: Vector2 = Vector2(49.0, 264.0)
var activated_checkpoints: Array[String] = ["stage_1_start"]
var completed_stages: Array[String] = []
var has_saved_progress: bool = false

var _death_locked: bool = false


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
	load_progress()


func has_valid_save() -> bool:
	return has_saved_progress and lives > 0 and STAGES.has(current_stage_id) and is_stage_unlocked(current_stage_id)


func is_stage_unlocked(stage_id: String) -> bool:
	if not STAGES.has(stage_id):
		return false
	var req: String = STAGES[stage_id].get("required_stage_id", "")
	if req.is_empty():
		return true
	return req in completed_stages


func get_stage_id_for_scene(scene_path: String) -> String:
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
	_death_locked = false


func start_new_journey() -> String:
	reset_in_memory()
	clear_save_file()
	save_progress()
	lives_changed.emit(lives)
	return STAGES[current_stage_id]["scene_path"]


func continue_journey() -> String:
	_death_locked = false
	if not has_valid_save():
		return start_new_journey()
	lives_changed.emit(lives)
	return STAGES[current_stage_id]["scene_path"]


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


func handle_player_death(player: Node) -> bool:
	if get_tree().paused or _death_locked:
		return false
	if is_instance_valid(player) and player.has_method("is_invulnerable") and player.is_invulnerable():
		return false

	_death_locked = true
	lives = clampi(lives - 1, 0, MAX_LIVES)
	lives_changed.emit(lives)

	if lives > 0:
		save_progress()
		if is_instance_valid(player) and player.has_method("respawn_at"):
			player.call_deferred("respawn_at", respawn_position)
		call_deferred("_unlock_death")
	else:
		# Esgotou as 3 vidas: limpa continuacao da tentativa perdida e vai para Game Over
		clear_save_file()
		call_deferred("_unlock_death")
		get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")

	return true


func _unlock_death() -> void:
	_death_locked = false


func restart_current_stage() -> void:
	_death_locked = false
	get_tree().paused = false
	if lives <= 0:
		lives = MAX_LIVES
	get_tree().reload_current_scene()


func complete_stage(stage_id: String) -> String:
	if not STAGES.has(stage_id):
		return ""
	if not is_stage_unlocked(stage_id):
		return ""

	if stage_id not in completed_stages:
		completed_stages.append(stage_id)

	var stage_data: Dictionary = STAGES[stage_id]
	var next_id: String = stage_data.get("next_stage_id", "")
	var target_scene: String = stage_data.get("completion_scene", "res://Scenes/journey_complete.tscn")

	if not next_id.is_empty() and STAGES.has(next_id):
		var next_data: Dictionary = STAGES[next_id]
		current_stage_id = next_id
		current_checkpoint_id = next_data["initial_checkpoint_id"]
		respawn_position = next_data["initial_spawn"]
		if current_checkpoint_id not in activated_checkpoints:
			activated_checkpoints.append(current_checkpoint_id)
		target_scene = next_data["scene_path"]

	save_progress()
	stage_completed.emit(stage_id)
	return target_scene


func build_save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"current_stage_id": current_stage_id,
		"current_checkpoint_id": current_checkpoint_id,
		"respawn_position": {
			"x": respawn_position.x,
			"y": respawn_position.y,
		},
		"activated_checkpoints": activated_checkpoints.duplicate(),
		"completed_stages": completed_stages.duplicate(),
		"lives": clampi(lives, 0, MAX_LIVES),
	}


func save_progress(custom_path: String = SAVE_PATH) -> bool:
	if lives <= 0 or not STAGES.has(current_stage_id) or current_checkpoint_id.is_empty():
		return false

	var data := build_save_data()
	var json_text := JSON.stringify(data, "\t")
	if json_text.is_empty():
		return false

	# Escrita atomica via arquivo temporario no Desktop; escrita direta + espelho localStorage na Web
	var is_web := OS.has_feature("web")
	var use_tmp := (custom_path == SAVE_PATH) and not is_web
	var write_path := SAVE_TMP_PATH if use_tmp else (custom_path + ".tmp")

	if use_tmp:
		var file := FileAccess.open(write_path, FileAccess.WRITE)
		if file != null:
			file.store_string(json_text)
			file.flush()
			file.close()
			var abs_tmp := ProjectSettings.globalize_path(write_path)
			var abs_dst := ProjectSettings.globalize_path(custom_path)
			var rename_err := DirAccess.rename_absolute(abs_tmp, abs_dst)
			if rename_err == OK:
				has_saved_progress = true
				return true

	# Escrita direta (Web/IDBFS ou fallback quando rename nao estiver disponivel)
	var direct := FileAccess.open(custom_path, FileAccess.WRITE)
	if direct != null:
		direct.store_string(json_text)
		direct.flush()
		direct.close()
	elif not is_web:
		push_warning("ProgressManager: nao foi possivel salvar progresso em %s" % custom_path)
		return false

	if is_web and custom_path == SAVE_PATH:
		_web_storage_set(json_text)

	has_saved_progress = true
	return true


func load_progress(custom_path: String = SAVE_PATH) -> bool:
	var raw_text: String = ""
	var loaded_from_web_fallback := false

	if FileAccess.file_exists(custom_path):
		var file := FileAccess.open(custom_path, FileAccess.READ)
		if file != null:
			raw_text = file.get_as_text()
			file.close()

	if raw_text.is_empty() and OS.has_feature("web") and custom_path == SAVE_PATH:
		raw_text = _web_storage_get()
		loaded_from_web_fallback = not raw_text.is_empty()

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

	_death_locked = false
	has_saved_progress = true
	if loaded_from_web_fallback:
		var sync_file := FileAccess.open(custom_path, FileAccess.WRITE)
		if sync_file != null:
			sync_file.store_string(raw_text)
			sync_file.flush()
			sync_file.close()
	lives_changed.emit(lives)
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

	# Impedir que um save manipulado pule diretamente para uma fase bloqueada
	var req: String = STAGES[stage_id].get("required_stage_id", "")
	if not req.is_empty():
		var has_req := false
		for st in dict["completed_stages"]:
			if str(st) == req:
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
		_web_storage_clear()


func _web_storage_set(json_text: String) -> void:
	if not OS.has_feature("web"):
		return
	var safe_val := JSON.stringify(json_text)
	JavaScriptBridge.eval("try { window.localStorage.setItem('%s', %s); } catch (e) {}" % [WEB_STORAGE_KEY, safe_val])


func _web_storage_get() -> String:
	if not OS.has_feature("web"):
		return ""
	var res = JavaScriptBridge.eval("(() => { try { return window.localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % WEB_STORAGE_KEY)
	return str(res) if res != null else ""


func _web_storage_clear() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("try { window.localStorage.removeItem('%s'); } catch (e) {}" % WEB_STORAGE_KEY)
