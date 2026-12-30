extends CharacterBody2D

const BULLET_SCENE: PackedScene = preload("res://Scenes/bullet.tscn")
const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")
const stompable: bool = false
const GRAVITY: float = 870.0

@export var max_health: int = 3
@export var patrol_speed: float = 34.0
@export var detect_range: float = 210.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var floor_l: RayCast2D = $FloorL
@onready var floor_r: RayCast2D = $FloorR
@onready var hurtbox: Area2D = $Hurtbox
@onready var damage_area: Area2D = $DamageArea

var health: int:
	get:
		return health_component.current_health if health_component else max_health
	set(value):
		if health_component:
			health_component.set_health_direct(value)

var health_component: EnemyHealth = null
var health_bar: Node2D = null
var _cooldown: ProjectileCooldown = ProjectileCooldown.new(ProjectileCooldown.GLOBAL_MIN_INTERVAL)
var _dir: int = -1
var _time: float = 0.0
var _is_dead: bool = false


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("projectile_emitter")
	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
	if damage_area:
		damage_area.body_entered.connect(_on_damage_entered)
	health_component = EnemyHealth.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(max_health)
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)
	health_bar = HEALTH_BAR_SCENE.instantiate()
	health_bar.position = Vector2(0.0, -24.0)
	add_child(health_bar)
	health_bar.bind_health(health_component)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_time += delta
	_cooldown.advance(delta)
	if not is_on_floor():
		velocity.y += GRAVITY * delta
	else:
		var ahead := floor_r if _dir > 0 else floor_l
		if (ahead and not ahead.is_colliding()) or is_on_wall():
			_dir = -_dir
	velocity.x = float(_dir) * patrol_speed
	move_and_slide()
	if sprite:
		sprite.frame = int(_time * 4.5) % 4
		sprite.flip_h = (_dir < 0)

	var pl := get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(pl) and global_position.distance_to(pl.global_position) <= detect_range:
		if _cooldown.consume_shot():
			var b := BULLET_SCENE.instantiate()
			var d := Vector2(1.0 if pl.global_position.x >= global_position.x else -1.0, 0.0)
			b.global_position = global_position + Vector2(d.x * 12.0, -12.0)
			b.direction = d
			b.speed = 130.0
			get_parent().add_child(b)


func take_attack_damage(amount: int, attack_id: int = -1) -> void:
	if health_component and not _is_dead:
		health_component.apply_damage(amount, attack_id)


func take_damage(amount: int) -> void:
	take_attack_damage(amount, -1)


func _on_damaged(_amount: int, _cur: int, _mx: int) -> void:
	if sprite:
		sprite.modulate = Color(1.9, 0.8, 0.6, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.15)


func _on_died() -> void:
	if _is_dead:
		return
	_is_dead = true
	remove_from_group("enemy")
	remove_from_group("projectile_emitter")
	CombatVFX.play_defeat_sfx(self)
	CombatVFX.spawn_defeat_burst(self, global_position, Color("#ea580c"))
	queue_free()


func _on_damage_entered(body: Node2D) -> void:
	if _is_dead or not body.is_in_group("player"):
		return
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.handle_player_death(body, global_position)
