extends StaticBody2D

enum State { SOLID, SHAKING, GONE }

@export var shake_duration: float = 0.60
@export var respawn_duration: float = 2.80

@onready var sprite: Sprite2D = $Sprite2D
@onready var solid_shape: CollisionShape2D = $CollisionShape2D
@onready var trigger_area: Area2D = $TriggerArea

var current_state: State = State.SOLID
var _timer: float = 0.0
var _base_sprite_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group("crumbling_platform")
	if sprite:
		_base_sprite_pos = sprite.position
	if trigger_area:
		trigger_area.body_entered.connect(_on_trigger_body_entered)


func _physics_process(delta: float) -> void:
	if current_state == State.SHAKING:
		_timer -= delta
		if sprite:
			sprite.position = _base_sprite_pos + Vector2(randf_range(-1.6, 1.6), randf_range(-0.8, 0.8))
			sprite.modulate = Color(1.15, 0.72, 0.55, 1.0)
		if _timer <= 0.0:
			_collapse()
	elif current_state == State.GONE:
		_timer -= delta
		if _timer <= 0.0:
			_respawn()


func _on_trigger_body_entered(body: Node2D) -> void:
	if current_state != State.SOLID:
		return
	if body.is_in_group("player"):
		trigger_collapse()


func trigger_collapse() -> void:
	if current_state != State.SOLID:
		return
	current_state = State.SHAKING
	_timer = shake_duration
	CombatVFX.spawn_miss_whiff(self, global_position + Vector2(0.0, 6.0), 0.0)


func _collapse() -> void:
	current_state = State.GONE
	_timer = respawn_duration
	if solid_shape:
		solid_shape.set_deferred("disabled", true)
	if sprite:
		sprite.position = _base_sprite_pos
		var tw := create_tween()
		tw.tween_property(sprite, "modulate:a", 0.14, 0.14)
	CombatVFX.spawn_stone_shatter(self, global_position)


func _respawn() -> void:
	current_state = State.SOLID
	if solid_shape:
		solid_shape.set_deferred("disabled", false)
	if sprite:
		sprite.position = _base_sprite_pos
		sprite.modulate = Color(0.75, 0.95, 1.15, 0.3)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.22)
