extends StaticBody2D

signal broken(secret_id: String)

@export var secret_id: String = "secret_1"
@export var max_hits: int = 2

@onready var sprite: Sprite2D = $Sprite2D
@onready var solid_shape: CollisionShape2D = $CollisionShape2D
@onready var hurtbox: Area2D = $Hurtbox

var current_hits: int = 0
var is_broken: bool = false
var _last_attack_id: int = -1


func _ready() -> void:
	add_to_group("breakable_wall")
	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
	current_hits = max_hits

	var pm := GameProgress.current
	if pm != null and pm.has_method("is_secret_found") and pm.is_secret_found(secret_id):
		_apply_already_broken()


func take_attack_damage_from(amount: int, attack_id: int, _attacker_pos: Vector2) -> bool:
	return take_attack_damage(amount, attack_id)


func take_attack_damage(amount: int, attack_id: int = -1) -> bool:
	if is_broken:
		return false
	if attack_id > 0 and attack_id == _last_attack_id:
		return false
	_last_attack_id = attack_id
	current_hits = maxi(0, current_hits - maxi(1, amount))
	if current_hits <= 0:
		_shatter()
	else:
		if sprite:
			sprite.modulate = Color(1.6, 1.3, 0.85, 1.0)
			var tw := create_tween()
			tw.tween_property(sprite, "modulate", Color(1.0, 1.0, 1.0, 1.0), 0.16)
		CombatVFX.spawn_hit_spark(self, global_position, 0.0)
		CombatVFX.play_hit_sfx(self)
	return true


func take_damage(amount: int) -> void:
	take_attack_damage(amount, -1)


func _shatter() -> void:
	is_broken = true
	if solid_shape:
		solid_shape.set_deferred("disabled", true)
	if hurtbox:
		hurtbox.set_deferred("monitoring", false)
		hurtbox.set_deferred("monitorable", false)
	CombatVFX.play_defeat_sfx(self)
	CombatVFX.spawn_stone_shatter(self, global_position)
	var pm := GameProgress.current
	if pm != null and pm.has_method("record_secret_found"):
		pm.record_secret_found(secret_id)
	broken.emit(secret_id)
	if sprite:
		var tw := create_tween()
		tw.tween_property(sprite, "modulate:a", 0.0, 0.18)
		tw.tween_callback(queue_free)
	else:
		queue_free()


func _apply_already_broken() -> void:
	is_broken = true
	queue_free()
