extends Area2D

signal energy_collected(amount: float, biome: String)

const SFX_ENERGY: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_energy.wav")

@export var energy_value: float = 25.0
@export var biome: String = "cavern"
@export var node_id: String = ""

@onready var sprite: Sprite2D = $Sprite2D

var _base_y: float = 0.0
var _time: float = 0.0
var _collected: bool = false


func _ready() -> void:
	add_to_group("spirit_energy_node")
	_base_y = position.y
	if sprite:
		sprite.modulate = NaturalEnergy.get_biome_color(biome)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	position.y = _base_y + sin(_time * 3.4) * 3.5
	if sprite:
		sprite.frame = int(_time * 6.0) % 4


func collect_for(pet: Node) -> bool:
	if _collected:
		return false
	_collected = true
	if is_instance_valid(pet) and pet.has_method("absorb_natural_energy"):
		pet.absorb_natural_energy(energy_value, biome)
	energy_collected.emit(energy_value, biome)
	CombatVFX.spawn_portal_burst(self, global_position, NaturalEnergy.get_biome_color(biome))
	_play_sfx()
	queue_free()
	return true


func _play_sfx() -> void:
	if GameSettings.is_audio_muted() or SFX_ENERGY == null:
		return
	var host := get_tree().current_scene
	if host == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = SFX_ENERGY
	p.bus = "SFX"
	p.volume_db = -8.0
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func _on_body_entered(body: Node2D) -> void:
	if _collected:
		return
	if body.is_in_group("player") or body.is_in_group("kyra_pet"):
		var pet := get_tree().get_first_node_in_group("kyra_pet")
		collect_for(pet)
