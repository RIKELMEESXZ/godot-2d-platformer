extends CharacterBody2D

const BULLET = preload("uid://e7a1ybnnb5r3")

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var shoot_position: Marker2D = $shoot_position
@onready var frame_anim: AnimationPlayer = $Sprite2D/frame_anim

@export var target: CharacterBody2D
@export var health: int = 1
@export var shoot_cooldown: float = 1.2
@export var fire_once_per_jump_cycle: bool = false
@export var jump_trigger_range_x: float = 300.0
@export var jump_trigger_range_y: float = 170.0

var shoot_timer: float = 0.0

var _tracked_player: CharacterBody2D = null
var _was_player_on_floor: bool = true
var _was_ascending: bool = false
var _jump_cycle_active: bool = false
var _fired_this_jump_cycle: bool = false
var _shot_pending: bool = false


func _ready() -> void:
	add_to_group("enemy")
	if has_node("Hurtbox"):
		$Hurtbox.add_to_group("enemy_hurtbox")
	frame_anim.play("idle")


func _physics_process(_delta: float) -> void:
	if not fire_once_per_jump_cycle:
		return

	var player := _resolve_tracked_player()
	if player == null:
		return

	var on_floor := player.is_on_floor()
	var ascending := player.velocity.y < -10.0

	if on_floor:
		# Aterrissou: encerra o ciclo de pulo atual e reabilita um novo disparo no proximo pulo
		_was_player_on_floor = true
		_was_ascending = false
		_jump_cycle_active = false
		_fired_this_jump_cycle = false
		return

	# Detecta inicio de um novo ciclo de pulo (do chao para o ar, Coyote Time ou impulso vertical)
	if not _jump_cycle_active:
		if (_was_player_on_floor and ascending) or (not _was_ascending and player.velocity.y < -120.0):
			_jump_cycle_active = true
			_fired_this_jump_cycle = false

	_was_player_on_floor = false
	_was_ascending = ascending

	# Dispara exatamente um projetil por ciclo de pulo enquanto no alcance do lancador
	if _jump_cycle_active and not _fired_this_jump_cycle and _is_player_in_jump_range(player):
		_trigger_single_jump_shot(player)


func _process(delta: float) -> void:
	if fire_once_per_jump_cycle:
		var player := _resolve_tracked_player()
		if player != null and _is_player_in_jump_range(player):
			sprite_2d.flip_h = player.global_position.x < global_position.x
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


func _resolve_tracked_player() -> CharacterBody2D:
	if _tracked_player != null and is_instance_valid(_tracked_player):
		return _tracked_player
	var p := get_tree().get_first_node_in_group("player")
	if p is CharacterBody2D:
		_tracked_player = p
		_was_player_on_floor = _tracked_player.is_on_floor()
		_was_ascending = _tracked_player.velocity.y < -10.0
	else:
		_tracked_player = null
	return _tracked_player


func _is_player_in_jump_range(player: CharacterBody2D) -> bool:
	var dx := absf(player.global_position.x - global_position.x)
	var dy := absf(player.global_position.y - global_position.y)
	return dx <= jump_trigger_range_x and dy <= jump_trigger_range_y


func _trigger_single_jump_shot(player: CharacterBody2D) -> void:
	_fired_this_jump_cycle = true
	_shot_pending = true
	sprite_2d.flip_h = player.global_position.x < global_position.x
	frame_anim.stop()
	frame_anim.play("shoot")


func shoot_seed() -> void:
	var aim_target: CharacterBody2D = null
	if fire_once_per_jump_cycle:
		if not _shot_pending:
			return
		_shot_pending = false
		aim_target = _resolve_tracked_player()
	else:
		aim_target = target

	if aim_target == null or not is_instance_valid(aim_target):
		return

	var bullet_instance = BULLET.instantiate()
	get_parent().add_child(bullet_instance)
	bullet_instance.global_position = shoot_position.global_position
	var dx: float = aim_target.global_position.x - global_position.x
	if dx == 0.0:
		dx = -1.0 if sprite_2d.flip_h else 1.0
	bullet_instance.direction = Vector2(sign(dx), 0.0)


func take_damage(damage: int) -> void:
	health -= damage
	if health <= 0:
		die()


func die() -> void:
	queue_free()


func _on_player_detection_body_entered(body: Node2D) -> void:
	if not (body.is_in_group("player") and body is CharacterBody2D):
		return
	if fire_once_per_jump_cycle:
		_tracked_player = body
		return
	target = body
	shoot_timer = shoot_cooldown
	frame_anim.play("shoot")


func _on_player_detection_body_exited(body: Node2D) -> void:
	if fire_once_per_jump_cycle:
		return
	if body == target:
		target = null
		shoot_timer = 0.0
		frame_anim.play("idle")


func _on_area_2d_enemy_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
