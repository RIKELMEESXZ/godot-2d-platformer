class_name SecretZone
extends Area2D

@export var secret_id: String = ""
@export var zone_size: Vector2 = Vector2(56.0, 44.0)
@export var accent_color: Color = Color("#38bdf8")

var discovered: bool = false
var _time: float = 0.0


func _ready() -> void:
	add_to_group("secret_zone")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = zone_size
	col.shape = shape
	add_child(col)

	var em := ExplorationManager.ensure(get_tree())
	if em != null and em.is_secret_discovered(secret_id):
		discovered = true
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var half := zone_size * 0.5
	var pulse := 0.24 + sin(_time * 3.8) * 0.12
	var col := Color("#3ddc84") if discovered else accent_color
	# Moldura discreta de runas luminosas indicando passagem ou camara secreta
	draw_rect(Rect2(-half, zone_size), Color(col.r, col.g, col.b, 0.07 if discovered else pulse * 0.32), true)
	draw_rect(Rect2(-half, zone_size), Color(col.r, col.g, col.b, 0.28 if discovered else 0.55), false, 1.0)
	if not discovered:
		# Pequenos diamantes runicos nos cantos como pista visual subtil
		var corners: Array[Vector2] = [
			Vector2(-half.x + 5.0, -half.y + 5.0),
			Vector2(half.x - 5.0, -half.y + 5.0),
			Vector2(-half.x + 5.0, half.y - 5.0),
			Vector2(half.x - 5.0, half.y - 5.0),
		]
		for pt: Vector2 in corners:
			draw_circle(pt, 2.2, Color(col.r, col.g, col.b, 0.72 + sin(_time * 5.0) * 0.2))


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		trigger_discovery()


func trigger_discovery() -> bool:
	if discovered:
		return false
	discovered = true
	var em := ExplorationManager.ensure(get_tree())
	var ok: bool = em.discover_secret(secret_id) if em != null else true
	CombatVFX.spawn_portal_burst(self, global_position, accent_color)
	return ok
