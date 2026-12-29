extends Area2D

@export var checkpoint_id: String = ""
@export var stage_id: String = "stage_1"
@export var is_initial: bool = false
@export var spawn_offset: Vector2 = Vector2(0.0, -8.0)

@onready var sprite: Sprite2D = $Sprite2D
@onready var glow_light: PointLight2D = $GlowLight
@onready var burst_particles: CPUParticles2D = $ActivationBurst

var is_active: bool = false
var _time: float = 0.0


func _ready() -> void:
	add_to_group("checkpoint")
	body_entered.connect(_on_body_entered)
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.checkpoint_activated.connect(_on_any_checkpoint_activated)
		if is_initial and not pm.is_checkpoint_activated(checkpoint_id):
			pm.activated_checkpoints.append(checkpoint_id)
		_sync_visual_state(false)


func _process(delta: float) -> void:
	if is_active and glow_light and glow_light.visible:
		_time += delta
		var pm := GameProgress.current
		var is_latest := pm != null and pm.is_current_checkpoint(checkpoint_id)
		var base_energy := 0.72 if is_latest else 0.35
		glow_light.energy = base_energy + sin(_time * 2.6) * 0.12


func get_spawn_position() -> Vector2:
	return global_position + spawn_offset


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	var pm := GameProgress.ensure(get_tree())
	if pm == null or checkpoint_id.is_empty():
		return

	var activated := pm.activate_checkpoint(checkpoint_id, stage_id, get_spawn_position())
	if activated:
		_sync_visual_state(true)


func _on_any_checkpoint_activated(activated_id: String, activated_stage: String) -> void:
	if activated_stage != stage_id:
		return
	_sync_visual_state(activated_id == checkpoint_id)


func _sync_visual_state(play_feedback: bool) -> void:
	var pm := GameProgress.current
	if pm == null:
		return
	var was_active := is_active
	is_active = pm.is_checkpoint_activated(checkpoint_id) or (is_initial and pm.is_current_checkpoint(checkpoint_id))

	if sprite:
		sprite.frame = 1 if is_active else 0
	if glow_light:
		glow_light.visible = is_active
		var is_latest := pm.is_current_checkpoint(checkpoint_id)
		glow_light.color = Color("#3ddc84") if is_latest else Color("#56ccf2")
		glow_light.energy = 0.72 if is_latest else 0.35

	if play_feedback and is_active and (not was_active or pm.is_current_checkpoint(checkpoint_id)):
		CombatVFX.play_checkpoint_sfx(self)
		if burst_particles:
			burst_particles.restart()
			burst_particles.emitting = true
		if sprite:
			var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			sprite.scale = Vector2(1.25, 0.85)
			tw.tween_property(sprite, "scale", Vector2.ONE, 0.25)
