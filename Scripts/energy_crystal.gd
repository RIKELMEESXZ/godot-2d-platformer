extends Area2D

@export var crystal_id: String = ""
@export var stage_id: String = "stage_1"

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow_light: PointLight2D = $GlowLight

const ANIM_FPS: float = 6.5
const FLOAT_AMPLITUDE: float = 2.0
const FLOAT_SPEED: float = 3.2

var _collected: bool = false
var _time: float = 0.0
var _resolved_id: String = ""


func _ready() -> void:
	add_to_group("crystal")
	_resolved_id = crystal_id if not crystal_id.is_empty() else ("%s_%s" % [stage_id, name])

	var pm := GameProgress.ensure(get_tree())
	if pm != null and pm.is_crystal_collected(_resolved_id):
		queue_free()
		return

	_time = float(abs(_resolved_id.hash()) % 628) / 100.0
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	if sprite:
		sprite.frame = int(_time * ANIM_FPS) % 4
		sprite.position.y = sin(_time * FLOAT_SPEED) * FLOAT_AMPLITUDE
	if glow_light:
		glow_light.energy = 0.36 + sin(_time * FLOAT_SPEED) * 0.08


func get_crystal_id() -> String:
	return _resolved_id if not _resolved_id.is_empty() else crystal_id


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	remove_from_group("crystal")

	var pm := GameProgress.ensure(get_tree())
	if pm != null:
		pm.collect_crystal(_resolved_id, stage_id)

	CombatVFX.play_crystal_sfx(self)
	CombatVFX.spawn_crystal_burst(self, global_position)
	queue_free()
