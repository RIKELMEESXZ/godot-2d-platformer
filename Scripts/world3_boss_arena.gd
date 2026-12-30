extends Node2D

const CORE_TILESET_TEX: Texture2D = preload("res://pastas/core/core_tileset.png")
const ARENA_SPAWN: Vector2 = Vector2(96.0, 240.0)

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var boss: CharacterBody2D = $MagmaTitan
@onready var boss_hud: CanvasLayer = $BossHUD
@onready var arena_camera: Camera2D = $ArenaCamera

var local_elapsed: float = 0.0
var local_lives: int = 5
var _victory_started: bool = false
var _victory_overlay: CanvasLayer = null


func _ready() -> void:
	get_tree().paused = false
	_build_arena_geometry()
	if is_instance_valid(player):
		player.global_position = ARENA_SPAWN
		player.scale = Vector2(1.65, 1.65)
		player.gravity_scale = 1.0
		var p_cam := player.get_node_or_null("Camera2D") as Camera2D
		if p_cam:
			p_cam.enabled = false
	if arena_camera:
		arena_camera.enabled = true
		arena_camera.make_current()
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()
		pm.unlock_world("world_3")
		pm.set_active_world("world_3")
		if pm.is_practice_mode():
			local_lives = GameProgress.MAX_LIVES
		else:
			if pm.get_world_lives("world_3") <= 0:
				pm.reset_world_lives("world_3")
			local_lives = pm.get_world_lives("world_3")
	if boss and boss_hud:
		boss_hud.bind_boss(boss)
		BossPlusController.attach_if_enabled(self, boss, boss_hud)
	if boss and not boss.boss_defeated.is_connected(_on_boss_defeated):
		boss.boss_defeated.connect(_on_boss_defeated)


func _process(delta: float) -> void:
	if not _victory_started and not get_tree().paused:
		local_elapsed += delta
	if not _victory_started and is_instance_valid(player) and player.global_position.y > 380.0:
		handle_special_stage_death(player)


func handle_special_stage_death(body: Node, source_pos: Vector2 = Vector2.INF) -> void:
	if _victory_started:
		return
	if is_instance_valid(body) and body.has_method("is_invulnerable") and body.is_invulnerable():
		return
	if source_pos != Vector2.INF and is_instance_valid(body) and body.has_method("is_shield_blocking_from"):
		if body.is_shield_blocking_from(source_pos):
			body.on_shield_blocked()
			return
	var active_pet := get_tree().get_first_node_in_group("kyra_pet")
	if is_instance_valid(active_pet) and active_pet.has_method("try_mantle_absorb"):
		if active_pet.try_mantle_absorb():
			if is_instance_valid(body) and body.has_method("grant_brief_invuln"):
				body.grant_brief_invuln(0.55)
			return
	if is_instance_valid(body) and body.has_method("absorb_hit_with_growth") and body.get("is_grown") == true:
		body.absorb_hit_with_growth()
		return
	var pm := GameProgress.ensure(get_tree())
	var is_rematch := pm != null and pm.is_practice_mode()
	local_lives = maxi(0, local_lives - 1)
	if pm and not is_rematch:
		pm.set_world_lives("world_3", local_lives)
	if local_lives <= 0:
		if is_rematch:
			pm.exit_practice_mode()
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/stage_select.tscn")
		elif pm:
			pm.trigger_world_gameover("world_3", true)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
		return
	if is_instance_valid(body) and body.has_method("respawn_at"):
		body.call_deferred("respawn_at", ARENA_SPAWN)


func _build_arena_geometry() -> void:
	var tm := TileMapLayer.new()
	tm.name = "CoreArenaFloor"
	tm.z_index = -2
	tm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = CORE_TILESET_TEX
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)
	var poly := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for c: int in range(3):
		atlas.create_tile(Vector2i(c, 0))
		var td := atlas.get_tile_data(Vector2i(c, 0), 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, poly)
	tm.tile_set = ts
	add_child(tm)

	for x: int in range(0, 40):
		tm.set_cell(Vector2i(x, 17), 0, Vector2i(0, 0))
		for y: int in range(18, 22):
			tm.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))
	for y: int in range(0, 20):
		tm.set_cell(Vector2i(0, y), 0, Vector2i(1, 0))
		tm.set_cell(Vector2i(39, y), 0, Vector2i(1, 0))
	for x: int in range(6, 12):
		tm.set_cell(Vector2i(x, 13), 0, Vector2i(2, 0))
	for x: int in range(28, 34):
		tm.set_cell(Vector2i(x, 13), 0, Vector2i(2, 0))


func _on_boss_defeated() -> void:
	if _victory_started:
		return
	_victory_started = true
	if is_instance_valid(player) and player.has_method("set_input_locked"):
		player.set_input_locked(true)
	var elapsed_ms := int(local_elapsed * 1000.0)
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if pm.is_boss_rematch_active():
			elapsed_ms = pm.finish_boss_rematch("world_3")
		else:
			pm.complete_world_stage("world_3_boss", elapsed_ms)
	CombatVFX.play_boss_victory_sfx(self)
	GameSettings.trigger_haptic_event("boss_defeat", true)
	await get_tree().create_timer(1.0, true).timeout
	if is_inside_tree():
		_show_victory(elapsed_ms)


func _show_victory(elapsed_ms: int) -> void:
	if is_instance_valid(_victory_overlay):
		return
	var layer := CanvasLayer.new()
	layer.name = "CoreVictoryOverlay"
	layer.layer = 25
	add_child(layer)
	_victory_overlay = layer

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.02, 0.01, 0.78)
	layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	panel.theme = load("res://pastas/ui/underground_theme.tres")
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = "MUNDO 3 CONCLUÍDO!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#fb923c"))
	box.add_child(title)

	var sub := Label.new()
	sub.text = "TITÃ MAGMÁTICO DERROTADO - SELO SENHOR DO MAGMA"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("#3ddc84"))
	box.add_child(sub)

	var stats := Label.new()
	stats.text = "TEMPO NA ARENA: %s" % GameProgress.format_time_ms(elapsed_ms)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_color_override("font_color", Color("#fde047"))
	box.add_child(stats)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)

	var pm := GameProgress.ensure(get_tree())
	var is_rematch := pm != null and pm.is_boss_rematch_active()
	var w4_btn := Button.new()
	w4_btn.text = "DESAFIOS" if is_rematch else "MUNDO 4 AQUÁTICO"
	w4_btn.pressed.connect(func() -> void:
		if pm and pm.is_practice_mode():
			pm.exit_practice_mode()
		get_tree().change_scene_to_file("res://Scenes/stage_select.tscn" if is_rematch else "res://Scenes/world4_stage1.tscn")
	)
	row.add_child(w4_btn)

	var worlds_btn := Button.new()
	worlds_btn.text = "MUNDOS"
	worlds_btn.pressed.connect(func() -> void:
		if pm and pm.is_practice_mode():
			pm.exit_practice_mode()
		get_tree().change_scene_to_file("res://Scenes/world_select.tscn")
	)
	row.add_child(worlds_btn)
	w4_btn.grab_focus()
