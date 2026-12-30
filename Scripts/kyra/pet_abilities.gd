class_name PetAbilities
extends Node

signal bijuu_fired(is_super: bool, is_counter: bool)
signal shockwave_cast(affected_enemies: int, cleared_projectiles: int)
signal baryon_activated
signal baryon_deactivated
signal counter_triggered

const BIJUU_ORB_SCENE: PackedScene = preload("res://Scenes/bijuu_orb.tscn")
const BIJUU_ORB_SCRIPT = preload("res://Scripts/kyra/bijuu_orb.gd")
const SFX_BIJUU: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_bijuu.wav")
const SFX_SUPER: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_super_bijuu.wav")
const SFX_SHOCK: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_shockwave.wav")
const SFX_COUNTER: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_counter.wav")
const SFX_BARYON: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_baryon.wav")

const BIJUU_COST: float = 18.0
const BIJUU_COOLDOWN: float = 1.2

const SUPER_BIJUU_COST: float = 40.0
const SUPER_BIJUU_COOLDOWN: float = 3.5
const SUPER_SPLASH_RADIUS: float = 72.0

const SHOCKWAVE_COST: float = 15.0
const SHOCKWAVE_COOLDOWN: float = 3.0
const SHOCKWAVE_RADIUS: float = 84.0

const COUNTER_COST: float = 10.0
const COUNTER_COOLDOWN: float = 5.0

const BARYON_COST: float = 50.0
const BARYON_DURATION: float = 7.0
const BARYON_COOLDOWN: float = 14.0
const BARYON_SPEED_MULT: float = 1.38

var mascot_id: String = "kyra"
var bijuu_cd: float = 0.0
var super_cd: float = 0.0
var shockwave_cd: float = 0.0
var counter_cd: float = 0.0
var baryon_cd: float = 0.0

var is_baryon_active: bool = false
var baryon_timer: float = 0.0
var _seq_id: int = 8000


func _get_spec() -> Dictionary:
	var s := CustomizationCatalog.get_mascot(mascot_id)
	if s.is_empty():
		return CustomizationCatalog.MASCOTS[0]
	return s


func tick(delta: float, energy: NaturalEnergy) -> void:
	if bijuu_cd > 0.0:
		bijuu_cd = maxf(0.0, bijuu_cd - delta)
	if super_cd > 0.0:
		super_cd = maxf(0.0, super_cd - delta)
	if shockwave_cd > 0.0:
		shockwave_cd = maxf(0.0, shockwave_cd - delta)
	if counter_cd > 0.0:
		counter_cd = maxf(0.0, counter_cd - delta)
	if baryon_cd > 0.0:
		baryon_cd = maxf(0.0, baryon_cd - delta)

	if is_baryon_active:
		baryon_timer = maxf(0.0, baryon_timer - delta)
		if energy != null:
			energy.drain(3.5 * delta)
		if baryon_timer <= 0.0 or (energy != null and energy.current_energy <= 0.5):
			deactivate_baryon()


func _play_sfx(stream: AudioStreamWAV, host: Node, vol_db: float = -6.0) -> void:
	if GameSettings.is_audio_muted() or stream == null or host == null or not host.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "SFX"
	p.volume_db = vol_db
	host.get_tree().current_scene.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func can_cast_bijuu(energy: NaturalEnergy) -> bool:
	return bijuu_cd <= 0.0 and energy != null and energy.can_spend(BIJUU_COST)


func cast_bijuu_bomb(origin: Vector2, facing_dir: Vector2, energy: NaturalEnergy, mantle: ChakraMantle, host: Node2D) -> Node:
	if not can_cast_bijuu(energy) or host == null or not host.is_inside_tree():
		return null
	if not energy.spend(BIJUU_COST):
		return null
	var spec := _get_spec()
	# Cadencia equilibrada de mascotes: 1.2s normal (nao altera cooldown global de 3.0s dos inimigos!)
	bijuu_cd = float(spec.get("normal_cd", BIJUU_COOLDOWN))
	_seq_id += 1

	var orb := BIJUU_ORB_SCENE.instantiate()
	var d := facing_dir.normalized() if facing_dir.length() > 0.1 else Vector2.RIGHT
	orb.global_position = origin + d * 14.0
	orb.direction = d
	orb.speed = 295.0 if is_baryon_active else (275.0 if str(spec.get("element", "")) == "fire" else 260.0)
	var base_dmg := int(spec.get("normal_damage", 2))
	var bonus := (1 if is_baryon_active else 0) + (ChakraMantle.BONUS_SKILL_DAMAGE if (mantle != null and mantle.is_active) else 0)
	orb.damage = base_dmg + bonus
	orb.boss_damage_cap = 2
	orb.is_super = false
	orb.attack_id = _seq_id
	orb.tint_color = spec.get("orb_color", Color("#c084fc"))
	orb.element = str(spec.get("element", "spirit"))
	orb.slow_duration = float(spec.get("slow_duration", 0.0))
	host.get_parent().add_child(orb)

	CombatVFX.spawn_portal_burst(host, origin + d * 10.0, orb.tint_color)
	_play_sfx(SFX_BIJUU, host, -5.0)
	bijuu_fired.emit(false, false)
	return orb


func can_cast_super_bijuu(energy: NaturalEnergy) -> bool:
	return super_cd <= 0.0 and energy != null and energy.can_spend(SUPER_BIJUU_COST)


func cast_super_bijuu(origin: Vector2, facing_dir: Vector2, energy: NaturalEnergy, mantle: ChakraMantle, host: Node2D) -> Node:
	if not can_cast_super_bijuu(energy) or host == null or not host.is_inside_tree():
		return null
	if not energy.spend(SUPER_BIJUU_COST):
		return null
	var spec := _get_spec()
	# Cadencia equilibrada de mascotes: 3.5s ataque carregado/sobrecarregado
	super_cd = float(spec.get("super_cd", SUPER_BIJUU_COOLDOWN))
	_seq_id += 1

	var orb := BIJUU_ORB_SCENE.instantiate()
	var d := facing_dir.normalized() if facing_dir.length() > 0.1 else Vector2.RIGHT
	orb.global_position = origin + d * 16.0
	orb.direction = d
	orb.speed = 245.0
	var base_dmg := int(spec.get("super_damage", 4))
	var bonus := (1 if is_baryon_active else 0) + (ChakraMantle.BONUS_SKILL_DAMAGE if (mantle != null and mantle.is_active) else 0)
	orb.damage = base_dmg + bonus
	orb.boss_damage_cap = 2
	orb.splash_radius = SUPER_SPLASH_RADIUS * (1.18 if is_baryon_active else 1.0)
	orb.is_super = true
	orb.attack_id = _seq_id
	orb.tint_color = spec.get("super_color", Color("#f43f5e"))
	orb.element = str(spec.get("element", "spirit"))
	orb.slow_duration = float(spec.get("slow_duration", 0.0)) * 1.25
	host.get_parent().add_child(orb)

	CombatVFX.spawn_portal_burst(host, origin + d * 12.0, orb.tint_color)
	_play_sfx(SFX_SUPER, host, -3.5)
	bijuu_fired.emit(true, false)
	return orb


func can_cast_shockwave(energy: NaturalEnergy) -> bool:
	return shockwave_cd <= 0.0 and energy != null and energy.can_spend(SHOCKWAVE_COST)


func cast_shockwave(origin: Vector2, energy: NaturalEnergy, mantle: ChakraMantle, host: Node2D) -> Dictionary:
	if not can_cast_shockwave(energy) or host == null or not host.is_inside_tree():
		return {"ok": false, "enemies": 0, "projectiles": 0}
	if not energy.spend(SHOCKWAVE_COST):
		return {"ok": false, "enemies": 0, "projectiles": 0}
	var spec := _get_spec()
	var elem := str(spec.get("element", "spirit"))
	shockwave_cd = float(spec.get("shockwave_cd", SHOCKWAVE_COOLDOWN))
	_seq_id += 1

	var cosmic_bonus := 1.15 if elem == "cosmic" else 1.0
	var radius := SHOCKWAVE_RADIUS * (1.20 if is_baryon_active else 1.0) * cosmic_bonus
	var dmg := 1 + (1 if is_baryon_active else 0) + (1 if (mantle != null and mantle.is_active) else 0)
	var slow_dur := float(spec.get("slow_duration", 0.0))
	var hit_enemies := 0
	var cleared_proj := 0

	var tree := host.get_tree()
	for e in tree.get_nodes_in_group("enemy"):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var en := e as Node2D
		var dist := en.global_position.distance_to(origin)
		if dist <= radius:
			hit_enemies += 1
			var applied := mini(dmg, 1) if en.is_in_group("boss") else dmg
			if en.has_method("take_attack_damage"):
				en.take_attack_damage(applied, _seq_id)
			elif en.has_method("take_damage"):
				en.take_damage(applied)
			if slow_dur > 0.0 and not en.is_in_group("boss"):
				BIJUU_ORB_SCRIPT.apply_frost_slow(en, slow_dur)
			if not en.is_in_group("boss") and en is CharacterBody2D:
				var push_dir := (en.global_position - origin).normalized()
				if push_dir.length() < 0.1:
					push_dir = Vector2.RIGHT
				(en as CharacterBody2D).velocity = Vector2(push_dir.x * 195.0, -95.0)

	for grp: String in ["enemy_projectile", "bullet"]:
		for p in tree.get_nodes_in_group(grp):
			if is_instance_valid(p) and p is Node2D:
				if (p as Node2D).global_position.distance_to(origin) <= radius:
					p.queue_free()
					cleared_proj += 1

	var ring_col: Color = Color("#fbbf24") if is_baryon_active else spec.get("accent", Color("#38bdf8"))
	_spawn_shockwave_ring(host, origin, radius, ring_col)
	if elem == "cosmic":
		_spawn_shockwave_ring(host, origin, radius * 0.72, Color("#f5d0fe"))
	_play_sfx(SFX_SHOCK, host, -4.5)
	shockwave_cast.emit(hit_enemies, cleared_proj)
	return {"ok": true, "enemies": hit_enemies, "projectiles": cleared_proj}


func _spawn_shockwave_ring(host: Node2D, origin: Vector2, radius: float, col: Color) -> void:
	var ring := ColorRect.new()
	ring.size = Vector2(18.0, 18.0)
	ring.pivot_offset = Vector2(9.0, 9.0)
	ring.global_position = origin - Vector2(9.0, 9.0)
	ring.color = Color(col.r, col.g, col.b, 0.72)
	ring.z_index = 5
	host.get_parent().add_child(ring)
	var scale_end := maxf(2.0, (radius * 2.0) / 18.0)
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(scale_end, scale_end), 0.28)
	tw.tween_property(ring, "modulate:a", 0.0, 0.28)
	tw.chain().tween_callback(ring.queue_free)


func can_trigger_counter(is_defending: bool, energy: NaturalEnergy) -> bool:
	return is_defending and counter_cd <= 0.0 and energy != null and energy.can_spend(COUNTER_COST)


func trigger_defensive_counter(origin: Vector2, attacker_pos: Vector2, is_defending: bool, energy: NaturalEnergy, host: Node2D) -> Node:
	if not can_trigger_counter(is_defending, energy) or host == null or not host.is_inside_tree():
		return null
	if not energy.spend(COUNTER_COST):
		return null
	counter_cd = COUNTER_COOLDOWN
	_seq_id += 1
	var spec := _get_spec()

	var d := (attacker_pos - origin).normalized()
	if d.length() < 0.1:
		d = Vector2.RIGHT
	var orb := BIJUU_ORB_SCENE.instantiate()
	orb.global_position = origin + d * 14.0
	orb.direction = d
	orb.speed = 290.0
	orb.damage = 3
	orb.boss_damage_cap = 2
	orb.is_counter = true
	orb.attack_id = _seq_id
	orb.tint_color = spec.get("orb_color", Color("#38bdf8"))
	orb.element = str(spec.get("element", "spirit"))
	orb.slow_duration = float(spec.get("slow_duration", 0.0))
	host.get_parent().add_child(orb)

	CombatVFX.spawn_portal_burst(host, origin, orb.tint_color)
	_play_sfx(SFX_COUNTER, host, -4.0)
	counter_triggered.emit()
	bijuu_fired.emit(false, true)
	return orb


func can_activate_baryon(evolution: PetEvolution, energy: NaturalEnergy, mantle: ChakraMantle) -> bool:
	# Transformacao especial da forma pequena e EXCLUSIVA antes da evolucao e NUNCA simultanea ao Manto!
	if evolution == null or not evolution.is_companion_only():
		return false
	if mantle != null and mantle.is_active:
		return false
	if is_baryon_active or baryon_cd > 0.0:
		return false
	return energy != null and energy.can_spend(BARYON_COST)


func activate_baryon(evolution: PetEvolution, energy: NaturalEnergy, mantle: ChakraMantle, host: Node2D) -> bool:
	if not can_activate_baryon(evolution, energy, mantle):
		return false
	if not energy.spend(BARYON_COST):
		return false
	is_baryon_active = true
	baryon_timer = BARYON_DURATION
	baryon_cd = BARYON_COOLDOWN
	if host != null and host.is_inside_tree():
		CombatVFX.spawn_portal_burst(host, host.global_position, Color("#ef4444"))
		_play_sfx(SFX_BARYON, host, -4.0)
	baryon_activated.emit()
	return true


func deactivate_baryon() -> void:
	if not is_baryon_active:
		return
	is_baryon_active = false
	baryon_timer = 0.0
	baryon_deactivated.emit()
