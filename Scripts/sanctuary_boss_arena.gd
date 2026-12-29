extends Node2D

const ARENA_SPAWN: Vector2 = Vector2(104.0, 248.0)

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var boss: CharacterBody2D = $SanctuaryLord
@onready var boss_hud: CanvasLayer = $BossHUD
@onready var arena_camera: Camera2D = $ArenaCamera

var _victory_started: bool = false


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
