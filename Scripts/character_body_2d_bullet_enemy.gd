extends CharacterBody2D

const BULLET = preload("uid://e7a1ybnnb5r3")

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var shoot_position: Marker2D = $shoot_position
@onready var frame_anim: AnimationPlayer = $Sprite2D/frame_anim

@export var target: CharacterBody2D
@export var health: int = 1
@export var shoot_cooldown: float = 1.2

var shoot_timer: float = 0.0


func _ready() -> void:
	add_to_group("enemy")
	if has_node("Hurtbox"):
		$Hurtbox.add_to_group("enemy_hurtbox")
	frame_anim.play("idle")


func _process(delta: float) -> void:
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


func shoot_seed() -> void:
	if target == null or not is_instance_valid(target):
		return

	var bullet_instance = BULLET.instantiate()
	get_parent().add_child(bullet_instance)
	bullet_instance.global_position = shoot_position.global_position
	var dx: float = target.global_position.x - global_position.x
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
	if body.is_in_group("player") and body is CharacterBody2D:
		target = body
		shoot_timer = shoot_cooldown
		frame_anim.play("shoot")


func _on_player_detection_body_exited(body: Node2D) -> void:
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
