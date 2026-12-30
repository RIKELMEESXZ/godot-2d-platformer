extends Node2D

const ARENA_SPAWN: Vector2 = Vector2(104.0, 252.0)

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var boss: CharacterBody2D = $SanctuaryLord
@onready var boss_hud: CanvasLayer = $BossHUD
@onready var arena_camera: Camera2D = $ArenaCamera
@onready var left_light: PointLight2D = get_node_or_null("LeftTorchLight")
@onready var right_light: PointLight2D = get_node_or_null("RightTorchLight")
@onready var altar_light: PointLight2D = get_node_or_null("AltarCrownLight")
@onready var floor_reflection: ColorRect = get_node_or_null("FloorReflection")
@onready var arena_motes: CPUParticles2D = get_node_or_null("SanctuaryMotes")

var _victory_started: bool = false
var _time: float = 0.0
var _refl_mat: ShaderMaterial = null


func _ready() -> void:
	# Garantir existencia unica do chefe (nunca duplicar em reinicios)
	var bosses := get_tree().get_nodes_in_group("boss")
	if bosses.size() > 1:
		for i in range(1, bosses.size()):
			if is_instance_valid(bosses[i]):
				bosses[i].queue_free()

	if is_instance_valid(player):
		player.global_position = ARENA_SPAWN
		var p_cam := player.get_node_or_null("Camera2D") as Camera2D
		if p_cam:
			p_cam.enabled = false

	if arena_camera:
		arena_camera.enabled = true
		arena_camera.make_current()

	if floor_reflection and floor_reflection.material is ShaderMaterial:
		_refl_mat = floor_reflection.material as ShaderMaterial

	# Adaptacao suave de particulas para mobile Web mantendo 60 FPS
	if arena_motes and OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		arena_motes.amount = maxi(10, int(arena_motes.amount * 0.65))

	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.current_stage_id = "stage_3"
		var st := PortalTransition.current
		if st == null or not st.is_transitioning:
			pm.begin_stage_timer("stage_3")

	if boss and boss_hud:
		boss_hud.bind_boss(boss)
	if boss and not boss.boss_defeated.is_connected(_on_boss_defeated):
		boss.boss_defeated.connect(_on_boss_defeated)


func _process(delta: float) -> void:
	_time += delta
	var phase := 1
	if is_instance_valid(boss) and "current_phase" in boss:
		phase = int(boss.current_phase)

	var pulse_speed := 1.8 if phase == 1 else (2.7 if phase == 2 else 3.8)
	var boost := 0.0 if phase == 1 else (0.12 if phase == 2 else 0.22)

	if is_instance_valid(left_light):
		left_light.energy = 0.68 + boost + sin(_time * pulse_speed) * 0.10
	if is_instance_valid(right_light):
		right_light.energy = 0.68 + boost + sin(_time * pulse_speed + 1.8) * 0.10
	if is_instance_valid(altar_light):
		altar_light.energy = 0.72 + boost * 1.15 + sin(_time * (pulse_speed * 0.8) + 0.9) * 0.12
	if _refl_mat != null:
		_refl_mat.set_shader_parameter("pulse_speed", pulse_speed)
		_refl_mat.set_shader_parameter("intensity", 0.34 + boost * 0.35)


func _on_boss_defeated() -> void:
	if _victory_started:
		return
	_victory_started = true

	var boss_pos := boss.global_position if is_instance_valid(boss) else Vector2(320.0, 220.0)
	CombatVFX.play_boss_victory_sfx(self)

	var pm := GameProgress.ensure(get_tree())
	var target := "res://Scenes/journey_complete.tscn"
	if pm:
		var completed_dest := pm.complete_stage("stage_3")
		if not completed_dest.is_empty():
			target = completed_dest

	if is_instance_valid(player) and player.has_method("set_input_locked"):
		player.set_input_locked(true)

	await get_tree().create_timer(1.15, true).timeout
	if not is_inside_tree():
		return

	var st := PortalTransition.ensure(get_tree())
	if st != null:
		st.begin_stage_transition("stage_3", target, player, boss_pos)
	else:
		get_tree().call_deferred("change_scene_to_file", target)
