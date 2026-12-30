extends CharacterBody2D

const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")
const LUNAR_GRAVITY: float = 490.0

@export var max_health: int = 2
@export var hop_interval: float = 1.65
@export var hop_velocity_y: float = -205.0
@export var hop_velocity_x: float = 72.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var damage_area: Area2D = $DamageArea
@onready var hurtbox: Area2D = $Hurtbox

var health_component: EnemyHealth = null
var health_bar: Node2D = null
var _hop_timer: float = 0.8
var _dir: int = -1
var _time: float = 0.0
var _is_dead: bool = false


func _ready() -> void:
	add_to_group("enemy")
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
	health_bar.position = Vector2(0.0, -20.0)
	add_child(health_bar)
	health_bar.bind_health(health_component)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_time += delta
	if not is_on_floor():
		velocity.y += LUNAR_GRAVITY * delta
		if sprite:
			sprite.frame = 2 if velocity.y < 0.0 else 3
	else:
		velocity.x = move_toward(velocity.x, 0.0, 260.0 * delta)
		_hop_timer -= delta
		if sprite:
			sprite.frame = 1 if _hop_timer < 0.28 else 0
		if _hop_timer <= 0.0:
			_hop_timer = hop_interval
			var pl := get_tree().get_first_node_in_group("player") as Node2D
			if is_instance_valid(pl) and global_position.distance_to(pl.global_position) < 220.0:
				_dir = 1 if pl.global_position.x > global_position.x else -1
			else:
				_dir = -_dir
			velocity.y = hop_velocity_y
			velocity.x = float(_dir) * hop_velocity_x
	if sprite:
		sprite.flip_h = (_dir < 0)
	move_and_slide()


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
	CombatVFX.play_defeat_sfx(self)
	CombatVFX.spawn_defeat_burst(self, global_position, Color("#c084fc"))
	queue_free()


func _on_damage_body_entered(body: Node2D) -> void:
	if _is_dead or not body.is_in_group("player"):
		return
	if body.has_method("try_stomp_enemy") and body.try_stomp_enemy(self):
		return
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.handle_player_death(body, global_position)
