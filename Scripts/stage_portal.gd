extends Node2D

@export_enum("crimson", "depths", "sanctuary") var portal_style: int = 0
@export var is_entrance: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow_light: PointLight2D = $GlowLight
@onready var particles: CPUParticles2D = $PortalParticles

var _time: float = 0.0
var _base_energy: float = 0.80


func _ready() -> void:
	if sprite:
		sprite.frame = clampi(portal_style, 0, 2)
		if is_entrance:
			sprite.modulate = Color(0.86, 0.88, 0.94, 1.0)

	var glow_col := Color("#fb7185")
	var part_col := Color(1.0, 0.60, 0.45, 0.85)
	if portal_style == 1:
		glow_col = Color("#c084fc")
		part_col = Color(0.78, 0.56, 1.0, 0.85)
	elif portal_style == 2:
		glow_col = Color("#3ddc84")
		part_col = Color(0.50, 0.96, 0.72, 0.90)

	_base_energy = 0.45 if is_entrance else 0.88
	if glow_light:
		glow_light.color = glow_col
		glow_light.energy = _base_energy
	if particles:
		particles.color = part_col
		particles.emitting = not is_entrance


func _process(delta: float) -> void:
	if glow_light:
		_time += delta
		glow_light.energy = _base_energy + sin(_time * 2.4) * 0.12
