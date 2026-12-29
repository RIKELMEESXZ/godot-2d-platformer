class_name CombatVFX
extends RefCounted

const SFX_ATTACK: AudioStream = preload("res://pastas/audio/sfx_attack.wav")
const SFX_HIT: AudioStream = preload("res://pastas/audio/sfx_hit.wav")
const SFX_DEFEAT: AudioStream = preload("res://pastas/audio/sfx_defeat.wav")


static func play_attack_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_ATTACK, -8.0, 0.96, 1.08)


static func play_hit_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_HIT, -6.0, 0.94, 1.08)


static func play_defeat_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_DEFEAT, -5.0, 0.92, 1.05)


static func _play_one_shot(host: Node, stream: AudioStream, vol_db: float, min_pitch: float, max_pitch: float) -> void:
	if host == null or not is_instance_valid(host) or stream == null:
		return
	var parent := host.get_tree().current_scene if host.get_tree() else null
	if parent == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = vol_db
	player.pitch_scale = randf_range(min_pitch, max_pitch)
	parent.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


static func spawn_hit_spark(host: Node, world_pos: Vector2, dir_x: float = 1.0) -> void:
	_spawn_particles(host, world_pos, Vector2(signf(dir_x) if dir_x != 0.0 else 1.0, -0.35), 8, 0.24, 38.0, 92.0, 120.0, Color("#7dd3fc"), 2.5)


static func spawn_miss_whiff(host: Node, world_pos: Vector2, dir_x: float = 1.0) -> void:
	_spawn_particles(host, world_pos, Vector2(signf(dir_x) if dir_x != 0.0 else 1.0, 0.0), 4, 0.16, 22.0, 48.0, 45.0, Color(0.75, 0.92, 1.0, 0.55), 1.5)


static func spawn_defeat_burst(host: Node, world_pos: Vector2, tint: Color = Color("#3ddc84")) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 12, 0.36, 42.0, 108.0, 180.0, tint, 3.0)


static func _spawn_particles(
	host: Node,
	world_pos: Vector2,
	direction: Vector2,
	amount: int,
	lifetime: float,
	min_vel: float,
	max_vel: float,
	spread: float,
	color: Color,
	scale_px: float
) -> void:
	if host == null or not is_instance_valid(host) or host.get_tree() == null:
		return
	var parent := host.get_tree().current_scene
	if parent == null:
		return
	var p := CPUParticles2D.new()
	p.global_position = world_pos
	p.z_index = 14
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = amount
	p.lifetime = lifetime
	p.direction = direction.normalized()
	p.spread = spread
	p.gravity = Vector2(0.0, 180.0)
	p.initial_velocity_min = min_vel
	p.initial_velocity_max = max_vel
	p.scale_amount_min = scale_px
	p.scale_amount_max = scale_px * 1.4
	p.color = color
	parent.add_child(p)
	p.finished.connect(p.queue_free)
	p.emitting = true
