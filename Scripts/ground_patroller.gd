extends CharacterBody2D

const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")

@export_range(-1, 1) var dir: int = 1
@export var max_health: int = 2
@export var patrol_speed: float = 42.0
@export var alert_speed: float = 64.0
@export var detect_range: float = 112.0
@export var detect_vertical_tolerance: float = 44.0
@export var gravity: float = 900.0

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
@onready var left_edge_ray: RayCast2D = $LeftEdgeRay
@onready var right_edge_ray: RayCast2D = $RightEdgeRay
@onready var left_wall_ray: RayCast2D = $LeftWallRay
@onready var right_wall_ray: RayCast2D = $RightWallRay

var health_component: EnemyHealth = null
var health_bar: Node2D = null
var is_player_detected: bool = false
var _is_dead: bool = false
var _hurt_timer: float = 0.0
var _turn_cooldown: float = 0.0


func _ready() -> void:
	if dir == 0:
		dir = 1
	add_to_group("enemy")
	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
	if damage_area and not damage_area.body_entered.is_connected(_on_damage_area_body_entered):
		damage_area.body_entered.connect(_on_damage_area_body_entered)

	_init_health_system()
	_sync_facing()
	if anim and anim.has_animation("walk"):
		anim.play("walk")


func _init_health_system() -> void:
	health_component = EnemyHealth.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(max_health)
	health_component.damaged.connect(_on_health_damaged)
	health_component.died.connect(_on_health_died)

	health_bar = HEALTH_BAR_SCENE.instantiate()
	health_bar.position = Vector2(0.0, -18.0)
	add_child(health_bar)
	health_bar.bind_health(health_component)


func _physics_process(delta: float) -> void:
	if _is_dead:
		velocity = Vector2.ZERO
		return

	velocity.y += gravity * delta
	if _turn_cooldown > 0.0:
		_turn_cooldown = maxf(0.0, _turn_cooldown - delta)

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
		velocity.x = lerpf(velocity.x, 0.0, 12.0 * delta)
		move_and_slide()
		if _hurt_timer == 0.0 and anim and anim.has_animation("walk"):
			anim.play("walk")
		return

	var player := _find_nearby_player()
	is_player_detected = player != null

	if is_on_floor():
		if is_player_detected and _turn_cooldown <= 0.0:
			var dx := player.global_position.x - global_position.x
			var desired_dir := 1 if dx >= 0.0 else -1
			if desired_dir != dir and absf(dx) > 10.0 and _can_move_in_dir(desired_dir):
				_set_direction(desired_dir)

		if not _can_move_in_dir(dir):
			if _can_move_in_dir(-dir):
				_set_direction(-dir)
			else:
				velocity.x = 0.0

	var diff_mult: float = GameSettings.get_difficulty_enemy_speed_mult()
	var target_speed := (alert_speed if is_player_detected else patrol_speed) * diff_mult
	if is_on_floor() and not _can_move_in_dir(dir):
		target_speed = 0.0
	velocity.x = lerpf(velocity.x, float(dir) * target_speed, 10.0 * delta)
	if sprite and _hurt_timer <= 0.0:
		sprite.self_modulate = Color(1.18, 0.92, 0.92, 1.0) if is_player_detected else Color.WHITE

	move_and_slide()

	if is_on_wall() and _turn_cooldown <= 0.0:
		_set_direction(-dir)

	if anim:
		var target_anim := "attack" if (is_player_detected and anim.has_animation("attack")) else "walk"
		anim.speed_scale = 1.35 if is_player_detected else 1.0
		if anim.current_animation != target_anim and anim.has_animation(target_anim):
			anim.play(target_anim)


func _can_move_in_dir(check_dir: int) -> bool:
	if check_dir > 0:
		var has_floor := right_edge_ray != null and right_edge_ray.is_colliding()
		var hit_wall := _is_blocking_wall(right_wall_ray)
		return has_floor and not hit_wall
	else:
		var has_floor := left_edge_ray != null and left_edge_ray.is_colliding()
		var hit_wall := _is_blocking_wall(left_wall_ray)
		return has_floor and not hit_wall


func _is_blocking_wall(ray: RayCast2D) -> bool:
	if ray == null or not ray.is_colliding():
		return false
	var collider := ray.get_collider()
	if collider and collider.is_in_group("player"):
		return false
	return true


func _set_direction(new_dir: int) -> void:
	dir = 1 if new_dir >= 0 else -1
	_turn_cooldown = 0.12
	_sync_facing()


func _sync_facing() -> void:
	if sprite:
		sprite.flip_h = (dir < 0)


func _find_nearby_player() -> CharacterBody2D:
	var p := get_tree().get_first_node_in_group("player")
	if not (p is CharacterBody2D):
		return null
	var player: CharacterBody2D = p
	if player.has_method("is_invulnerable") and player.is_invulnerable():
		return null
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	if dx <= detect_range and dy <= detect_vertical_tolerance:
		return player
	return null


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
	CombatVFX.spawn_defeat_burst(self, global_position + Vector2(0.0, -8.0), Color("#f59e0b"))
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
