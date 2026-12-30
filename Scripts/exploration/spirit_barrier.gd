class_name SpiritBarrier
extends StaticBody2D

const BARRIER_TEX: Texture2D = preload("res://pastas/exploration/spirit_barrier.png")

@export var barrier_id: String = ""

var is_broken: bool = false
var _sprite: Sprite2D = null
var _solid_shape: CollisionShape2D = null
var _detect_area: Area2D = null
var _time: float = 0.0


func _ready() -> void:
	add_to_group("spirit_barrier")
	collision_layer = 1
	collision_mask = 0

	var em := ExplorationManager.ensure(get_tree())
	if em != null and not barrier_id.is_empty() and em.is_barrier_broken(barrier_id):
		is_broken = true
		queue_free()
		return

	_solid_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(20.0, 40.0)
	_solid_shape.shape = rect
	_solid_shape.position = Vector2(0.0, -20.0)
	add_child(_solid_shape)

	_sprite = Sprite2D.new()
	_sprite.texture = BARRIER_TEX
	_sprite.scale = Vector2(0.85, 0.85)
	_sprite.position = Vector2(0.0, -20.0)
	add_child(_sprite)

	_detect_area = Area2D.new()
	_detect_area.name = "SpiritHitArea"
	_detect_area.add_to_group("spirit_barrier_area")
	_detect_area.collision_layer = 4
	_detect_area.collision_mask = 0
	var acol := CollisionShape2D.new()
	var arect := RectangleShape2D.new()
	arect.size = Vector2(26.0, 44.0)
	acol.shape = arect
	acol.position = Vector2(0.0, -20.0)
	_detect_area.add_child(acol)
	add_child(_detect_area)

	var hint := Label.new()
	hint.text = "KYRA"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(-20.0, -48.0)
	hint.size = Vector2(40.0, 12.0)
	hint.add_theme_font_size_override("font_size", 7)
	hint.add_theme_color_override("font_color", Color("#c084fc"))
	add_child(hint)


func _process(delta: float) -> void:
	if is_broken:
		return
	_time += delta
	if _sprite:
		_sprite.modulate = Color(1.0, 0.92 + sin(_time * 4.5) * 0.08, 1.0, 0.95)


func shatter_by_kyra() -> bool:
	if is_broken:
		return false
	is_broken = true
	var em := ExplorationManager.ensure(get_tree())
	if em != null:
		if not barrier_id.is_empty():
			em.record_barrier_broken(barrier_id)
		else:
			em.on_kyra_skill_used()
	CombatVFX.spawn_defeat_burst(self, global_position + Vector2(0.0, -20.0), Color("#c084fc"))
	CombatVFX.spawn_portal_burst(self, global_position + Vector2(0.0, -20.0), Color("#fbbf24"))
	queue_free()
	return true
