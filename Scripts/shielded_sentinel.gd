extends CharacterBody2D

const stompable: bool = false

const GRAVITY: float = 870.0
const HURT_DURATION: float = 0.22
const BLOCK_DURATION: float = 0.26
const DEATH_DURATION: float = 0.35

@export var patrol_speed: float = 34.0
@export var max_health: int = 3
@export var start_direction: int = 1

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var floor_ray_left: RayCast2D = $FloorRayLeft
@onready var floor_ray_right: RayCast2D = $FloorRayRight
@onready var wall_ray_left: RayCast2D = $WallRayLeft
@onready var wall_ray_right: RayCast2D = $WallRayRight
@onready var damage_area: Area2D = $DamageArea
@onready var hurtbox: Area2D = $Hurtbox
@onready var health_component: EnemyHealth = $HealthComponent
@onready var health_bar: Node2D = $EnemyHealthBar

signal shield_blocked

var health: int:
	get:
		return health_component.current_health if health_component else max_health
	set(value):
		if health_component:
			health_component.set_health_direct(value)

var dir: int = 1
var _hurt_timer: float = 0.0
var _block_timer: float = 0.0
var _turn_cooldown: float = 0.0
var _is_dead: bool = false
var _last_blocked_attack_id: int = -1


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("shielded_sentinel")
	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
	if damage_area:
		damage_area.body_entered.connect(_on_damage_area_body_entered)

	dir = 1 if start_direction >= 0 else -1
	_sync_facing()

	if health_component:
		health_component.setup(max_health)
		health_component.damaged.connect(_on_health_damaged)
		health_component.died.connect(_on_health_died)
		if health_bar:
			health_bar.bind_health(health_component)

	if anim and anim.has_animation("walk"):
		anim.play("walk")


func _physics_process(delta: float) -> void:
	if _is_dead:
		velocity = Vector2.ZERO
		return

	if _turn_cooldown > 0.0:
		_turn_cooldown = maxf(0.0, _turn_cooldown - delta)

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
		velocity.y += GRAVITY * delta
		velocity.x = move_toward(velocity.x, 0.0, 220.0 * delta)
		move_and_slide()
		if _hurt_timer == 0.0 and anim and anim.has_animation("walk"):
			anim.play("walk")
		return

	if _block_timer > 0.0:
		_block_timer = maxf(0.0, _block_timer - delta)
		velocity.y += GRAVITY * delta
		velocity.x = move_toward(velocity.x, 0.0, 240.0 * delta)
		move_and_slide()
		if _block_timer == 0.0 and anim and anim.has_animation("walk"):
			anim.play("walk")
		return

	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		velocity.y = 0.0

	if is_on_floor() and _turn_cooldown <= 0.0:
		var ahead_floor := floor_ray_right if dir > 0 else floor_ray_left
		var ahead_wall := wall_ray_right if dir > 0 else wall_ray_left
		if (ahead_floor and not ahead_floor.is_colliding()) or (ahead_wall and ahead_wall.is_colliding()) or is_on_wall():
			_flip_direction()

	velocity.x = float(dir) * patrol_speed
	move_and_slide()
	if is_on_wall() and _turn_cooldown <= 0.0:
		_flip_direction()


func _flip_direction() -> void:
	dir = -dir
	_turn_cooldown = 0.22
	_sync_facing()


func _sync_facing() -> void:
	if sprite:
		sprite.flip_h = (dir < 0)


func is_attack_from_front(attacker_pos: Vector2) -> bool:
	var dx := attacker_pos.x - global_position.x
	return (dx * float(dir)) > -2.0


func take_attack_damage_from(amount: int, attack_id: int, attacker_pos: Vector2) -> bool:
	if _is_dead:
		return false
	if is_attack_from_front(attacker_pos):
		if attack_id > 0 and attack_id == _last_blocked_attack_id:
			return false
		_last_blocked_attack_id = attack_id
		_trigger_shield_block()
		return false
	return take_attack_damage(amount, attack_id)


func _trigger_shield_block() -> void:
	_block_timer = BLOCK_DURATION
	velocity.x = -float(dir) * 42.0
	if anim and anim.has_animation("block"):
		anim.play("block")
	CombatVFX.play_shield_block_sfx(self)
	CombatVFX.spawn_shield_block_spark(self, global_position + Vector2(float(dir) * 10.0, -8.0), float(dir))
	shield_blocked.emit()


func take_attack_damage(amount: int, attack_id: int = -1) -> bool:
	if _is_dead or health_component == null:
		return false
	return health_component.apply_damage(amount, attack_id)


func take_damage(amount: int) -> void:
	take_attack_damage(amount, -1)


func _on_health_damaged(_amount: int, _current_hp: int, _maximum_hp: int) -> void:
	if _is_dead:
		return
	_hurt_timer = HURT_DURATION
	velocity.x = float(dir) * 35.0
	if anim and anim.has_animation("hurt"):
		anim.play("hurt")
	if sprite:
		sprite.modulate = Color(1.8, 0.75, 0.75, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.14)


func _on_health_died() -> void:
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
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", true)
	CombatVFX.play_defeat_sfx(self)
	CombatVFX.spawn_defeat_burst(self, global_position + Vector2(0.0, -8.0), Color("#38bdf8"))
	var pm := GameProgress.current
	if pm and pm.has_method("record_enemy_defeat"):
		pm.record_enemy_defeat("shielded_sentinel")
	if anim and anim.has_animation("death"):
		anim.play("death")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, DEATH_DURATION)
	tw.tween_callback(queue_free)


func _on_damage_area_body_entered(body: Node2D) -> void:
	if _is_dead:
		return
	if body.is_in_group("player"):
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body)
