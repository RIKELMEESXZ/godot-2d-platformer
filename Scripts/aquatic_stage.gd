extends Node2D

const AQUATIC_TILESET_TEX: Texture2D = preload("res://pastas/aquatic/aquatic_tileset.png")
const LIGHT_GLOW_TEX: Texture2D = preload("res://pastas/underground/modern/light_glow_soft.png")
const COIN_SCENE: PackedScene = preload("res://Scenes/coin.tscn")
const ABYSSAL_JELLY_SCENE: PackedScene = preload("res://Scenes/abyssal_jelly.tscn")
const CORAL_CRAB_SCENE: PackedScene = preload("res://Scenes/coral_crab.tscn")
const TRENCH_STALKER_SCENE: PackedScene = preload("res://Scenes/trench_stalker.tscn")
const SECRET_PORTAL_SCENE: PackedScene = preload("res://Scenes/secret_portal.tscn")

const SPAWN_POS: Vector2 = Vector2(68.0, 200.0)

@export var stage_index: int = 1
@export var stage_key: String = "world_4_1"
@export var stage_title: String = "4-1 RECIFE SUBMERSO"
@export var next_scene_path: String = "res://Scenes/world4_stage2.tscn"

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var stage_label: Label = $AquaticHUD/Root/Margin/TopBar/LeftPanel/LeftContent/StageLabel
@onready var lives_label: Label = $AquaticHUD/Root/Margin/TopBar/LeftPanel/LeftContent/LivesLabel
@onready var coins_label: Label = $AquaticHUD/Root/Margin/TopBar/RightPanel/RightContent/CoinsLabel
@onready var time_label: Label = $AquaticHUD/Root/Margin/TopBar/RightPanel/RightContent/TimeLabel

var local_lives: int = 5
var local_elapsed: float = 0.0
var stage_completed: bool = false
var _respawn_pos: Vector2 = SPAWN_POS
var _goal_pos: Vector2 = Vector2(1832.0, 196.0)
var _time: float = 0.0
var _portal_ring: ColorRect = null
var _last_hud_key: String = ""
var _last_time_str: String = ""
var _caustic_tint: ColorRect = null


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()
		pm.unlock_world("world_4")
		pm.set_active_world("world_4")
		pm.stage_coins_earned = 0
		if pm.is_practice_mode():
			local_lives = GameProgress.MAX_LIVES
		else:
			if stage_index <= 1 or pm.get_world_lives("world_4") <= 0:
				pm.reset_world_lives("world_4")
			local_lives = pm.get_world_lives("world_4")
		if not pm.coins_changed.is_connected(_on_coins_changed):
			pm.coins_changed.connect(_on_coins_changed)
		if not pm.wallet_changed.is_connected(_on_coins_changed):
			pm.wallet_changed.connect(_on_coins_changed)

	_build_aquatic_layout()
	_setup_underwater_bubbles()
	_setup_water_shimmer()

	if is_instance_valid(player):
		player.global_position = SPAWN_POS
		player.scale = Vector2(2.0, 2.0)
		player.water_mode = true
		player.gravity_scale = 0.24
		if pm and pm.is_player_grown and not pm.has_active_mascot():
			player.try_grow(true)

	_update_hud()


func _setup_water_shimmer() -> void:
	var layer := CanvasLayer.new()
	layer.name = "AquaticAmbientShimmer"
	layer.layer = 1
	add_child(layer)
	_caustic_tint = ColorRect.new()
	_caustic_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caustic_tint.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_caustic_tint.offset_top = 0.0
	_caustic_tint.offset_bottom = 44.0
	_caustic_tint.color = Color(0.14, 0.82, 0.94, 0.10)
	layer.add_child(_caustic_tint)


func _process(delta: float) -> void:
	_time += delta
	if not stage_completed and not get_tree().paused:
		local_elapsed += delta
		_update_hud()
	if is_instance_valid(_portal_ring):
		_portal_ring.rotation = _time * 1.7
	if is_instance_valid(_caustic_tint):
		_caustic_tint.color.a = 0.08 + 0.04 * sin(_time * 2.2)
	if not stage_completed and is_instance_valid(player) and player.global_position.y > 416.0:
		handle_special_stage_death(player)


func handle_special_stage_death(body: Node, source_pos: Vector2 = Vector2.INF) -> void:
	if stage_completed:
		return
	if is_instance_valid(body) and body.has_method("is_invulnerable") and body.is_invulnerable():
		return
	if source_pos != Vector2.INF and is_instance_valid(body) and body.has_method("is_shield_blocking_from"):
		if body.is_shield_blocking_from(source_pos):
			body.on_shield_blocked()
			var kpet := get_tree().get_first_node_in_group("kyra_pet")
			if is_instance_valid(kpet) and kpet.has_method("try_defensive_counter"):
				kpet.try_defensive_counter(source_pos)
			return
	var active_pet := get_tree().get_first_node_in_group("kyra_pet")
	if is_instance_valid(active_pet) and active_pet.has_method("try_mantle_absorb"):
		if active_pet.try_mantle_absorb():
			if is_instance_valid(body) and body.has_method("grant_brief_invuln"):
				body.grant_brief_invuln(0.55)
			return
	if is_instance_valid(body) and body.has_method("absorb_hit_with_growth") and body.get("is_grown") == true:
		body.absorb_hit_with_growth()
		var pm := GameProgress.current
		if pm:
			pm.is_player_grown = false
		return
	local_lives = maxi(0, local_lives - 1)
	var pm := GameProgress.ensure(get_tree())
	if pm and not pm.is_practice_mode():
		pm.set_world_lives("world_4", local_lives)
	_update_hud()
	if local_lives <= 0:
		if pm and pm.is_practice_mode():
			pm.exit_practice_mode()
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/stage_select.tscn")
		elif pm:
			pm.trigger_world_gameover("world_4", true)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
		return
	if is_instance_valid(body) and body.has_method("respawn_at"):
		body.call_deferred("respawn_at", _respawn_pos)


func _on_coins_changed(_new_coins: int) -> void:
	_update_hud()


func _update_hud() -> void:
	var pm := GameProgress.current
	var cur_coins := pm.coins if pm else 0
	var cur_wallet := pm.coin_wallet if pm else 0
	var key := "%s|%d|%d|%d" % [stage_title, local_lives, cur_coins, cur_wallet]
	if key != _last_hud_key:
		_last_hud_key = key
		if stage_label:
			stage_label.text = stage_title
		if lives_label:
			lives_label.text = "VIDAS: %d" % local_lives
		if coins_label:
			coins_label.text = "MOEDAS: %d | CART: %d" % [cur_coins, cur_wallet]
	var t_str := GameProgress.format_time_ms(int(local_elapsed * 1000.0))
	if t_str != _last_time_str:
		_last_time_str = t_str
		if time_label:
			time_label.text = t_str


func _build_aquatic_layout() -> void:
	var tm := TileMapLayer.new()
	tm.name = "AquaticTerrain"
	tm.z_index = -2
	tm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = AQUATIC_TILESET_TEX
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)

	var poly := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for c: int in range(4):
		atlas.create_tile(Vector2i(c, 0))
		if c < 3:
			var td := atlas.get_tile_data(Vector2i(c, 0), 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, poly)
	tm.tile_set = ts
	add_child(tm)

	# Teto oceanico e paredes laterais para conter o nado
	for x: int in range(0, 122):
		tm.set_cell(Vector2i(x, 0), 0, Vector2i(1, 0))
	for y: int in range(1, 24):
		tm.set_cell(Vector2i(0, y), 0, Vector2i(1, 0))
		tm.set_cell(Vector2i(121, y), 0, Vector2i(1, 0))

	if stage_index == 1:
		_build_stage_1(tm)
	elif stage_index == 2:
		_build_stage_2(tm)
	else:
		_build_stage_3(tm)

	_spawn_exit_portal(_goal_pos)


func _build_stage_1(tm: TileMapLayer) -> void:
	# 4-1 Recife Submerso: introducao a fisica subaquatica, corais, aguas-vivas e portal secreto de retorno
	_fill_ground(tm, 1, 26, 18, 23)
	_fill_bridge(tm, 12, 18, 12)
	_fill_ground(tm, 27, 46, 16, 23)
	_place_coral_spikes(tm, 30, 35, 15)
	_fill_bridge(tm, 34, 41, 9)

	_fill_ground(tm, 47, 72, 19, 23)
	_place_coral_spikes(tm, 50, 60, 18)
	_fill_bridge(tm, 52, 58, 12)
	_fill_bridge(tm, 63, 69, 9)

	_fill_ground(tm, 73, 98, 17, 23)
	_fill_bridge(tm, 78, 86, 10)
	_place_coral_spikes(tm, 88, 94, 16)

	_fill_ground(tm, 99, 120, 16, 23)
	_goal_pos = Vector2(1832.0, 212.0)

	# Portal Secreto de retorno a Caverna Azul (Mundo 1) sobre a plataforma elevada de coral
	var sp := SECRET_PORTAL_SCENE.instantiate()
	sp.name = "SecretPortalReturnCavern"
	sp.position = Vector2(240.0, 170.0)
	sp.portal_id = "aquatic_to_cavern_1"
	sp.target_scene = "res://Scenes/Main.tscn"
	sp.target_world_id = "world_1"
	sp.prompt_text = "[W/CIMA] VOLTAR À CAVERNA"
	sp.portal_color = Color("#38bdf8")
	add_child(sp)

	var coins: Array[Vector2] = [
		Vector2(210, 156), Vector2(234, 156), Vector2(258, 156),
		Vector2(560, 114), Vector2(584, 114), Vector2(608, 114),
		Vector2(856, 156), Vector2(880, 156), Vector2(1040, 114), Vector2(1064, 114),
		Vector2(1280, 126), Vector2(1304, 126), Vector2(1328, 126),
		Vector2(1500, 186), Vector2(1680, 212), Vector2(1720, 212),
	]
	_spawn_coins(coins, "w4s1")

	_spawn_enemy(CORAL_CRAB_SCENE, Vector2(360.0, 272.0))
	_spawn_enemy(ABYSSAL_JELLY_SCENE, Vector2(660.0, 166.0))
	_spawn_enemy(ABYSSAL_JELLY_SCENE, Vector2(960.0, 178.0))
	_spawn_enemy(TRENCH_STALKER_SCENE, Vector2(1260.0, 194.0))
	_spawn_enemy(CORAL_CRAB_SCENE, Vector2(1640.0, 240.0))
	_add_checkpoint_marker(Vector2(1180.0, 256.0))


func _build_stage_2(tm: TileMapLayer) -> void:
	# 4-2 Ruinas Afundadas: colunas submersas, passagens superiores/inferiores e cacadores das fossas
	_fill_ground(tm, 1, 20, 18, 23)
	_fill_ground(tm, 21, 56, 19, 23)
	_place_coral_spikes(tm, 24, 34, 18)
	_place_coral_spikes(tm, 42, 52, 18)
	# Arcos de ruinas submersas no meio da agua
	_fill_bridge(tm, 25, 33, 12)
	_fill_bridge(tm, 38, 46, 8)
	_fill_bridge(tm, 50, 56, 13)

	_fill_ground(tm, 57, 88, 17, 23)
	_fill_bridge(tm, 62, 70, 9)
	_fill_bridge(tm, 74, 82, 12)
	_place_coral_spikes(tm, 68, 76, 16)

	_fill_ground(tm, 89, 120, 16, 23)
	_fill_bridge(tm, 94, 102, 10)
	_place_coral_spikes(tm, 96, 104, 15)
	_goal_pos = Vector2(1832.0, 212.0)

	var coins: Array[Vector2] = [
		Vector2(420, 156), Vector2(444, 156), Vector2(468, 156),
		Vector2(640, 100), Vector2(664, 100), Vector2(688, 100),
		Vector2(840, 176), Vector2(1020, 114), Vector2(1044, 114),
		Vector2(1220, 160), Vector2(1244, 160), Vector2(1520, 128), Vector2(1544, 128),
		Vector2(1700, 212), Vector2(1724, 212),
	]
	_spawn_coins(coins, "w4s2")

	_spawn_enemy(ABYSSAL_JELLY_SCENE, Vector2(460.0, 186.0))
	_spawn_enemy(TRENCH_STALKER_SCENE, Vector2(760.0, 154.0))
	_spawn_enemy(CORAL_CRAB_SCENE, Vector2(960.0, 256.0))
	_spawn_enemy(TRENCH_STALKER_SCENE, Vector2(1240.0, 148.0))
	_spawn_enemy(ABYSSAL_JELLY_SCENE, Vector2(1520.0, 182.0))
	_add_checkpoint_marker(Vector2(1000.0, 256.0))


func _build_stage_3(tm: TileMapLayer) -> void:
	# 4-3 Fossa Abissal: travessia profunda ate a Arena do Leviata Abissal
	_fill_ground(tm, 1, 18, 18, 23)
	_fill_ground(tm, 19, 54, 19, 23)
	_place_coral_spikes(tm, 20, 32, 18)
	_place_coral_spikes(tm, 40, 52, 18)
	_fill_bridge(tm, 24, 30, 12)
	_fill_bridge(tm, 36, 44, 8)
	_fill_bridge(tm, 48, 54, 13)

	_fill_ground(tm, 55, 86, 17, 23)
	_place_coral_spikes(tm, 64, 76, 16)
	_fill_bridge(tm, 60, 68, 10)
	_fill_bridge(tm, 74, 82, 8)

	_fill_ground(tm, 87, 120, 16, 23)
	_place_coral_spikes(tm, 92, 102, 15)
	_fill_bridge(tm, 94, 102, 9)
	_goal_pos = Vector2(1832.0, 212.0)

	var coins: Array[Vector2] = [
		Vector2(400, 156), Vector2(424, 156), Vector2(600, 96), Vector2(624, 96),
		Vector2(800, 172), Vector2(980, 128), Vector2(1004, 128),
		Vector2(1210, 96), Vector2(1234, 96), Vector2(1520, 114), Vector2(1544, 114),
		Vector2(1690, 212), Vector2(1714, 212), Vector2(1738, 212), Vector2(1762, 212),
	]
	_spawn_coins(coins, "w4s3")

	_spawn_enemy(TRENCH_STALKER_SCENE, Vector2(540.0, 170.0))
	_spawn_enemy(ABYSSAL_JELLY_SCENE, Vector2(820.0, 150.0))
	_spawn_enemy(TRENCH_STALKER_SCENE, Vector2(1140.0, 176.0))
	_spawn_enemy(CORAL_CRAB_SCENE, Vector2(1380.0, 256.0))
	_spawn_enemy(TRENCH_STALKER_SCENE, Vector2(1560.0, 160.0))
	_spawn_enemy(ABYSSAL_JELLY_SCENE, Vector2(1720.0, 152.0))
	_add_checkpoint_marker(Vector2(920.0, 256.0))


func _fill_ground(tm: TileMapLayer, x0: int, x1: int, y_top: int, y_bot: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_top), 0, Vector2i(0, 0))
		for y: int in range(y_top + 1, y_bot + 1):
			tm.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))


func _fill_bridge(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_row), 0, Vector2i(2, 0))


func _place_coral_spikes(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_row), 0, Vector2i(3, 0))
	var hazard := Area2D.new()
	hazard.collision_layer = 16
	hazard.collision_mask = 2
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	var w := float(x1 - x0 + 1) * 16.0 - 4.0
	sh.size = Vector2(w, 10.0)
	cs.shape = sh
	hazard.position = Vector2(float(x0) * 16.0 + w * 0.5 + 2.0, float(y_row) * 16.0 + 11.0)
	hazard.add_child(cs)
	hazard.body_entered.connect(func(body: Node2D) -> void:
		if body.is_in_group("player"):
			handle_special_stage_death(body)
	)
	add_child(hazard)


func _spawn_coins(positions: Array[Vector2], prefix: String) -> void:
	for i: int in range(positions.size()):
		var coin := COIN_SCENE.instantiate()
		coin.position = positions[i]
		coin.coin_id = "%s_c%d" % [prefix, i + 1]
		add_child(coin)


func _spawn_enemy(scene: PackedScene, pos: Vector2) -> void:
	var e := scene.instantiate()
	e.position = pos
	e.scale = Vector2(2.0, 2.0)
	add_child(e)


func _add_checkpoint_marker(pos: Vector2) -> void:
	var cp_area := Area2D.new()
	cp_area.name = "AquaticCheckpoint"
	cp_area.position = pos
	cp_area.collision_layer = 0
	cp_area.collision_mask = 2
	var rect := ColorRect.new()
	rect.offset_left = -4
	rect.offset_top = -24
	rect.offset_right = 4
	rect.offset_bottom = 0
	rect.color = Color("#06b6d4")
	cp_area.add_child(rect)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(24, 32)
	cs.shape = sh
	cs.position = Vector2(0, -12)
	cp_area.add_child(cs)
	cp_area.body_entered.connect(func(body: Node2D) -> void:
		if body.is_in_group("player") and _respawn_pos != pos:
			_respawn_pos = pos
			rect.color = Color("#3ddc84")
			CombatVFX.play_crystal_sfx(self)
	)
	add_child(cp_area)


func _spawn_exit_portal(pos: Vector2) -> void:
	var area := Area2D.new()
	area.name = "AquaticExitPortal"
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2

	var ring := ColorRect.new()
	ring.offset_left = -16
	ring.offset_top = -24
	ring.offset_right = 16
	ring.offset_bottom = 24
	ring.pivot_offset = Vector2(16, 24)
	ring.color = Color(0.02, 0.71, 0.83, 0.88)
	area.add_child(ring)
	_portal_ring = ring

	var core := ColorRect.new()
	core.offset_left = -8
	core.offset_top = -14
	core.offset_right = 8
	core.offset_bottom = 14
	core.color = Color(0.82, 0.99, 1.0, 0.95)
	area.add_child(core)

	var light := PointLight2D.new()
	light.texture = LIGHT_GLOW_TEX
	light.color = Color("#22d3ee")
	light.energy = 0.85
	light.texture_scale = 2.4
	area.add_child(light)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(34, 48)
	cs.shape = sh
	area.add_child(cs)
	area.body_entered.connect(_on_exit_portal_entered)
	add_child(area)


func _setup_underwater_bubbles() -> void:
	if not is_instance_valid(player):
		return
	var bubbles := CPUParticles2D.new()
	bubbles.name = "UnderwaterBubbles"
	bubbles.z_index = 2
	bubbles.amount = 16 if GameSettings.is_low_perf_mode() else 34
	bubbles.lifetime = 4.2
	bubbles.preprocess = 1.8
	bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bubbles.emission_rect_extents = Vector2(220.0, 110.0)
	bubbles.direction = Vector2(0.0, -1.0)
	bubbles.spread = 22.0
	bubbles.gravity = Vector2(0.0, -12.0)
	bubbles.initial_velocity_min = 10.0
	bubbles.initial_velocity_max = 24.0
	bubbles.scale_amount_min = 1.2
	bubbles.scale_amount_max = 2.6
	bubbles.color = Color(0.65, 0.95, 1.0, 0.52)
	player.add_child(bubbles)


func _on_exit_portal_entered(body: Node2D) -> void:
	if stage_completed or not body.is_in_group("player"):
		return
	complete_aquatic_stage()


func complete_aquatic_stage() -> void:
	if stage_completed:
		return
	stage_completed = true
	if is_instance_valid(player) and player.has_method("set_input_locked"):
		player.set_input_locked(true)
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.complete_world_stage(stage_key, int(local_elapsed * 1000.0))
	CombatVFX.play_portal_sfx(self)
	var st := PortalTransition.ensure(get_tree())
	if st != null:
		st.begin_stage_transition("", next_scene_path, player, _goal_pos)
	else:
		get_tree().call_deferred("change_scene_to_file", next_scene_path)
