extends CharacterBody2D

const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")

var speed: float = 35.0
var gravity: float = 900.0

@export_range(-1, 1) var dir: int = 1
@export var max_health: int = 2

var health: int:
	get:
		return health_component.current_health if health_component else max_health
	set(value):
		max_health = maxi(max_health, value)
		if health_component:
			health_component.set_health_direct(value)

var health_component: EnemyHealth = null
var health_bar: Node2D = null
var _is_dead: bool = false
var _hurt_timer: float = 0.0


func _ready() -> void:
	if dir == 0:
		dir = 1
	$AnimatedSprite2D_Enemy.flip_h = false if dir == 1 else true
	$AnimatedSprite2D_Enemy.play("walk")
	add_to_group("enemy")

	if has_node("Hurtbox"):
		$Hurtbox.add_to_group("enemy_hurtbox")

	_init_health_system()


func _init_health_system() -> void:
	health_component = EnemyHealth.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(max_health)
	health_component.damaged.connect(_on_health_damaged)
	health_component.died.connect(_on_health_died)

	health_bar = HEALTH_BAR_SCENE.instantiate()
	health_bar.position = Vector2(0.0, -7.0)
	add_child(health_bar)
	health_bar.bind_health(health_component)


func _physics_process(delta: float) -> void:
	if _is_dead:
		velocity = Vector2.ZERO
		return

	velocity.y += gravity * delta

	if dir == 1 and (_is_edge_detected($rightray) or _is_wall_detected($rightwallray)):
		_change_direction(-1)
	elif dir == -1 and (_is_edge_detected($leftray) or _is_wall_detected($leftwallray)):
		_change_direction(1)

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
		if _hurt_timer == 0.0 and $AnimatedSprite2D_Enemy.sprite_frames.has_animation("walk"):
			$AnimatedSprite2D_Enemy.play("walk")

	velocity.x = lerp(velocity.x, dir * speed, 10.0 * delta)

	move_and_slide()

	if _hurt_timer <= 0.0:
		var pl := get_tree().get_first_node_in_group("player") as Node2D
		var close := is_instance_valid(pl) and global_position.distance_to(pl.global_position) < 58.0
		var desired := "attack" if close else "walk"
		if $AnimatedSprite2D_Enemy.sprite_frames.has_animation(desired) and $AnimatedSprite2D_Enemy.animation != desired:
			$AnimatedSprite2D_Enemy.play(desired)


func _is_edge_detected(ray: RayCast2D) -> bool:
	return !ray.is_colliding()


func _is_wall_detected(ray: RayCast2D) -> bool:
	if ray.is_colliding():
		var collider = ray.get_collider()
		if collider and collider.is_in_group("player"):
			return false
		return true
	return false


func _change_direction(new_dir: int):
	$AnimatedSprite2D_Enemy.flip_h = false if new_dir == 1 else true
	dir = new_dir


func _wait_dir_change(desired_dir: int):
	await get_tree().create_timer(0.5).timeout
	dir = desired_dir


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
	var spr := $AnimatedSprite2D_Enemy
	if spr.sprite_frames and spr.sprite_frames.has_animation("hurt"):
		spr.play("hurt")
	spr.modulate = Color(2.0, 0.7, 0.7, 1.0)
	var tw := create_tween()
	tw.tween_property(spr, "modulate", Color.WHITE, 0.16)


func _on_health_died() -> void:
	die()


func die() -> void:
	if _is_dead:
		return
	_is_dead = true
	if is_in_group("enemy"):
		remove_from_group("enemy")
	if has_node("Area2D_Enemy"):
		$Area2D_Enemy.set_deferred("monitoring", false)
		$Area2D_Enemy.set_deferred("monitorable", false)
	if has_node("Hurtbox"):
		$Hurtbox.set_deferred("monitoring", false)
		$Hurtbox.set_deferred("monitorable", false)
	CombatVFX.spawn_defeat_burst(self, global_position, Color("#f87171"))
	CombatVFX.play_defeat_sfx(self)
	queue_free()


func _on_area_2d_enemy_body_entered(body: Node2D) -> void:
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
