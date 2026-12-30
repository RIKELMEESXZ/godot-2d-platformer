class_name PowerupManager
extends Node

static var current: PowerupManager = null

signal hero_form_changed(new_tier: int, form_name: String)
signal powerup_activated(powerup_id: String, duration: float)
signal powerup_expired(powerup_id: String)
signal coin_combo_updated(streak: int)

const SFX_PICKUP: AudioStreamWAV = preload("res://pastas/audio/sfx_powerup_pickup.wav")
const SFX_EVOLVE: AudioStreamWAV = preload("res://pastas/audio/sfx_hero_evolve.wav")
const SFX_COMBO: AudioStreamWAV = preload("res://pastas/audio/sfx_combo_chime.wav")

const COMBO_WINDOW_SEC: float = 2.4

var hero_form_tier: int = PowerupCatalog.HERO_FORM_NORMAL
var hero_evo_coins: int = 0
var bonus_75_granted: bool = false

# Buffs ativos temporarios: { powerup_id: remaining_seconds } (maximo 2 simultaneos)
var active_buffs: Dictionary = {}
var shield_crystal_charges: int = 0

# Sequencia de coleta consecutiva de moedas
var coin_combo_count: int = 0
var _coin_combo_timer: float = 0.0

var total_powerups_collected: int = 0
var total_blocks_broken: int = 0
var max_hero_form_reached: int = 0

var _toast_layer: CanvasLayer = null


static func ensure(tree: SceneTree) -> PowerupManager:
	if current != null and is_instance_valid(current):
		return current
	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("Powerups")
		if existing is PowerupManager:
			current = existing
			return current
	var inst := PowerupManager.new()
	inst.name = "Powerups"
	current = inst
	if tree != null and tree.root != null:
		tree.root.add_child(inst)
	return inst


func _ready() -> void:
	current = self
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if _coin_combo_timer > 0.0:
		_coin_combo_timer = maxf(0.0, _coin_combo_timer - delta)
		if _coin_combo_timer <= 0.0 and coin_combo_count > 0:
			coin_combo_count = 0
			coin_combo_updated.emit(0)

	if active_buffs.is_empty():
		return
	var expired_keys: Array[String] = []
	for pid_var: Variant in active_buffs.keys():
		var pid: String = str(pid_var)
		var rem: float = float(active_buffs[pid]) - delta
		if rem <= 0.0:
			expired_keys.append(pid)
		else:
			active_buffs[pid] = rem
	for pid: String in expired_keys:
		active_buffs.erase(pid)
		if pid == "SHIELD_CRYSTAL":
			shield_crystal_charges = 0
		powerup_expired.emit(pid)


func reset_for_new_journey() -> void:
	hero_form_tier = PowerupCatalog.HERO_FORM_NORMAL
	hero_evo_coins = 0
	bonus_75_granted = false
	clear_temporary_powerups()
	coin_combo_count = 0
	_coin_combo_timer = 0.0
	hero_form_changed.emit(hero_form_tier, PowerupCatalog.get_form_name(hero_form_tier))


func clear_temporary_powerups() -> void:
	var prev_keys: Array = active_buffs.keys()
	active_buffs.clear()
	shield_crystal_charges = 0
	for k: Variant in prev_keys:
		powerup_expired.emit(str(k))


func on_player_died() -> void:
	# Ao perder vida, limpa buffs temporarios; a evolucao fisica ja e tratada por absorcao de impacto antes da morte
	clear_temporary_powerups()
	coin_combo_count = 0
	_coin_combo_timer = 0.0


func on_coin_collected(amount: int, collector: Node = null) -> void:
	if amount <= 0:
		return
	hero_evo_coins += amount
	_coin_combo_timer = COMBO_WINDOW_SEC
	coin_combo_count += 1
	coin_combo_updated.emit(coin_combo_count)

	# Recompensa por sequencia de 5 moedas consecutivas (energia espiritual + feedback sem alterar contagem de moedas)
	if coin_combo_count > 0 and coin_combo_count % 5 == 0:
		_boost_kyra_energy(8.0)
		_play_sfx(SFX_COMBO, -6.5)
		_show_toast("SEQUÊNCIA %dX! +8 ENERGIA KYRA" % coin_combo_count, Color("#fbbf24"))

	# Marcos de evolucao fisica do protagonista (25 -> AMPLIADA, 50 -> ESPIRITUAL, 75 -> BONUS)
	# Nota: 15 moedas continua sendo exclusivamente o marco da Kyra (Etapa 18 preservada!)
	var target_tier: int = hero_form_tier
	if hero_evo_coins >= PowerupCatalog.COINS_FOR_SPIRITUAL and hero_form_tier < PowerupCatalog.HERO_FORM_SPIRITUAL:
		target_tier = PowerupCatalog.HERO_FORM_SPIRITUAL
	elif hero_evo_coins >= PowerupCatalog.COINS_FOR_AMPLIFIED and hero_form_tier < PowerupCatalog.HERO_FORM_AMPLIFIED:
		target_tier = PowerupCatalog.HERO_FORM_AMPLIFIED

	if target_tier != hero_form_tier:
		set_hero_form(target_tier, collector, true)

	if not bonus_75_granted and hero_evo_coins >= PowerupCatalog.COINS_FOR_EXPEDITION_BONUS:
		bonus_75_granted = true
		_boost_kyra_energy(35.0)
		activate_powerup("SHIELD_CRYSTAL", collector)
		_show_toast("MARCO 75 MOEDAS! PROTEÇÃO + ENERGIA KYRA", Color("#fbbf24"))


func set_hero_form(new_tier: int, target_player: Node = null, announce: bool = true) -> void:
	var clamped: int = clampi(new_tier, PowerupCatalog.HERO_FORM_NORMAL, PowerupCatalog.HERO_FORM_SPIRITUAL)
	if clamped == hero_form_tier:
		return
	var upgraded: bool = clamped > hero_form_tier
	hero_form_tier = clamped
	if clamped > max_hero_form_reached:
		max_hero_form_reached = clamped

	var p: Node = target_player
	if not is_instance_valid(p) and is_inside_tree():
		p = get_tree().get_first_node_in_group("player")
	if is_instance_valid(p) and p.has_method("apply_hero_evolution_form"):
		p.apply_hero_evolution_form(hero_form_tier, upgraded)

	if upgraded and announce:
		_play_sfx(SFX_EVOLVE, -4.0)
		var fname: String = PowerupCatalog.get_form_name(hero_form_tier)
		_show_toast("EVOLUÇÃO: FORMA %s!" % fname, PowerupCatalog.get_form_color(hero_form_tier))
		if is_instance_valid(p) and p is Node2D:
			CombatVFX.spawn_portal_burst(p, (p as Node2D).global_position, PowerupCatalog.get_form_color(hero_form_tier))
		if ExplorationManager.current != null:
			ExplorationManager.current.on_hero_evolved(hero_form_tier)

	hero_form_changed.emit(hero_form_tier, PowerupCatalog.get_form_name(hero_form_tier))


func try_absorb_hit_with_protection(player: Node) -> String:
	# 1. Cristal de Protecao absorve primeiro (preserva evolucao e vida!)
	if has_powerup("SHIELD_CRYSTAL") and shield_crystal_charges > 0:
		shield_crystal_charges = 0
		active_buffs.erase("SHIELD_CRYSTAL")
		powerup_expired.emit("SHIELD_CRYSTAL")
		if is_instance_valid(player) and player is Node2D:
			CombatVFX.spawn_portal_burst(player, (player as Node2D).global_position, Color("#38bdf8"))
		_show_toast("CRISTAL DE PROTEÇÃO ABSORVEU O IMPACTO!", Color("#38bdf8"))
		return "SHIELD_CRYSTAL"

	# 2. Evolucao fisica do protagonista absorve 1 impacto regredindo 1 estagio (ESPIRITUAL -> AMPLIADA -> NORMAL)
	if hero_form_tier > PowerupCatalog.HERO_FORM_NORMAL:
		var prev_tier: int = hero_form_tier
		set_hero_form(hero_form_tier - 1, player, false)
		if is_instance_valid(player) and player is Node2D:
			CombatVFX.spawn_defeat_burst(player, (player as Node2D).global_position, PowerupCatalog.get_form_color(prev_tier))
		_show_toast("FORMA %s ABSORVEU O GOLPE!" % PowerupCatalog.get_form_name(prev_tier), Color("#fb923c"))
		return "HERO_EVOLUTION"

	return ""


func activate_powerup(powerup_id: String, collector: Node = null) -> bool:
	var info: Dictionary = PowerupCatalog.get_powerup(powerup_id)
	if info.is_empty():
		return false

	total_powerups_collected += 1
	var dur: float = float(info.get("duration", 0.0))
	var col: Color = info.get("color", Color("#38bdf8"))

	if powerup_id == "ENERGY_CORE":
		_boost_kyra_energy(40.0)
		var p := collector if is_instance_valid(collector) else (get_tree().get_first_node_in_group("player") if is_inside_tree() else null)
		if is_instance_valid(p) and "_dash_cooldown_timer" in p:
			p._dash_cooldown_timer = 0.0
	else:
		# Limitar a MAX_ACTIVE_TIMED_BUFFS (2) para preservar balanceamento; re-coletar renova o tempo
		if not active_buffs.has(powerup_id) and active_buffs.size() >= PowerupCatalog.MAX_ACTIVE_TIMED_BUFFS:
			var oldest_key: String = ""
			var min_rem: float = 999999.0
			for k_var: Variant in active_buffs.keys():
				var k_str: String = str(k_var)
				if float(active_buffs[k_str]) < min_rem:
					min_rem = float(active_buffs[k_str])
					oldest_key = k_str
			if not oldest_key.is_empty():
				active_buffs.erase(oldest_key)
				if oldest_key == "SHIELD_CRYSTAL":
					shield_crystal_charges = 0
				powerup_expired.emit(oldest_key)

		active_buffs[powerup_id] = dur
		if powerup_id == "SHIELD_CRYSTAL":
			shield_crystal_charges = 1
			var p2 := collector if is_instance_valid(collector) else (get_tree().get_first_node_in_group("player") if is_inside_tree() else null)
			if is_instance_valid(p2) and "_shield_energy" in p2:
				p2._shield_energy = 1.60
		elif powerup_id == "KYRA_ESSENCE":
			_boost_kyra_energy(30.0)
			if is_inside_tree():
				var kpet := get_tree().get_first_node_in_group("kyra_pet")
				if is_instance_valid(kpet) and "abilities" in kpet and kpet.abilities != null:
					kpet.abilities.bijuu_cd *= 0.5
					kpet.abilities.super_cd *= 0.5
					kpet.abilities.shockwave_cd *= 0.5

	_play_sfx(SFX_PICKUP, -4.5)
	_show_toast("POWER-UP: %s" % str(info["name"]), col)
	if ExplorationManager.current != null:
		ExplorationManager.current.on_powerup_collected(powerup_id)
	powerup_activated.emit(powerup_id, dur)
	return true


func has_powerup(powerup_id: String) -> bool:
	return active_buffs.has(powerup_id) and float(active_buffs[powerup_id]) > 0.0


func get_powerup_remaining(powerup_id: String) -> float:
	return maxf(0.0, float(active_buffs.get(powerup_id, 0.0)))


func get_speed_multiplier() -> float:
	var m: float = 1.0
	if hero_form_tier == PowerupCatalog.HERO_FORM_AMPLIFIED:
		m *= 1.06
	elif hero_form_tier == PowerupCatalog.HERO_FORM_SPIRITUAL:
		m *= 1.10
	if has_powerup("SPEED_ESSENCE"):
		m *= 1.24
	return minf(m, 1.38)


func get_jump_multiplier() -> float:
	return 1.20 if has_powerup("JUMP_ORB") else 1.0


func get_bonus_melee_damage() -> int:
	var dmg: int = 0
	if hero_form_tier >= PowerupCatalog.HERO_FORM_SPIRITUAL:
		dmg += 1
	if has_powerup("FORCE_FRAGMENT"):
		dmg += 1
	return mini(dmg, 2)


func get_kyra_cooldown_scale() -> float:
	return 0.55 if has_powerup("KYRA_ESSENCE") else 1.0


func get_kyra_passive_regen_scale() -> float:
	var s: float = 1.0
	if hero_form_tier >= PowerupCatalog.HERO_FORM_SPIRITUAL:
		s += 0.40
	if has_powerup("KYRA_ESSENCE"):
		s += 0.50
	return s


func get_hud_buff_summary() -> String:
	if active_buffs.is_empty():
		return ""
	var parts: Array[String] = []
	for k_var: Variant in active_buffs.keys():
		var pid: String = str(k_var)
		var info: Dictionary = PowerupCatalog.get_powerup(pid)
		var short_name: String = str(info.get("short", pid))
		parts.append("%s %.1fS" % [short_name, float(active_buffs[pid])])
	return " | ".join(parts)


func _boost_kyra_energy(amount: float) -> void:
	var pm := GameProgress.current
	if pm != null:
		pm.kyra_energy = clampf(pm.kyra_energy + amount, 0.0, 100.0)
	if is_inside_tree():
		var kpet := get_tree().get_first_node_in_group("kyra_pet")
		if is_instance_valid(kpet) and kpet.has_method("absorb_natural_energy"):
			kpet.absorb_natural_energy(amount)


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


func clear_toast() -> void:
	if is_instance_valid(_toast_layer):
		_toast_layer.queue_free()
		_toast_layer = null


func _show_toast(msg: String, border_col: Color) -> void:
	if not is_inside_tree():
		return
	if is_instance_valid(_toast_layer):
		_toast_layer.queue_free()
	var layer := CanvasLayer.new()
	layer.name = "PowerupToastLayer"
	layer.layer = 31
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	_toast_layer = layer

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.16, 0.92)
	style.border_color = border_col
	style.set_border_width_all(1)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -280.0
	panel.offset_right = -10.0
	panel.offset_top = 56.0
	panel.offset_bottom = 74.0
	layer.add_child(panel)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", border_col.lightened(0.22))
	lbl.add_theme_font_size_override("font_size", 9)
	panel.add_child(lbl)

	panel.modulate.a = 0.0
	var tw := layer.create_tween()
	tw.tween_property(panel, "modulate:a", 1.0, 0.16)
	tw.tween_interval(1.8)
	tw.tween_property(panel, "modulate:a", 0.0, 0.28)
	tw.tween_callback(layer.queue_free)
