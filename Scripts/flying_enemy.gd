extends CharacterBody2D

const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")

enum State { PATROL, CHASE, RETURN }

@export var max_health: int = 2
@export var patrol_speed: float = 48.0
@export var chase_speed: float = 68.0
@export var return_speed: float = 56.0
@export var steering_accel: float = 220.0
@export var patrol_radius_x: float = 64.0
@export var bob_amplitude: float = 10.0
@export var bob_speed: float = 2.6
@export var detect_radius: float = 128.0
@export var max_chase_distance: float = 160.0
@export_range(-1, 1) var start_dir: int = 1

var health: int:
	get:
		return health_component.current_health if health_component else max_health
	set(value):
		max_health = maxi(max_health, value)
		if health_component:
			health_component.set_health_direct(value)

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var damage_area: Area2D = $DamageArea
@onready var hurtbox: Area2D = $Hurtbox

var health_component: EnemyHealth = null
var health_bar: Node2D = null
var home_position: Vector2 = Vector2.ZERO
var current_state: State = State.PATROL

var _patrol_dir: int = 1
var _bob_time: float = 0.0
var _is_dead: bool = false
var _hurt_timer: float = 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	home_position = global_position
	_patrol_dir = 1 if start_dir >= 0 else -1
	add_to_group("enemy")
	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
	if damage_area and not damage_area.body_entered.is_connected(_on_damage_area_body_entered):
		damage_area.body_entered.connect(_on_damage_area_body_entered)

	_init_health_system()
	if anim and anim.has_animation("fly"):
		anim.play("fly")


func _init_health_system() -> void:
	health_component = EnemyHealth.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(max_health)
	health_component.damaged.connect(_on_health_damaged)
	health_component.died.connect(_on_health_died)

	health_bar = HEALTH_BAR_SCENE.instantiate()
	health_bar.position = Vector2(0.0, -13.0)
	add_child(health_bar)
	health_bar.bind_health(health_component)


func _physics_process(delta: float) -> void:
	if _is_dead:
		velocity = Vector2.ZERO
		return

	_bob_time += delta

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
		velocity = velocity.move_toward(Vector2.ZERO, 260.0 * delta)
		move_and_slide()
		if _hurt_timer == 0.0 and anim and anim.has_animation("fly"):
			anim.play("fly")
		return

	var player := _get_valid_player()
	var desired_velocity := Vector2.ZERO

	match current_state:
		State.PATROL:
			if player != null and _should_start_chase(player):
				current_state = State.CHASE
			else:
				desired_velocity = _compute_patrol_velocity()

		State.CHASE:
			if player == null or _should_stop_chase(player):
				current_state = State.RETURN
				desired_velocity = _compute_return_velocity()
			else:
				var to_player := player.global_position - global_position
				desired_velocity = to_player.normalized() * chase_speed if to_player.length() > 2.0 else Vector2.ZERO

		State.RETURN:
			var to_home := home_position - global_position
			if to_home.length() <= 8.0:
				current_state = State.PATROL
				desired_velocity = _compute_patrol_velocity()
			else:
				desired_velocity = _compute_return_velocity()
				if player != null and to_home.length() <= patrol_radius_x * 0.65 and _should_start_chase(player):
					current_state = State.CHASE

	var diff_mult: float = GameSettings.get_difficulty_enemy_speed_mult()
	velocity = velocity.move_toward(desired_velocity * diff_mult, steering_accel * diff_mult * delta)
	move_and_slide()
	if sprite and _hurt_timer <= 0.0:
		sprite.self_modulate = Color(1.20, 0.88, 0.94, 1.0) if current_state == State.CHASE else Color.WHITE

	if current_state == State.PATROL and is_on_wall():
		_patrol_dir = -_patrol_dir

	if absf(velocity.x) > 4.0 and sprite:
		sprite.flip_h = (velocity.x < 0.0)

	if anim:
		var target_anim := "attack" if (current_state == State.CHASE and anim.has_animation("attack")) else "fly"
		anim.speed_scale = 1.3 if current_state == State.CHASE else 1.0
		if anim.current_animation != target_anim and anim.has_animation(target_anim):
			anim.play(target_anim)


func _compute_patrol_velocity() -> Vector2:
	if global_position.x >= home_position.x + patrol_radius_x:
		_patrol_dir = -1
	elif global_position.x <= home_position.x - patrol_radius_x:
		_patrol_dir = 1

	var target_y := home_position.y + sin(_bob_time * bob_speed) * bob_amplitude
	var vy := clampf((target_y - global_position.y) * 4.5, -patrol_speed, patrol_speed)
	return Vector2(float(_patrol_dir) * patrol_speed, vy)


func _compute_return_velocity() -> Vector2:
	var to_home := home_position - global_position
	if to_home.length() <= 1.0:
		return Vector2.ZERO
	return to_home.normalized() * return_speed


func _get_valid_player() -> CharacterBody2D:
	var p := get_tree().get_first_node_in_group("player")
	if not (p is CharacterBody2D):
		return null
	var player: CharacterBody2D = p
	if player.has_method("is_invulnerable") and player.is_invulnerable():
		return null
	return player


func _should_start_chase(player: CharacterBody2D) -> bool:
	var dist_to_player := global_position.distance_to(player.global_position)
	var player_from_home := home_position.distance_to(player.global_position)
	return dist_to_player <= detect_radius and player_from_home <= max_chase_distance


func _should_stop_chase(player: CharacterBody2D) -> bool:
	var self_from_home := global_position.distance_to(home_position)
	var player_from_home := home_position.distance_to(player.global_position)
	var dist_to_player := global_position.distance_to(player.global_position)
	return (
		self_from_home >= max_chase_distance
		or player_from_home > max_chase_distance * 1.15
		or dist_to_player > detect_radius * 1.45
	)


func take_attack_damage(damage: int, attack_id: int) -> void:
	if health_component:
		health_component.apply_damage(damage, attack_id)


func take_damage(damage: int) -> void:
	if health_component:
		health_component.apply_damage(damage, -1)


func _on_health_damaged(_amount: int, current: int, _maximum: int) -> void:
	if current <= 0 or _is_dead:
		return
	_hurt_timer = 0.22
	if anim and anim.has_animation("hurt"):
		anim.speed_scale = 1.0
		anim.play("hurt")


func _on_health_died() -> void:
	die()


func die() -> void:
	if _is_dead:
		return
	_is_dead = true
	if is_in_group("enemy"):
		remove_from_group("enemy")
	if damage_area:
		damage_area.set_deferred("monitoring", false)
		damage_area.set_deferred("monitorable", false)
	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	CombatVFX.spawn_defeat_burst(self, global_position, Color("#d946ef"))
	CombatVFX.play_defeat_sfx(self)
	if anim and anim.has_animation("death"):
		anim.speed_scale = 1.0
		anim.play("death")
		anim.animation_finished.connect(_on_death_finished, CONNECT_ONE_SHOT)
	else:
		queue_free()


func _on_death_finished(_anim_name: StringName) -> void:
	queue_free()


func _on_damage_area_body_entered(body: Node2D) -> void:
	if _is_dead:
		return
	if body.is_in_group("player"):
		if body.has_method("try_stomp_enemy") and body.try_stomp_enemy(self):
			return
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body, global_position)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
