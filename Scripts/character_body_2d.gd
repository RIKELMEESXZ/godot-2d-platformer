extends CharacterBody2D

@onready var frame_anim: AnimationPlayer = $Sprite2D/frame_anim
@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var AttackParent: Node2D = $Attack
@onready var AttackSprite: Sprite2D = $Attack/Sprite2D
@onready var AttackArea2D: Area2D = $Attack/Sprite2D/AttackArea2D

const MAX_SPEED: float = 150.0
const ACCELERATION: float = 18.5
const FRICTION: float = 22.5
const JUMP_HEIGHT: float = -250.0
const GRAVITY: float = 870.0
const jump_pad_height: float = -500.0

const COYOTE_TIME: float = 0.10
const JUMP_BUFFER_TIME: float = 0.10
const JUMP_CUT_MULTIPLIER: float = 0.60
const INVULNERABILITY_DURATION: float = 0.80
const ATTACK_COOLDOWN: float = 0.30
const DASH_SPEED: float = 340.0
const DASH_DURATION: float = 0.16
const DASH_COOLDOWN_BASE: float = 0.85
const DASH_COOLDOWN_MIN: float = 0.55
const OVERCHARGE_CRYSTAL_THRESHOLD: int = 4
const OVERCHARGE_WINDOW: float = 1.25
const SHIELD_MAX_ENERGY: float = 1.60
const SHIELD_RECHARGE_RATE: float = 0.75
const SHIELD_BREAK_COOLDOWN: float = 1.20
const STOMP_BOUNCE_VELOCITY: float = -215.0

@export var gravity_scale: float = 1.0
@export var jump_height_scale: float = 1.0
@export var jump_cut_override: float = -1.0
@export var water_mode: bool = false

var look_dir: Vector2 = Vector2.RIGHT

var TotalAttackDuration: float = 0.24
var Attack_duration_timer: float = 0.0
var attack_distance: float = 12.0
var attack_damage: int = 1
var conveyor_velocity: float = 0.0
var wind_velocity: Vector2 = Vector2.ZERO
var is_player_var: bool = true
var input_locked: bool = false
var hit_enemies: Array = []

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hurt_anim_timer: float = 0.0
var _attack_cooldown_timer: float = 0.0
var _attack_sequence_id: int = 0
var _attack_hit_any: bool = false
var _attack_is_overcharged: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: float = 1.0
var _dash_ghost_timer: float = 0.0
var _overcharge_strike_timer: float = 0.0
var is_grown: bool = false
var _pending_growth: bool = false
var _base_sprite_scale: Vector2 = Vector2.ONE
var _base_sprite_pos: Vector2 = Vector2.ZERO
var hero_form_tier: int = 0
var _aura_time: float = 0.0
var _air_jumps_left: int = 0
var _combo_step: int = 0
var _combo_window_timer: float = 0.0
var _attack_hold_time: float = 0.0
var _attack_is_charged: bool = false
var _shield_raise_timer: float = 0.0
var last_guard_was_perfect: bool = false
var _shield_active: bool = false
var _shield_energy: float = SHIELD_MAX_ENERGY
var _shield_lockout_timer: float = 0.0
var _shield_visual: ColorRect = null
var _stomp_grace_timer: float = 0.0
var _stomp_seq_id: int = 5000
var _shake_timer: float = 0.0
var _shake_duration: float = 0.0
var _shake_strength: float = 0.0
var _shake_active: bool = false
var _was_on_floor: bool = true
var _squash_vec: Vector2 = Vector2.ONE
var _footstep_timer: float = 0.0
var _cam_look_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("player")
	if sprite_2d:
		_base_sprite_scale = sprite_2d.scale
		_base_sprite_pos = sprite_2d.position
	AttackSprite.modulate.a = 0.0
	AttackArea2D.get_node("CollisionShape2D").disabled = true
	_create_shield_visual()

	AttackArea2D.area_entered.connect(_on_attack_area_entered)
	AttackArea2D.body_entered.connect(_on_attack_body_entered)

	# Atualizar checkpoint automatico da fase carregada e posicionar no ponto de retorno valido
	var pm := GameProgress.ensure(get_tree())
	if pm != null:
		var parent_scene := get_parent()
		var is_special: bool = (parent_scene != null and parent_scene.get("is_special_stage") == true)
		if not is_special:
			var scene_path := parent_scene.scene_file_path if parent_scene else ""
			var scene_stage_id := pm.get_stage_id_for_scene(scene_path)
			if not scene_stage_id.is_empty():
				if pm.is_stage_unlocked(scene_stage_id):
					pm.on_stage_loaded(scene_stage_id)
					global_position = pm.get_respawn_for_stage(scene_stage_id)
		# Anexar Kyra (Mascote Espiritual + HUD + Fontes de Energia Natural) e Atmosfera 2.5D automaticamente nas fases
		if parent_scene != null:
			KyraSystem.attach_to_stage(parent_scene, self)
			ExplorationSpawner.attach_to_stage(parent_scene, self)
			PowerupSpawner.attach_to_stage(parent_scene, self)
			BiomeAtmosphere25D.attach_to_stage(parent_scene, self)
	_configure_smooth_camera()
	var pwm := PowerupManager.ensure(get_tree())
	if pwm != null and pwm.hero_form_tier > 0:
		apply_hero_evolution_form(pwm.hero_form_tier, false)


func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if locked:
		var kpet := get_tree().get_first_node_in_group("kyra_pet") if get_tree() else null
		if is_instance_valid(kpet) and kpet.has_method("force_safe_dismount"):
			kpet.force_safe_dismount()
		velocity = Vector2.ZERO
		conveyor_velocity = 0.0
		wind_velocity = Vector2.ZERO
		_jump_buffer_timer = 0.0
		Attack_duration_timer = 0.0
		_dash_timer = 0.0
		_overcharge_strike_timer = 0.0
		if AttackSprite:
			AttackSprite.modulate.a = 0.0
		if AttackArea2D and AttackArea2D.has_node("CollisionShape2D"):
			AttackArea2D.get_node("CollisionShape2D").set_deferred("disabled", true)


func _physics_process(delta: float) -> void:
	_update_invulnerability(delta)
	_update_camera_shake(delta)

	if input_locked:
		velocity = Vector2.ZERO
		_shield_active = false
		_update_shield_visual()
		if frame_anim and frame_anim.has_animation("idle") and frame_anim.current_animation != "idle":
			frame_anim.play("idle")
		return

	if _stomp_grace_timer > 0.0:
		_stomp_grace_timer = maxf(0.0, _stomp_grace_timer - delta)
	if _pending_growth and not is_grown:
		try_grow(false)

	_update_shield(delta)

	var x_input: float = Input.get_axis("ui_left", "ui_right")
	var mount_mult: float = float(get_meta("kyra_speed_mult", 1.0))
	var pu_speed: float = PowerupManager.current.get_speed_multiplier() if PowerupManager.current != null else 1.0
	var prog_speed: float = ProgressionManager.current.get_speed_multiplier() if ProgressionManager.current != null else 1.0
	var move_cap := MAX_SPEED * minf(mount_mult * pu_speed * prog_speed, 1.54) * (0.45 if _shield_active else (0.78 if water_mode else 1.0))
	_aura_time += delta
	if _combo_window_timer > 0.0:
		_combo_window_timer = maxf(0.0, _combo_window_timer - delta)
		if _combo_window_timer <= 0.0:
			_combo_step = 0
	if hero_form_tier > 0 or (PowerupManager.current != null and not PowerupManager.current.active_buffs.is_empty()):
		queue_redraw()
	var accel_rate := (ACCELERATION * 0.65) if water_mode else ACCELERATION
	var fric_rate := (FRICTION * 0.55) if water_mode else FRICTION
	var velocity_weight_x: float = 1.0 - exp(-(accel_rate if x_input else fric_rate) * delta)
	velocity.x = lerp(velocity.x, x_input * move_cap, velocity_weight_x)

	if x_input:
		look_dir.x = x_input
	var y_input: float = Input.get_axis("ui_up", "ui_down")
	look_dir.y = y_input

	# Dash Energetico + Sobrecarga de Cristais
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	if _overcharge_strike_timer > 0.0:
		_overcharge_strike_timer = maxf(0.0, _overcharge_strike_timer - delta)

	if _dash_timer <= 0.0 and _dash_cooldown_timer <= 0.0 and Input.is_action_just_pressed("dash"):
		_start_dash(x_input)

	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity = Vector2(_dash_dir * DASH_SPEED, 0.0)
		_dash_ghost_timer -= delta
		if _dash_ghost_timer <= 0.0:
			_dash_ghost_timer = 0.04
			_spawn_dash_afterimage()
		move_and_slide()
		_attack_logic(delta)
		_animation(_dash_dir)
		return

	if water_mode:
		# Fisica subaquatica (Mundo 4 - Reino Aquatico): flutuabilidade, nado livre e mergulho controlado
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_up"):
			velocity.y = -156.0
			CombatVFX.play_jump_sfx(self)
		elif Input.is_action_pressed("ui_up") and velocity.y > -96.0:
			velocity.y = move_toward(velocity.y, -96.0, 260.0 * delta)
		elif Input.is_action_pressed("ui_down"):
			velocity.y = move_toward(velocity.y, 130.0, 280.0 * delta)
		else:
			velocity.y += (GRAVITY * gravity_scale) * delta
			velocity.y = minf(velocity.y, 92.0)
		velocity.x += conveyor_velocity
		velocity += wind_velocity * 60.0 * delta
		move_and_slide()
		_attack_logic(delta)
		_animation(x_input)
		return

	# Coyote Time, Jump Buffer, Salto Duplo e Salto de Parede (Arvore de Habilidades)
	var prog := ProgressionManager.current
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
		_air_jumps_left = 1 if (prog != null and prog.has_skill("mob_double_jump")) else 0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	# Deslizamento suave em paredes quando habilidade Agilidade em Paredes estiver ativa
	var on_wall_slide := (not is_on_floor()) and is_on_wall_only() and velocity.y > 0.0 and prog != null and prog.has_skill("mob_wall_slide")
	if on_wall_slide:
		velocity.y = minf(velocity.y, 68.0)

	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_up"):
		_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _jump_buffer_timer > 0.0:
		var mount_j := MountController.MOUNT_JUMP_MULTIPLIER if bool(get_meta("kyra_mounted", false)) else 1.0
		var pu_jump := PowerupManager.current.get_jump_multiplier() if PowerupManager.current != null else 1.0
		var prog_jump := prog.get_jump_multiplier() if prog != null else 1.0
		if _coyote_timer > 0.0:
			velocity.y = JUMP_HEIGHT * jump_height_scale * mount_j * pu_jump * prog_jump
			_jump_buffer_timer = 0.0
			_coyote_timer = 0.0
			_squash_vec = Vector2(0.86, 1.16)
			CombatVFX.play_jump_sfx(self)
		elif on_wall_slide:
			var wn := get_wall_normal()
			velocity.x = wn.x * 168.0
			velocity.y = JUMP_HEIGHT * 0.92 * jump_height_scale * prog_jump
			_jump_buffer_timer = 0.0
			CombatVFX.play_jump_sfx(self)
			CombatVFX.spawn_portal_burst(self, global_position, Color("#7dd3fc"))
		elif _air_jumps_left > 0:
			_air_jumps_left -= 1
			velocity.y = JUMP_HEIGHT * 0.90 * jump_height_scale * pu_jump * prog_jump
			_jump_buffer_timer = 0.0
			CombatVFX.play_jump_sfx(self)
			CombatVFX.spawn_portal_burst(self, global_position + Vector2(0.0, 6.0), Color("#fbbf24"))

	# Controle variavel da altura do pulo ao soltar o botao durante a subida
	var cut_mult := jump_cut_override if jump_cut_override > 0.0 else JUMP_CUT_MULTIPLIER
	if (Input.is_action_just_released("jump") or Input.is_action_just_released("ui_up")) and velocity.y < -100.0:
		velocity.y *= cut_mult

	velocity.y += (GRAVITY * gravity_scale) * delta if wind_velocity.y == 0.0 else 0.0
	velocity.x += conveyor_velocity
	velocity += wind_velocity * 60.0 * delta

	var pre_move_vy: float = velocity.y
	move_and_slide()
	_update_movement_juice(delta, x_input, pre_move_vy)
	_attack_logic(delta)
	_animation(x_input)


func is_invulnerable() -> bool:
	return _invuln_timer > 0.0 or _dash_timer > 0.0 or _stomp_grace_timer > 0.0


func is_shielding() -> bool:
	return _shield_active


func get_shield_energy_ratio() -> float:
	return clampf(_shield_energy / SHIELD_MAX_ENERGY, 0.0, 1.0)


func is_shield_blocking_from(source_pos: Vector2) -> bool:
	if not _shield_active or _shield_energy <= 0.05:
		return false
	var dx := source_pos.x - global_position.x
	var facing := 1.0 if look_dir.x >= 0.0 else -1.0
	return (dx * facing) >= -4.0


func on_shield_blocked() -> void:
	var prog := ProgressionManager.current
	var is_perfect := _shield_raise_timer <= 0.22 and prog != null and prog.has_skill("shd_perfect")
	last_guard_was_perfect = is_perfect
	if not is_perfect:
		_shield_energy = maxf(0.0, _shield_energy - 0.45)
		if _shield_energy <= 0.05:
			_shield_active = false
			_shield_lockout_timer = SHIELD_BREAK_COOLDOWN
	else:
		if prog != null:
			prog.award_xp("perfect_guard_%d" % Time.get_ticks_msec(), 10, 6, 2)
		CombatVFX.spawn_portal_burst(self, global_position, Color("#fbbf24"))
	var facing := 1.0 if look_dir.x >= 0.0 else -1.0
	velocity.x = -facing * (55.0 if is_perfect else 95.0)
	var extra_fort := 0.35 if (prog != null and prog.has_skill("shd_fortitude")) else 0.0
	_invuln_timer = maxf(_invuln_timer, (0.35 if is_perfect else 0.25) + extra_fort)
	CombatVFX.play_shield_block_sfx(self)
	CombatVFX.spawn_shield_block_spark(self, global_position + Vector2(facing * 9.0, -4.0), facing)
	add_camera_shake(1.6, 0.09)
	_update_shield_visual()


func _create_shield_visual() -> void:
	if _shield_visual != null:
		return
	_shield_visual = ColorRect.new()
	_shield_visual.name = "ShieldVisual"
	_shield_visual.size = Vector2(3.0, 14.0)
	_shield_visual.position = Vector2(7.0, -10.0)
	_shield_visual.color = Color(0.22, 0.82, 1.0, 0.82)
	_shield_visual.visible = false
	add_child(_shield_visual)


func _update_shield(delta: float) -> void:
	var cap_mult := ProgressionManager.current.get_shield_capacity_multiplier() if ProgressionManager.current != null else 1.0
	var max_sh := SHIELD_MAX_ENERGY * cap_mult
	if _shield_lockout_timer > 0.0:
		_shield_lockout_timer = maxf(0.0, _shield_lockout_timer - delta)
		_shield_active = false
		_shield_raise_timer = 0.0
	elif InputMap.has_action("shield") and Input.is_action_pressed("shield") and _dash_timer <= 0.0 and Attack_duration_timer <= 0.0 and _shield_energy > 0.05:
		if not _shield_active:
			_shield_raise_timer = 0.0
		else:
			_shield_raise_timer += delta
		_shield_active = true
		_shield_energy = maxf(0.0, _shield_energy - delta)
		if _shield_energy <= 0.0:
			_shield_active = false
			_shield_lockout_timer = SHIELD_BREAK_COOLDOWN
	else:
		_shield_active = false
		_shield_raise_timer = 0.0
		_shield_energy = minf(max_sh, _shield_energy + SHIELD_RECHARGE_RATE * cap_mult * delta)
	_update_shield_visual()


func _update_shield_visual() -> void:
	if not is_instance_valid(_shield_visual):
		return
	_shield_visual.visible = _shield_active
	if _shield_active:
		var facing := 1.0 if look_dir.x >= 0.0 else -1.0
		_shield_visual.position = Vector2(7.0 if facing > 0.0 else -10.0, -10.0)


func can_grow_safely() -> bool:
	# Evitar que o personagem fique preso no teto ao crescer
	return not test_move(global_transform, Vector2(0.0, -4.0))


func try_grow(silent: bool = false) -> bool:
	if is_grown:
		return false
	if not can_grow_safely():
		_pending_growth = true
		return false
	_pending_growth = false
	is_grown = true
	if sprite_2d:
		var target_sc := _base_sprite_scale * 1.25
		if silent:
			sprite_2d.scale = target_sc
		else:
			var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(sprite_2d, "scale", target_sc, 0.24)
	if not silent:
		CombatVFX.play_grow_sfx(self)
		CombatVFX.spawn_growth_burst(self, global_position + Vector2(0.0, -6.0))
	return true


func absorb_hit_with_growth() -> void:
	if not is_grown:
		return
	is_grown = false
	_pending_growth = false
	_invuln_timer = 1.0
	_hurt_anim_timer = 0.22
	if sprite_2d:
		var tw := create_tween()
		tw.tween_property(sprite_2d, "scale", _base_sprite_scale, 0.18)
	CombatVFX.play_shrink_sfx(self)
	add_camera_shake(2.0, 0.12)


func apply_hero_evolution_form(new_tier: int, animate: bool = true) -> bool:
	var clamped: int = clampi(new_tier, PowerupCatalog.HERO_FORM_NORMAL, PowerupCatalog.HERO_FORM_SPIRITUAL)
	# Regra obrigatoria Etapa 18/21: com Kyra acompanhando o protagonista, o crescimento fisico por moedas ocorre na Kyra;
	# o protagonista permanece com tamanho normal (1.0x) e recebe apenas melhorias espirituais (aura/sinergia)!
	var has_kyra: bool = is_inside_tree() and get_tree().get_first_node_in_group("kyra_pet") != null
	if not has_kyra and clamped > hero_form_tier and not can_grow_safely():
		return false
	hero_form_tier = clamped
	var mult: float = 1.0
	var tint := Color.WHITE
	if clamped == PowerupCatalog.HERO_FORM_AMPLIFIED:
		mult = 1.0 if has_kyra else 1.18
		tint = Color(0.92, 1.12, 0.98, 1.0)
	elif clamped == PowerupCatalog.HERO_FORM_SPIRITUAL:
		mult = 1.0 if has_kyra else 1.24
		tint = Color(1.12, 1.06, 0.85, 1.0)

	if sprite_2d:
		var target_sc := _base_sprite_scale * mult
		var target_pos := Vector2(_base_sprite_pos.x, _base_sprite_pos.y - (mult - 1.0) * 6.0)
		if not is_grown:
			if animate and not sprite_2d.scale.is_equal_approx(target_sc):
				var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(sprite_2d, "scale", target_sc, 0.24)
				tw.tween_property(sprite_2d, "position", target_pos, 0.24)
			else:
				sprite_2d.scale = target_sc
				sprite_2d.position = target_pos
		sprite_2d.self_modulate = tint
	queue_redraw()
	return true


func _draw() -> void:
	var pwm := PowerupManager.current
	# Aura visual da Evolucao do Personagem (Ampliada / Espiritual)
	if hero_form_tier >= PowerupCatalog.HERO_FORM_AMPLIFIED:
		var col := PowerupCatalog.get_form_color(hero_form_tier)
		var pulse := 0.24 + sin(_aura_time * 5.2) * 0.10
		var rad := 14.0 if hero_form_tier == PowerupCatalog.HERO_FORM_SPIRITUAL else 11.0
		draw_arc(Vector2(0.0, -4.0), rad, 0.0, TAU, 18, Color(col.r, col.g, col.b, pulse + 0.35), 1.4)
		if hero_form_tier == PowerupCatalog.HERO_FORM_SPIRITUAL:
			for i: int in range(3):
				var ang := _aura_time * 3.8 + float(i) * (TAU / 3.0)
				draw_circle(Vector2(cos(ang) * 13.0, -4.0 + sin(ang) * 8.0), 1.8, Color("#fef08a"))
	# Barreira visual do Cristal de Protecao
	if pwm != null and pwm.has_powerup("SHIELD_CRYSTAL"):
		draw_arc(Vector2(0.0, -3.0), 15.5, _aura_time * 2.0, _aura_time * 2.0 + TAU * 0.85, 20, Color(0.22, 0.82, 1.0, 0.88), 1.8)
	# Halo de ressonancia com Essencia da Kyra
	if pwm != null and pwm.has_powerup("KYRA_ESSENCE"):
		draw_arc(Vector2(0.0, -4.0), 17.0, -_aura_time * 3.0, -_aura_time * 3.0 + PI * 1.3, 18, Color(0.75, 0.52, 0.99, 0.80), 1.5)


func is_stomping_over(enemy: Node2D) -> bool:
	if enemy == null or not is_instance_valid(enemy):
		return false
	return velocity.y > 12.0 and global_position.y < enemy.global_position.y - 3.0


func try_stomp_enemy(enemy: Node2D) -> bool:
	if not is_stomping_over(enemy):
		return false
	if enemy.is_in_group("boss") or enemy.get("stompable") == false:
		return false
	_stomp_seq_id += 1
	_stomp_grace_timer = 0.16
	velocity.y = STOMP_BOUNCE_VELOCITY
	if enemy.has_method("take_attack_damage"):
		enemy.take_attack_damage(1, _stomp_seq_id)
	elif enemy.has_method("take_damage"):
		enemy.take_damage(1)
	CombatVFX.play_stomp_sfx(self)
	CombatVFX.spawn_stomp_burst(self, enemy.global_position + Vector2(0.0, -6.0))
	add_camera_shake(1.2, 0.07)
	return true


func is_dashing() -> bool:
	return _dash_timer > 0.0


func get_effective_dash_cooldown() -> float:
	var pm := GameProgress.current
	var crystals := pm.get_total_collected_crystals() if pm != null else 0
	var tiers := mini(6, crystals / 4)
	return maxf(DASH_COOLDOWN_MIN, DASH_COOLDOWN_BASE - float(tiers) * 0.05)


func get_dash_cooldown_ratio() -> float:
	if _dash_cooldown_timer <= 0.0:
		return 1.0
	var max_cd := get_effective_dash_cooldown()
	return clampf(1.0 - (_dash_cooldown_timer / maxf(0.01, max_cd)), 0.0, 1.0)


func has_crystal_overcharge() -> bool:
	var pm := GameProgress.current
	return pm != null and pm.get_total_collected_crystals() >= OVERCHARGE_CRYSTAL_THRESHOLD


func is_overcharge_strike_ready() -> bool:
	return _overcharge_strike_timer > 0.0 and has_crystal_overcharge()


func _start_dash(x_input: float) -> void:
	_dash_dir = signf(x_input) if absf(x_input) > 0.1 else (1.0 if look_dir.x >= 0.0 else -1.0)
	look_dir.x = _dash_dir
	_dash_timer = DASH_DURATION
	_dash_cooldown_timer = get_effective_dash_cooldown()
	_dash_ghost_timer = 0.0
	var overcharged := has_crystal_overcharge()
	if overcharged:
		_overcharge_strike_timer = OVERCHARGE_WINDOW
	CombatVFX.play_dash_sfx(self, overcharged)
	CombatVFX.spawn_dash_burst(self, global_position + Vector2(0.0, -4.0), _dash_dir, overcharged)
	_spawn_dash_afterimage()
	var pm := GameProgress.current
	if pm != null:
		pm.unlock_achievement("first_dash")


func _spawn_dash_afterimage() -> void:
	if sprite_2d == null or sprite_2d.texture == null or get_parent() == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite_2d.texture
	ghost.hframes = sprite_2d.hframes
	ghost.vframes = sprite_2d.vframes
	ghost.frame = sprite_2d.frame
	ghost.flip_h = _dash_dir < 0.0
	ghost.offset = sprite_2d.offset
	ghost.global_position = sprite_2d.global_position
	ghost.global_scale = sprite_2d.global_scale
	ghost.z_index = z_index - 1
	ghost.modulate = Color(0.95, 0.85, 0.30, 0.60) if has_crystal_overcharge() else Color(0.30, 0.85, 1.0, 0.55)
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ghost.queue_free)


func is_attacking() -> bool:
	return Attack_duration_timer > 0.0


func respawn_at(target_position: Vector2) -> void:
	global_position = target_position
	velocity = Vector2.ZERO
	conveyor_velocity = 0.0
	wind_velocity = Vector2.ZERO
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_invuln_timer = INVULNERABILITY_DURATION
	_hurt_anim_timer = 0.24
	_dash_timer = 0.0
	_dash_cooldown_timer = 0.0
	_overcharge_strike_timer = 0.0
	Attack_duration_timer = 0.0
	_attack_cooldown_timer = 0.0
	AttackSprite.modulate.a = 0.0
	AttackArea2D.get_node("CollisionShape2D").disabled = true
	if sprite_2d:
		sprite_2d.modulate.a = 0.5
	CombatVFX.play_hurt_sfx(self)
	add_camera_shake(2.6, 0.14)


func add_camera_shake(strength: float, duration: float) -> void:
	if not GameSettings.is_screen_shake_enabled():
		return
	if strength <= 0.0 or duration <= 0.0:
		return
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(_shake_duration, duration)
	_shake_timer = maxf(_shake_timer, duration)
	_shake_active = true


func _configure_smooth_camera() -> void:
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 7.5


func _update_movement_juice(delta: float, x_input: float, pre_move_vy: float = 0.0) -> void:
	var now_floor := is_on_floor()
	if now_floor and not _was_on_floor and not water_mode and pre_move_vy > 110.0:
		_squash_vec = Vector2(1.16, 0.86)
		CombatVFX.play_land_sfx(self)
		CombatVFX.spawn_landing_dust(self, global_position + Vector2(0.0, 8.0))
	_was_on_floor = now_floor

	# Passos sutis ao correr no solo
	if now_floor and absf(x_input) > 0.25 and absf(velocity.x) > 45.0:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.26
			CombatVFX.play_footstep_sfx(self)
	else:
		_footstep_timer = minf(_footstep_timer, 0.08)

	# Relaxamento suave do squash & stretch preservando escala de evolucao/crescimento
	if not _squash_vec.is_equal_approx(Vector2.ONE):
		_squash_vec = _squash_vec.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
		if _squash_vec.distance_to(Vector2.ONE) < 0.01:
			_squash_vec = Vector2.ONE
		if sprite_2d and not is_grown:
			var has_kyra := is_inside_tree() and get_tree().get_first_node_in_group("kyra_pet") != null
			var evo_m := 1.0
			if not has_kyra:
				if hero_form_tier == PowerupCatalog.HERO_FORM_AMPLIFIED:
					evo_m = 1.18
				elif hero_form_tier == PowerupCatalog.HERO_FORM_SPIRITUAL:
					evo_m = 1.24
			sprite_2d.scale = Vector2(_base_sprite_scale.x * evo_m * _squash_vec.x, _base_sprite_scale.y * evo_m * _squash_vec.y)


func _update_camera_shake(delta: float) -> void:
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		_shake_active = false
		_shake_timer = 0.0
		return

	# Look-ahead suave 2.5D ao correr + zoom sutil em montaria (retorna limpo para Vector2.ZERO quando parado)
	var parent_path: String = get_parent().scene_file_path if get_parent() else ""
	var in_boss_arena: bool = parent_path.contains("boss_arena")
	if not in_boss_arena:
		var target_look := Vector2((1.0 if look_dir.x >= 0.0 else -1.0) * 14.0, 0.0) if absf(velocity.x) > 25.0 else Vector2.ZERO
		_cam_look_offset = _cam_look_offset.lerp(target_look, minf(1.0, delta * 5.0))
		if target_look == Vector2.ZERO and _cam_look_offset.length() < 0.25:
			_cam_look_offset = Vector2.ZERO
		var target_zoom := Vector2(0.94, 0.94) if bool(get_meta("kyra_mounted", false)) else Vector2.ONE
		cam.zoom = cam.zoom.lerp(target_zoom, minf(1.0, delta * 3.5))
	else:
		_cam_look_offset = Vector2.ZERO

	var shake_off := Vector2.ZERO
	if _shake_active:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		if _shake_timer <= 0.0 or not GameSettings.is_screen_shake_enabled():
			_shake_strength = 0.0
			_shake_duration = 0.0
			_shake_active = false
		else:
			var ratio := _shake_timer / maxf(0.001, _shake_duration)
			var mag := _shake_strength * ratio
			shake_off = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))

	cam.offset = _cam_look_offset + shake_off


func _update_invulnerability(delta: float) -> void:
	if _hurt_anim_timer > 0.0:
		_hurt_anim_timer = maxf(0.0, _hurt_anim_timer - delta)
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		if sprite_2d:
			if _invuln_timer == 0.0:
				sprite_2d.modulate.a = 1.0
			else:
				sprite_2d.modulate.a = 0.45 if int(_invuln_timer * 18.0) % 2 == 0 else 1.0


func _attack_logic(delta: float) -> void:
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)

	if Attack_duration_timer == 0.0:
		if not _shield_active and _attack_cooldown_timer <= 0.0 and Input.is_action_just_pressed("attack"):
			_start_attack()
	else:
		Attack_duration_timer = maxf(0.0, Attack_duration_timer - delta)
		if Attack_duration_timer == 0.0:
			AttackArea2D.get_node("CollisionShape2D").disabled = true
			if not _attack_hit_any:
				var whiff_dir := 1.0 if look_dir.x >= 0.0 else -1.0
				CombatVFX.spawn_miss_whiff(self, AttackSprite.global_position, whiff_dir)


func _start_attack() -> void:
	if look_dir.y != 0 and (look_dir.y < 0 or !is_on_floor()):
		AttackParent.rotation_degrees = 90 if look_dir.y > 0 else -90
	else:
		AttackParent.rotation_degrees = 0 if look_dir.x > 0 else 180

	_attack_sequence_id += 1
	_attack_hit_any = false
	var prog := ProgressionManager.current
	if prog != null and prog.has_skill("swd_combo"):
		_combo_step = (_combo_step % 3) + 1 if _combo_window_timer > 0.0 else 1
		_combo_window_timer = 0.65
	else:
		_combo_step = 1
	_attack_is_charged = prog != null and prog.has_skill("swd_charged") and _attack_hold_time >= 0.40
	_attack_hold_time = 0.0
	_attack_is_overcharged = is_overcharge_strike_ready()
	if _attack_is_overcharged:
		_overcharge_strike_timer = 0.0
	hit_enemies.clear()
	AttackArea2D.get_node("CollisionShape2D").disabled = false
	Attack_duration_timer = TotalAttackDuration
	_attack_cooldown_timer = ATTACK_COOLDOWN * (0.85 if _combo_step < 3 and prog != null and prog.has_skill("swd_combo") else 1.0)
	AttackSprite.position.x = 0.0
	var combo_fin := (_combo_step == 3 or _attack_is_charged)
	AttackSprite.modulate = Color(1.0, 0.92, 0.35, 0.0) if (_attack_is_overcharged or combo_fin) else Color(1.0, 1.0, 1.0, 0.0)
	AttackSprite.scale = Vector2(1.25, 1.25) if (_attack_is_overcharged or combo_fin) else Vector2.ONE
	if combo_fin and prog != null and prog.has_skill("swd_wave"):
		CombatVFX.spawn_portal_burst(self, global_position + Vector2((1.0 if look_dir.x >= 0.0 else -1.0) * 18.0, -4.0), Color("#38bdf8"))

	CombatVFX.play_attack_sfx(self)
	CombatVFX.spawn_sword_arc_vfx(self, global_position + Vector2((1.0 if look_dir.x >= 0.0 else -1.0) * 14.0, -4.0), look_dir.x, _attack_is_overcharged or combo_fin)

	var attack_pos_tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	attack_pos_tween.tween_property(AttackSprite, "position:x", attack_distance, TotalAttackDuration)
	var attack_modulate_tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	attack_modulate_tween.tween_property(AttackSprite, "modulate:a", 1.0, TotalAttackDuration * 0.12)
	attack_modulate_tween.chain().tween_property(AttackSprite, "modulate:a", 0.0, TotalAttackDuration * 0.88)


func _animation(x_input: float) -> void:
	$Sprite2D.flip_h = false if look_dir.x > 0 else true

	if _hurt_anim_timer > 0.0 and frame_anim.has_animation("hurt"):
		frame_anim.speed_scale = 1.0
		if frame_anim.current_animation != "hurt":
			frame_anim.play("hurt")
		return

	if Attack_duration_timer > 0.0 and frame_anim.has_animation("attack"):
		frame_anim.speed_scale = 1.0
		if frame_anim.current_animation != "attack":
			frame_anim.play("attack")
		return

	if _dash_timer > 0.0 and frame_anim.has_animation("jump"):
		frame_anim.speed_scale = 1.3
		if frame_anim.current_animation != "jump":
			frame_anim.play("jump")
		return

	if is_on_floor():
		if absf(x_input) > 0.05:
			frame_anim.speed_scale = 1.30 if absf(velocity.x) > MAX_SPEED * 0.92 else 1.0
			frame_anim.play("walk")
		else:
			frame_anim.speed_scale = 1.0
			frame_anim.play("idle")
	else:
		frame_anim.speed_scale = 1.0
		frame_anim.play("fall" if velocity.y > 0 else "jump")


func _apply_hit_to_enemy(enemy: Node2D) -> void:
	if enemy == null or enemy == self or not is_instance_valid(enemy):
		return
	if enemy in hit_enemies:
		return
	if not enemy.has_method("take_damage"):
		return

	hit_enemies.append(enemy)
	_attack_hit_any = true
	var dmg := attack_damage
	var applied_overcharge := false
	if _attack_is_overcharged and not enemy.is_in_group("boss"):
		dmg = attack_damage + 1
		applied_overcharge = true
	if PowerupManager.current != null and not enemy.is_in_group("boss"):
		dmg += PowerupManager.current.get_bonus_melee_damage()
	if ProgressionManager.current != null and not enemy.is_in_group("boss"):
		dmg += ProgressionManager.current.get_melee_damage_bonus()
		if _combo_step == 3 or _attack_is_charged:
			dmg += 1
		# Ataque descendente aereo com impulso (Pogo) quando habilidade ativa
		if (not is_on_floor()) and look_dir.y > 0.0 and ProgressionManager.current.has_skill("swd_air_pogo"):
			velocity.y = -210.0

	if enemy.has_method("take_attack_damage_from"):
		enemy.take_attack_damage_from(dmg, _attack_sequence_id, global_position)
	elif enemy.has_method("take_attack_damage"):
		enemy.take_attack_damage(dmg, _attack_sequence_id)
	else:
		enemy.take_damage(dmg)

	var hit_dir := 1.0 if look_dir.x >= 0.0 else -1.0
	if applied_overcharge:
		CombatVFX.spawn_overcharge_hit_spark(self, enemy.global_position + Vector2(0.0, -8.0), hit_dir)
		CombatVFX.trigger_hitstop(self, 0.030)
		add_camera_shake(2.2, 0.11)
	else:
		CombatVFX.spawn_hit_spark(self, enemy.global_position + Vector2(0.0, -8.0), hit_dir)
		if _combo_step == 3 or _attack_is_charged:
			CombatVFX.trigger_hitstop(self, 0.024)
		add_camera_shake(1.4, 0.08)
	CombatVFX.play_hit_sfx(self)


func _on_attack_area_entered(area: Area2D) -> void:
	if area.is_in_group("reward_block_area"):
		var blk := area.get_parent()
		if blk != null and blk.has_method("shatter"):
			blk.shatter(self)
			return
	if area.is_in_group("enemy_hurtbox"):
		var enemy = area.get_parent()
		if enemy is Node2D:
			_apply_hit_to_enemy(enemy)


func _on_attack_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		_apply_hit_to_enemy(body)
