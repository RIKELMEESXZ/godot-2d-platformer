class_name EnemyHealth
extends Node

signal health_changed(current: int, maximum: int)
signal damaged(amount: int, current: int, maximum: int)
signal died

@export var max_health: int = 2

var current_health: int = 2
var is_dead: bool = false
var _last_hit_attack_id: int = -1


func _ready() -> void:
	max_health = maxi(1, max_health)
	if current_health <= 0 or current_health > max_health:
		current_health = max_health
	health_changed.emit(current_health, max_health)


func setup(initial_health: int) -> void:
	var clamped := maxi(1, initial_health)
	max_health = clamped
	current_health = clamped
	is_dead = false
	_last_hit_attack_id = -1
	health_changed.emit(current_health, max_health)


func set_health_direct(value: int) -> void:
	var clamped := maxi(0, value)
	if clamped > max_health:
		max_health = clamped
	current_health = clamped
	is_dead = (current_health <= 0)
	health_changed.emit(current_health, max_health)


func apply_damage(amount: int, attack_id: int = -1) -> bool:
	if is_dead or amount <= 0:
		return false
	if attack_id >= 0 and attack_id == _last_hit_attack_id:
		return false

	if attack_id >= 0:
		_last_hit_attack_id = attack_id

	current_health = maxi(0, current_health - amount)
	health_changed.emit(current_health, max_health)
	damaged.emit(amount, current_health, max_health)

	if current_health <= 0:
		is_dead = true
		died.emit()

	return true


func heal(amount: int) -> bool:
	if is_dead or amount <= 0 or current_health >= max_health:
		return false
	current_health = mini(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)
	return true


func get_ratio() -> float:
	if max_health <= 0:
		return 0.0
	return clampf(float(current_health) / float(max_health), 0.0, 1.0)
