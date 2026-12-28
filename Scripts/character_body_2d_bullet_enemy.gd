extends CharacterBody2D

const BULLET = preload("uid://e7a1ybnnb5r3")

@onready var sprite_2d: Sprite2D = $Sprite2D
@onready var shoot_position: Marker2D = $shoot_position
@onready var frame_anim: AnimationPlayer = $Sprite2D/frame_anim

@export var target : CharacterBody2D


func _ready() -> void:
	pass

func _process(delta: float) -> void:
	if target == null:
		return
		
	if target.global_position.x < global_position.x:
		sprite_2d.flip_h = true
	else:
		sprite_2d.flip_h = false
		
func shoot_seed():
	if target == null:
		return
		
	var bullet_instance = BULLET.instantiate()
	get_parent().add_child(bullet_instance)
	bullet_instance.global_position = shoot_position.global_position
	bullet_instance.direction = Vector2(target.global_position.x - global_position.x, 0).normalized()

func _on_player_detection_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D:
		target = body
		if target != null:
			frame_anim.play("shoot")

func _on_player_detection_body_exited(body: Node2D) -> void:
	if body is CharacterBody2D:
		target = null
		frame_anim.play("idle")
		
		
