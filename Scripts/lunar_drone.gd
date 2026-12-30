extends CharacterBody2D

const BULLET_SCENE: PackedScene = preload("res://Scenes/bullet.tscn")
const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")

@export var max_health: int = 2
@export var patrol_radius: float = 56.0
@export var patrol_speed: float = 42.0
@export var detect_range: float = 190.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var damage_area: Area2D = $DamageArea
@onready var hurtbox: Area2D = $Hurtbox

var health_component: EnemyHealth = null
var health_bar: Node2D = null
var _home: Vector2 = Vector2.ZERO
var _dir: int = 1
var _time: float = 0.0
var _is_dead: bool = false
var _cooldown: ProjectileCooldown = ProjectileCooldown.new(ProjectileCooldown.GLOBAL_MIN_INTERVAL)


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	_home = global_position
	add_to_group("enemy")
	add_to_group("projectile_emitter")
	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
	if damage_area:
		damage_area.body_entered.connect(_on_damage_body_entered)

	health_component = EnemyHealth.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(max_health)
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)

	health_bar = HEALTH_BAR_SCENE.instantiate()
	health_bar.position = Vector2(0.0, -18.0)
	add_child(health_bar)
	health_bar.bind_health(health_component)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_time += delta
	_cooldown.advance(delta)

	if global_position.x >= _home.x + patrol_radius:
		_dir = -1
	elif global_position.x <= _home.x - patrol_radius:
		_dir = 1
	velocity = Vector2(float(_dir) * patrol_speed, sin(_time * 3.0) * 14.0)
	move_and_slide()
	if sprite:
		sprite.frame = int(_time * 6.0) % 4
		sprite.flip_h = (_dir < 0)

	var pl := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(pl) and global_position.distance_to(pl.global_position) <= detect_range:
		try_fire_at(pl.global_position)


func try_fire_at(target_pos: Vector2) -> bool:
	if _is_dead or not _cooldown.consume_shot():
		return false
	var b := BULLET_SCENE.instantiate()
	var dir_v := (target_pos - global_position).normalized()
	if dir_v.length() < 0.1:
		dir_v = Vector2.LEFT
	b.global_position = global_position + dir_v * 10.0
	b.direction = dir_v
	b.speed = 110.0
	get_parent().add_child(b)
	return true


func take_attack_damage(amount: int, attack_id: int = -1) -> void:
	if health_component and not _is_dead:
		health_component.apply_damage(amount, attack_id)


func take_damage(amount: int) -> void:
	take_attack_damage(amount, -1)


func _on_damaged(_amount: int, _cur: int, _mx: int) -> void:
	if sprite:
		sprite.modulate = Color(1.8, 0.7, 0.7, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.15)


func _on_died() -> void:
	if _is_dead:
		return
	_is_dead = true
	remove_from_group("enemy")
	remove_from_group("projectile_emitter")
	CombatVFX.play_defeat_sfx(self)
	CombatVFX.spawn_defeat_burst(self, global_position, Color("#38bdf8"))
	queue_free()


func _on_damage_body_entered(body: Node2D) -> void:
	if _is_dead or not body.is_in_group("player"):
		return
	if body.has_method("try_stomp_enemy") and body.try_stomp_enemy(self):
		return
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.handle_player_death(body, global_position)
