class_name CombatVFX
extends RefCounted

const SFX_ATTACK: AudioStream = preload("res://pastas/audio/sfx_attack.wav")
const SFX_DASH: AudioStream = preload("res://pastas/audio/sfx_dash.wav")
const SFX_SHIELD_BLOCK: AudioStream = preload("res://pastas/audio/sfx_shield_block.wav")
const SFX_COIN: AudioStream = preload("res://pastas/audio/sfx_coin.wav")
const SFX_GROW: AudioStream = preload("res://pastas/audio/sfx_grow.wav")
const SFX_SHRINK: AudioStream = preload("res://pastas/audio/sfx_shrink.wav")
const SFX_STOMP: AudioStream = preload("res://pastas/audio/sfx_stomp.wav")
const SFX_EXTRA_LIFE: AudioStream = preload("res://pastas/audio/sfx_extra_life.wav")
const SFX_HIT: AudioStream = preload("res://pastas/audio/sfx_hit.wav")
const SFX_DEFEAT: AudioStream = preload("res://pastas/audio/sfx_defeat.wav")
const SFX_CRYSTAL: AudioStream = preload("res://pastas/audio/sfx_crystal.wav")
const SFX_JUMP: AudioStream = preload("res://pastas/audio/sfx_jump.wav")
const SFX_CHECKPOINT: AudioStream = preload("res://pastas/audio/sfx_checkpoint.wav")
const SFX_HURT: AudioStream = preload("res://pastas/audio/sfx_hurt.wav")
const SFX_PORTAL: AudioStream = preload("res://pastas/audio/sfx_portal.wav")
const SFX_BOSS_INTRO: AudioStream = preload("res://pastas/audio/sfx_boss_intro.wav")
const SFX_BOSS_ATTACK: AudioStream = preload("res://pastas/audio/sfx_boss_attack.wav")
const SFX_BOSS_HURT: AudioStream = preload("res://pastas/audio/sfx_boss_hurt.wav")
const SFX_BOSS_PHASE: AudioStream = preload("res://pastas/audio/sfx_boss_phase.wav")
const SFX_BOSS_DEFEAT: AudioStream = preload("res://pastas/audio/sfx_boss_defeat.wav")
const SFX_BOSS_VICTORY: AudioStream = preload("res://pastas/audio/sfx_boss_victory.wav")
const SFX_FOOTSTEP: AudioStream = preload("res://pastas/audio/sfx_footstep.wav")
const SFX_LAND: AudioStream = preload("res://pastas/audio/sfx_land.wav")
const SFX_COMBO_CHIME: AudioStream = preload("res://pastas/audio/sfx_combo_chime.wav")

static var _hitstop_active: bool = false


static func play_footstep_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_FOOTSTEP, -16.5, 0.90, 1.12)


static func play_land_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_LAND, -11.5, 0.92, 1.08)


static func play_combo_chime_sfx(host: Node, step: int = 3) -> void:
	var pitch := 0.96 + clampf(float(step) * 0.08, 0.0, 0.30)
	_play_one_shot(host, SFX_COMBO_CHIME, -6.5, pitch, pitch + 0.04)


static func spawn_landing_dust(host: Node, world_pos: Vector2) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -0.4), 5, 0.22, 18.0, 44.0, 140.0, Color(0.75, 0.84, 0.94, 0.55), 1.8)


static func spawn_sword_arc_vfx(host: Node, world_pos: Vector2, dir_x: float = 1.0, overcharged: bool = false) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var tree := host.get_tree()
	var parent := tree.current_scene if tree else null
	if parent == null:
		return
	var arc := _SwordArcVFX.new()
	arc.global_position = world_pos
	arc.facing = 1.0 if dir_x >= 0.0 else -1.0
	arc.arc_color = Color("#fbbf24") if overcharged else Color("#7dd3fc")
	arc.z_index = 14
	parent.add_child(arc)


static func trigger_hitstop(host: Node, duration_sec: float = 0.026) -> void:
	if _hitstop_active or duration_sec <= 0.0 or host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	if Engine.time_scale < 0.95:
		return
	_hitstop_active = true
	Engine.time_scale = 0.14
	var timer := host.get_tree().create_timer(duration_sec, true, false, true)
	timer.timeout.connect(func() -> void:
		Engine.time_scale = 1.0
		_hitstop_active = false
	)


class _SwordArcVFX extends Node2D:
	var facing: float = 1.0
	var arc_color: Color = Color("#7dd3fc")
	var _t: float = 0.0
	const LIFE: float = 0.16

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var prog := clampf(_t / LIFE, 0.0, 1.0)
		var alpha := (1.0 - prog) * 0.85
		var start_a := -1.15 if facing > 0.0 else (PI + 1.15)
		var end_a := 1.05 if facing > 0.0 else (PI - 1.05)
		var rad := 16.0 + prog * 7.0
		draw_arc(Vector2.ZERO, rad, minf(start_a, end_a), maxf(start_a, end_a), 14, Color(arc_color.r, arc_color.g, arc_color.b, alpha), 3.0 * (1.0 - prog * 0.5))
		draw_arc(Vector2.ZERO, rad - 3.0, minf(start_a, end_a), maxf(start_a, end_a), 12, Color(1.0, 1.0, 1.0, alpha * 0.7), 1.4)


static func play_attack_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_ATTACK, -8.0, 0.96, 1.08)


static func play_dash_sfx(host: Node, overcharged: bool = false) -> void:
	_play_one_shot(host, SFX_DASH, -6.5 if overcharged else -8.0, 1.06 if overcharged else 0.95, 1.16 if overcharged else 1.05)


static func play_shield_block_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_SHIELD_BLOCK, -5.0, 0.95, 1.08)


static func play_coin_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_COIN, -7.0, 0.97, 1.08)


static func play_grow_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_GROW, -4.5, 0.98, 1.03)


static func play_shrink_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_SHRINK, -5.0, 0.96, 1.04)


static func play_stomp_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_STOMP, -5.5, 0.94, 1.08)


static func play_extra_life_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_EXTRA_LIFE, -3.5, 1.0, 1.0)


static func play_hit_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_HIT, -6.0, 0.94, 1.08)


static func play_defeat_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_DEFEAT, -5.0, 0.92, 1.05)


static func play_crystal_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_CRYSTAL, -5.5, 0.97, 1.07)


static func play_jump_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_JUMP, -10.5, 0.95, 1.06)


static func play_checkpoint_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_CHECKPOINT, -5.0, 0.98, 1.03)


static func play_hurt_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_HURT, -5.0, 0.95, 1.04)


static func play_portal_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_PORTAL, -4.5, 0.98, 1.04)


static func play_boss_intro_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_BOSS_INTRO, -3.5, 0.96, 1.02)


static func play_boss_attack_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_BOSS_ATTACK, -5.0, 0.94, 1.08)


static func play_boss_hurt_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_BOSS_HURT, -4.0, 0.94, 1.06)


static func play_boss_phase_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_BOSS_PHASE, -3.0, 0.97, 1.03)


static func play_boss_defeat_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_BOSS_DEFEAT, -2.5, 0.96, 1.02)


static func play_boss_victory_sfx(host: Node) -> void:
	_play_one_shot(host, SFX_BOSS_VICTORY, -3.0, 1.0, 1.0)


const MAX_ACTIVE_SFX: int = 8
const MAX_ACTIVE_SFX_LOW: int = 5
const MAX_ACTIVE_PARTICLES: int = 10
const MAX_ACTIVE_PARTICLES_LOW: int = 5

static var _active_sfx: Array = []
static var _active_particles: Array = []


static func _prune_pool(pool: Array) -> void:
	for i in range(pool.size() - 1, -1, -1):
		if not is_instance_valid(pool[i]):
			pool.remove_at(i)


static func _play_one_shot(host: Node, stream: AudioStream, vol_db: float, min_pitch: float, max_pitch: float) -> void:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree() or stream == null:
		return
	var tree := host.get_tree()
	var parent := tree.current_scene if tree else null
	if parent == null:
		return
	_prune_pool(_active_sfx)
	var max_s := MAX_ACTIVE_SFX_LOW if GameSettings.is_low_perf_mode() else MAX_ACTIVE_SFX
	if _active_sfx.size() >= max_s:
		var oldest = _active_sfx.pop_front()
		if is_instance_valid(oldest):
			oldest.stop()
			oldest.queue_free()
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = vol_db
	player.pitch_scale = randf_range(min_pitch, max_pitch)
	if AudioServer.get_bus_index("SFX") >= 0:
		player.bus = "SFX"
	parent.add_child(player)
	_active_sfx.append(player)
	player.finished.connect(player.queue_free)
	player.play()


static func spawn_hit_spark(host: Node, world_pos: Vector2, dir_x: float = 1.0) -> void:
	_spawn_particles(host, world_pos, Vector2(signf(dir_x) if dir_x != 0.0 else 1.0, -0.35), 8, 0.24, 38.0, 92.0, 120.0, Color("#7dd3fc"), 2.5)


static func spawn_overcharge_hit_spark(host: Node, world_pos: Vector2, dir_x: float = 1.0) -> void:
	var dx := signf(dir_x) if dir_x != 0.0 else 1.0
	_spawn_particles(host, world_pos, Vector2(dx, -0.35), 14, 0.30, 52.0, 125.0, 145.0, Color("#3ddc84"), 3.0)
	_spawn_particles(host, world_pos, Vector2(dx, -0.20), 8, 0.26, 40.0, 96.0, 110.0, Color("#fbbf24"), 2.4)


static func spawn_dash_burst(host: Node, world_pos: Vector2, dir_x: float = 1.0, overcharged: bool = false) -> void:
	var back_dir := -signf(dir_x) if dir_x != 0.0 else -1.0
	var col := Color("#fbbf24") if overcharged else Color("#38bdf8")
	_spawn_particles(host, world_pos, Vector2(back_dir, -0.15), 10 if overcharged else 7, 0.22, 34.0, 88.0, 55.0, col, 2.4)


static func spawn_shield_block_spark(host: Node, world_pos: Vector2, dir_x: float = 1.0) -> void:
	var dx := signf(dir_x) if dir_x != 0.0 else 1.0
	_spawn_particles(host, world_pos, Vector2(dx, -0.45), 10, 0.24, 48.0, 110.0, 95.0, Color("#38bdf8"), 2.4)
	_spawn_particles(host, world_pos, Vector2(dx, -0.25), 5, 0.18, 35.0, 85.0, 80.0, Color("#e0f2fe"), 1.8)


static func spawn_stone_shatter(host: Node, world_pos: Vector2) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 14, 0.42, 42.0, 115.0, 160.0, Color("#94a3b8"), 3.0)
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 8, 0.34, 34.0, 90.0, 150.0, Color("#fbbf24"), 2.2)


static func spawn_coin_burst(host: Node, world_pos: Vector2) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 7, 0.26, 28.0, 76.0, 150.0, Color("#fbbf24"), 2.2)


static func spawn_growth_burst(host: Node, world_pos: Vector2) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 16, 0.42, 36.0, 108.0, 180.0, Color("#3ddc84"), 2.8)
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 10, 0.34, 30.0, 84.0, 180.0, Color("#fef08a"), 2.2)


static func spawn_stomp_burst(host: Node, world_pos: Vector2) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -0.5), 10, 0.24, 34.0, 86.0, 150.0, Color("#3ddc84"), 2.4)


static func spawn_miss_whiff(host: Node, world_pos: Vector2, dir_x: float = 1.0) -> void:
	_spawn_particles(host, world_pos, Vector2(signf(dir_x) if dir_x != 0.0 else 1.0, 0.0), 4, 0.16, 22.0, 48.0, 45.0, Color(0.75, 0.92, 1.0, 0.55), 1.5)


static func spawn_defeat_burst(host: Node, world_pos: Vector2, tint: Color = Color("#3ddc84")) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 12, 0.36, 42.0, 108.0, 180.0, tint, 3.0)


static func spawn_crystal_burst(host: Node, world_pos: Vector2) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 10, 0.32, 34.0, 86.0, 180.0, Color("#3ddc84"), 2.5)
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 6, 0.26, 26.0, 68.0, 160.0, Color("#7dd3fc"), 2.0)


static func spawn_portal_burst(host: Node, world_pos: Vector2, tint: Color = Color("#7dd3fc")) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 16, 0.38, 36.0, 96.0, 180.0, tint, 2.8)
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 8, 0.30, 24.0, 72.0, 180.0, Color("#e0f2fe"), 2.0)


static func spawn_boss_phase_burst(host: Node, world_pos: Vector2, tint: Color = Color("#c084fc")) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 22, 0.48, 48.0, 138.0, 180.0, tint, 3.2)
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 12, 0.38, 32.0, 96.0, 180.0, Color("#7dd3fc"), 2.4)


static func spawn_boss_defeat_explosion(host: Node, world_pos: Vector2) -> void:
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 28, 0.65, 52.0, 160.0, 180.0, Color("#c084fc"), 3.6)
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 20, 0.55, 40.0, 128.0, 180.0, Color("#3ddc84"), 3.0)
	_spawn_particles(host, world_pos, Vector2(0.0, -1.0), 14, 0.45, 36.0, 110.0, 180.0, Color("#fbbf24"), 2.5)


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
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return
	var tree := host.get_tree()
	var parent := tree.current_scene if tree else null
	if parent == null:
		return
	_prune_pool(_active_particles)
	var max_p := MAX_ACTIVE_PARTICLES_LOW if GameSettings.is_low_perf_mode() else MAX_ACTIVE_PARTICLES
	if _active_particles.size() >= max_p:
		var old_p = _active_particles.pop_front()
		if is_instance_valid(old_p):
			old_p.queue_free()
	var p := CPUParticles2D.new()
	p.global_position = world_pos
	p.z_index = 14
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = maxi(3, amount / 2) if GameSettings.is_low_perf_mode() else amount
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
	_active_particles.append(p)
	p.finished.connect(p.queue_free)
	p.emitting = true
