class_name ExplorationManager
extends Node

static var current: ExplorationManager = null

signal exploration_changed
signal quest_completed(quest_id: String, title: String)
signal secret_discovered(secret_id: String, secret_name: String)
signal relic_collected(relic_id: String, relic_name: String)

const SAVE_PATH: String = "user://exploration_v1.json"
const WEB_KEY: String = "android_cavern_exploration_v1"

const SFX_SECRET: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_secret.wav")
const SFX_RELIC: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_relic.wav")
const SFX_QUEST: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_quest.wav")
const SFX_DIALOG: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_dialog.wav")
const SFX_CHALLENGE: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_challenge.wav")

var discovered_secrets: Array[String] = []
var collected_relics: Array[String] = []
var talked_npcs: Array[String] = []
var completed_challenges: Array[String] = []
var completed_quests: Array[String] = []
var claimed_quests: Array[String] = []
var defeated_bosses: Array[String] = []

# Campos legados preservados apenas para retrocompatibilidade sem afetar contadores ativos
var legacy_opened_chests: Array[String] = []
var legacy_broken_barriers: Array[String] = []

var coins_collected_exp: int = 0
var enemies_defeated_exp: int = 0
var hero_growth_count: int = 0

# Retorno seguro para portais de desafio originados em fases da campanha
var pending_challenge_return_scene: String = ""
var pending_challenge_return_pos: Vector2 = Vector2.INF

var _toast_layer: CanvasLayer = null


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


static func ensure(tree: SceneTree = null) -> ExplorationManager:
	if is_instance_valid(current):
		return current
	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("ExplorationState") as ExplorationManager
		if existing == null:
			existing = tree.root.get_node_or_null("ExplorationManager") as ExplorationManager
		if existing != null:
			current = existing
			return current
		var created := ExplorationManager.new()
		created.name = "ExplorationState"
		tree.root.add_child(created)
		current = created
		return created
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_state()
	_evaluate_all_quests(false)


func set_challenge_return_anchor(scene_path: String, pos: Vector2) -> void:
	pending_challenge_return_scene = scene_path
	pending_challenge_return_pos = pos


func clear_challenge_return_anchor() -> void:
	pending_challenge_return_scene = ""
	pending_challenge_return_pos = Vector2.INF


func consume_challenge_return_pos(scene_path: String) -> Vector2:
	if not pending_challenge_return_scene.is_empty() and pending_challenge_return_scene == scene_path and pending_challenge_return_pos != Vector2.INF:
		var pos := pending_challenge_return_pos
		clear_challenge_return_anchor()
		return pos
	return Vector2.INF


func reset_in_memory() -> void:
	discovered_secrets.clear()
	collected_relics.clear()
	talked_npcs.clear()
	completed_challenges.clear()
	completed_quests.clear()
	claimed_quests.clear()
	defeated_bosses.clear()
	legacy_opened_chests.clear()
	legacy_broken_barriers.clear()
	coins_collected_exp = 0
	enemies_defeated_exp = 0
	hero_growth_count = 0
	clear_challenge_return_anchor()


func clear_save_file(custom_path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(custom_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(custom_path))
	if OS.has_feature("web") and custom_path == SAVE_PATH:
		JavaScriptBridge.eval("try { window.localStorage.removeItem('%s'); } catch (e) {}" % WEB_KEY)


func is_secret_discovered(secret_id: String) -> bool:
	return secret_id in discovered_secrets


func is_relic_collected(relic_id: String) -> bool:
	return relic_id in collected_relics


func is_npc_talked(npc_id: String) -> bool:
	return npc_id in talked_npcs


func is_challenge_completed(challenge_id: String) -> bool:
	var norm := "challenge_aquatic_dive" if challenge_id == "challenge_aquatic_kyra" else challenge_id
	return norm in completed_challenges or challenge_id in completed_challenges


func is_quest_completed(quest_id: String) -> bool:
	return quest_id in completed_quests


func is_quest_claimed(quest_id: String) -> bool:
	return quest_id in claimed_quests


# Contadores estritamente calculados sobre o catalogo ATIVO (nunca inflam com itens retirados)
func get_active_secret_count() -> int:
	var c := 0
	for s: Dictionary in ExplorationCatalog.SECRETS:
		if str(s["id"]) in discovered_secrets:
			c += 1
	return c


func get_active_relic_count() -> int:
	var c := 0
	for r: Dictionary in ExplorationCatalog.RELICS:
		if str(r["id"]) in collected_relics:
			c += 1
	return c


func get_active_npc_count() -> int:
	var c := 0
	for n: Dictionary in ExplorationCatalog.NPCS:
		if str(n["id"]) in talked_npcs:
			c += 1
	return c


func get_active_challenge_count() -> int:
	var c := 0
	for ch: Dictionary in ExplorationCatalog.CHALLENGES:
		if is_challenge_completed(str(ch["id"])):
			c += 1
	return c


func get_active_completed_quest_count() -> int:
	var c := 0
	for q: Dictionary in ExplorationCatalog.QUESTS:
		if str(q["id"]) in completed_quests:
			c += 1
	return c


func discover_secret(secret_id: String, show_feedback: bool = true) -> bool:
	var info := ExplorationCatalog.get_secret(secret_id)
	if info.is_empty() or secret_id in discovered_secrets:
		return false
	discovered_secrets.append(secret_id)
	var pm := GameProgress.ensure(get_tree())
	if pm != null:
		pm.record_secret_found(secret_id)
	if show_feedback:
		_play_sfx(SFX_SECRET, -5.0)
		_show_toast("SEGREDO DESCOBERTO: %s" % str(info["name"]), Color("#38bdf8"))
	secret_discovered.emit(secret_id, str(info["name"]))
	_evaluate_all_quests(show_feedback)
	save_state()
	exploration_changed.emit()
	return true


func collect_relic(relic_id: String, show_feedback: bool = true) -> bool:
	var info := ExplorationCatalog.get_relic(relic_id)
	if info.is_empty() or relic_id in collected_relics:
		return false
	collected_relics.append(relic_id)
	_grant_reward(int(info.get("reward_coins", 10)), false, "relic_" + relic_id)
	if show_feedback:
		_play_sfx(SFX_RELIC, -4.0)
		_show_toast("RELÍQUIA: %s (+%d MOEDAS)" % [str(info["name"]), int(info.get("reward_coins", 10))], Color("#fbbf24"))
	relic_collected.emit(relic_id, str(info["name"]))
	_evaluate_all_quests(show_feedback)
	save_state()
	exploration_changed.emit()
	return true


func record_npc_talk(npc_id: String, show_feedback: bool = true) -> bool:
	var info := ExplorationCatalog.get_npc(npc_id)
	if info.is_empty():
		return false
	var is_new := npc_id not in talked_npcs
	if is_new:
		talked_npcs.append(npc_id)
	if show_feedback:
		_play_sfx(SFX_DIALOG, -7.0)
	_evaluate_all_quests(show_feedback)
	save_state()
	exploration_changed.emit()
	return is_new


func complete_challenge(challenge_id: String, show_feedback: bool = true) -> Dictionary:
	var norm_id := "challenge_aquatic_dive" if challenge_id == "challenge_aquatic_kyra" else challenge_id
	var info := ExplorationCatalog.get_challenge(norm_id)
	if info.is_empty():
		return {"completed": false, "first_time": false}
	var first_time := not is_challenge_completed(norm_id)
	var coins_amt := int(info.get("reward_coins", 25))
	var extra_life := bool(info.get("extra_life", false))
	if first_time:
		completed_challenges.append(norm_id)
		_grant_reward(coins_amt, extra_life, "challenge_" + norm_id)
		if show_feedback:
			_play_sfx(SFX_CHALLENGE, -4.0)
			_show_toast("DESAFIO CONCLUÍDO: %s" % str(info["name"]), Color("#3ddc84"))
		_evaluate_all_quests(show_feedback)
		save_state()
		exploration_changed.emit()
	return {
		"completed": true,
		"first_time": first_time,
		"coins": coins_amt if first_time else 0,
		"extra_life": extra_life if first_time else false,
	}


func on_coins_gained(amount: int) -> void:
	if amount <= 0:
		return
	coins_collected_exp += amount
	_evaluate_all_quests(true)
	save_state()


func on_enemy_defeated() -> void:
	enemies_defeated_exp += 1
	_evaluate_all_quests(true)
	save_state()


func on_boss_defeated(boss_key: String) -> void:
	if not boss_key.is_empty() and boss_key not in defeated_bosses:
		defeated_bosses.append(boss_key)
	_evaluate_all_quests(true)
	save_state()
	exploration_changed.emit()


func on_hero_grown() -> void:
	hero_growth_count += 1
	_evaluate_all_quests(true)
	save_state()


func get_quest_progress(quest_id: String) -> int:
	var pm := GameProgress.ensure(get_tree())
	match quest_id:
		"q_first_expedition":
			return mini(1, get_active_secret_count() + get_active_npc_count())
		"q_secret_hunter":
			return get_active_secret_count()
		"q_coin_vault":
			var lifetime := pm.total_coins_lifetime if pm != null else 0
			return maxi(coins_collected_exp, lifetime)
		"q_crystal_seeker":
			return pm.get_total_collected_crystals() if pm != null else 0
		"q_cavern_warden":
			return enemies_defeated_exp
		"q_relic_collector":
			return get_active_relic_count()
		"q_npc_chronicles":
			return get_active_npc_count()
		"q_challenge_champion":
			return get_active_challenge_count()
		"q_boss_slayer":
			return _count_defeated_bosses(pm)
		"q_hero_growth":
			var grown_flag := 1 if (pm != null and pm.is_player_grown) else 0
			return maxi(hero_growth_count, grown_flag)
		_:
			return 0


func _count_defeated_bosses(pm: GameProgress) -> int:
	var set_ids: Array[String] = []
	for b: String in defeated_bosses:
		if b not in set_ids:
			set_ids.append(b)
	if pm != null:
		if pm.is_achievement_unlocked("sanctuary_victor") and "world_1_boss" not in set_ids:
			set_ids.append("world_1_boss")
		for bk: String in ["world_2_boss", "world_3_boss", "world_4_boss"]:
			if pm.is_world_stage_completed(bk) and bk not in set_ids:
				set_ids.append(bk)
	return set_ids.size()


func _evaluate_all_quests(show_feedback: bool = true) -> void:
	var changed := false
	for q: Dictionary in ExplorationCatalog.QUESTS:
		var qid := str(q["id"])
		if qid in completed_quests:
			continue
		var goal := int(q.get("goal", 1))
		if get_quest_progress(qid) >= goal:
			completed_quests.append(qid)
			changed = true
			if show_feedback:
				_play_sfx(SFX_QUEST, -4.0)
				_show_toast("MISSÃO CONCLUÍDA: %s" % str(q["title"]), Color("#3ddc84"))
			quest_completed.emit(qid, str(q["title"]))
	if changed:
		exploration_changed.emit()


func claim_quest_reward(quest_id: String, show_feedback: bool = true) -> Dictionary:
	var q := ExplorationCatalog.get_quest(quest_id)
	if q.is_empty():
		return {"claimed": false}
	if quest_id not in completed_quests or quest_id in claimed_quests:
		return {"claimed": false}
	claimed_quests.append(quest_id)
	var coins_amt := int(q.get("reward_coins", 15))
	var extra_life := bool(q.get("extra_life", false))
	_grant_reward(coins_amt, extra_life, "quest_" + quest_id)
	if show_feedback:
		_play_sfx(SFX_QUEST, -3.5)
		_show_toast("RECOMPENSA: +%d MOEDAS" % coins_amt, Color("#fbbf24"))
	save_state()
	exploration_changed.emit()
	return {"claimed": true, "coins": coins_amt, "extra_life": extra_life}


func _grant_reward(coins_amt: int, extra_life: bool, source_id: String) -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm != null:
		if coins_amt > 0:
			pm.collect_coin(source_id, coins_amt, null)
		if extra_life and not pm.is_practice_mode():
			if pm.lives < GameProgress.MAX_LIVES:
				pm.lives = clampi(pm.lives + 1, 1, GameProgress.MAX_LIVES)
				pm.lives_changed.emit(pm.lives)
				pm.extra_life_earned.emit(pm.lives)
				pm.save_progress()


func get_world_summary(world_id: String) -> Dictionary:
	var pm := GameProgress.ensure(get_tree())
	var w_info := WorldRegistry.get_world(world_id)
	var sec_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.SECRETS, world_id)
	var rel_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.RELICS, world_id)
	var npc_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.NPCS, world_id)
	var ch_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.CHALLENGES, world_id)

	var sec_done := 0
	for s: String in sec_ids:
		if s in discovered_secrets:
			sec_done += 1
	var rel_done := 0
	for r: String in rel_ids:
		if r in collected_relics:
			rel_done += 1
	var npc_done := 0
	for n: String in npc_ids:
		if n in talked_npcs:
			npc_done += 1
	var ch_done := 0
	for ch: String in ch_ids:
		if is_challenge_completed(ch):
			ch_done += 1

	var stages_arr: Array = w_info.get("stages", [])
	var stages_done := 0
	for st: Dictionary in stages_arr:
		var sk := str(st.get("key", ""))
		if pm != null and (sk in pm.completed_stages or pm.is_world_stage_completed(sk)):
			stages_done += 1

	var boss_done := false
	if pm != null:
		if world_id == "world_1":
			boss_done = pm.is_achievement_unlocked("sanctuary_victor") or "world_1_boss" in defeated_bosses
		else:
			var a_key := str(w_info.get("arena", {}).get("key", ""))
			boss_done = (not a_key.is_empty() and pm.is_world_stage_completed(a_key)) or (a_key in defeated_bosses)

	var unlocked := pm == null or pm.is_world_unlocked(world_id)
	var total := sec_ids.size() + rel_ids.size() + npc_ids.size() + ch_ids.size() + stages_arr.size() + 1
	var done := sec_done + rel_done + npc_done + ch_done + stages_done + (1 if boss_done else 0)
	var pct := int(round(100.0 * float(done) / float(maxi(1, total))))
	return {
		"world_id": world_id,
		"unlocked": unlocked,
		"stages": stages_done,
		"stages_total": stages_arr.size(),
		"boss_done": boss_done,
		"secrets": sec_done,
		"secrets_total": sec_ids.size(),
		"relics": rel_done,
		"relics_total": rel_ids.size(),
		"npcs": npc_done,
		"npcs_total": npc_ids.size(),
		"challenges": ch_done,
		"challenges_total": ch_ids.size(),
		"percent": clampi(pct, 0, 100),
	}


func get_overall_completion_percent() -> int:
	var sum_pct := 0
	for wid: String in ExplorationCatalog.WORLD_IDS:
		sum_pct += int(get_world_summary(wid)["percent"])
	return int(round(float(sum_pct) / float(maxi(1, ExplorationCatalog.WORLD_IDS.size()))))


func clear_toast() -> void:
	if is_instance_valid(_toast_layer):
		_toast_layer.queue_free()
		_toast_layer = null


func _play_sfx(stream: AudioStreamWAV, vol_db: float = -5.0) -> void:
	if stream == null or not is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = vol_db
	p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)


func _show_toast(msg: String, border_col: Color) -> void:
	if not is_inside_tree():
		return
	clear_toast()
	var layer := CanvasLayer.new()
	layer.name = "ExplorationToastLayer"
	layer.layer = 32
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_toast_layer = layer

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.09, 0.16, 0.94)
	style.border_color = border_col
	style.set_border_width_all(1)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -158.0
	panel.offset_right = 158.0
	panel.offset_top = 74.0
	panel.offset_bottom = 94.0
	layer.add_child(panel)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", Color("#f8fafc"))
	lbl.add_theme_font_size_override("font_size", 9)
	panel.add_child(lbl)

	panel.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.18)
	tw.tween_interval(2.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.30)
	tw.tween_callback(layer.queue_free)


func build_save_dict() -> Dictionary:
	return {
		"version": 2,
		"discovered_secrets": discovered_secrets.duplicate(),
		"collected_relics": collected_relics.duplicate(),
		"talked_npcs": talked_npcs.duplicate(),
		"completed_challenges": completed_challenges.duplicate(),
		"completed_quests": completed_quests.duplicate(),
		"claimed_quests": claimed_quests.duplicate(),
		"defeated_bosses": defeated_bosses.duplicate(),
		"opened_chests": legacy_opened_chests.duplicate(),
		"broken_barriers": legacy_broken_barriers.duplicate(),
		"coins_collected_exp": coins_collected_exp,
		"enemies_defeated_exp": enemies_defeated_exp,
		"hero_growth_count": hero_growth_count,
	}


func save_state(custom_path: String = SAVE_PATH) -> bool:
	var json_text := JSON.stringify(build_save_dict())
	if json_text.is_empty():
		return false
	var f := FileAccess.open(custom_path, FileAccess.WRITE)
	if f != null:
		f.store_string(json_text)
		f.flush()
		f.close()
	elif not OS.has_feature("web"):
		return false
	if OS.has_feature("web") and custom_path == SAVE_PATH:
		var safe := JSON.stringify(json_text)
		JavaScriptBridge.eval("try { window.localStorage.setItem('%s', %s); } catch (e) {}" % [WEB_KEY, safe])
	return true


func load_state(custom_path: String = SAVE_PATH) -> bool:
	var raw := ""
	if FileAccess.file_exists(custom_path):
		var f := FileAccess.open(custom_path, FileAccess.READ)
		if f != null:
			raw = f.get_as_text()
			f.close()
	if raw.is_empty() and OS.has_feature("web") and custom_path == SAVE_PATH:
		var res: Variant = JavaScriptBridge.eval("(() => { try { return window.localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % WEB_KEY)
		raw = str(res) if res != null else ""
	if raw.is_empty():
		return false
	var json := JSON.new()
	if json.parse(raw) != OK or typeof(json.data) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = json.data
	discovered_secrets = _to_str_array(d.get("discovered_secrets", []))
	collected_relics = _to_str_array(d.get("collected_relics", []))
	talked_npcs = _to_str_array(d.get("talked_npcs", []))
	completed_challenges = _to_str_array(d.get("completed_challenges", []))
	completed_quests = _to_str_array(d.get("completed_quests", []))
	claimed_quests = _to_str_array(d.get("claimed_quests", []))
	defeated_bosses = _to_str_array(d.get("defeated_bosses", []))
	legacy_opened_chests = _to_str_array(d.get("opened_chests", []))
	legacy_broken_barriers = _to_str_array(d.get("broken_barriers", []))
	coins_collected_exp = maxi(0, int(d.get("coins_collected_exp", 0)))
	enemies_defeated_exp = maxi(0, int(d.get("enemies_defeated_exp", 0)))
	hero_growth_count = maxi(0, int(d.get("hero_growth_count", 0)))
	return true


static func _to_str_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(raw) == TYPE_ARRAY:
		for v: Variant in (raw as Array):
			var s := str(v).strip_edges()
			if not s.is_empty() and s not in out:
				out.append(s)
	return out
