class_name EvolutionGate
extends StaticBody2D

const GATE_TEX: Texture2D = preload("res://pastas/powerups/evo_gate.png")

@export var gate_id: String = ""
@export var required_tier: int = PowerupCatalog.HERO_FORM_AMPLIFIED

var is_unlocked: bool = false
var _sprite: Sprite2D = null
var _label: Label = null
var _time: float = 0.0


func _ready() -> void:
	add_to_group("evolution_gate")
	collision_layer = 1
	collision_mask = 0

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(18.0, 40.0)
	col.shape = sh
	col.position = Vector2(0.0, -20.0)
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = GATE_TEX
	_sprite.scale = Vector2(0.85, 0.85)
	_sprite.position = Vector2(0.0, -20.0)
	add_child(_sprite)

	_label = Label.new()
	_label.text = "ESPIRITUAL" if required_tier >= PowerupCatalog.HERO_FORM_SPIRITUAL else "AMPLIADA"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.position = Vector2(-34.0, -48.0)
	_label.size = Vector2(68.0, 12.0)
	_label.add_theme_font_size_override("font_size", 6)
	_label.add_theme_color_override("font_color", PowerupCatalog.get_form_color(required_tier))
	add_child(_label)

	var sensor := Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2
	var scol := CollisionShape2D.new()
	var ssh := RectangleShape2D.new()
	ssh.size = Vector2(46.0, 46.0)
	scol.shape = ssh
	scol.position = Vector2(0.0, -20.0)
	sensor.add_child(scol)
	sensor.body_entered.connect(_on_sensor_body_entered)
	add_child(sensor)


func _process(delta: float) -> void:
	if is_unlocked:
		return
	_time += delta
	if _sprite:
		_sprite.modulate = Color(0.92 + sin(_time * 4.0) * 0.08, 1.0, 1.0, 0.94)


func _on_sensor_body_entered(body: Node2D) -> void:
	if is_unlocked or body == null or not body.is_in_group("player"):
		return
	try_unlock()


func try_unlock() -> bool:
	if is_unlocked:
		return false
	var pwm := PowerupManager.current
	if pwm == null or pwm.hero_form_tier < required_tier:
		return false
	is_unlocked = true
	CombatVFX.spawn_portal_burst(self, global_position + Vector2(0.0, -20.0), PowerupCatalog.get_form_color(required_tier))
	queue_free()
	return true
