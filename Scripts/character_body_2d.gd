extends CharacterBody2D

# Referencia centralizada permanente dos sprites 2D classicos do protagonista Android (CC BY 3.0)
const CLASSIC_2D_BODY_TEX: Texture2D = preload("res://pastas/player/android/android_player.png")
const CLASSIC_2D_SLASH_TEX: Texture2D = preload("res://pastas/player/android/android_slash.png")
const BASE_2D_SCALE: Vector2 = Vector2.ONE
const BASE_2D_OFFSET: Vector2 = Vector2(0.0, -4.0)
const GROWN_2D_OFFSET: Vector2 = Vector2(0.0, -5.0)

@onready var frame_anim: AnimationPlayer = $Sprite2D/frame_anim
@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var AttackParent: Node2D = $Attack
@onready var AttackSprite: Sprite2D = $Attack/Sprite2D
@onready var AttackArea2D: Area2D = $Attack/Sprite2D/AttackArea2D

const MAX_SPEED: float = 150.0
const ACCELERATION: float = 20.0
const FRICTION: float = 24.5
const JUMP_HEIGHT: float = -250.0
const GRAVITY: float = 870.0
const jump_pad_height: float = -500.0

const COYOTE_TIME: float = 0.11
const JUMP_BUFFER_TIME: float = 0.11
const WALL_COYOTE_TIME: float = 0.09
const JUMP_CUT_MULTIPLIER: float = 0.60
const INVULNERABILITY_DURATION: float = 0.80
const ATTACK_COOLDOWN: float = 0.28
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
var attack_distance: float = 14.0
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
var _base_sprite_scale: Vector2 = BASE_2D_SCALE
var _was_on_floor: bool = true
var _land_squash_tween: Tween = null
var _air_jumps_left: int = 1
var _wall_slide_active: bool = false
var _wall_coyote_timer: float = 0.0
var _last_wall_normal_x: float = 0.0
var _footstep_timer: float = 0.0
var _combo_step: int = 0
var _combo_window_timer: float = 0.0
var _attack_hold_time: float = 0.0
var _charge_ready: bool = false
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


func _ready() -> void:
	add_to_group("player")
	_enforce_classic_2d_visuals()
	AttackSprite.modulate.a = 0.0
	AttackArea2D.get_node("CollisionShape2D").disabled = true
	_create_shield_visual()

	AttackArea2D.area_entered.connect(_on_attack_area_entered)
	AttackArea2D.body_entered.connect(_on_attack_body_entered)

	# Atualizar checkpoint automatico da fase carregada e posicionar no ponto de retorno valido
	var pm := GameProgress.ensure(get_tree())
	if pm != null:
		if not pm.customization_changed.is_connected(_on_customization_changed):
			pm.customization_changed.connect(_on_customization_changed)
		var parent_scene := get_parent()
		var is_special: bool = (parent_scene != null and parent_scene.get("is_special_stage") == true)
		if not is_special:
			var scene_path := parent_scene.scene_file_path if parent_scene else ""
			var scene_stage_id := pm.get_stage_id_for_scene(scene_path)
			if not scene_stage_id.is_empty():
				if pm.is_stage_unlocked(scene_stage_id):
					pm.on_stage_loaded(scene_stage_id)
					global_position = pm.get_respawn_for_stage(scene_stage_id)
			if pm.is_player_grown and not pm.has_active_mascot():
				call_deferred("try_grow", true)
		if parent_scene != null:
			KyraSystem.attach_to_stage(parent_scene, self)
	ExplorationSpawner.attach_to_stage(get_parent(), self)


func _exit_tree() -> void:
	var pm := GameProgress.current
	if pm != null and pm.customization_changed.is_connected(_on_customization_changed):
		pm.customization_changed.disconnect(_on_customization_changed)


func _on_customization_changed(_skin_id: String, _mascot_id: String) -> void:
	_apply_equipped_skin()


func _apply_equipped_skin() -> void:
	var pm := GameProgress.current
	if sprite_2d != null:
		var sid := pm.selected_skin_id if pm != null else "classic_green"
		CustomizationCatalog.apply_skin_to_canvas_item(sprite_2d, sid)


func _enforce_classic_2d_visuals() -> void:
	_base_sprite_scale = BASE_2D_SCALE
	if sprite_2d:
		sprite_2d.texture = CLASSIC_2D_BODY_TEX
		sprite_2d.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite_2d.hframes = 4
		sprite_2d.vframes = 5
		sprite_2d.scale = _base_sprite_scale * (1.25 if is_grown else 1.0)
		sprite_2d.offset = GROWN_2D_OFFSET if is_grown else BASE_2D_OFFSET
		_apply_equipped_skin()
	if AttackSprite:
		AttackSprite.texture = CLASSIC_2D_SLASH_TEX
		AttackSprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func get_active_sprite_texture_path() -> String:
	if sprite_2d and sprite_2d.texture:
		return sprite_2d.texture.resource_path
	return ""


func play_victory_pose() -> void:
	if frame_anim and frame_anim.has_animation("jump"):
		frame_anim.speed_scale = 0.7
		frame_anim.play("jump")


func play_death_pose() -> void:
	if frame_anim and frame_anim.has_animation("death"):
		frame_anim.speed_scale = 1.0
		frame_anim.play("death")


func _trigger_landing_settle() -> void:
	if sprite_2d == null:
		return
	var target_sc := _base_sprite_scale * (1.25 if is_grown else 1.0)
	if is_instance_valid(_land_squash_tween):
		_land_squash_tween.kill()
	sprite_2d.scale = Vector2(target_sc.x * 1.12, target_sc.y * 0.88)
	_land_squash_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_land_squash_tween.tween_property(sprite_2d, "scale", target_sc, 0.11)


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

	if _combo_window_timer > 0.0:
		_combo_window_timer = maxf(0.0, _combo_window_timer - delta)
		if _combo_window_timer <= 0.0:
			_combo_step = 0

	var x_input: float = Input.get_axis("ui_left", "ui_right")
	var mount_mult: float = clampf(float(get_meta("kyra_speed_mult", 1.0)), 1.0, 1.48)
	var move_cap := MAX_SPEED * mount_mult * (0.45 if _shield_active else (0.78 if water_mode else 1.0))
	var air_factor := 0.88 if (not is_on_floor() and not water_mode) else 1.0
	var accel_rate := ((ACCELERATION * 0.65) if water_mode else ACCELERATION) * air_factor
	var fric_rate := ((FRICTION * 0.55) if water_mode else FRICTION) * air_factor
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
			_dash_ghost_timer = 0.045 if GameSettings.is_low_perf_mode() else 0.04
			_spawn_dash_afterimage()
		move_and_slide()
		if is_on_wall() and _dash_timer > 0.04:
			# Evita ficar pressionando a parede durante o Dash
			_dash_timer = 0.0
			velocity.x = 0.0
		_attack_logic(delta)
		_animation(_dash_dir)
		queue_redraw()
		return

	if water_mode:
		# Fisica subaquatica (Mundo 4 - Reino Aquatico): flutuabilidade, nado livre e mergulho controlado
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_up"):
			velocity.y = -156.0
			CombatVFX.play_jump_sfx(self)
			GameSettings.trigger_haptic_event("jump")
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

	# Coyote Time, Jump Buffer, Pulo Duplo, Wall Slide e Wall Jump (com janela de parede tolerante)
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
		_air_jumps_left = 1
		_wall_slide_active = false
		_wall_coyote_timer = 0.0
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	_wall_slide_active = (not is_on_floor()) and is_on_wall_only() and velocity.y > 0.0
	if _wall_slide_active:
		velocity.y = minf(velocity.y, 66.0)
		_wall_coyote_timer = WALL_COYOTE_TIME
		_last_wall_normal_x = get_wall_normal().x
	elif _wall_coyote_timer > 0.0:
		_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)

	# Pulo exclusivamente via acao dedicada "jump" (Cima no D-Pad/teclado NAO dispara pulo automatico em terra)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _jump_buffer_timer > 0.0:
		var mount_j := clampf(float(get_meta("kyra_jump_mult", 1.0)), 1.0, 1.25) if bool(get_meta("kyra_mounted", false)) else 1.0
		if _coyote_timer > 0.0:
			velocity.y = JUMP_HEIGHT * jump_height_scale * mount_j
			_jump_buffer_timer = 0.0
			_coyote_timer = 0.0
			CombatVFX.play_jump_sfx(self)
			GameSettings.trigger_haptic_event("jump")
		elif _wall_slide_active or _wall_coyote_timer > 0.0:
			var wn_x := get_wall_normal().x if _wall_slide_active else _last_wall_normal_x
			if absf(wn_x) < 0.1:
				wn_x = -1.0 if look_dir.x >= 0.0 else 1.0
			velocity.x = wn_x * 168.0
			velocity.y = JUMP_HEIGHT * 0.92 * jump_height_scale
			look_dir.x = signf(wn_x)
			_wall_slide_active = false
			_wall_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			CombatVFX.play_jump_sfx(self)
			GameSettings.trigger_haptic_event("jump")
			CombatVFX.spawn_portal_burst(self, global_position, Color("#7dd3fc"))
		elif _air_jumps_left > 0:
			_air_jumps_left -= 1
			var dbl_scale := 0.72 if jump_height_scale > 1.5 else 0.90
			velocity.y = JUMP_HEIGHT * dbl_scale * jump_height_scale * mount_j
			_jump_buffer_timer = 0.0
			CombatVFX.play_jump_sfx(self)
			GameSettings.trigger_haptic_event("jump")
			CombatVFX.spawn_portal_burst(self, global_position + Vector2(0.0, 6.0), Color("#38bdf8"))

	# Controle variavel da altura do pulo ao soltar o botao dedicado durante a subida
	var cut_mult := jump_cut_override if jump_cut_override > 0.0 else JUMP_CUT_MULTIPLIER
	if Input.is_action_just_released("jump") and velocity.y < -100.0:
		velocity.y *= cut_mult

	# Correcao suave de quina no teto: impede travar em quinas por 2-3 px durante salto ascendente
	if velocity.y < -40.0 and test_move(global_transform, Vector2(0.0, -2.0)):
		if not test_move(global_transform.translated(Vector2(3.0, 0.0)), Vector2(0.0, -2.0)):
			global_position.x += 3.0
		elif not test_move(global_transform.translated(Vector2(-3.0, 0.0)), Vector2(0.0, -2.0)):
			global_position.x -= 3.0

	velocity.y += (GRAVITY * gravity_scale) * delta if wind_velocity.y == 0.0 else 0.0
	velocity.x += conveyor_velocity
	velocity += wind_velocity * 60.0 * delta

	move_and_slide()
	if is_on_floor() and absf(velocity.x) > 35.0 and not _shield_active:
		_footstep_timer -= delta
		if _footstep_timer <= 0.0:
			_footstep_timer = 0.28
			CombatVFX.play_footstep_sfx(self)
	else:
		_footstep_timer = 0.06
	_attack_logic(delta)
	_animation(x_input)
	queue_redraw()


func _draw() -> void:
	# Sombra suave de contato no solo (apenas visual 2D leve, melhora leitura espacial sem custo de textura)
	if is_on_floor() and not water_mode:
		var sw := 6.5 if is_grown else 5.2
		draw_rect(Rect2(-sw, 3.0, sw * 2.0, 2.0), Color(0.0, 0.0, 0.0, 0.32))
	elif not water_mode:
		draw_rect(Rect2(-3.2, 4.0, 6.4, 1.5), Color(0.0, 0.0, 0.0, 0.16))


func grant_brief_invuln(duration: float = 0.55) -> void:
	_invuln_timer = maxf(_invuln_timer, duration)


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
	# Guarda Perfeita (Etapa 25): levantar escudo ate 0.22s antes do impacto reduz gasto a metade, reflete projeteis e da contra-impulso
	var is_perfect := _shield_raise_timer <= 0.22
	last_guard_was_perfect = is_perfect
	var drain_amt := 0.22 if is_perfect else 0.45
	_shield_energy = maxf(0.0, _shield_energy - drain_amt)
	if _shield_energy <= 0.05:
		_shield_active = false
		_shield_lockout_timer = SHIELD_BREAK_COOLDOWN
	if is_perfect:
		CombatVFX.play_combo_chime_sfx(self, 3)
		CombatVFX.spawn_portal_burst(self, global_position, Color("#fbbf24"))
	var facing := 1.0 if look_dir.x >= 0.0 else -1.0
	velocity.x = -facing * (55.0 if is_perfect else 95.0)
	_invuln_timer = maxf(_invuln_timer, 0.38 if is_perfect else 0.25)
	CombatVFX.play_shield_block_sfx(self)
	GameSettings.trigger_haptic_event("shield")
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
		_shield_energy = minf(SHIELD_MAX_ENERGY, _shield_energy + SHIELD_RECHARGE_RATE * delta)
	_update_shield_visual()


func _update_shield_visual() -> void:
	if not is_instance_valid(_shield_visual):
		return
	_shield_visual.visible = _shield_active
	if _shield_active:
		var facing := 1.0 if look_dir.x >= 0.0 else -1.0
		_shield_visual.position = Vector2(7.0 if facing > 0.0 else -10.0, -10.0)
		# Brilho dourado sutil durante a janela ativa de Guarda Perfeita (<= 0.22s)
		_shield_visual.color = Color(0.99, 0.85, 0.25, 0.92) if _shield_raise_timer <= 0.22 else Color(0.22, 0.82, 1.0, 0.82)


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
	var target_sc := _base_sprite_scale * 1.25
	if sprite_2d:
		if silent:
			sprite_2d.scale = target_sc
			sprite_2d.offset = GROWN_2D_OFFSET
		else:
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(sprite_2d, "scale", target_sc, 0.24)
			tw.tween_property(sprite_2d, "offset", GROWN_2D_OFFSET, 0.24)
	if not silent:
		CombatVFX.play_grow_sfx(self)
		CombatVFX.spawn_growth_burst(self, global_position + Vector2(0.0, -6.0))
	if ExplorationManager.current != null:
		ExplorationManager.current.on_hero_grown()
	return true


func absorb_hit_with_growth() -> void:
	if not is_grown:
		return
	is_grown = false
	_pending_growth = false
	_invuln_timer = 1.0
	_hurt_anim_timer = 0.22
	if sprite_2d:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(sprite_2d, "scale", _base_sprite_scale, 0.18)
		tw.tween_property(sprite_2d, "offset", BASE_2D_OFFSET, 0.18)
	CombatVFX.play_shrink_sfx(self)
	GameSettings.trigger_haptic_event("damage")
	add_camera_shake(2.0, 0.12)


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
	GameSettings.trigger_haptic_event("dash")
	CombatVFX.spawn_dash_burst(self, global_position + Vector2(0.0, -4.0), _dash_dir, overcharged)
	_spawn_dash_afterimage()
	var pm := GameProgress.current
	if pm != null:
		pm.unlock_achievement("first_dash")


func _spawn_dash_afterimage() -> void:
	if sprite_2d == null or sprite_2d.texture == null or get_parent() == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = CLASSIC_2D_BODY_TEX
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var pm := GameProgress.current
	if pm != null:
		CustomizationCatalog.apply_skin_to_canvas_item(ghost, pm.selected_skin_id)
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
	# Evitar que o personagem fique embutido no chao/parede ao reaparecer
	for _nudge in range(4):
		if not test_move(global_transform, Vector2.ZERO):
			break
		global_position.y -= 2.0
	velocity = Vector2.ZERO
	conveyor_velocity = 0.0
	wind_velocity = Vector2.ZERO
	_coyote_timer = 0.0
	_wall_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_air_jumps_left = 1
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
	# Recuperar mascote ativo junto ao jogador apos morte/respawn (sem ficar preso no buraco)
	var kpet := get_tree().get_first_node_in_group("kyra_pet") if get_tree() else null
	if is_instance_valid(kpet) and kpet.has_method("recover_to_player"):
		kpet.recover_to_player()
	CombatVFX.play_hurt_sfx(self)
	GameSettings.trigger_haptic_event("damage")
	add_camera_shake(2.6, 0.14)


func add_camera_shake(strength: float, duration: float) -> void:
	if strength <= 0.0 or duration <= 0.0:
		return
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(_shake_duration, duration)
	_shake_timer = maxf(_shake_timer, duration)
	_shake_active = true


func _update_camera_shake(delta: float) -> void:
	if not _shake_active:
		return
	var cam := get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		_shake_active = false
		_shake_timer = 0.0
		return
	_shake_timer = maxf(0.0, _shake_timer - delta)
	if _shake_timer <= 0.0:
		cam.offset = Vector2.ZERO
		_shake_strength = 0.0
		_shake_duration = 0.0
		_shake_active = false
	else:
		var ratio := _shake_timer / maxf(0.001, _shake_duration)
		var mag := _shake_strength * ratio
		cam.offset = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))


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

	# Carga continua ao segurar o botao de ataque para Golpe Carregado
	if Input.is_action_pressed("attack") and not _shield_active:
		_attack_hold_time += delta
		if _attack_hold_time >= 0.42 and not _charge_ready:
			_charge_ready = true
			CombatVFX.spawn_hit_spark(self, global_position + Vector2(0.0, -6.0), look_dir.x)
	elif Input.is_action_just_released("attack"):
		var release_charged := _charge_ready
		_attack_hold_time = 0.0
		_charge_ready = false
		if release_charged and not _shield_active and Attack_duration_timer == 0.0:
			_start_attack(true)
			return
	else:
		_attack_hold_time = 0.0
		_charge_ready = false

	if Attack_duration_timer == 0.0:
		if not _shield_active and _attack_cooldown_timer <= 0.0 and Input.is_action_just_pressed("attack"):
			_start_attack(false)
	else:
		Attack_duration_timer = maxf(0.0, Attack_duration_timer - delta)
		if Attack_duration_timer == 0.0:
			AttackArea2D.get_node("CollisionShape2D").disabled = true
			if not _attack_hit_any:
				var whiff_dir := 1.0 if look_dir.x >= 0.0 else -1.0
				CombatVFX.spawn_miss_whiff(self, AttackSprite.global_position, whiff_dir)


func _start_attack(force_charged: bool = false) -> void:
	if look_dir.y != 0 and (look_dir.y < 0 or !is_on_floor()):
		AttackParent.rotation_degrees = 90 if look_dir.y > 0 else -90
	else:
		AttackParent.rotation_degrees = 0 if look_dir.x > 0 else 180

	_attack_sequence_id += 1
	_attack_hit_any = false
	_attack_is_charged = force_charged
	if force_charged:
		_combo_step = 3
		_combo_window_timer = 0.0
	else:
		_combo_step = (_combo_step % 3) + 1 if _combo_window_timer > 0.0 else 1
		_combo_window_timer = 0.65
	_attack_is_overcharged = is_overcharge_strike_ready()
	if _attack_is_overcharged:
		_overcharge_strike_timer = 0.0
	hit_enemies.clear()
	AttackArea2D.get_node("CollisionShape2D").disabled = false
	Attack_duration_timer = TotalAttackDuration
	_attack_cooldown_timer = ATTACK_COOLDOWN * (0.85 if (_combo_step < 3 and not force_charged) else 1.0)
	AttackSprite.position.x = 0.0
	var empowered := _attack_is_overcharged or _combo_step == 3 or _attack_is_charged
	AttackSprite.modulate = Color(1.0, 0.92, 0.35, 0.0) if empowered else Color(1.0, 1.0, 1.0, 0.0)
	AttackSprite.scale = Vector2(1.25, 1.25) if empowered else Vector2(1.0, 1.0)

	CombatVFX.play_attack_sfx(self)
	if _combo_step == 3 or _attack_is_charged:
		CombatVFX.play_combo_chime_sfx(self, _combo_step)
	CombatVFX.spawn_sword_arc_vfx(self, global_position + Vector2((1.0 if look_dir.x >= 0.0 else -1.0) * 14.0, -4.0), look_dir.x, empowered)
	GameSettings.trigger_haptic_event("attack")

	var attack_pos_tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	attack_pos_tween.tween_property(AttackSprite, "position:x", attack_distance, TotalAttackDuration)
	var attack_modulate_tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	attack_modulate_tween.tween_property(AttackSprite, "modulate:a", 1.0, TotalAttackDuration * 0.12)
	attack_modulate_tween.chain().tween_property(AttackSprite, "modulate:a", 0.0, TotalAttackDuration * 0.88)


func _animation(x_input: float) -> void:
	$Sprite2D.flip_h = false if look_dir.x > 0 else true

	var on_ground := is_on_floor()
	if on_ground and not _was_on_floor and not water_mode and _dash_timer <= 0.0:
		_trigger_landing_settle()
		CombatVFX.play_land_sfx(self)
		CombatVFX.spawn_landing_dust(self, global_position + Vector2(0.0, 8.0))
	_was_on_floor = on_ground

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

	if _dash_timer > 0.0 and frame_anim.has_animation("walk"):
		frame_anim.speed_scale = 1.65
		frame_anim.play("walk")
		return

	if on_ground:
		if absf(x_input) > 0.05:
			var speed_ratio := clampf(absf(velocity.x) / maxf(1.0, MAX_SPEED), 0.55, 1.35)
			frame_anim.speed_scale = 0.75 if _shield_active else speed_ratio
			frame_anim.play("walk")
		else:
			frame_anim.speed_scale = 0.8 if _shield_active else 1.0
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
		dmg += 1
		applied_overcharge = true
	if (_combo_step == 3 or _attack_is_charged) and not enemy.is_in_group("boss"):
		dmg += 1
		applied_overcharge = true
	# Ataque descendente aereo (Pogo): impulsiona o protagonista ao acertar inimigo abaixo
	if (not is_on_floor()) and look_dir.y > 0.0:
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
		CombatVFX.trigger_hitstop(self, 0.024)
		add_camera_shake(2.2, 0.11)
	else:
		CombatVFX.spawn_hit_spark(self, enemy.global_position + Vector2(0.0, -8.0), hit_dir)
		add_camera_shake(1.4, 0.08)
	CombatVFX.play_hit_sfx(self)


func _on_attack_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_hurtbox"):
		var enemy = area.get_parent()
		if enemy is Node2D:
			_apply_hit_to_enemy(enemy)


func _on_attack_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		_apply_hit_to_enemy(body)
