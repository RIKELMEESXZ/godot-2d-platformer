class_name ExplorationManager
extends Node

static var current: ExplorationManager = null

signal secret_discovered(secret_id: String, secret_name: String)
signal relic_collected(relic_id: String, relic_name: String)
signal chest_opened(chest_id: String, tier: String)
signal quest_updated(quest_id: String, progress: int, goal: int)
signal quest_completed(quest_id: String, title: String)
signal npc_talked(npc_id: String, npc_name: String)
signal challenge_completed(challenge_id: String, challenge_name: String)
signal exploration_changed

const SAVE_PATH: String = "user://exploration_v1.json"
const SAVE_TMP_PATH: String = "user://exploration_v1.tmp"
const WEB_STORAGE_KEY: String = "android_cavern_exploration_v1"
const SAVE_VERSION: int = 1

const SFX_SECRET: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_secret.wav")
const SFX_CHEST: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_chest.wav")
const SFX_RELIC: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_relic.wav")
const SFX_QUEST: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_quest.wav")
const SFX_CHALLENGE: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_challenge.wav")

var discovered_secrets: Array[String] = []
var collected_relics: Array[String] = []
var opened_chests: Array[String] = []
var broken_barriers: Array[String] = []
var completed_challenges: Array[String] = []
var talked_npcs: Array[String] = []
var accepted_quests: Array[String] = []
var completed_quests: Array[String] = []
var claimed_quests: Array[String] = []
var quest_progress: Dictionary = {}

var total_coins_tracked: int = 0
var total_enemies_defeated: int = 0
var total_kyra_skills_used: int = 0
var kyra_mount_achieved: bool = false
var max_hero_evolution_tier: int = 0
var total_powerups_tracked: int = 0

var _toast_layer: CanvasLayer = null


static func ensure(tree: SceneTree) -> ExplorationManager:
	if current != null and is_instance_valid(current):
		return current
	if tree != null and tree.root != null:
		var found := tree.root.get_node_or_null("Exploration")
		if found is ExplorationManager:
			current = found
			return current
	var inst := ExplorationManager.new()
	inst.name = "Exploration"
	current = inst
	if tree != null and tree.root != null:
		tree.root.add_child(inst)
	return inst


func _ready() -> void:
	current = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_seed_default_quests()
	load_exploration()


func _seed_default_quests() -> void:
	for q: Dictionary in ExplorationCatalog.QUESTS:
		var qid: String = str(q["id"])
		if bool(q.get("auto_active", false)) and qid not in accepted_quests:
			accepted_quests.append(qid)
		if not quest_progress.has(qid):
			quest_progress[qid] = 0


func reset_exploration(persist: bool = true) -> void:
	discovered_secrets.clear()
	collected_relics.clear()
	opened_chests.clear()
	broken_barriers.clear()
	completed_challenges.clear()
	talked_npcs.clear()
	accepted_quests.clear()
	completed_quests.clear()
	claimed_quests.clear()
	quest_progress.clear()
	total_coins_tracked = 0
	total_enemies_defeated = 0
	total_kyra_skills_used = 0
	kyra_mount_achieved = false
	max_hero_evolution_tier = 0
	total_powerups_tracked = 0
	_seed_default_quests()
	if persist:
		save_exploration()
	exploration_changed.emit()


func is_secret_discovered(secret_id: String) -> bool:
	return not secret_id.is_empty() and secret_id in discovered_secrets


func is_relic_collected(relic_id: String) -> bool:
	return not relic_id.is_empty() and relic_id in collected_relics


func is_chest_opened(chest_id: String) -> bool:
	return not chest_id.is_empty() and chest_id in opened_chests


func is_barrier_broken(barrier_id: String) -> bool:
	return not barrier_id.is_empty() and barrier_id in broken_barriers


func is_challenge_completed(challenge_id: String) -> bool:
	return not challenge_id.is_empty() and challenge_id in completed_challenges


func is_npc_talked(npc_id: String) -> bool:
	return not npc_id.is_empty() and npc_id in talked_npcs


func is_quest_completed(quest_id: String) -> bool:
	return not quest_id.is_empty() and quest_id in completed_quests


func is_quest_claimed(quest_id: String) -> bool:
	return not quest_id.is_empty() and quest_id in claimed_quests


func claim_quest_reward(quest_id: String) -> Dictionary:
	if quest_id.is_empty() or quest_id not in completed_quests or quest_id in claimed_quests:
		return {"claimed": false, "coins": 0, "energy": 0.0, "extra_life": false}
	var q: Dictionary = ExplorationCatalog.get_quest(quest_id)
	if q.is_empty():
		return {"claimed": false, "coins": 0, "energy": 0.0, "extra_life": false}
	claimed_quests.append(quest_id)
	var c: int = int(q.get("reward_coins", 20))
	var en: float = float(q.get("reward_energy", 20.0))
	var ex: bool = bool(q.get("extra_life", false))
	_grant_reward(c, en, ex)
	_play_sfx(SFX_CHEST, -4.5)
	_show_toast("RECOMPENSA RESGATADA: +%d MOEDAS" % c, Color("#fbbf24"))
	save_exploration()
	exploration_changed.emit()
	return {"claimed": true, "coins": c, "energy": en, "extra_life": ex}


func get_quest_progress(quest_id: String) -> int:
	return int(quest_progress.get(quest_id, 0))


func accept_quest(quest_id: String) -> bool:
	var q: Dictionary = ExplorationCatalog.get_quest(quest_id)
	if q.is_empty():
		return false
	if quest_id not in accepted_quests:
		accepted_quests.append(quest_id)
		if not quest_progress.has(quest_id):
			quest_progress[quest_id] = 0
		save_exploration()
		_show_toast("MISSÃO ACEITA: %s" % str(q["title"]), Color("#38bdf8"))
		exploration_changed.emit()
		return true
	return false


func discover_secret(secret_id: String) -> bool:
	if secret_id.is_empty() or secret_id in discovered_secrets:
		return false
	var s: Dictionary = ExplorationCatalog.get_secret(secret_id)
	var s_name: String = str(s.get("name", secret_id.to_upper()))
	discovered_secrets.append(secret_id)
	var pm := GameProgress.current
	if pm != null:
		pm.record_secret_found(secret_id)
	_play_sfx(SFX_SECRET, -5.0)
	_show_toast("SEGREDO DESCOBERTO: %s" % s_name, Color("#38bdf8"))
	_grant_reward(8, 15.0, false)
	if ProgressionManager.current != null:
		ProgressionManager.current.award_xp("secret_" + secret_id, 25, 18, 8)
		if secret_id == "secret_w1_1":
			ProgressionManager.current.grant_equipment("eq_cavern_blade")
		elif secret_id == "secret_w2_1":
			ProgressionManager.current.grant_equipment("eq_lunar_amulet")
		elif secret_id == "secret_w3_1":
			ProgressionManager.current.grant_equipment("eq_core_blade")
		elif secret_id == "secret_w4_1":
			ProgressionManager.current.grant_equipment("eq_aqua_amulet")
	_recompute_all_quests()
	save_exploration()
	secret_discovered.emit(secret_id, s_name)
	exploration_changed.emit()
	return true


func record_barrier_broken(barrier_id: String) -> bool:
	if barrier_id.is_empty() or barrier_id in broken_barriers:
		return false
	broken_barriers.append(barrier_id)
	total_kyra_skills_used += 1
	_recompute_all_quests()
	save_exploration()
	exploration_changed.emit()
	return true


func collect_relic(relic_id: String) -> bool:
	if relic_id.is_empty() or relic_id in collected_relics:
		return false
	var r: Dictionary = ExplorationCatalog.get_relic(relic_id)
	if r.is_empty():
		return false
	collected_relics.append(relic_id)
	var r_name: String = str(r["name"])
	_grant_reward(int(r.get("reward_coins", 12)), float(r.get("reward_energy", 20.0)), false)
	if ProgressionManager.current != null:
		ProgressionManager.current.award_xp("relic_" + relic_id, 30, 22, 10)
		if relic_id == "relic_w1_seal":
			ProgressionManager.current.grant_equipment("eq_cavern_aegis")
	_play_sfx(SFX_RELIC, -4.5)
	_show_toast("RELÍQUIA: %s (%d/%d)" % [r_name, collected_relics.size(), ExplorationCatalog.RELICS.size()], Color("#fbbf24"))
	_recompute_all_quests()
	save_exploration()
	relic_collected.emit(relic_id, r_name)
	exploration_changed.emit()
	return true


func open_chest(chest_id: String, tier_override: String = "", kyra_near: bool = false) -> Dictionary:
	if chest_id.is_empty() or chest_id in opened_chests:
		return {"opened": false, "coins": 0, "energy": 0.0, "extra_life": false, "tier": tier_override}
	opened_chests.append(chest_id)
	var info: Dictionary = ExplorationCatalog.get_chest(chest_id)
	var tier: String = tier_override if not tier_override.is_empty() else str(info.get("tier", "COMMON"))
	var coins: int = int(info.get("coins", 10))
	var energy: float = float(info.get("energy", 15.0))
	var extra_life: bool = bool(info.get("extra_life", false))
	if tier == "SPIRITUAL" and kyra_near:
		energy += 20.0
	_grant_reward(coins, energy, extra_life)
	_play_sfx(SFX_CHEST, -4.5)
	var tier_pt: String = _tier_label(tier)
	var bonus_txt: String = "+1 VIDA!" if extra_life else ("+%d MOEDAS" % coins)
	_show_toast("BAÚ %s: %s" % [tier_pt, bonus_txt], _tier_color(tier))
	_recompute_all_quests()
	save_exploration()
	chest_opened.emit(chest_id, tier)
	exploration_changed.emit()
	return {"opened": true, "coins": coins, "energy": energy, "extra_life": extra_life, "tier": tier}


func record_npc_talk(npc_id: String) -> bool:
	var info: Dictionary = ExplorationCatalog.get_npc(npc_id)
	if info.is_empty():
		return false
	var first_time: bool = npc_id not in talked_npcs
	if first_time:
		talked_npcs.append(npc_id)
	var qid: String = str(info.get("quest_id", ""))
	if not qid.is_empty() and qid not in accepted_quests:
		accepted_quests.append(qid)
	_recompute_all_quests()
	save_exploration()
	npc_talked.emit(npc_id, str(info["name"]))
	exploration_changed.emit()
	return first_time


func complete_challenge(challenge_id: String) -> Dictionary:
	var ch: Dictionary = ExplorationCatalog.get_challenge(challenge_id)
	if ch.is_empty():
		return {"ok": false, "first_time": false}
	var first_time: bool = challenge_id not in completed_challenges
	if first_time:
		completed_challenges.append(challenge_id)
		_grant_reward(int(ch.get("reward_coins", 25)), float(ch.get("reward_energy", 35.0)), bool(ch.get("extra_life", false)))
		if ProgressionManager.current != null:
			ProgressionManager.current.award_xp("challenge_" + challenge_id, 45, 35, 15)
			if completed_challenges.size() >= 2:
				ProgressionManager.current.grant_equipment("eq_sanctuary_core")
		_play_sfx(SFX_CHALLENGE, -4.0)
		_show_toast("DESAFIO CONCLUÍDO: %s" % str(ch["name"]), Color("#3ddc84"))
		_recompute_all_quests()
		save_exploration()
		challenge_completed.emit(challenge_id, str(ch["name"]))
		exploration_changed.emit()
	return {
		"ok": true,
		"first_time": first_time,
		"coins": int(ch.get("reward_coins", 25)) if first_time else 0,
		"energy": float(ch.get("reward_energy", 35.0)) if first_time else 0.0,
		"extra_life": bool(ch.get("extra_life", false)) if first_time else false,
	}


func on_coin_collected(amount: int = 1) -> void:
	if amount <= 0:
		return
	total_coins_tracked += amount
	_recompute_all_quests()
	save_exploration()


func on_enemy_defeated(_enemy_kind: String = "") -> void:
	total_enemies_defeated += 1
	_recompute_all_quests()
	save_exploration()


func on_kyra_skill_used() -> void:
	total_kyra_skills_used += 1
	_recompute_all_quests()
	save_exploration()


func on_kyra_mount_or_evolve() -> void:
	kyra_mount_achieved = true
	_recompute_all_quests()
	save_exploration()


func on_hero_evolved(tier: int) -> void:
	if tier > max_hero_evolution_tier:
		max_hero_evolution_tier = tier
	_recompute_all_quests()
	save_exploration()


func on_powerup_collected(_powerup_id: String) -> void:
	total_powerups_tracked += 1
	_recompute_all_quests()
	save_exploration()


func _recompute_all_quests() -> void:
	_set_quest_value("q_first_expedition", discovered_secrets.size() + talked_npcs.size())
	_set_quest_value("q_secret_hunter", discovered_secrets.size())
	_set_quest_value("q_coin_vault", total_coins_tracked)
	_set_quest_value("q_cavern_warden", total_enemies_defeated)
	_set_quest_value("q_kyra_spirit", total_kyra_skills_used)
	_set_quest_value("q_kyra_rider", 1 if kyra_mount_achieved else 0)
	_set_quest_value("q_relic_collector", collected_relics.size())
	_set_quest_value("q_chest_raider", opened_chests.size())
	_set_quest_value("q_npc_chronicles", talked_npcs.size())
	_set_quest_value("q_challenge_champion", completed_challenges.size())
	_set_quest_value("q_hero_evolution", 1 if max_hero_evolution_tier >= 1 else 0)
	_set_quest_value("q_powerup_collector", total_powerups_tracked)


func _set_quest_value(quest_id: String, raw_val: int) -> void:
	var q: Dictionary = ExplorationCatalog.get_quest(quest_id)
	if q.is_empty():
		return
	var goal: int = int(q["goal"])
	var clamped: int = clampi(raw_val, 0, goal)
	var prev: int = int(quest_progress.get(quest_id, 0))
	quest_progress[quest_id] = clamped
	if clamped != prev:
		quest_updated.emit(quest_id, clamped, goal)
	if clamped >= goal and quest_id not in completed_quests:
		completed_quests.append(quest_id)
		_play_sfx(SFX_QUEST, -4.5)
		_show_toast("MISSÃO CONCLUÍDA: %s" % str(q["title"]), Color("#3ddc84"))
		quest_completed.emit(quest_id, str(q["title"]))


func _grant_reward(coins: int, energy: float, extra_life: bool) -> void:
	var pm := GameProgress.current
	if pm != null:
		if coins > 0:
			pm.coins += coins
			pm.total_coins_lifetime += coins
			if pm.coins >= GameProgress.COINS_PER_EXTRA_LIFE:
				pm.coins -= GameProgress.COINS_PER_EXTRA_LIFE
				if pm.lives < GameProgress.MAX_LIVES:
					pm.lives += 1
					pm.extra_life_earned.emit(pm.lives)
					pm.lives_changed.emit(pm.lives)
			pm.coins_changed.emit(pm.coins)
		if extra_life and pm.lives < GameProgress.MAX_LIVES:
			pm.lives = mini(GameProgress.MAX_LIVES, pm.lives + 1)
			pm.extra_life_earned.emit(pm.lives)
			pm.lives_changed.emit(pm.lives)
		if energy > 0.0:
			pm.kyra_energy = clampf(pm.kyra_energy + energy, 0.0, 100.0)
	if is_inside_tree() and energy > 0.0:
		var kpet := get_tree().get_first_node_in_group("kyra_pet")
		if is_instance_valid(kpet) and kpet.has_method("absorb_natural_energy"):
			kpet.absorb_natural_energy(energy)


func get_world_summary(world_id: String) -> Dictionary:
	var sec_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.SECRETS, world_id)
	var rel_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.RELICS, world_id)
	var chs_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.CHESTS, world_id)
	var chl_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.CHALLENGES, world_id)
	var npc_ids := ExplorationCatalog.get_world_ids_for(ExplorationCatalog.NPCS, world_id)

	var sec_done: int = _count_in(sec_ids, discovered_secrets)
	var rel_done: int = _count_in(rel_ids, collected_relics)
	var chs_done: int = _count_in(chs_ids, opened_chests)
	var chl_done: int = _count_in(chl_ids, completed_challenges)
	var npc_done: int = _count_in(npc_ids, talked_npcs)

	var total: int = sec_ids.size() + rel_ids.size() + chs_ids.size() + chl_ids.size() + npc_ids.size()
	var done: int = sec_done + rel_done + chs_done + chl_done + npc_done
	var pct: int = int(round((float(done) / maxf(1.0, float(total))) * 100.0))
	return {
		"world_id": world_id,
		"secrets": sec_done, "secrets_total": sec_ids.size(),
		"relics": rel_done, "relics_total": rel_ids.size(),
		"chests": chs_done, "chests_total": chs_ids.size(),
		"challenges": chl_done, "challenges_total": chl_ids.size(),
		"npcs": npc_done, "npcs_total": npc_ids.size(),
		"done": done, "total": total, "percent": pct,
	}


func get_overall_completion_percent() -> int:
	var done: int = 0
	var total: int = 0
	for wid: String in ExplorationCatalog.WORLD_IDS:
		var s: Dictionary = get_world_summary(wid)
		done += int(s["done"])
		total += int(s["total"])
	done += completed_quests.size()
	total += ExplorationCatalog.QUESTS.size()
	return int(round((float(done) / maxf(1.0, float(total))) * 100.0))


func _count_in(ids: Array[String], pool: Array[String]) -> int:
	var c: int = 0
	for id: String in ids:
		if id in pool:
			c += 1
	return c


func _tier_label(tier: String) -> String:
	match tier:
		"RARE":
			return "RARO"
		"SPIRITUAL":
			return "ESPIRITUAL"
		"LEGENDARY":
			return "LENDÁRIO"
		_:
			return "COMUM"


func _tier_color(tier: String) -> Color:
	match tier:
		"RARE":
			return Color("#38bdf8")
		"SPIRITUAL":
			return Color("#c084fc")
		"LEGENDARY":
			return Color("#fbbf24")
		_:
			return Color("#cbd5e1")


func _play_sfx(stream: AudioStreamWAV, vol_db: float = -5.0) -> void:
	if GameSettings.is_audio_muted() or stream == null or not is_inside_tree():
		return
	var host := get_tree().current_scene
	if host == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "SFX"
	p.volume_db = vol_db
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _show_toast(msg: String, border_col: Color) -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_toast_layer):
		_toast_layer.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "ExplorationToastLayer"
	layer.layer = 32
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_toast_layer = layer

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.16, 0.94)
	style.border_color = border_col
	style.set_border_width_all(1)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -296.0
	panel.offset_right = -10.0
	panel.offset_top = 32.0
	panel.offset_bottom = 52.0
	layer.add_child(panel)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", border_col.lightened(0.25))
	lbl.add_theme_font_size_override("font_size", 10)
	panel.add_child(lbl)

	panel.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.18)
	tw.tween_interval(2.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.30)
	tw.tween_callback(layer.queue_free)


func clear_toast() -> void:
	if is_instance_valid(_toast_layer):
		_toast_layer.queue_free()
		_toast_layer = null


func _serialize() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"discovered_secrets": discovered_secrets,
		"collected_relics": collected_relics,
		"opened_chests": opened_chests,
		"broken_barriers": broken_barriers,
		"completed_challenges": completed_challenges,
		"talked_npcs": talked_npcs,
		"accepted_quests": accepted_quests,
		"completed_quests": completed_quests,
		"claimed_quests": claimed_quests,
		"quest_progress": quest_progress,
		"total_coins_tracked": total_coins_tracked,
		"total_enemies_defeated": total_enemies_defeated,
		"total_kyra_skills_used": total_kyra_skills_used,
		"kyra_mount_achieved": kyra_mount_achieved,
		"max_hero_evolution_tier": max_hero_evolution_tier,
		"total_powerups_tracked": total_powerups_tracked,
	}


func save_exploration() -> bool:
	var json_str := JSON.stringify(_serialize())
	if OS.has_feature("web"):
		var escaped := json_str.replace("\\", "\\\\").replace("'", "\\'")
		JavaScriptBridge.eval("try { window.localStorage.setItem('%s', '%s'); } catch(e) {}" % [WEB_STORAGE_KEY, escaped])
		return true
	var f := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(json_str)
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(SAVE_TMP_PATH)
	var abs_dst := ProjectSettings.globalize_path(SAVE_PATH)
	DirAccess.rename_absolute(abs_tmp, abs_dst)
	return true


func load_exploration() -> bool:
	var raw: String = ""
	if OS.has_feature("web"):
		var val: Variant = JavaScriptBridge.eval("try { window.localStorage.getItem('%s') || ''; } catch(e) { '' }" % WEB_STORAGE_KEY)
		raw = str(val) if val != null else ""
	else:
		if not FileAccess.file_exists(SAVE_PATH):
			return false
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f == null:
			return false
		raw = f.get_as_text()
		f.close()
	if raw.is_empty():
		return false
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed
	discovered_secrets = _to_str_array(d.get("discovered_secrets", []))
	collected_relics = _to_str_array(d.get("collected_relics", []))
	opened_chests = _to_str_array(d.get("opened_chests", []))
	broken_barriers = _to_str_array(d.get("broken_barriers", []))
	completed_challenges = _to_str_array(d.get("completed_challenges", []))
	talked_npcs = _to_str_array(d.get("talked_npcs", []))
	accepted_quests = _to_str_array(d.get("accepted_quests", []))
	completed_quests = _to_str_array(d.get("completed_quests", []))
	claimed_quests = _to_str_array(d.get("claimed_quests", []))
	quest_progress = {}
	var raw_qp: Variant = d.get("quest_progress", {})
	if raw_qp is Dictionary:
		for k: Variant in (raw_qp as Dictionary).keys():
			quest_progress[str(k)] = int((raw_qp as Dictionary)[k])
	total_coins_tracked = int(d.get("total_coins_tracked", 0))
	total_enemies_defeated = int(d.get("total_enemies_defeated", 0))
	total_kyra_skills_used = int(d.get("total_kyra_skills_used", 0))
	kyra_mount_achieved = bool(d.get("kyra_mount_achieved", false))
	max_hero_evolution_tier = int(d.get("max_hero_evolution_tier", 0))
	total_powerups_tracked = int(d.get("total_powerups_tracked", 0))
	_seed_default_quests()
	return true


func _to_str_array(val: Variant) -> Array[String]:
	var out: Array[String] = []
	if val is Array:
		for item: Variant in (val as Array):
			var s := str(item)
			if not s.is_empty() and s not in out:
				out.append(s)
	return out
