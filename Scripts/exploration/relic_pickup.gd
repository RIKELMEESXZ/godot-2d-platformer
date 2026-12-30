class_name RelicPickup
extends Area2D

const RELICS_TEX: Texture2D = preload("res://pastas/exploration/relics_sheet.png")

@export var relic_id: String = ""

var is_collected: bool = false
var _sprite: Sprite2D = null
var _icon_idx: int = 0
var _is_spiritual: bool = false
var _time: float = 0.0
var _kyra_resonating: bool = false


func _ready() -> void:
	add_to_group("relic_pickup")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false

	var info: Dictionary = ExplorationCatalog.get_relic(relic_id)
	_icon_idx = int(info.get("icon_idx", 0))
	_is_spiritual = bool(info.get("spiritual", false))

	var em := ExplorationManager.ensure(get_tree())
	if em != null and em.is_relic_collected(relic_id):
		is_collected = true
		queue_free()
		return

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 12.0
	col.shape = shape
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = RELICS_TEX
	_sprite.hframes = 8
	_sprite.vframes = 1
	_sprite.frame = clampi(_icon_idx, 0, 7)
	_sprite.scale = Vector2(0.75, 0.75)
	add_child(_sprite)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if is_collected:
		return
	_time += delta
	if _sprite:
		_sprite.position.y = sin(_time * 3.4) * 3.0
	if _is_spiritual:
		var kpet := get_tree().get_first_node_in_group("kyra_pet") as Node2D
		_kyra_resonating = is_instance_valid(kpet) and kpet.global_position.distance_to(global_position) <= 130.0
	queue_redraw()


func _draw() -> void:
	if is_collected:
		return
	var col := Color("#c084fc") if _is_spiritual else Color("#fbbf24")
	var rad := 14.0 if _kyra_resonating else 10.0
	var a := 0.36 + sin(_time * 5.0) * 0.14
	draw_circle(Vector2(0.0, sin(_time * 3.4) * 3.0), rad, Color(col.r, col.g, col.b, a))


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		collect()


func collect() -> bool:
	if is_collected:
		return false
	is_collected = true
	var em := ExplorationManager.ensure(get_tree())
	var ok: bool = em.collect_relic(relic_id) if em != null else true
	CombatVFX.spawn_portal_burst(self, global_position, Color("#c084fc") if _is_spiritual else Color("#fbbf24"))
	queue_free()
	return ok
