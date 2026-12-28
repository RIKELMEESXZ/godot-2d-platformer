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

var look_dir: Vector2 = Vector2.RIGHT

var TotalAttackDuration: float = 0.26
var Attack_duration_timer: float = 0.0
var attack_distance: float = 10.0
var conveyor_velocity: float = 0.0
var wind_velocity: Vector2 = Vector2.ZERO
var is_player_var: bool = true
var hit_enemies: Array = []

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _invuln_timer: float = 0.0


func _ready() -> void:
	add_to_group("player")
	AttackSprite.modulate.a = 0.0
	AttackArea2D.get_node("CollisionShape2D").disabled = true

	AttackArea2D.area_entered.connect(_on_attack_area_entered)
	AttackArea2D.body_entered.connect(_on_attack_body_entered)

	# Posicionar no ultimo checkpoint valido da fase atual ao carregar/reiniciar
	var pm := GameProgress.ensure(get_tree())
	if pm != null:
		var parent_scene := get_parent()
		var scene_path := parent_scene.scene_file_path if parent_scene else ""
		var scene_stage_id := pm.get_stage_id_for_scene(scene_path)
		if scene_stage_id.is_empty():
			scene_stage_id = "stage_1"
		if pm.current_stage_id == scene_stage_id and pm.is_stage_unlocked(scene_stage_id):
			global_position = pm.get_respawn_for_stage(scene_stage_id)


func _physics_process(delta: float) -> void:
	_update_invulnerability(delta)

	var x_input: float = Input.get_axis("ui_left", "ui_right")
	var velocity_weight_x: float = 1.0 - exp(-(ACCELERATION if x_input else FRICTION) * delta)
	velocity.x = lerp(velocity.x, x_input * MAX_SPEED, velocity_weight_x)

	if x_input:
		look_dir.x = x_input
	var y_input: float = Input.get_axis("ui_up", "ui_down")
	look_dir.y = y_input

	# Coyote Time e Jump Buffer (preservando forca/altura maxima original do pulo)
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_up"):
		_jump_buffer_timer = JUMP_BUFFER_TIME
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = JUMP_HEIGHT
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0

	# Controle variavel da altura do pulo ao soltar o botao durante a subida
	if (Input.is_action_just_released("jump") or Input.is_action_just_released("ui_up")) and velocity.y < -100.0:
		velocity.y *= JUMP_CUT_MULTIPLIER

	velocity.y += GRAVITY * delta if wind_velocity.y == 0.0 else 0.0
	velocity.x += conveyor_velocity
	velocity += wind_velocity * 60.0 * delta

	move_and_slide()
	_animation(x_input)
	_attack_logic(delta)


func is_invulnerable() -> bool:
	return _invuln_timer > 0.0


func respawn_at(target_position: Vector2) -> void:
	global_position = target_position
	velocity = Vector2.ZERO
	conveyor_velocity = 0.0
	wind_velocity = Vector2.ZERO
	_coyote_timer = 0.0
	_jump_buffer_timer = 0.0
	_invuln_timer = INVULNERABILITY_DURATION
	if sprite_2d:
		sprite_2d.modulate.a = 0.5


func _update_invulnerability(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)
		if sprite_2d:
			if _invuln_timer == 0.0:
				sprite_2d.modulate.a = 1.0
			else:
				sprite_2d.modulate.a = 0.45 if int(_invuln_timer * 18.0) % 2 == 0 else 1.0


func _attack_logic(delta: float) -> void:
	if Attack_duration_timer == 0.0:
		if Input.is_action_just_pressed("attack"):
			if look_dir.y != 0 and (look_dir.y < 0 or !is_on_floor()):
				AttackParent.rotation_degrees = 90 if look_dir.y > 0 else -90
			else:
				AttackParent.rotation_degrees = 0 if look_dir.x > 0 else 180

			hit_enemies.clear()
			AttackArea2D.get_node("CollisionShape2D").disabled = false
			Attack_duration_timer = TotalAttackDuration
			AttackSprite.position.x = 0.0

			var attack_pos_tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			attack_pos_tween.tween_property(AttackSprite, "position:x", attack_distance, TotalAttackDuration)
			var attack_modulate_tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			attack_modulate_tween.tween_property(AttackSprite, "modulate:a", 1.0, TotalAttackDuration * 0.1)
			attack_modulate_tween.chain().tween_property(AttackSprite, "modulate:a", 0.0, TotalAttackDuration * 0.9)
	else:
		Attack_duration_timer = max(0.0, Attack_duration_timer - delta)
		if Attack_duration_timer == 0.0:
			AttackArea2D.get_node("CollisionShape2D").disabled = true


func _animation(x_input: float) -> void:
	$Sprite2D.flip_h = false if look_dir.x > 0 else true

	if is_on_floor():
		frame_anim.play("walk" if x_input else "idle")
	else:
		frame_anim.play("fall" if velocity.y > 0 else "jump")


func _on_attack_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_hurtbox"):
		var enemy = area.get_parent()
		if enemy and enemy not in hit_enemies and enemy.has_method("take_damage"):
			hit_enemies.append(enemy)
			enemy.take_damage(1)


func _on_attack_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		if body not in hit_enemies and body.has_method("take_damage"):
			hit_enemies.append(body)
			body.take_damage(1)
