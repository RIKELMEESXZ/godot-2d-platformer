extends Area2D

var speed: float = 135.0
var direction: Vector2 = Vector2.LEFT
var max_lifetime: float = 5.0

@onready var sprite: Sprite2D = $Sprite2D

var _time: float = 0.0


func _ready() -> void:
	add_to_group("boss_projectile")
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_time += delta
	if _time >= max_lifetime:
		queue_free()
		return

	position += direction.normalized() * speed * delta
	if sprite:
		sprite.frame = int(_time * 10.0) % 4

	if global_position.x < -16.0 or global_position.x > 656.0 or global_position.y < -16.0 or global_position.y > 336.0:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		var hit_pos := global_position
		queue_free()
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body, hit_pos)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
		return
	if not body.is_in_group("boss") and not body.is_in_group("enemy"):
		queue_free()
