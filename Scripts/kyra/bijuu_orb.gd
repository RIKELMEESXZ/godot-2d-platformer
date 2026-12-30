extends Area2D

const SFX_BIJUU: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_bijuu.wav")
const SFX_SUPER: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_super_bijuu.wav")

@export var speed: float = 240.0
@export var damage: int = 3
@export var boss_damage_cap: int = 2
@export var splash_radius: float = 0.0
@export var is_super: bool = false
@export var is_counter: bool = false
@export var lifetime: float = 2.4

var direction: Vector2 = Vector2.RIGHT
var attack_id: int = 7000
var _age: float = 0.0
var _trail_timer: float = 0.0
var _exploded: bool = false
var _hit_targets: Array[Node] = []

@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("kyra_projectile")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	if is_super:
		scale = Vector2(2.3, 2.3)
		if sprite:
			sprite.modulate = Color(1.25, 0.85, 1.4, 1.0)
	elif is_counter:
		scale = Vector2(1.75, 1.75)
		if sprite:
			sprite.modulate = Color(0.65, 1.3, 1.5, 1.0)
	else:
		scale = Vector2(1.35, 1.35)


func _physics_process(delta: float) -> void:
	if _exploded:
		return
	_age += delta
	if _age >= lifetime:
		_explode()
		return
	global_position += direction.normalized() * speed * delta
	if sprite:
		sprite.frame = int(_age * 14.0) % 4
		sprite.rotation += delta * 9.0
	_trail_timer -= delta
	if _trail_timer <= 0.0 and not GameSettings.is_low_perf_mode():
		_trail_timer = 0.045
		var tcol := Color("#f43f5e") if is_super else (Color("#38bdf8") if is_counter else Color("#c084fc"))
		CombatVFX.spawn_hit_spark(self, global_position, -direction.x)
		if sprite:
			sprite.self_modulate = Color(1.0 + 0.18 * sin(_age * 24.0), 1.0, 1.0, 1.0)
			if is_super:
				sprite.self_modulate = tcol.lightened(0.35)


func _apply_hit(target: Node) -> void:
	if target == null or not is_instance_valid(target) or target in _hit_targets:
		return
	if not target.is_in_group("enemy"):
		return
	_hit_targets.append(target)
	var applied_dmg := mini(damage, boss_damage_cap) if target.is_in_group("boss") else damage
	if target.has_method("take_attack_damage"):
		target.take_attack_damage(applied_dmg, attack_id)
	elif target.has_method("take_damage"):
		target.take_damage(applied_dmg)


func _explode() -> void:
	if _exploded:
		return
	_exploded = true

	# Explosao em area da Bomba Bijuu Sobrecarregada atingindo multiplos inimigos e barreiras espirituais proximas
	if splash_radius > 0.0 and is_inside_tree():
		for e in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e) and e is Node2D:
				if (e as Node2D).global_position.distance_to(global_position) <= splash_radius:
					_apply_hit(e)
		for b in get_tree().get_nodes_in_group("spirit_barrier"):
			if is_instance_valid(b) and b is Node2D:
				if (b as Node2D).global_position.distance_to(global_position) <= splash_radius and b.has_method("shatter_by_kyra"):
					b.shatter_by_kyra()

	# Visual de explosao espiritual
	var col := Color("#f43f5e") if is_super else (Color("#38bdf8") if is_counter else Color("#c084fc"))
	CombatVFX.spawn_defeat_burst(self, global_position, col)
	if is_super:
		CombatVFX.spawn_portal_burst(self, global_position, Color("#fbbf24"))
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _exploded or body.is_in_group("player") or body.is_in_group("kyra_pet"):
		return
	if body.is_in_group("spirit_barrier") and body.has_method("shatter_by_kyra"):
		body.shatter_by_kyra()
		_explode()
		return
	if body.is_in_group("enemy"):
		_apply_hit(body)
		_explode()
	elif body is TileMapLayer or body is StaticBody2D:
		_explode()


func _on_area_entered(area: Area2D) -> void:
	if _exploded:
		return
	if area.is_in_group("spirit_barrier_area"):
		var barrier := area.get_parent()
		if barrier != null and barrier.has_method("shatter_by_kyra"):
			barrier.shatter_by_kyra()
			_explode()
			return
	if area.is_in_group("enemy_hurtbox"):
		var enemy := area.get_parent()
		if enemy != null:
			_apply_hit(enemy)
			_explode()
