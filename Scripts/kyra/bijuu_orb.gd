extends Area2D

const SFX_BIJUU: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_bijuu.wav")
const SFX_SUPER: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_super_bijuu.wav")

@export var speed: float = 240.0
@export var damage: int = 2
@export var boss_damage_cap: int = 2
@export var splash_radius: float = 0.0
@export var is_super: bool = false
@export var is_counter: bool = false
@export var lifetime: float = 2.4
@export var tint_color: Color = Color("#c084fc")
@export var element: String = "spirit"
@export var slow_duration: float = 0.0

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
		scale = Vector2(2.25, 2.25)
		if sprite:
			sprite.modulate = tint_color.lightened(0.18)
	elif is_counter:
		scale = Vector2(1.70, 1.70)
		if sprite:
			sprite.modulate = Color("#38bdf8").lerp(tint_color, 0.4)
	else:
		scale = Vector2(1.35, 1.35)
		if sprite:
			sprite.modulate = tint_color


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
		CombatVFX.spawn_hit_spark(self, global_position, -direction.x)
		if sprite:
			sprite.self_modulate = Color(1.0 + 0.16 * sin(_age * 24.0), 1.0, 1.0, 1.0)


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
	# Efeito glacial do Boreal: desacelera inimigos comuns temporariamente (sem quebrar chefes)
	if slow_duration > 0.0 and not target.is_in_group("boss"):
		apply_frost_slow(target, slow_duration)


static func apply_frost_slow(target: Node, duration: float) -> void:
	if target == null or not is_instance_valid(target) or duration <= 0.0:
		return
	var existing := target.get_node_or_null("_FrostSlowEffect")
	if existing != null:
		existing.set("remaining", maxf(float(existing.get("remaining")), duration))
		return
	var eff := _FrostSlowNode.new()
	eff.name = "_FrostSlowEffect"
	eff.remaining = duration
	target.add_child(eff)


class _FrostSlowNode extends Node:
	var remaining: float = 2.0
	var _prev_modulate: Color = Color.WHITE

	func _ready() -> void:
		var p := get_parent()
		if p is CanvasItem:
			_prev_modulate = (p as CanvasItem).modulate
			(p as CanvasItem).modulate = Color(0.62, 0.90, 1.0, _prev_modulate.a)
		if p != null:
			p.set_meta("frost_slowed", true)

	func _physics_process(delta: float) -> void:
		remaining -= delta
		var p := get_parent()
		if p == null or not is_instance_valid(p):
			queue_free()
			return
		if p is CharacterBody2D:
			(p as CharacterBody2D).velocity.x *= 0.58
		if remaining <= 0.0:
			if p is CanvasItem:
				(p as CanvasItem).modulate = _prev_modulate
			p.set_meta("frost_slowed", false)
			queue_free()


func _explode() -> void:
	if _exploded:
		return
	_exploded = true

	if splash_radius > 0.0 and is_inside_tree():
		for e in get_tree().get_nodes_in_group("enemy"):
			if is_instance_valid(e) and e is Node2D:
				if (e as Node2D).global_position.distance_to(global_position) <= splash_radius:
					_apply_hit(e)

	CombatVFX.spawn_defeat_burst(self, global_position, tint_color)
	if is_super:
		CombatVFX.spawn_portal_burst(self, global_position, tint_color.lightened(0.25))
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if _exploded or body.is_in_group("player") or body.is_in_group("kyra_pet"):
		return
	if body.is_in_group("enemy"):
		_apply_hit(body)
		_explode()
	elif body is TileMapLayer or body is StaticBody2D:
		_explode()


func _on_area_entered(area: Area2D) -> void:
	if _exploded:
		return
	if area.is_in_group("enemy_hurtbox"):
		var enemy := area.get_parent()
		if enemy != null:
			_apply_hit(enemy)
			_explode()
