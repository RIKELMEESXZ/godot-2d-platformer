extends CharacterBody2D

const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")
const WATER_GRAVITY: float = 340.0

@export var max_health: int = 2
@export var patrol_speed: float = 48.0
@export var dir: int = -1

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
var _is_dead: bool = false
var _time: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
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
	health_bar.position = Vector2(0.0, -18.0)
	add_child(health_bar)
	health_bar.bind_health(health_component)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_time += delta
	if not is_on_floor():
		velocity.y += WATER_GRAVITY * delta
	else:
		var ahead := floor_r if dir > 0 else floor_l
		if (ahead and not ahead.is_colliding()) or is_on_wall():
			dir = -dir
	velocity.x = float(dir) * patrol_speed
	move_and_slide()
	if sprite:
		sprite.frame = int(_time * 6.0) % 4
		sprite.flip_h = (dir > 0)


func take_attack_damage(amount: int, attack_id: int = -1) -> void:
	if health_component and not _is_dead:
		health_component.apply_damage(amount, attack_id)


func take_damage(amount: int) -> void:
	take_attack_damage(amount, -1)


func _on_damaged(_amount: int, _cur: int, _mx: int) -> void:
	if sprite:
		sprite.modulate = Color(2.0, 0.7, 0.9, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.14)


func _on_died() -> void:
	if _is_dead:
		return
	_is_dead = true
	remove_from_group("enemy")
	CombatVFX.play_defeat_sfx(self)
	CombatVFX.spawn_defeat_burst(self, global_position, Color("#fb7185"))
	queue_free()


func _on_damage_entered(body: Node2D) -> void:
	if _is_dead or not body.is_in_group("player"):
		return
	if body.has_method("try_stomp_enemy") and body.try_stomp_enemy(self):
		return
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.handle_player_death(body, global_position)
