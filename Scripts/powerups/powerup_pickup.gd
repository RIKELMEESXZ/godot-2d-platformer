class_name PowerupPickup
extends Area2D

const SHEET_TEX: Texture2D = preload("res://pastas/powerups/powerups_sheet.png")

@export var powerup_id: String = "SPEED_ESSENCE"
@export var pickup_uid: String = ""

var is_collected: bool = false
var _sprite: Sprite2D = null
var _label: Label = null
var _accent: Color = Color("#38bdf8")
var _time: float = 0.0


func _ready() -> void:
	add_to_group("powerup_pickup")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false

	var info: Dictionary = PowerupCatalog.get_powerup(powerup_id)
	var icon_idx: int = int(info.get("icon_idx", 0))
	_accent = info.get("color", Color("#38bdf8"))

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 12.0
	col.shape = shape
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = SHEET_TEX
	_sprite.hframes = 6
	_sprite.vframes = 1
	_sprite.frame = clampi(icon_idx, 0, 5)
	_sprite.scale = Vector2(0.75, 0.75)
	add_child(_sprite)

	_label = Label.new()
	_label.text = str(info.get("short", "ITEM"))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-30.0, -24.0)
	_label.size = Vector2(60.0, 12.0)
	_label.add_theme_font_size_override("font_size", 6)
	_label.add_theme_color_override("font_color", _accent)
	add_child(_label)

	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if is_collected:
		return
	_time += delta
	if _sprite:
		_sprite.position.y = sin(_time * 4.2) * 3.0
	queue_redraw()


func _draw() -> void:
	if is_collected:
		return
	var y_off: float = sin(_time * 4.2) * 3.0
	var a: float = 0.34 + sin(_time * 5.4) * 0.14
	draw_circle(Vector2(0.0, y_off), 12.0, Color(_accent.r, _accent.g, _accent.b, a))
	draw_arc(Vector2(0.0, y_off), 13.0, _time * 2.5, _time * 2.5 + PI * 1.2, 14, Color(_accent.r, _accent.g, _accent.b, 0.85), 1.5)


func _on_body_entered(body: Node2D) -> void:
	if body != null and body.is_in_group("player"):
		collect_for(body)


func collect_for(collector: Node) -> bool:
	if is_collected:
		return false
	is_collected = true
	var pwm := PowerupManager.ensure(get_tree())
	var ok: bool = pwm.activate_powerup(powerup_id, collector) if pwm != null else true
	CombatVFX.spawn_portal_burst(self, global_position, _accent)
	queue_free()
	return ok
