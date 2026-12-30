class_name OnlineRanking
extends Node

static var current: OnlineRanking = null

signal ranking_loaded(ok: bool, entries: Array, player_entry: Dictionary, error_msg: String)
signal run_submitted(ok: bool, result: Dictionary, error_msg: String)

# Configuracao publica do projeto Supabase (NUNCA inserir chave service_role aqui!).
# Quando vazio, o ranking persiste automaticamente no armazenamento local (Desktop + Web localStorage).
const DEFAULT_SUPABASE_URL: String = ""
const DEFAULT_SUPABASE_ANON_KEY: String = ""

const SUBMIT_ENDPOINT: String = "/functions/v1/submit-run"
const RANKING_ENDPOINT: String = "/functions/v1/get-ranking"

const LOCAL_RANKING_PATH: String = "user://local_ranking.json"
const WEB_LOCAL_RANKING_KEY: String = "android_cavern_ranking_v1"
const SYNC_QUEUE_PATH: String = "user://ranking_sync_queue.json"
const WEB_SYNC_QUEUE_KEY: String = "android_cavern_sync_queue_v1"

const VALID_CATEGORIES: Array[String] = ["campaign", "world", "stage", "boss", "procedural"]
const VALID_DIFFICULTIES: Array[String] = ["explorador", "normal", "veterano"]

# Registro inicial de demonstracao configurado manualmente pelo proprietario do projeto (Etapa 22):
# Rikelme Moreira | Data: 30/12/2026 | F1=43000ms (00:43), F2=31000ms (00:31), F3=68000ms (01:08), TOTAL=142000ms (02:22).
const DEMO_BENCHMARK_RUN_ID: String = "demo-manual-rikelme-moreira-v2"
const LEGACY_DEMO_RUN_ID: String = "demo-benchmark-rikelme-moreira-10runs-v1"
const DEMO_BENCHMARK_PLAYER_ID: String = "demo-benchmark-player-0001"
const DEMO_BENCHMARK_NICKNAME: String = "Rikelme Moreira"
const DEMO_BENCHMARK_S1_MS: int = 43000
const DEMO_BENCHMARK_S2_MS: int = 31000
const DEMO_BENCHMARK_S3_MS: int = 68000
const DEMO_BENCHMARK_TOTAL_MS: int = DEMO_BENCHMARK_S1_MS + DEMO_BENCHMARK_S2_MS + DEMO_BENCHMARK_S3_MS
const DEMO_BENCHMARK_DATE_ISO: String = "2026-12-30T12:00:00Z"

const NICKNAME_MIN_LEN: int = 3
const NICKNAME_MAX_LEN: int = 16
const MIN_VALID_TIME_MS: int = 1
const MAX_VALID_TIME_MS: int = 86400000
const REQUEST_TIMEOUT_SEC: float = 10.0

var api_base_url: String = DEFAULT_SUPABASE_URL
var api_public_key: String = DEFAULT_SUPABASE_ANON_KEY

var _fetch_http: HTTPRequest = null
var _submit_http: HTTPRequest = null
var _fetch_busy: bool = false
var _submit_busy: bool = false
var _last_submitted_run_id: String = ""


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


static func ensure(tree: SceneTree = null) -> OnlineRanking:
	if is_instance_valid(current):
		return current
	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("RankingClient") as OnlineRanking
		if existing != null:
			current = existing
			return current
		var created := OnlineRanking.new()
		created.name = "RankingClient"
		tree.root.add_child(created)
		current = created
		return current
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fetch_http = HTTPRequest.new()
	_fetch_http.name = "FetchHTTP"
	_fetch_http.timeout = REQUEST_TIMEOUT_SEC
	_fetch_http.request_completed.connect(_on_fetch_completed)
	add_child(_fetch_http)

	_submit_http = HTTPRequest.new()
	_submit_http.name = "SubmitHTTP"
	_submit_http.timeout = REQUEST_TIMEOUT_SEC
	_submit_http.request_completed.connect(_on_submit_completed)
	add_child(_submit_http)


func configure(base_url: String, public_key: String = "") -> void:
	api_base_url = base_url.strip_edges().trim_suffix("/")
	api_public_key = public_key.strip_edges()


func is_configured() -> bool:
	return not api_base_url.is_empty()


static func validate_nickname(raw: String) -> Dictionary:
	var collapsed := raw.strip_edges()
	var space_rx := RegEx.new()
	space_rx.compile("\\s+")
	collapsed = space_rx.sub(collapsed, " ", true)

	if collapsed.is_empty():
		return {"valid": false, "sanitized": "", "error": "DIGITE UM NOME (3 A 16 CARACTERES)."}
	if collapsed.length() < NICKNAME_MIN_LEN:
		return {"valid": false, "sanitized": collapsed, "error": "NOME MUITO CURTO (MÍNIMO 3 CARACTERES)."}
	if collapsed.length() > NICKNAME_MAX_LEN:
		return {"valid": false, "sanitized": collapsed.substr(0, NICKNAME_MAX_LEN), "error": "NOME MUITO LONGO (MÁXIMO 16 CARACTERES)."}

	var allowed_rx := RegEx.new()
	allowed_rx.compile("^[A-Za-z0-9_ \\-ÁÀÂÃÉÊÍÓÔÕÚÇáàâãéêíóôõúç]+$")
	if allowed_rx.search(collapsed) == null:
		return {"valid": false, "sanitized": collapsed, "error": "USE LETRAS, ACENTOS, NÚMEROS, ESPAÇO, _ OU -."}

	var alnum_rx := RegEx.new()
	alnum_rx.compile("[A-Za-z0-9ÁÀÂÃÉÊÍÓÔÕÚÇáàâãéêíóôõúç]")
	if alnum_rx.search(collapsed) == null:
		return {"valid": false, "sanitized": collapsed, "error": "O NOME PRECISA TER AO MENOS UMA LETRA OU NÚMERO."}

	return {"valid": true, "sanitized": collapsed, "error": ""}


static func validate_run_payload(run_data: Dictionary) -> Dictionary:
	var run_id := str(run_data.get("run_id", "")).strip_edges()
	var player_id := str(run_data.get("player_id", "")).strip_edges()
	if run_id.length() < 8 or player_id.length() < 8:
		return {"valid": false, "error": "IDENTIFICADORES DA JORNADA INVÁLIDOS."}

	var nick_check := validate_nickname(str(run_data.get("nickname", "")))
	if not nick_check["valid"]:
		return {"valid": false, "error": nick_check["error"]}

	var raw_time: Variant = run_data.get("completion_time_ms", null)
	if raw_time == null or not (typeof(raw_time) in [TYPE_INT, TYPE_FLOAT]):
		return {"valid": false, "error": "TEMPO DE CONCLUSÃO AUSENTE OU INVÁLIDO."}
	var time_ms := int(raw_time)
	if time_ms < MIN_VALID_TIME_MS or time_ms > MAX_VALID_TIME_MS:
		return {"valid": false, "error": "TEMPO ZERADO, NEGATIVO OU FORA DO INTERVALO PERMITIDO."}

	var stages: Variant = run_data.get("completed_stages", [])
	if typeof(stages) != TYPE_ARRAY:
		return {"valid": false, "error": "JORNADA INCOMPLETA."}
	for req in ["stage_1", "stage_2", "stage_3"]:
		if req not in stages:
			return {"valid": false, "error": "CONCLUA AS 3 FASES PARA REGISTRAR NO RANKING."}

	return {"valid": true, "error": "", "nickname": nick_check["sanitized"]}


static func is_valid_ranking_entry(entry: Dictionary) -> bool:
	var t_val: Variant = entry.get("completion_time_ms", null)
	if t_val == null or not (typeof(t_val) in [TYPE_INT, TYPE_FLOAT]):
		return false
	var t_ms := int(t_val)
	if t_ms < MIN_VALID_TIME_MS or t_ms > MAX_VALID_TIME_MS:
		return false
	var nick := str(entry.get("nickname", "")).strip_edges()
	if nick.is_empty() or nick == "---":
		return false
	return true


# ============================================================================
# PERSISTENCIA LOCAL DE RANKING POR FASE (DESKTOP + WEB + RETROCOMPATIVEL)
# ============================================================================

static func normalize_entry(raw: Dictionary) -> Dictionary:
	var run_id := str(raw.get("run_id", "")).strip_edges()
	var is_legacy_demo := run_id == LEGACY_DEMO_RUN_ID
	var is_demo := bool(raw.get("is_demo_benchmark", false)) or run_id == DEMO_BENCHMARK_RUN_ID or is_legacy_demo
	if is_legacy_demo:
		run_id = DEMO_BENCHMARK_RUN_ID
	var has_s1 := raw.has("stage_1_time_ms") and raw["stage_1_time_ms"] != null and int(raw.get("stage_1_time_ms", -1)) > 0
	var has_s2 := raw.has("stage_2_time_ms") and raw["stage_2_time_ms"] != null and int(raw.get("stage_2_time_ms", -1)) > 0
	var has_s3 := raw.has("stage_3_time_ms") and raw["stage_3_time_ms"] != null and int(raw.get("stage_3_time_ms", -1)) > 0
	var s1_ms := int(raw["stage_1_time_ms"]) if has_s1 else -1
	var s2_ms := int(raw["stage_2_time_ms"]) if has_s2 else -1
	var s3_ms := int(raw["stage_3_time_ms"]) if has_s3 else -1

	var raw_total: Variant = raw.get("completion_time_ms", 0)
	var total_ms := int(raw_total) if (raw_total != null and typeof(raw_total) in [TYPE_INT, TYPE_FLOAT]) else 0
	if total_ms <= 0 and s1_ms > 0 and s2_ms > 0 and s3_ms > 0:
		total_ms = s1_ms + s2_ms + s3_ms
	# Migracao e recuperacao automatica do registro configurado de Rikelme Moreira (Etapa 22: 00:43 + 00:31 + 01:08 = 02:22)
	if is_demo:
		s1_ms = DEMO_BENCHMARK_S1_MS
		s2_ms = DEMO_BENCHMARK_S2_MS
		s3_ms = DEMO_BENCHMARK_S3_MS
		total_ms = DEMO_BENCHMARK_S1_MS + DEMO_BENCHMARK_S2_MS + DEMO_BENCHMARK_S3_MS
	total_ms = maxi(0, total_ms)

	var cat := str(raw.get("category", "campaign")).strip_edges().to_lower()
	if cat not in VALID_CATEGORIES:
		cat = "campaign"
	var scope := str(raw.get("scope_id", "all")).strip_edges()
	if scope.is_empty():
		scope = "all"
	var diff := str(raw.get("difficulty", "normal")).strip_edges().to_lower()
	if diff not in VALID_DIFFICULTIES:
		diff = "normal"
	var rec_type := "manual_demo" if is_demo else str(raw.get("record_type", "competitive")).strip_edges().to_lower()
	if rec_type != "manual_demo" and rec_type != "demo_benchmark":
		rec_type = "competitive"

	return {
		"run_id": run_id,
		"player_id": DEMO_BENCHMARK_PLAYER_ID if is_demo else str(raw.get("player_id", "")),
		"nickname": DEMO_BENCHMARK_NICKNAME if is_demo else str(raw.get("nickname", "---")),
		"category": cat,
		"scope_id": scope,
		"difficulty": diff,
		"record_type": rec_type,
		"game_version": str(raw.get("game_version", GameProgress.GAME_VERSION)),
		"stage_1_time_ms": s1_ms,
		"stage_2_time_ms": s2_ms,
		"stage_3_time_ms": s3_ms,
		"completion_time_ms": total_ms,
		"completed_at": DEMO_BENCHMARK_DATE_ISO if is_demo else str(raw.get("completed_at", "")),
		"rank": int(raw.get("rank", 0)),
		"is_demo_benchmark": is_demo,
	}


static func build_demo_benchmark_entry() -> Dictionary:
	return {
		"run_id": DEMO_BENCHMARK_RUN_ID,
		"player_id": DEMO_BENCHMARK_PLAYER_ID,
		"nickname": DEMO_BENCHMARK_NICKNAME,
		"category": "campaign",
		"scope_id": "all",
		"difficulty": "normal",
		"record_type": "manual_demo",
		"game_version": GameProgress.GAME_VERSION,
		"stage_1_time_ms": DEMO_BENCHMARK_S1_MS,
		"stage_2_time_ms": DEMO_BENCHMARK_S2_MS,
		"stage_3_time_ms": DEMO_BENCHMARK_S3_MS,
		"completion_time_ms": DEMO_BENCHMARK_S1_MS + DEMO_BENCHMARK_S2_MS + DEMO_BENCHMARK_S3_MS,
		"completed_at": DEMO_BENCHMARK_DATE_ISO,
		"is_demo_benchmark": true,
	}


static func filter_entries(entries: Array, category_filter: String = "all", difficulty_filter: String = "all", competitive_only: bool = false) -> Array:
	var out: Array = []
	for item in entries:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var norm := normalize_entry(item)
		if not is_valid_ranking_entry(norm):
			continue
		if competitive_only and bool(norm.get("is_demo_benchmark", false)):
			continue
		if category_filter != "all" and str(norm.get("category", "campaign")) != category_filter:
			continue
		if difficulty_filter != "all" and str(norm.get("difficulty", "normal")) != difficulty_filter:
			continue
		out.append(norm)
	for i in range(out.size()):
		out[i]["rank"] = i + 1
	return out


func record_category_run(category: String, scope_id: String, nickname: String, player_id: String, time_ms: int, difficulty: String = "", custom_path: String = LOCAL_RANKING_PATH) -> Dictionary:
	if category not in VALID_CATEGORIES or time_ms < MIN_VALID_TIME_MS or time_ms > MAX_VALID_TIME_MS:
		return {"status": "rejected", "error": "TEMPO OU CATEGORIA INVÁLIDOS."}
	var nick_c := validate_nickname(nickname if not nickname.is_empty() else "EXPLORADOR")
	var safe_nick := str(nick_c["sanitized"]) if bool(nick_c["valid"]) else "EXPLORADOR"
	var diff_key := difficulty if difficulty in VALID_DIFFICULTIES else GameSettings.get_difficulty_key()
	var run_dict := {
		"run_id": GameProgress.generate_uuid_v4(),
		"player_id": player_id if player_id.length() >= 8 else GameProgress.generate_uuid_v4(),
		"nickname": safe_nick,
		"category": category,
		"scope_id": scope_id if not scope_id.is_empty() else "all",
		"difficulty": diff_key,
		"record_type": "competitive",
		"game_version": GameProgress.GAME_VERSION,
		"completion_time_ms": time_ms,
		"completed_at": Time.get_datetime_string_from_system(true, true) + "Z",
		"is_demo_benchmark": false,
	}
	var res := record_local_run(run_dict, custom_path)
	if str(res.get("status", "")) == "ok" and not is_configured():
		enqueue_offline_run(run_dict)
	return res


func load_sync_queue(custom_path: String = SYNC_QUEUE_PATH) -> Array:
	var raw_text := ""
	if FileAccess.file_exists(custom_path):
		var file := FileAccess.open(custom_path, FileAccess.READ)
		if file != null:
			raw_text = file.get_as_text()
			file.close()
	if raw_text.is_empty() and OS.has_feature("web") and custom_path == SYNC_QUEUE_PATH:
		var res = JavaScriptBridge.eval("(() => { try { return window.localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % WEB_SYNC_QUEUE_KEY)
		raw_text = str(res) if res != null else ""
	if raw_text.is_empty():
		return []
	var json := JSON.new()
	if json.parse(raw_text) != OK or typeof(json.data) != TYPE_ARRAY:
		return []
	return json.data


func save_sync_queue(queue: Array, custom_path: String = SYNC_QUEUE_PATH) -> bool:
	var txt := JSON.stringify(queue)
	var file := FileAccess.open(custom_path, FileAccess.WRITE)
	if file != null:
		file.store_string(txt)
		file.close()
	if OS.has_feature("web") and custom_path == SYNC_QUEUE_PATH:
		JavaScriptBridge.eval("try { window.localStorage.setItem('%s', %s); } catch (e) {}" % [WEB_SYNC_QUEUE_KEY, JSON.stringify(txt)])
	return true


func enqueue_offline_run(run_data: Dictionary, custom_path: String = SYNC_QUEUE_PATH) -> bool:
	var norm := normalize_entry(run_data)
	if not is_valid_ranking_entry(norm):
		return false
	var q := load_sync_queue(custom_path)
	var rid := str(norm.get("run_id", ""))
	for existing in q:
		if typeof(existing) == TYPE_DICTIONARY and str(existing.get("run_id", "")) == rid:
			return false
	q.append(norm)
	return save_sync_queue(q, custom_path)


func get_pending_sync_count(custom_path: String = SYNC_QUEUE_PATH) -> int:
	return load_sync_queue(custom_path).size()


func get_server_status_text() -> String:
	var q_count := get_pending_sync_count()
	if is_configured():
		return "SERVIDOR GLOBAL ONLINE (SUPABASE)" + ((" | FILA: %d" % q_count) if q_count > 0 else "")
	return "MODO LOCAL OFFLINE (AGUARDANDO CREDENCIAIS SUPABASE | FILA SYNC: %d)" % q_count


func ensure_demo_benchmark_seeded(custom_path: String = LOCAL_RANKING_PATH) -> bool:
	var entries := load_local_ranking(custom_path)
	var changed := false
	var found := false
	for i in range(entries.size()):
		var existing: Dictionary = entries[i]
		var rid := str(existing.get("run_id", ""))
		if rid == DEMO_BENCHMARK_RUN_ID or rid == LEGACY_DEMO_RUN_ID or bool(existing.get("is_demo_benchmark", false)):
			found = true
			if int(existing.get("completion_time_ms", 0)) != DEMO_BENCHMARK_TOTAL_MS or rid != DEMO_BENCHMARK_RUN_ID:
				entries[i] = build_demo_benchmark_entry()
				changed = true
			break
	if not found:
		entries.append(build_demo_benchmark_entry())
		changed = true
	if changed:
		return save_local_ranking(entries, custom_path)
	return false


static func _sort_entries_asc(entries: Array) -> Array:
	var clean: Array = []
	var seen_run_ids: Dictionary = {}
	for item in entries:
		if typeof(item) == TYPE_DICTIONARY:
			var norm := normalize_entry(item)
			if not is_valid_ranking_entry(norm):
				continue
			var rid := str(norm.get("run_id", ""))
			if not rid.is_empty():
				if seen_run_ids.has(rid):
					continue
				seen_run_ids[rid] = true
			clean.append(norm)
	clean.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta := int(a.get("completion_time_ms", 0))
		var tb := int(b.get("completion_time_ms", 0))
		if ta != tb:
			return ta < tb
		return str(a.get("completed_at", "")) < str(b.get("completed_at", ""))
	)
	for i in range(clean.size()):
		clean[i]["rank"] = i + 1
	return clean


func load_local_ranking(custom_path: String = LOCAL_RANKING_PATH) -> Array:
	var raw_text := ""
	if FileAccess.file_exists(custom_path):
		var file := FileAccess.open(custom_path, FileAccess.READ)
		if file != null:
			raw_text = file.get_as_text()
			file.close()

	if raw_text.is_empty() and OS.has_feature("web") and custom_path == LOCAL_RANKING_PATH:
		var res = JavaScriptBridge.eval("(() => { try { return window.localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % WEB_LOCAL_RANKING_KEY)
		raw_text = str(res) if res != null else ""

	if raw_text.is_empty():
		return []

	var json := JSON.new()
	if json.parse(raw_text) != OK:
		return []

	if typeof(json.data) == TYPE_ARRAY:
		return _sort_entries_asc(json.data)
	if typeof(json.data) == TYPE_DICTIONARY and typeof(json.data.get("entries", [])) == TYPE_ARRAY:
		return _sort_entries_asc(json.data["entries"])
	return []


func save_local_ranking(entries: Array, custom_path: String = LOCAL_RANKING_PATH) -> bool:
	var sorted := _sort_entries_asc(entries)
	if sorted.size() > 100:
		sorted.resize(100)
	var json_text := JSON.stringify({"version": 1, "entries": sorted}, "\t")
	if json_text.is_empty():
		return false

	var file := FileAccess.open(custom_path, FileAccess.WRITE)
	if file != null:
		file.store_string(json_text)
		file.flush()
		file.close()
	elif not OS.has_feature("web"):
		return false

	if OS.has_feature("web") and custom_path == LOCAL_RANKING_PATH:
		var safe_val := JSON.stringify(json_text)
		JavaScriptBridge.eval("try { window.localStorage.setItem('%s', %s); } catch (e) {}" % [WEB_LOCAL_RANKING_KEY, safe_val])
	return true


func record_local_run(run_data: Dictionary, custom_path: String = LOCAL_RANKING_PATH) -> Dictionary:
	var norm_in := normalize_entry(run_data)
	if not is_valid_ranking_entry(norm_in):
		return {
			"status": "rejected",
			"error": "TEMPO INVÁLIDO OU ZERADO REJEITADO PELO RANKING.",
			"rank": 0,
			"best_time_ms": 0,
			"improved_personal_best": false,
			"duplicate": false,
		}
	if run_data.has("completed_stages"):
		var st_arr: Variant = run_data.get("completed_stages", [])
		if typeof(st_arr) != TYPE_ARRAY:
			return {"status": "rejected", "error": "JORNADA INCOMPLETA.", "rank": 0, "best_time_ms": 0, "improved_personal_best": false, "duplicate": false}
		for req in ["stage_1", "stage_2", "stage_3"]:
			if req not in st_arr:
				return {"status": "rejected", "error": "CONCLUA AS 3 FASES PARA REGISTRAR NO RANKING.", "rank": 0, "best_time_ms": 0, "improved_personal_best": false, "duplicate": false}

	var entries := load_local_ranking(custom_path)
	var run_id := str(norm_in.get("run_id", "")).strip_edges()
	var player_id := str(norm_in.get("player_id", "")).strip_edges()
	var total_ms := int(norm_in.get("completion_time_ms", 0))

	# Evitar registro duplicado do mesmo run_id
	var duplicate := false
	for existing in entries:
		if not run_id.is_empty() and str(existing.get("run_id", "")) == run_id:
			duplicate = true
			break

	var prev_best := 0
	for existing in entries:
		if not player_id.is_empty() and str(existing.get("player_id", "")) == player_id:
			var t := int(existing.get("completion_time_ms", 0))
			if prev_best == 0 or t < prev_best:
				prev_best = t

	if not duplicate:
		entries.append(normalize_entry(run_data))
		save_local_ranking(entries, custom_path)

	var sorted := load_local_ranking(custom_path)
	var rank_found := 0
	var best_ms := total_ms
	for item in sorted:
		if not player_id.is_empty() and str(item.get("player_id", "")) == player_id:
			if rank_found == 0:
				rank_found = int(item.get("rank", 0))
				best_ms = int(item.get("completion_time_ms", total_ms))
			break
		elif not run_id.is_empty() and str(item.get("run_id", "")) == run_id:
			rank_found = int(item.get("rank", 0))

	return {
		"status": "ok",
		"rank": rank_found,
		"best_time_ms": best_ms,
		"improved_personal_best": (not duplicate) and (prev_best == 0 or total_ms < prev_best),
		"duplicate": duplicate,
	}


# ============================================================================
# CONSULTA E ENVIO (ONLINE SUPABASE + FALLBACK LOCAL PERSISTENTE)
# ============================================================================

func _build_headers(include_json: bool) -> PackedStringArray:
	var headers := PackedStringArray()
	if include_json:
		headers.append("Content-Type: application/json")
	if not api_public_key.is_empty():
		headers.append("apikey: " + api_public_key)
		headers.append("Authorization: Bearer " + api_public_key)
	return headers


func fetch_ranking(player_id: String = "", limit: int = 100) -> void:
	if not is_configured():
		ensure_demo_benchmark_seeded()
		var entries := load_local_ranking()
		var clamped := mini(entries.size(), clampi(limit, 1, 100))
		var sliced := entries.slice(0, clamped)
		var player_entry: Dictionary = {}
		if not player_id.is_empty():
			for item in entries:
				if str(item.get("player_id", "")) == player_id:
					player_entry = item
					break
		call_deferred("_emit_fetch_success", sliced, player_entry)
		return
	if _fetch_busy:
		return

	_fetch_busy = true
	var clamped_limit := clampi(limit, 1, 100)
	var url := "%s%s?limit=%d" % [api_base_url, RANKING_ENDPOINT, clamped_limit]
	if not player_id.is_empty():
		url += "&player_id=" + player_id.uri_encode()

	var err := _fetch_http.request(url, _build_headers(false), HTTPClient.METHOD_GET)
	if err != OK:
		_fetch_busy = false
		call_deferred("_emit_fetch_error", "FALHA AO INICIAR CONSULTA DE RANKING.")


func submit_run(run_data: Dictionary) -> void:
	var check := validate_run_payload(run_data)
	if not check["valid"]:
		call_deferred("_emit_submit_error", check["error"])
		return

	var sanitized_run := run_data.duplicate(true)
	sanitized_run["nickname"] = check["nickname"]

	if not is_configured():
		var local_res := record_local_run(sanitized_run)
		if str(local_res.get("status", "")) == "ok":
			enqueue_offline_run(sanitized_run)
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.mark_run_submitted(
				str(sanitized_run["run_id"]),
				int(local_res.get("best_time_ms", 0)),
				int(local_res.get("rank", 0))
			)
		call_deferred("_emit_submit_success", local_res)
		return

	if _submit_busy:
		return

	# Sempre espelhar localmente tambem
	record_local_run(sanitized_run)

	_submit_busy = true
	_last_submitted_run_id = str(sanitized_run["run_id"])
	var payload := {
		"run_id": _last_submitted_run_id,
		"player_id": str(sanitized_run["player_id"]),
		"nickname": check["nickname"],
		"stage_1_time_ms": int(sanitized_run.get("stage_1_time_ms", -1)),
		"stage_2_time_ms": int(sanitized_run.get("stage_2_time_ms", -1)),
		"stage_3_time_ms": int(sanitized_run.get("stage_3_time_ms", -1)),
		"completion_time_ms": int(sanitized_run["completion_time_ms"]),
		"completed_stages": sanitized_run["completed_stages"],
		"game_version": str(sanitized_run.get("game_version", GameProgress.GAME_VERSION)),
	}
	var body := JSON.stringify(payload)
	var url := api_base_url + SUBMIT_ENDPOINT
	var err := _submit_http.request(url, _build_headers(true), HTTPClient.METHOD_POST, body)
	if err != OK:
		_submit_busy = false
		call_deferred("_emit_submit_error", "SEM CONEXÃO COM O SERVIDOR. RESULTADO PRESERVADO LOCALMENTE.")


func _emit_fetch_success(entries: Array, player_entry: Dictionary) -> void:
	ranking_loaded.emit(true, entries, player_entry, "")


func _emit_fetch_error(msg: String) -> void:
	ranking_loaded.emit(false, [], {}, msg)


func _emit_submit_success(result: Dictionary) -> void:
	run_submitted.emit(true, result, "")


func _emit_submit_error(msg: String) -> void:
	run_submitted.emit(false, {}, msg)


func _on_fetch_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_fetch_busy = false
	if result != HTTPRequest.RESULT_SUCCESS:
		ranking_loaded.emit(false, [], {}, "SEM CONEXÃO OU TEMPO ESGOTADO AO CONSULTAR RANKING.")
		return
	if response_code < 200 or response_code >= 300:
		ranking_loaded.emit(false, [], {}, "SERVIÇO DE RANKING INDISPONÍVEL (HTTP %d)." % response_code)
		return

	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or typeof(json.data) != TYPE_DICTIONARY:
		ranking_loaded.emit(false, [], {}, "RESPOSTA INVÁLIDA DO SERVIDOR DE RANKING.")
		return

	var dict: Dictionary = json.data
	if str(dict.get("status", "")) != "ok":
		ranking_loaded.emit(false, [], {}, str(dict.get("error", "ERRO AO CONSULTAR RANKING.")))
		return

	var raw_entries: Array = dict.get("entries", []) if typeof(dict.get("entries", [])) == TYPE_ARRAY else []
	var normalized: Array = []
	for item in raw_entries:
		if typeof(item) == TYPE_DICTIONARY:
			normalized.append(normalize_entry(item))
	var player_entry: Dictionary = dict.get("player_entry", {}) if typeof(dict.get("player_entry", {})) == TYPE_DICTIONARY else {}
	ranking_loaded.emit(true, normalized, player_entry, "")


func _on_submit_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_submit_busy = false
	if result != HTTPRequest.RESULT_SUCCESS:
		run_submitted.emit(false, {}, "FALHA DE CONEXÃO. RESULTADO PRESERVADO LOCALMENTE.")
		return

	var json := JSON.new()
	var parsed_ok := (json.parse(body.get_string_from_utf8()) == OK and typeof(json.data) == TYPE_DICTIONARY)
	var dict: Dictionary = json.data if parsed_ok else {}

	if response_code == 429:
		run_submitted.emit(false, {}, "MUITAS TENTATIVAS EM SEGUIDA. AGUARDE E TENTE NOVAMENTE.")
		return
	if response_code < 200 or response_code >= 300 or not parsed_ok or str(dict.get("status", "")) != "ok":
		var err_code := str(dict.get("error", "ERRO HTTP %d" % response_code))
		run_submitted.emit(false, {}, "RESULTADO NÃO ENVIADO (%s)." % err_code)
		return

	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.mark_run_submitted(
			_last_submitted_run_id,
			int(dict.get("best_time_ms", 0)),
			int(dict.get("rank", 0))
		)
	run_submitted.emit(true, dict, "")
