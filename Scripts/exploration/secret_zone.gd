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
	var col := Color("#3ddc84") if discovered else accent_color
	var pulse := 0.55 + sin(_time * 3.4) * 0.25
	# Brilho ambiental organico e particulas runicas sutis (sem moldura quadrada artificial)
	draw_circle(Vector2(0.0, 8.0), 18.0, Color(col.r, col.g, col.b, 0.06 if discovered else 0.11 * pulse))
	var mote_count: int = 3 if discovered else 5
	for i: int in range(mote_count):
		var ang := _time * (1.1 + float(i) * 0.22) + float(i) * (TAU / float(mote_count))
		var rx := cos(ang) * (16.0 + float(i % 2) * 8.0)
		var ry := sin(ang * 1.3) * 10.0 - 4.0
		var alpha := (0.28 if discovered else 0.62) * (0.65 + 0.35 * sin(_time * 4.5 + float(i)))
		draw_circle(Vector2(rx, ry), 1.6, Color(col.r, col.g, col.b, alpha))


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
