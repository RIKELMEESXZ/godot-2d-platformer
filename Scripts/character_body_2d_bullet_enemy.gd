extends CharacterBody2D

const stompable: bool = false

const BULLET = preload("uid://e7a1ybnnb5r3")
const HEALTH_BAR_SCENE: PackedScene = preload("res://Scenes/enemy_health_bar.tscn")

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var shoot_position: Marker2D = $shoot_position
@onready var frame_anim: AnimationPlayer = $Sprite2D/frame_anim

@export var target: CharacterBody2D
@export var max_health: int = 2
@export var shoot_cooldown: float = ProjectileCooldown.GLOBAL_MIN_INTERVAL:
	get:
		return maxf(ProjectileCooldown.GLOBAL_MIN_INTERVAL, _shoot_cooldown)
	set(value):
		_shoot_cooldown = maxf(ProjectileCooldown.GLOBAL_MIN_INTERVAL, value)
		if _fire_cooldown != null:
			_fire_cooldown.set_interval(_shoot_cooldown)
@export var strict_fire_interval: bool = true:
	get:
		return true
	set(_value):
		# Regra global: o intervalo estrito minimo de 3,0s nunca pode ser desativado
		pass

var health: int:
	get:
		return health_component.current_health if health_component else max_health
	set(value):
		max_health = maxi(max_health, value)
		if health_component:
			health_component.set_health_direct(value)

var health_component: EnemyHealth = null
var health_bar: Node2D = null

var _shoot_cooldown: float = ProjectileCooldown.GLOBAL_MIN_INTERVAL
var _fire_cooldown: ProjectileCooldown = ProjectileCooldown.new(ProjectileCooldown.GLOBAL_MIN_INTERVAL)
var _shot_in_progress: bool = false
var _pending_aim_dir: float = 1.0
var _is_dead: bool = false

# Exposto apenas para leitura por testes de pausa/cooldown
var _cooldown_remaining: float:
	get:
		return _fire_cooldown.get_remaining() if _fire_cooldown else 0.0


func _ready() -> void:
	add_to_group("enemy")
	add_to_group("projectile_emitter")
	_fire_cooldown.set_interval(shoot_cooldown)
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
	if _is_dead:
		return

	_fire_cooldown.set_interval(shoot_cooldown)
	_fire_cooldown.advance(delta)

	if _shot_in_progress and not frame_anim.is_playing():
		_shot_in_progress = false

	if target != null and not is_instance_valid(target):
		target = null

	if target != null:
		sprite_2d.flip_h = target.global_position.x < global_position.x
		_try_start_shoot()


func _can_fire_now() -> bool:
	if _is_dead:
		return false
	if get_tree() != null and get_tree().paused:
		return false
	return _fire_cooldown.can_fire()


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
	if get_tree() != null and get_tree().paused:
		return
	# Verificacao obrigatoria e centralizada antes de instanciar qualquer projetil
	if not _shot_in_progress or not _fire_cooldown.consume_shot():
		return

	_shot_in_progress = false

	var dir_x: float = _pending_aim_dir
	if target != null and is_instance_valid(target):
		var dx_now: float = target.global_position.x - global_position.x
		if dx_now != 0.0:
			dir_x = sign(dx_now)

	var bullet_instance = BULLET.instantiate()
	get_parent().add_child(bullet_instance)
	bullet_instance.global_position = shoot_position.global_position
	bullet_instance.direction = Vector2(dir_x, 0.0)


func get_fire_cooldown_interval() -> float:
	return _fire_cooldown.get_effective_interval()


func take_attack_damage(damage: int, attack_id: int) -> void:
	if health_component:
		health_component.apply_damage(damage, attack_id)


func take_damage(damage: int) -> void:
	if health_component:
		health_component.apply_damage(damage, -1)


func _on_health_damaged(_amount: int, current: int, _maximum: int) -> void:
	if current <= 0 or _is_dead:
		return
	if not _shot_in_progress and frame_anim and frame_anim.has_animation("hurt"):
		frame_anim.play("hurt")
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
	if is_in_group("projectile_emitter"):
		remove_from_group("projectile_emitter")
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
	_try_start_shoot()


func _on_player_detection_body_exited(body: Node2D) -> void:
	if body != target:
		return
	target = null
	# Nunca zerar ou reiniciar o cooldown ao sair da area de deteccao
	if not _shot_in_progress:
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
