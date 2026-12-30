extends Node2D

const LUNAR_TILESET_TEX: Texture2D = preload("res://pastas/lunar/lunar_tileset.png")
const LIGHT_GLOW_TEX: Texture2D = preload("res://pastas/underground/modern/light_glow_soft.png")
const COIN_SCENE: PackedScene = preload("res://Scenes/coin.tscn")
const JUMP_PAD_SCENE: PackedScene = preload("res://Scenes/jump_pad.tscn")
const LUNAR_DRONE_SCENE: PackedScene = preload("res://Scenes/lunar_drone.tscn")
const LUNAR_JUMPER_SCENE: PackedScene = preload("res://Scenes/lunar_jumper.tscn")
const COSMIC_SENTINEL_SCENE: PackedScene = preload("res://Scenes/cosmic_sentinel.tscn")
const SECRET_PORTAL_SCENE: PackedScene = preload("res://Scenes/secret_portal.tscn")

const SPAWN_POS: Vector2 = Vector2(68.0, 232.0)

@export var stage_index: int = 1
@export var stage_key: String = "world_2_1"
@export var stage_title: String = "2-1 CRATERAS DA LUA"
@export var next_scene_path: String = "res://Scenes/world2_stage2.tscn"

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var stage_label: Label = $LunarHUD/Root/Margin/TopBar/LeftPanel/LeftContent/StageLabel
@onready var lives_label: Label = $LunarHUD/Root/Margin/TopBar/LeftPanel/LeftContent/LivesLabel
@onready var coins_label: Label = $LunarHUD/Root/Margin/TopBar/RightPanel/RightContent/CoinsLabel
@onready var time_label: Label = $LunarHUD/Root/Margin/TopBar/RightPanel/RightContent/TimeLabel

var local_lives: int = 5
var local_elapsed: float = 0.0
var stage_completed: bool = false
var _respawn_pos: Vector2 = SPAWN_POS
var _goal_pos: Vector2 = Vector2(1820.0, 224.0)
var _time: float = 0.0
var _portal_ring: ColorRect = null
var _last_hud_key: String = ""
var _last_time_str: String = ""


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()
		pm.unlock_world("world_2")
		pm.set_active_world("world_2")
		pm.stage_coins_earned = 0
		if pm.is_practice_mode():
			local_lives = GameProgress.MAX_LIVES
		else:
			if stage_index <= 1 or pm.get_world_lives("world_2") <= 0:
				pm.reset_world_lives("world_2")
			local_lives = pm.get_world_lives("world_2")
		if not pm.coins_changed.is_connected(_on_coins_changed):
			pm.coins_changed.connect(_on_coins_changed)
		if not pm.wallet_changed.is_connected(_on_coins_changed):
			pm.wallet_changed.connect(_on_coins_changed)

	_build_lunar_layout()
	_setup_lunar_dust()

	if is_instance_valid(player):
		player.global_position = SPAWN_POS
		player.scale = Vector2(2.0, 2.0)
		player.gravity_scale = 0.56
		if pm and pm.is_player_grown and not pm.has_active_mascot():
			player.try_grow(true)

	_update_hud()


func _process(delta: float) -> void:
	_time += delta
	if not stage_completed and not get_tree().paused:
		local_elapsed += delta
		_update_hud()
	if is_instance_valid(_portal_ring):
		_portal_ring.rotation = _time * 1.9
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
		pm.set_world_lives("world_2", local_lives)
	_update_hud()
	if local_lives <= 0:
		if pm and pm.is_practice_mode():
			pm.exit_practice_mode()
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/stage_select.tscn")
		elif pm:
			pm.trigger_world_gameover("world_2", true)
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


func _build_lunar_layout() -> void:
	var tm := TileMapLayer.new()
	tm.name = "LunarTerrain"
	tm.z_index = -2
	tm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = LUNAR_TILESET_TEX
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

	# Paredes laterais de contencao
	for y: int in range(2, 24):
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
	# 2-1 Crateras da Lua: introducao a baixa gravidade, saltos amplos, moedas em arco e portal secreto de retorno
	_fill_ground(tm, 1, 20, 17, 23)
	_fill_bridge(tm, 10, 16, 13)

	_fill_ground(tm, 21, 27, 20, 23)
	_place_lunar_spikes(tm, 21, 27, 19)
	_fill_ground(tm, 28, 46, 17, 23)
	_fill_bridge(tm, 33, 40, 12)

	_fill_ground(tm, 47, 63, 21, 23)
	_place_lunar_spikes(tm, 47, 63, 20)
	_fill_bridge(tm, 49, 53, 15)
	_fill_bridge(tm, 56, 60, 12)

	_fill_ground(tm, 64, 86, 17, 23)
	_fill_bridge(tm, 72, 79, 13)

	_fill_ground(tm, 87, 102, 21, 23)
	_place_lunar_spikes(tm, 87, 102, 20)
	_fill_bridge(tm, 89, 93, 14)
	_fill_bridge(tm, 96, 100, 12)

	_fill_ground(tm, 103, 120, 16, 23)
	_goal_pos = Vector2(1832.0, 230.0)

	# Portal Secreto de retorno a Caverna Azul (Fase 1) sobre a ponte elevada natural
	var back_portal := SECRET_PORTAL_SCENE.instantiate()
	back_portal.name = "ReturnSecretPortal"
	back_portal.position = Vector2(216.0, 186.0)
	back_portal.portal_id = "lunar_to_cavern_1"
	back_portal.target_scene = "res://Scenes/Main.tscn"
	back_portal.target_world_id = "world_1"
	back_portal.prompt_text = "[W/CIMA] VOLTAR À CAVERNA"
	back_portal.portal_color = Color("#38bdf8")
	add_child(back_portal)

	# Moedas (18 moedas na fase para permitir forma ampliada!)
	var coin_positions: Array[Vector2] = [
		Vector2(180, 186), Vector2(204, 186), Vector2(228, 186),
		Vector2(360, 224), Vector2(384, 210), Vector2(408, 224),
		Vector2(548, 170), Vector2(572, 170), Vector2(596, 170),
		Vector2(808, 216), Vector2(832, 216), Vector2(920, 170),
		Vector2(1176, 186), Vector2(1200, 186), Vector2(1224, 186),
		Vector2(1456, 200), Vector2(1560, 170), Vector2(1700, 230),
	]
	_spawn_coins(coin_positions, "w2s1")

	# Inimigos Lunares (Drone, Saltador, Sentinela Cosmica)
	_spawn_enemy(LUNAR_JUMPER_SCENE, Vector2(580.0, 252.0))
	_spawn_enemy(LUNAR_DRONE_SCENE, Vector2(880.0, 148.0))
	_spawn_enemy(LUNAR_JUMPER_SCENE, Vector2(1160.0, 252.0))
	_spawn_enemy(COSMIC_SENTINEL_SCENE, Vector2(1310.0, 252.0))
	_spawn_enemy(LUNAR_DRONE_SCENE, Vector2(1520.0, 136.0))
	_add_checkpoint_marker(Vector2(1060.0, 252.0))


func _build_stage_2(tm: TileMapLayer) -> void:
	# 2-2 Plataformas Orbitais: travessia aerea com pontes solidas lunares, jump pads e drones
	_fill_ground(tm, 1, 16, 17, 23)
	_fill_bridge(tm, 19, 24, 15)
	_fill_bridge(tm, 25, 27, 14)
	_fill_bridge(tm, 28, 33, 12)
	_fill_ground(tm, 37, 50, 17, 23)
	_fill_bridge(tm, 54, 59, 14)
	_fill_bridge(tm, 60, 62, 13)
	_fill_bridge(tm, 63, 68, 11)
	_fill_ground(tm, 72, 86, 16, 23)
	_fill_bridge(tm, 90, 95, 13)
	_fill_bridge(tm, 96, 98, 12)
	_fill_bridge(tm, 99, 104, 11)
	_fill_ground(tm, 108, 120, 15, 23)
	_goal_pos = Vector2(1832.0, 214.0)

	var jp := JUMP_PAD_SCENE.instantiate()
	jp.position = Vector2(736.0, 264.0)
	jp.scale = Vector2(2.0, 2.0)
	add_child(jp)

	var coin_positions: Array[Vector2] = [
		Vector2(328, 216), Vector2(352, 216), Vector2(468, 170), Vector2(492, 170),
		Vector2(636, 250), Vector2(660, 250), Vector2(684, 250),
		Vector2(890, 200), Vector2(914, 200), Vector2(1036, 154), Vector2(1060, 154),
		Vector2(1210, 234), Vector2(1234, 234), Vector2(1468, 186), Vector2(1612, 154),
		Vector2(1750, 216),
	]
	_spawn_coins(coin_positions, "w2s2")

	_spawn_enemy(LUNAR_DRONE_SCENE, Vector2(440.0, 132.0))
	_spawn_enemy(COSMIC_SENTINEL_SCENE, Vector2(690.0, 252.0))
	_spawn_enemy(LUNAR_DRONE_SCENE, Vector2(990.0, 132.0))
	_spawn_enemy(LUNAR_JUMPER_SCENE, Vector2(1260.0, 236.0))
	_spawn_enemy(COSMIC_SENTINEL_SCENE, Vector2(1330.0, 236.0))
	_spawn_enemy(LUNAR_DRONE_SCENE, Vector2(1580.0, 118.0))
	_add_checkpoint_marker(Vector2(1184.0, 236.0))


func _build_stage_3(tm: TileMapLayer) -> void:
	# 2-3 Cidadela Estelar: desafio final antes da Arena do Guardiao Orbital
	_fill_ground(tm, 1, 18, 17, 23)
	_fill_ground(tm, 19, 25, 20, 23)
	_place_lunar_spikes(tm, 19, 25, 19)
	_fill_bridge(tm, 21, 24, 14)
	_fill_ground(tm, 26, 44, 16, 23)
	_fill_bridge(tm, 30, 38, 11)

	_fill_ground(tm, 45, 58, 21, 23)
	_place_lunar_spikes(tm, 45, 58, 20)
	_fill_bridge(tm, 47, 51, 14)
	_fill_bridge(tm, 53, 57, 11)

	_fill_ground(tm, 59, 80, 16, 23)
	_fill_bridge(tm, 66, 74, 11)

	_fill_ground(tm, 81, 98, 21, 23)
	_place_lunar_spikes(tm, 81, 98, 20)
	_fill_bridge(tm, 83, 89, 15)
	_fill_bridge(tm, 90, 94, 12)

	_fill_ground(tm, 99, 120, 15, 23)
	_goal_pos = Vector2(1832.0, 214.0)

	# Portal Secreto ligando a Cidadela Estelar (2-3) ao Nucleo da Terra (Mundo 3) sobre a ponte elevada natural
	var core_portal := SECRET_PORTAL_SCENE.instantiate()
	core_portal.name = "SecretPortalCore"
	core_portal.position = Vector2(544.0, 154.0)
	core_portal.portal_id = "lunar_to_core_1"
	core_portal.target_scene = "res://Scenes/world3_stage1.tscn"
	core_portal.target_world_id = "world_3"
	core_portal.prompt_text = "[W/CIMA] PORTAL DO NÚCLEO"
	core_portal.portal_color = Color("#f97316")
	add_child(core_portal)

	var coin_positions: Array[Vector2] = [
		Vector2(204, 248), Vector2(228, 248), Vector2(512, 154), Vector2(536, 154), Vector2(560, 154),
		Vector2(776, 202), Vector2(880, 154), Vector2(1088, 154), Vector2(1112, 154), Vector2(1136, 154),
		Vector2(1352, 218), Vector2(1468, 170), Vector2(1630, 214), Vector2(1654, 214), Vector2(1678, 214),
		Vector2(1748, 214),
	]
	_spawn_coins(coin_positions, "w2s3")

	_spawn_enemy(COSMIC_SENTINEL_SCENE, Vector2(540.0, 236.0))
	_spawn_enemy(LUNAR_DRONE_SCENE, Vector2(840.0, 118.0))
	_spawn_enemy(LUNAR_JUMPER_SCENE, Vector2(1040.0, 236.0))
	_spawn_enemy(COSMIC_SENTINEL_SCENE, Vector2(1210.0, 236.0))
	_spawn_enemy(LUNAR_DRONE_SCENE, Vector2(1440.0, 120.0))
	_spawn_enemy(COSMIC_SENTINEL_SCENE, Vector2(1700.0, 220.0))
	_add_checkpoint_marker(Vector2(980.0, 236.0))


func _fill_ground(tm: TileMapLayer, x0: int, x1: int, y_top: int, y_bot: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_top), 0, Vector2i(0, 0))
		for y: int in range(y_top + 1, y_bot + 1):
			tm.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))


func _fill_bridge(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_row), 0, Vector2i(2, 0))


func _place_lunar_spikes(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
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
	cp_area.name = "LunarCheckpoint"
	cp_area.position = pos
	cp_area.collision_layer = 0
	cp_area.collision_mask = 2
	var rect := ColorRect.new()
	rect.offset_left = -4
	rect.offset_top = -24
	rect.offset_right = 4
	rect.offset_bottom = 0
	rect.color = Color("#38bdf8")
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
	area.name = "LunarExitPortal"
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2

	var ring := ColorRect.new()
	ring.offset_left = -16
	ring.offset_top = -24
	ring.offset_right = 16
	ring.offset_bottom = 24
	ring.pivot_offset = Vector2(16, 24)
	ring.color = Color(0.75, 0.52, 0.99, 0.85)
	area.add_child(ring)
	_portal_ring = ring

	var core := ColorRect.new()
	core.offset_left = -8
	core.offset_top = -14
	core.offset_right = 8
	core.offset_bottom = 14
	core.color = Color(0.92, 0.97, 1.0, 0.94)
	area.add_child(core)

	var light := PointLight2D.new()
	light.texture = LIGHT_GLOW_TEX
	light.color = Color("#c084fc")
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


func _setup_lunar_dust() -> void:
	if not is_instance_valid(player):
		return
	var dust := CPUParticles2D.new()
	dust.name = "LunarDustParticles"
	dust.z_index = 2
	dust.amount = 14 if GameSettings.is_low_perf_mode() else 28
	dust.lifetime = 5.2
	dust.preprocess = 2.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(220.0, 110.0)
	dust.direction = Vector2(0.0, -1.0)
	dust.spread = 180.0
	dust.gravity = Vector2(0.0, -4.0)
	dust.initial_velocity_min = 4.0
	dust.initial_velocity_max = 12.0
	dust.color = Color(0.84, 0.86, 1.0, 0.42)
	player.add_child(dust)


func _on_exit_portal_entered(body: Node2D) -> void:
	if stage_completed or not body.is_in_group("player"):
		return
	complete_lunar_stage()


func complete_lunar_stage() -> void:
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
