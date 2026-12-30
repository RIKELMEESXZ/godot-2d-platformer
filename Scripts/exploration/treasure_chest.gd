class_name TreasureChest
extends Area2D

const CHEST_TEX: Texture2D = preload("res://pastas/exploration/chests_sheet.png")

@export var chest_id: String = ""
@export var tier: String = "COMMON"

var is_opened: bool = false
var _sprite: Sprite2D = null
var _label: Label = null
var _time: float = 0.0
var _kyra_near: bool = false


func _ready() -> void:
	add_to_group("treasure_chest")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(22.0, 20.0)
	col.shape = rect
	col.position = Vector2(0.0, -10.0)
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = CHEST_TEX
	_sprite.hframes = 4
	_sprite.vframes = 2
	_sprite.scale = Vector2(0.75, 0.75)
	_sprite.position = Vector2(0.0, -12.0)
	add_child(_sprite)

	_label = Label.new()
	_label.text = _tier_tag()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-28.0, -32.0)
	_label.size = Vector2(56.0, 14.0)
	_label.add_theme_font_size_override("font_size", 7)
	_label.add_theme_color_override("font_color", _tier_color())
	add_child(_label)

	var em := ExplorationManager.ensure(get_tree())
	if em != null and em.is_chest_opened(chest_id):
		is_opened = true
	_sync_frame()
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_time += delta
	if tier == "SPIRITUAL" and not is_opened:
		var kpet := get_tree().get_first_node_in_group("kyra_pet") as Node2D
		_kyra_near = is_instance_valid(kpet) and kpet.global_position.distance_to(global_position) <= 120.0
	else:
		_kyra_near = false
	if _sprite and not is_opened:
		var pulse := 1.0 + sin(_time * (5.5 if _kyra_near else 3.0)) * (0.08 if _kyra_near else 0.03)
		_sprite.scale = Vector2(0.75 * pulse, 0.75 * pulse)
	queue_redraw()


func _draw() -> void:
	if is_opened:
		return
	var col := _tier_color()
	var alpha := 0.35 + sin(_time * 4.0) * 0.12
	if _kyra_near:
		alpha = 0.62
	draw_circle(Vector2(0.0, -10.0), 14.0 if _kyra_near else 11.0, Color(col.r, col.g, col.b, alpha * 0.4))


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		open_chest()


func open_chest() -> Dictionary:
	if is_opened:
		return {"opened": false}
	var kpet := get_tree().get_first_node_in_group("kyra_pet") as Node2D
	var kyra_close: bool = is_instance_valid(kpet) and kpet.global_position.distance_to(global_position) <= 150.0
	var em := ExplorationManager.ensure(get_tree())
	var res: Dictionary = em.open_chest(chest_id, tier, kyra_close) if em != null else {"opened": true}
	is_opened = true
	_sync_frame()
	if _sprite:
		var tw := create_tween()
		tw.tween_property(_sprite, "scale", Vector2(0.95, 0.95), 0.12)
		tw.tween_property(_sprite, "scale", Vector2(0.75, 0.75), 0.16)
	CombatVFX.spawn_portal_burst(self, global_position + Vector2(0.0, -10.0), _tier_color())
	return res


func _sync_frame() -> void:
	if _sprite == null:
		return
	var col_idx: int = _tier_col()
	_sprite.frame = (4 + col_idx) if is_opened else col_idx
	if _label:
		_label.visible = not is_opened


func _tier_col() -> int:
	match tier:
		"RARE":
			return 1
		"SPIRITUAL":
			return 2
		"LEGENDARY":
			return 3
		_:
			return 0


func _tier_tag() -> String:
	match tier:
		"RARE":
			return "RARO"
		"SPIRITUAL":
			return "KYRA"
		"LEGENDARY":
			return "LENDÁRIO"
		_:
			return "BAÚ"


func _tier_color() -> Color:
	match tier:
		"RARE":
			return Color("#38bdf8")
		"SPIRITUAL":
			return Color("#c084fc")
		"LEGENDARY":
			return Color("#fbbf24")
		_:
			return Color("#e2e8f0")
