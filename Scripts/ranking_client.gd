class_name OnlineRanking
extends Node

static var current: OnlineRanking = null

signal ranking_loaded(ok: bool, entries: Array, player_entry: Dictionary, error_msg: String)
signal run_submitted(ok: bool, result: Dictionary, error_msg: String)

# Configuracao publica do projeto Supabase (NUNCA inserir chave service_role aqui!).
# Preencha com a URL do projeto e a chave publica (anon/publishable) apos criar o projeto Supabase.
const DEFAULT_SUPABASE_URL: String = ""
const DEFAULT_SUPABASE_ANON_KEY: String = ""

const SUBMIT_ENDPOINT: String = "/functions/v1/submit-run"
const RANKING_ENDPOINT: String = "/functions/v1/get-ranking"

const NICKNAME_MIN_LEN: int = 3
const NICKNAME_MAX_LEN: int = 16
const MIN_VALID_TIME_MS: int = 15000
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
	var sanitized := raw.strip_edges()
	if sanitized.is_empty():
		return {"valid": false, "sanitized": "", "error": "DIGITE UM APELIDO (3 A 16 CARACTERES)."}
	if sanitized.length() < NICKNAME_MIN_LEN:
		return {"valid": false, "sanitized": sanitized, "error": "APELIDO MUITO CURTO (MÍNIMO 3 CARACTERES)."}
	if sanitized.length() > NICKNAME_MAX_LEN:
		return {"valid": false, "sanitized": sanitized.substr(0, NICKNAME_MAX_LEN), "error": "APELIDO MUITO LONGO (MÁXIMO 16 CARACTERES)."}

	var rx := RegEx.new()
	rx.compile("^[A-Za-z0-9_]+$")
	if rx.search(sanitized) == null:
		return {"valid": false, "sanitized": sanitized, "error": "USE APENAS LETRAS, NÚMEROS E SUBLINHADO (_)."}

	return {"valid": true, "sanitized": sanitized, "error": ""}


static func validate_run_payload(run_data: Dictionary) -> Dictionary:
	var run_id := str(run_data.get("run_id", "")).strip_edges()
	var player_id := str(run_data.get("player_id", "")).strip_edges()
	if run_id.length() < 8 or player_id.length() < 8:
		return {"valid": false, "error": "IDENTIFICADORES DA JORNADA INVÁLIDOS."}

	var nick_check := validate_nickname(str(run_data.get("nickname", "")))
	if not nick_check["valid"]:
		return {"valid": false, "error": nick_check["error"]}

	var time_ms := int(run_data.get("completion_time_ms", 0))
	if time_ms < MIN_VALID_TIME_MS or time_ms > MAX_VALID_TIME_MS:
		return {"valid": false, "error": "TEMPO FORA DO INTERVALO PERMITIDO PARA RANKING."}

	var stages = run_data.get("completed_stages", [])
	if typeof(stages) != TYPE_ARRAY:
		return {"valid": false, "error": "JORNADA INCOMPLETA."}
	for req in ["stage_1", "stage_2", "stage_3"]:
		if req not in stages:
			return {"valid": false, "error": "CONCLUA AS 3 FASES PARA REGISTRAR NO RANKING."}

	return {"valid": true, "error": "", "nickname": nick_check["sanitized"]}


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
		call_deferred("_emit_fetch_error", "SERVIÇO DE RANKING ONLINE NÃO CONFIGURADO.")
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
	if not is_configured():
		call_deferred("_emit_submit_error", "SERVIÇO ONLINE INDISPONÍVEL. RESULTADO PRESERVADO LOCALMENTE.")
		return
	if _submit_busy:
		return

	_submit_busy = true
	_last_submitted_run_id = str(run_data["run_id"])
	var payload := {
		"run_id": _last_submitted_run_id,
		"player_id": str(run_data["player_id"]),
		"nickname": check["nickname"],
		"completion_time_ms": int(run_data["completion_time_ms"]),
		"completed_stages": run_data["completed_stages"],
		"game_version": str(run_data.get("game_version", GameProgress.GAME_VERSION)),
	}
	var body := JSON.stringify(payload)
	var url := api_base_url + SUBMIT_ENDPOINT
	var err := _submit_http.request(url, _build_headers(true), HTTPClient.METHOD_POST, body)
	if err != OK:
		_submit_busy = false
		call_deferred("_emit_submit_error", "SEM CONEXÃO COM O SERVIDOR. RESULTADO PRESERVADO LOCALMENTE.")


func _emit_fetch_error(msg: String) -> void:
	ranking_loaded.emit(false, [], {}, msg)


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

	var entries: Array = dict.get("entries", []) if typeof(dict.get("entries", [])) == TYPE_ARRAY else []
	var player_entry: Dictionary = dict.get("player_entry", {}) if typeof(dict.get("player_entry", {})) == TYPE_DICTIONARY else {}
	ranking_loaded.emit(true, entries, player_entry, "")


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
