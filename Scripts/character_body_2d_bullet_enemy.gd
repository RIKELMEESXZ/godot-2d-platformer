extends CharacterBody2D

const BULLET = preload("uid://e7a1ybnnb5r3")
const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var shoot_position: Marker2D = $shoot_position
@onready var frame_anim: AnimationPlayer = $Sprite2D/frame_anim

@export var target: CharacterBody2D
@export var max_health: int = 2
@export var shoot_cooldown: float = 1.2
@export var strict_fire_interval: bool = false

var health: int:
	get:
		return health_component.current_health if health_component else max_health
	set(value):
		max_health = maxi(max_health, value)
		if health_component:
			health_component.set_health_direct(value)

var health_component: EnemyHealth = null
var health_bar: Node2D = null
var shoot_timer: float = 0.0

# Cooldown centralizado (usado nos lancadores com strict_fire_interval = true)
var _game_time: float = 0.0
var _last_shot_game_time: float = -999.0
var _cooldown_remaining: float = 0.0
var _shot_in_progress: bool = false
var _pending_aim_dir: float = 1.0
var _is_dead: bool = false


func _ready() -> void:
	add_to_group("enemy")
	if has_node("Hurtbox"):
		$Hurtbox.add_to_group("enemy_hurtbox")
	_init_health_system()
	frame_anim.play("idle")


func _init_health_system() -> void:
	health_component = EnemyHealth.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(max_health)
	health_component.damaged.connect(_on_health_damaged)
	health_component.died.connect(_on_health_died)

	health_bar = HEALTH_BAR_SCENE.instantiate()
	health_bar.position = Vector2(0.0, -14.0)
	add_child(health_bar)
	health_bar.bind_health(health_component)


func _physics_process(delta: float) -> void:
	if _is_dead or not strict_fire_interval:
		return

	_game_time += delta
	if _cooldown_remaining > 0.0:
		_cooldown_remaining = maxf(0.0, _cooldown_remaining - delta)

	if _shot_in_progress and not frame_anim.is_playing():
		_shot_in_progress = false

	if target != null and not is_instance_valid(target):
		target = null

	if target != null:
		sprite_2d.flip_h = target.global_position.x < global_position.x
		_try_start_shoot()


func _process(delta: float) -> void:
	if _is_dead or strict_fire_interval:
		return

	if target == null or not is_instance_valid(target):
		target = null
		return

	if target.global_position.x < global_position.x:
		sprite_2d.flip_h = true
	else:
		sprite_2d.flip_h = false

	shoot_timer -= delta
	if shoot_timer <= 0.0:
		shoot_timer = shoot_cooldown
		frame_anim.play("shoot")


func _can_fire_now() -> bool:
	var min_interval := maxf(0.001, shoot_cooldown)
	return _cooldown_remaining <= 0.0 and (_game_time - _last_shot_game_time) >= (min_interval - 0.0001)


func _try_start_shoot() -> void:
	if _is_dead or target == null or not is_instance_valid(target):
		return
	if _shot_in_progress or not _can_fire_now():
		return

	var dx: float = target.global_position.x - global_position.x
	if dx == 0.0:
		dx = -1.0 if sprite_2d.flip_h else 1.0
	_pending_aim_dir = sign(dx)
	sprite_2d.flip_h = _pending_aim_dir < 0.0

	_shot_in_progress = true
	frame_anim.stop()
	frame_anim.play("shoot")


func shoot_seed() -> void:
	if _is_dead:
		return
	var dir_x: float = 0.0
	if strict_fire_interval:
		# Verificacao obrigatoria e centralizada antes de instanciar qualquer projetil
		if not _shot_in_progress or not _can_fire_now():
			return
		var min_interval := maxf(0.001, shoot_cooldown)
		_shot_in_progress = false
		_cooldown_remaining = min_interval
		_last_shot_game_time = _game_time
		if target != null and is_instance_valid(target):
			var dx_now: float = target.global_position.x - global_position.x
			dir_x = sign(dx_now) if dx_now != 0.0 else _pending_aim_dir
		else:
			dir_x = _pending_aim_dir
	else:
		if target == null or not is_instance_valid(target):
			return
		var dx: float = target.global_position.x - global_position.x
		if dx == 0.0:
			dx = -1.0 if sprite_2d.flip_h else 1.0
		dir_x = sign(dx)

	var bullet_instance = BULLET.instantiate()
	get_parent().add_child(bullet_instance)
	bullet_instance.global_position = shoot_position.global_position
	bullet_instance.direction = Vector2(dir_x, 0.0)


func take_attack_damage(damage: int, attack_id: int) -> void:
	if health_component:
		health_component.apply_damage(damage, attack_id)


func take_damage(damage: int) -> void:
	if health_component:
		health_component.apply_damage(damage, -1)


func _on_health_damaged(_amount: int, current: int, _maximum: int) -> void:
	if current <= 0 or _is_dead:
		return
	sprite_2d.modulate = Color(2.0, 0.65, 0.85, 1.0)
	var tw := create_tween()
	tw.tween_property(sprite_2d, "modulate", Color.WHITE, 0.16)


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
	CombatVFX.spawn_defeat_burst(self, global_position, Color("#c084fc"))
	CombatVFX.play_defeat_sfx(self)
	queue_free()


func _on_player_detection_body_entered(body: Node2D) -> void:
	if _is_dead or not (body.is_in_group("player") and body is CharacterBody2D):
		return
	target = body
	if strict_fire_interval:
		_try_start_shoot()
		return
	shoot_timer = shoot_cooldown
	frame_anim.play("shoot")


func _on_player_detection_body_exited(body: Node2D) -> void:
	if body != target:
		return
	target = null
	if strict_fire_interval:
		# Nao zerar _cooldown_remaining ao sair da area de deteccao
		if not _shot_in_progress:
			frame_anim.play("idle")
		return
	shoot_timer = 0.0
	frame_anim.play("idle")


func _on_area_2d_enemy_body_entered(body: Node2D) -> void:
	if _is_dead:
		return
	if body.is_in_group("player"):
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
