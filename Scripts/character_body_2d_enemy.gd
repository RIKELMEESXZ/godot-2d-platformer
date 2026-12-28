extends CharacterBody2D

@onready var player_node: CharacterBody2D = get_parent().get_node("CharacterBody2D")
var speed: float = 35.0
var gravity = 15
var health: int = 1

@export_range(-1, 1) var dir: int = 1

func _ready() -> void:
	if dir == 0:
		dir = 1
	$AnimatedSprite2D_Enemy.flip_h = false if dir == 1 else true
	$AnimatedSprite2D_Enemy.play("walk")
	add_to_group("enemy")
	
	if has_node("Hurtbox"):
		$Hurtbox.add_to_group("enemy_hurtbox")
		$Hurtbox.area_entered.connect(_on_hurtbox_area_entered)

func _physics_process(delta: float) -> void:
	velocity.y += gravity
	
	if dir == 1 and (_is_edge_detected($rightray) or _is_wall_detected($rightwallray)):
		_change_direction(-1)
	elif dir == -1 and (_is_edge_detected($leftray) or _is_wall_detected($leftwallray)):
		_change_direction(1)
	
	velocity.x = lerp(velocity.x, dir * speed, 10.0 * delta)
	
	move_and_slide()

func _is_edge_detected(ray: RayCast2D) -> bool:
	return !ray.is_colliding()

func _is_wall_detected(ray: RayCast2D) -> bool:
	if ray.is_colliding():
		var collider = ray.get_collider()
		if collider and collider is CharacterBody2D and collider == player_node:
			return false
		return true
	return false

func _change_direction(new_dir: int):
	$AnimatedSprite2D_Enemy.flip_h = false if new_dir == 1 else true
	dir = new_dir

func _wait_dir_change(desired_dir: int):
	await get_tree().create_timer(0.5).timeout
	dir = desired_dir

func take_damage(damage: int) -> void:
	health -= damage
	if health <= 0:
		die()

func die() -> void:
	queue_free()

func _on_area_2d_enemy_body_entered(body: Node2D) -> void:
	if body == player_node:
		get_tree().call_deferred("reload_current_scene")

func _on_hurtbox_area_entered(area: Area2D) -> void:
	if area == player_node.AttackArea2D:
		take_damage(1)
