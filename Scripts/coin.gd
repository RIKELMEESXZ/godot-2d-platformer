extends Area2D

@export var coin_id: String = ""
@export var coin_value: int = 1

@onready var sprite: Sprite2D = $Sprite2D

var _base_y: float = 0.0
var _time: float = 0.0
var _collected: bool = false


func _ready() -> void:
	add_to_group("coin")
	_base_y = position.y
	_time = fmod(absf(position.x) * 0.03, TAU)
	body_entered.connect(_on_body_entered)

	var pm := GameProgress.current
	if pm != null and not coin_id.is_empty() and pm.is_coin_collected(coin_id):
		queue_free()


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	position.y = _base_y + sin(_time * 4.2) * 2.5
	if sprite:
		sprite.frame = int(_time * 8.0) % 4


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	set_deferred("monitoring", false)
	var pm := GameProgress.ensure(get_tree())
	if pm != null:
		pm.collect_coin(coin_id, coin_value, body)
	CombatVFX.play_coin_sfx(self)
	CombatVFX.spawn_coin_burst(self, global_position)
	queue_free()
