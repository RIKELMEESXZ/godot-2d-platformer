extends CharacterBody2D

signal boss_ready(boss_name: String, max_hp: int)
signal health_updated(current_hp: int, max_hp: int)
signal phase_changed(new_phase: int, phase_title: String)
signal telegraph_shown(attack_name: String)
signal boss_defeated

const BOSS_NAME: String = "SENHOR DO SANTUÁRIO"
const BOSS_ORB_SCENE: PackedScene = preload("res://Scenes/boss_orb.tscn")

const ARENA_LEFT_X: float = 68.0
const ARENA_RIGHT_X: float = 572.0
const ARENA_FLOOR_Y: float = 230.0
const HIT_INVULN_DURATION: float = 0.18

enum State {
	INTRO,
	PATROL,
	TELEGRAPH_ORB,
	CAST_ORB,
	TELEGRAPH_DASH,
	DASH,
	TELEGRAPH_SLAM,
	SLAM,
	TELEGRAPH_DIVE,
	DIVE,
	PHASE_SHIFT,
	RECOVERY,
	DEFEATED,
}

@export var max_health: int = 9
@export var arena_floor_y: float = ARENA_FLOOR_Y
@export var shoot_cooldown: float = ProjectileCooldown.GLOBAL_MIN_INTERVAL:
	get:
		return maxf(ProjectileCooldown.GLOBAL_MIN_INTERVAL, _shoot_cooldown)
	set(value):
		_shoot_cooldown = maxf(ProjectileCooldown.GLOBAL_MIN_INTERVAL, value)
		if _projectile_cooldown != null:
			_projectile_cooldown.set_interval(_shoot_cooldown)

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim: AnimationPlayer = $Sprite2D/Anim
@onready var aura_light: PointLight2D = $AuraLight
@onready var orb_spawn: Marker2D = $OrbSpawn
@onready var contact_area: Area2D = $ContactDamage
@onready var hurtbox: Area2D = $Hurtbox
@onready var shockwave_area: Area2D = $ShockwaveArea
@onready var shockwave_shape: CollisionShape2D = $ShockwaveArea/CollisionShape2D
@onready var shockwave_visual: ColorRect = $ShockwaveArea/Visual
@onready var telegraph_line: ColorRect = $TelegraphLine
@onready var dive_pillar: ColorRect = $DivePillar

var health: int:
	get:
		return health_component.current_health if health_component else max_health
	set(value):
		if health_component:
			health_component.set_health_direct(value)

var health_component: EnemyHealth = null
var current_phase: int = 1
var current_state: State = State.INTRO
var ai_active: bool = false
var is_dead: bool = false

var _shoot_cooldown: float = ProjectileCooldown.GLOBAL_MIN_INTERVAL
var _projectile_cooldown: ProjectileCooldown = ProjectileCooldown.new(ProjectileCooldown.GLOBAL_MIN_INTERVAL)
var _state_timer: float = 0.0
var _hit_invuln_timer: float = 0.0
var _attack_counter: int = 0
var _dash_dir: float = -1.0
var _dive_target_x: float = 320.0
var _orb_fired_this_cast: bool = false
var _slam_triggered: bool = false
var _player: Node2D = null
var _hover_time: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("boss")
	add_to_group("projectile_emitter")
	_projectile_cooldown.set_interval(shoot_cooldown)

	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
	if contact_area:
		contact_area.body_entered.connect(_on_contact_body_entered)
	if shockwave_area:
		shockwave_area.body_entered.connect(_on_hazard_body_entered)
	_set_shockwave_active(false)
	_hide_telegraphs()

	health_component = EnemyHealth.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(max_health)
	health_component.health_changed.connect(_on_health_changed)
	health_component.damaged.connect(_on_health_damaged)
	health_component.died.connect(_on_health_died)

	_find_player()
	boss_ready.emit(BOSS_NAME, max_health)
	health_updated.emit(health, max_health)
	call_deferred("_start_intro")


func _find_player() -> Node2D:
	if is_instance_valid(_player):
		return _player
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		_player = players[0] as Node2D
	return _player


func get_phase_title(phase_num: int = -1) -> String:
	var p := current_phase if phase_num < 0 else phase_num
	if p == 1:
		return "FASE 1/3 - DESPERTAR"
	if p == 2:
		return "FASE 2/3 - IRA"
	return "FASE 3/3 - DESESPERO"


func get_projectile_cooldown_remaining() -> float:
	return _projectile_cooldown.get_remaining()


func _start_intro() -> void:
	current_state = State.INTRO
	ai_active = false
	_state_timer = 0.72
	_hide_telegraphs()
	_set_shockwave_active(false)
	if anim and anim.has_animation("intro"):
		anim.play("intro")
	CombatVFX.play_boss_intro_sfx(self)
	CombatVFX.spawn_boss_phase_burst(self, global_position, Color("#c084fc"))


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	# Regra global: cooldown de projeteis avanca exclusivamente em _physics_process (congela na pausa)
	_projectile_cooldown.set_interval(shoot_cooldown)
	_projectile_cooldown.advance(delta)

	if _hit_invuln_timer > 0.0:
		_hit_invuln_timer = maxf(0.0, _hit_invuln_timer - delta)

	_hover_time += delta
	if aura_light:
		var base_e := 0.85 if current_phase == 1 else (1.15 if current_phase == 2 else 1.45)
		aura_light.energy = base_e + sin(_hover_time * (3.0 + float(current_phase) * 1.5)) * 0.18

	var pl := _find_player()
	if is_instance_valid(pl) and current_state in [State.PATROL, State.TELEGRAPH_ORB, State.RECOVERY]:
		sprite.flip_h = pl.global_position.x > global_position.x

	_state_timer = maxf(0.0, _state_timer - delta)

	match current_state:
		State.INTRO:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				ai_active = true
				_enter_patrol(0.65)
		State.PATROL:
			_process_patrol(delta, pl)
		State.TELEGRAPH_ORB:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_enter_cast_orb()
		State.CAST_ORB:
			velocity = Vector2.ZERO
			if not _orb_fired_this_cast:
				_orb_fired_this_cast = true
				fire_orb_projectile()
			if _state_timer <= 0.0:
				_enter_recovery()
		State.TELEGRAPH_DASH:
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				_enter_dash()
		State.DASH:
			var dash_spd := 215.0 if current_phase == 1 else (255.0 if current_phase == 2 else 295.0)
			velocity = Vector2(_dash_dir * dash_spd, 0.0)
			global_position.x = clampf(global_position.x + velocity.x * delta, ARENA_LEFT_X, ARENA_RIGHT_X)
			global_position.y = arena_floor_y
			if _state_timer <= 0.0 or (_dash_dir < 0.0 and global_position.x <= ARENA_LEFT_X + 2.0) or (_dash_dir > 0.0 and global_position.x >= ARENA_RIGHT_X - 2.0):
				_enter_recovery()
		State.TELEGRAPH_SLAM:
			# Erguer-se acima da arena durante telegrafo antes do impacto sismico
			global_position.y = move_toward(global_position.y, arena_floor_y - 72.0, 210.0 * delta)
			if _state_timer <= 0.0:
				_enter_slam()
		State.SLAM:
			if not _slam_triggered:
				global_position.y = move_toward(global_position.y, arena_floor_y, 520.0 * delta)
				if global_position.y >= arena_floor_y - 1.0:
					global_position.y = arena_floor_y
					_slam_triggered = true
					_trigger_slam_impact()
			elif _state_timer <= 0.0:
				_set_shockwave_active(false)
				_enter_recovery()
		State.TELEGRAPH_DIVE:
			sprite.modulate.a = 0.35
			if _state_timer <= 0.0:
				_enter_dive()
		State.DIVE:
			sprite.modulate.a = 1.0
			if not _slam_triggered:
				global_position.y = move_toward(global_position.y, arena_floor_y, 580.0 * delta)
				if global_position.y >= arena_floor_y - 1.0:
					global_position.y = arena_floor_y
					_slam_triggered = true
					_trigger_slam_impact()
			elif _state_timer <= 0.0:
				_set_shockwave_active(false)
				_enter_recovery()
		State.PHASE_SHIFT:
			velocity = Vector2.ZERO
			global_position.y = move_toward(global_position.y, arena_floor_y, 180.0 * delta)
			if _state_timer <= 0.0:
				_enter_patrol(0.45)
		State.RECOVERY:
			velocity = Vector2.ZERO
			global_position.y = move_toward(global_position.y, arena_floor_y, 200.0 * delta)
			if _state_timer <= 0.0:
				_enter_patrol(_get_patrol_duration())


func _get_patrol_duration() -> float:
	if current_phase == 1:
		return 0.72
	if current_phase == 2:
		return 0.56
	return 0.42


func _get_recovery_duration() -> float:
	if current_phase == 1:
		return 0.75
	if current_phase == 2:
		return 0.58
	return 0.48


func _enter_patrol(duration: float) -> void:
	current_state = State.PATROL
	_state_timer = duration
	_hide_telegraphs()
	_set_shockwave_active(false)
	sprite.modulate = _get_phase_tint()
	if anim and anim.has_animation("idle"):
		anim.play("idle")


func _process_patrol(delta: float, pl: Node2D) -> void:
	var spd := 62.0 if current_phase == 1 else (86.0 if current_phase == 2 else 108.0)
	if is_instance_valid(pl):
		var target_x := clampf(pl.global_position.x + (135.0 if global_position.x >= pl.global_position.x else -135.0), ARENA_LEFT_X, ARENA_RIGHT_X)
		global_position.x = move_toward(global_position.x, target_x, spd * delta)
	global_position.y = move_toward(global_position.y, arena_floor_y, 180.0 * delta)
	if _state_timer <= 0.0:
		_choose_next_attack()


func _choose_next_attack() -> void:
	if is_dead or not ai_active:
		return
	_attack_counter += 1

	# Priorizar projetil APENAS quando ProjectileCooldown (>= 3.0s) permitir!
	if _projectile_cooldown.can_fire() and (_attack_counter == 1 or _attack_counter % 2 == 1):
		_start_telegraph_orb()
		return

	if current_phase == 1:
		_start_telegraph_dash()
	elif current_phase == 2:
		if _attack_counter % 2 == 0:
			_start_telegraph_slam()
		else:
			_start_telegraph_dash()
	else:
		var slot := _attack_counter % 3
		if slot == 0:
			_start_telegraph_dive()
		elif slot == 1:
			_start_telegraph_slam()
		else:
			_start_telegraph_dash()


func _start_telegraph_orb() -> void:
	current_state = State.TELEGRAPH_ORB
	_state_timer = 0.42
	_orb_fired_this_cast = false
	_hide_telegraphs()
	if anim and anim.has_animation("attack"):
		anim.play("attack")
	sprite.modulate = Color(1.35, 0.85, 1.6, 1.0)
	CombatVFX.play_boss_attack_sfx(self)
	telegraph_shown.emit("ORB_SOMBRIO")


func _enter_cast_orb() -> void:
	current_state = State.CAST_ORB
	_state_timer = 0.25
	sprite.modulate = _get_phase_tint()


func fire_orb_projectile() -> bool:
	if is_dead or not ai_active:
		return false
	if get_tree() != null and get_tree().paused:
		return false
	# Protecao global obrigatoria: nunca disparar antes de 3,0s desde o disparo anterior
	if not _projectile_cooldown.consume_shot():
		return false

	var pl := _find_player()
	var spawn_pos := orb_spawn.global_position if orb_spawn else (global_position + Vector2(0, -10))
	var dir := Vector2.LEFT
	if is_instance_valid(pl):
		var vec := (pl.global_position - spawn_pos)
		if vec.length() > 1.0:
			dir = vec.normalized()
	elif sprite and sprite.flip_h:
		dir = Vector2.RIGHT

	var orb := BOSS_ORB_SCENE.instantiate()
	orb.direction = dir
	orb.speed = 130.0 if current_phase == 1 else (150.0 if current_phase == 2 else 168.0)
	get_parent().add_child(orb)
	orb.global_position = spawn_pos
	CombatVFX.spawn_hit_spark(self, spawn_pos, dir.x)
	return true


func _start_telegraph_dash() -> void:
	current_state = State.TELEGRAPH_DASH
	_state_timer = 0.46 if current_phase == 1 else (0.38 if current_phase == 2 else 0.34)
	_hide_telegraphs()
	var pl := _find_player()
	if is_instance_valid(pl):
		_dash_dir = 1.0 if pl.global_position.x >= global_position.x else -1.0
	else:
		_dash_dir = -1.0 if global_position.x > 320.0 else 1.0
	sprite.flip_h = _dash_dir > 0.0
	if telegraph_line:
		telegraph_line.visible = true
		telegraph_line.position = Vector2(0.0 if _dash_dir > 0.0 else -180.0, 12.0)
		telegraph_line.size = Vector2(180.0, 6.0)
	if anim and anim.has_animation("attack"):
		anim.play("attack")
	sprite.modulate = Color(1.5, 0.78, 0.85, 1.0)
	CombatVFX.play_boss_attack_sfx(self)
	telegraph_shown.emit("AVANCO_GUARDIAO")


func _enter_dash() -> void:
	current_state = State.DASH
	_state_timer = 0.62
	_hide_telegraphs()
	sprite.modulate = _get_phase_tint()


func _start_telegraph_slam() -> void:
	current_state = State.TELEGRAPH_SLAM
	_state_timer = 0.46
	_slam_triggered = false
	_hide_telegraphs()
	if telegraph_line:
		telegraph_line.visible = true
		telegraph_line.position = Vector2(-78.0, 26.0)
		telegraph_line.size = Vector2(156.0, 6.0)
	if anim and anim.has_animation("attack"):
		anim.play("attack")
	CombatVFX.play_boss_attack_sfx(self)
	telegraph_shown.emit("ONDA_SISMICA")


func _enter_slam() -> void:
	current_state = State.SLAM
	_state_timer = 0.34
	_hide_telegraphs()


func _start_telegraph_dive() -> void:
	current_state = State.TELEGRAPH_DIVE
	_state_timer = 0.52
	_slam_triggered = false
	_hide_telegraphs()
	var pl := _find_player()
	_dive_target_x = clampf(pl.global_position.x, ARENA_LEFT_X + 12.0, ARENA_RIGHT_X - 12.0) if is_instance_valid(pl) else 320.0
	if dive_pillar:
		dive_pillar.visible = true
		dive_pillar.global_position = Vector2(_dive_target_x - 16.0, 48.0)
		dive_pillar.size = Vector2(32.0, 216.0)
	CombatVFX.play_boss_attack_sfx(self)
	telegraph_shown.emit("SALTO_TELEPORTE")


func _enter_dive() -> void:
	current_state = State.DIVE
	_state_timer = 0.36
	_hide_telegraphs()
	global_position = Vector2(_dive_target_x, 82.0)
	CombatVFX.spawn_boss_phase_burst(self, global_position, Color("#7dd3fc"))


func _trigger_slam_impact() -> void:
	_set_shockwave_active(true)
	_state_timer = 0.28
	CombatVFX.spawn_boss_phase_burst(self, Vector2(global_position.x, arena_floor_y + 20.0), Color("#c084fc"))
	var pl := _find_player()
	if is_instance_valid(pl) and pl.has_method("add_camera_shake"):
		pl.add_camera_shake(3.2, 0.16)


func _enter_recovery() -> void:
	current_state = State.RECOVERY
	_state_timer = _get_recovery_duration()
	_hide_telegraphs()
	_set_shockwave_active(false)
	sprite.modulate = _get_phase_tint()
	if anim and anim.has_animation("idle"):
		anim.play("idle")


func _set_shockwave_active(active: bool) -> void:
	if shockwave_shape:
		shockwave_shape.set_deferred("disabled", not active)
	if shockwave_visual:
		shockwave_visual.visible = active


func _hide_telegraphs() -> void:
	if telegraph_line:
		telegraph_line.visible = false
	if dive_pillar:
		dive_pillar.visible = false


func _get_phase_tint() -> Color:
	if current_phase == 2:
		return Color(1.16, 0.86, 1.08, 1.0)
	if current_phase == 3:
		return Color(1.24, 0.92, 1.32, 1.0)
	return Color.WHITE


func take_attack_damage(damage: int, attack_id: int) -> void:
	if is_dead or current_state == State.INTRO or current_state == State.PHASE_SHIFT:
		return
	if _hit_invuln_timer > 0.0:
		return
	if health_component:
		health_component.apply_damage(damage, attack_id)


func take_damage(damage: int) -> void:
	take_attack_damage(damage, -1)


func _on_health_changed(current_hp: int, maximum_hp: int) -> void:
	health_updated.emit(current_hp, maximum_hp)


func _on_health_damaged(_amount: int, current_hp: int, _maximum_hp: int) -> void:
	if is_dead or current_hp <= 0:
		return
	_hit_invuln_timer = HIT_INVULN_DURATION
	CombatVFX.play_boss_hurt_sfx(self)
	GameSettings.trigger_haptic_event("boss_hit")
	if anim and anim.has_animation("hurt"):
		anim.play("hurt")
	sprite.modulate = Color(2.0, 0.75, 1.4, 1.0)
	var tw := create_tween()
	tw.tween_property(sprite, "modulate", _get_phase_tint(), 0.16)

	var ratio := float(current_hp) / float(maxi(1, max_health))
	if current_phase == 1 and ratio <= 0.67:
		_trigger_phase_shift(2)
	elif current_phase == 2 and ratio <= 0.34:
		_trigger_phase_shift(3)


func _trigger_phase_shift(new_phase: int) -> void:
	current_phase = new_phase
	current_state = State.PHASE_SHIFT
	_state_timer = 0.65 if new_phase == 2 else 0.75
	_hide_telegraphs()
	_set_shockwave_active(false)
	sprite.modulate = _get_phase_tint()
	if aura_light:
		aura_light.color = Color("#fb7185") if new_phase == 2 else Color("#7dd3fc")
	if anim and anim.has_animation("phase_shift"):
		anim.play("phase_shift")
	# IMPORTANTE: Mudanca de fase NUNCA reseta _projectile_cooldown (regra global 3.0s)
	CombatVFX.play_boss_phase_sfx(self)
	MusicManager.set_boss_phase_intensity(new_phase)
	CombatVFX.spawn_boss_phase_burst(self, global_position, Color("#fb7185") if new_phase == 2 else Color("#7dd3fc"))
	var pl := _find_player()
	if is_instance_valid(pl) and pl.has_method("add_camera_shake"):
		pl.add_camera_shake(3.5, 0.22)
	phase_changed.emit(new_phase, get_phase_title(new_phase))


func _on_health_died() -> void:
	if is_dead:
		return
	is_dead = true
	ai_active = false
	current_state = State.DEFEATED
	velocity = Vector2.ZERO
	_hide_telegraphs()
	_set_shockwave_active(false)

	if is_in_group("enemy"):
		remove_from_group("enemy")
	if is_in_group("projectile_emitter"):
		remove_from_group("projectile_emitter")
	if contact_area:
		contact_area.set_deferred("monitoring", false)
		contact_area.set_deferred("monitorable", false)
	if shockwave_area:
		shockwave_area.set_deferred("monitoring", false)
		shockwave_area.set_deferred("monitorable", false)
	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)

	# Interromper todos os projeteis ativos do chefe imediatamente
	for orb in get_tree().get_nodes_in_group("boss_projectile"):
		if is_instance_valid(orb):
			orb.queue_free()

	CombatVFX.play_boss_defeat_sfx(self)
	CombatVFX.spawn_boss_defeat_explosion(self, global_position)
	if anim and anim.has_animation("death"):
		anim.play("death")
	boss_defeated.emit()


func _on_contact_body_entered(body: Node2D) -> void:
	if is_dead or current_state == State.INTRO or current_state == State.PHASE_SHIFT:
		return
	if not body.is_in_group("player"):
		return
	# Permitir que o jogador salte por cima e atravesse o chefe sem ficar preso ou morrer por sobreposicao passiva.
	# Dano de contato ocorre somente durante ataques fisicos ativos (DASH/SLAM/DIVE) quando o jogador esta na zona de impacto.
	if current_state not in [State.DASH, State.SLAM, State.DIVE]:
		return
	if body is CharacterBody2D and not (body as CharacterBody2D).is_on_floor() and body.global_position.y < global_position.y + 8.0:
		return
	_on_hazard_body_entered(body)


func _on_hazard_body_entered(body: Node2D) -> void:
	if is_dead or current_state == State.INTRO or current_state == State.PHASE_SHIFT:
		return
	if body.is_in_group("player"):
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
