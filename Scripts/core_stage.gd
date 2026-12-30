extends Node2D

const CORE_TILESET_TEX: Texture2D = preload("res://pastas/core/core_tileset.png")
const LIGHT_GLOW_TEX: Texture2D = preload("res://pastas/underground/modern/light_glow_soft.png")
const COIN_SCENE: PackedScene = preload("res://Scenes/coin.tscn")
const JUMP_PAD_SCENE: PackedScene = preload("res://Scenes/jump_pad.tscn")
const MAGMA_CRAWLER_SCENE: PackedScene = preload("res://Scenes/magma_crawler.tscn")
const EMBER_WISP_SCENE: PackedScene = preload("res://Scenes/ember_wisp.tscn")
const OBSIDIAN_GOLEM_SCENE: PackedScene = preload("res://Scenes/obsidian_golem.tscn")
const SECRET_PORTAL_SCENE: PackedScene = preload("res://Scenes/secret_portal.tscn")

const SPAWN_POS: Vector2 = Vector2(68.0, 232.0)

@export var stage_index: int = 1
@export var stage_key: String = "world_3_1"
@export var stage_title: String = "3-1 CAVERNAS DE LAVA"
@export var next_scene_path: String = "res://Scenes/world3_stage2.tscn"

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var stage_label: Label = $CoreHUD/Root/Margin/TopBar/LeftPanel/LeftContent/StageLabel
@onready var lives_label: Label = $CoreHUD/Root/Margin/TopBar/LeftPanel/LeftContent/LivesLabel
@onready var coins_label: Label = $CoreHUD/Root/Margin/TopBar/RightPanel/RightContent/CoinsLabel
@onready var time_label: Label = $CoreHUD/Root/Margin/TopBar/RightPanel/RightContent/TimeLabel

var local_lives: int = 5
var local_elapsed: float = 0.0
var stage_completed: bool = false
var _respawn_pos: Vector2 = SPAWN_POS
var _goal_pos: Vector2 = Vector2(1832.0, 224.0)
var _time: float = 0.0
var _portal_ring: ColorRect = null
var _geysers: Array[Dictionary] = []
var _last_hud_key: String = ""
var _last_time_str: String = ""
var _lava_glow: ColorRect = null


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()
		pm.unlock_world("world_3")
		pm.set_active_world("world_3")
		pm.stage_coins_earned = 0
		if pm.is_practice_mode():
			local_lives = GameProgress.MAX_LIVES
		else:
			if stage_index <= 1 or pm.get_world_lives("world_3") <= 0:
				pm.reset_world_lives("world_3")
			local_lives = pm.get_world_lives("world_3")
		if not pm.coins_changed.is_connected(_on_coins_changed):
			pm.coins_changed.connect(_on_coins_changed)
		if not pm.wallet_changed.is_connected(_on_coins_changed):
			pm.wallet_changed.connect(_on_coins_changed)

	_build_core_layout()
	_setup_volcanic_embers()
	_setup_lava_ambient_glow()

	if is_instance_valid(player):
		player.global_position = SPAWN_POS
		player.scale = Vector2(2.0, 2.0)
		player.gravity_scale = 1.0
		if pm and pm.is_player_grown and not pm.has_active_mascot():
			player.try_grow(true)

	_update_hud()


func _setup_lava_ambient_glow() -> void:
	var layer := CanvasLayer.new()
	layer.name = "LavaAmbientGlow"
	layer.layer = 1
	add_child(layer)
	_lava_glow = ColorRect.new()
	_lava_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lava_glow.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_lava_glow.offset_top = -30.0
	_lava_glow.offset_bottom = 0.0
	_lava_glow.color = Color(0.98, 0.36, 0.08, 0.14)
	layer.add_child(_lava_glow)


func _process(delta: float) -> void:
	_time += delta
	if not stage_completed and not get_tree().paused:
		local_elapsed += delta
		_update_hud()
		_update_geysers()
	if is_instance_valid(_portal_ring):
		_portal_ring.rotation = _time * 2.1
	if is_instance_valid(_lava_glow):
		_lava_glow.color.a = 0.11 + 0.05 * sin(_time * 2.8)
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
		pm.set_world_lives("world_3", local_lives)
	_update_hud()
	if local_lives <= 0:
		if pm and pm.is_practice_mode():
			pm.exit_practice_mode()
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/stage_select.tscn")
		elif pm:
			pm.trigger_world_gameover("world_3", true)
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


func _build_core_layout() -> void:
	var tm := TileMapLayer.new()
	tm.name = "CoreTerrain"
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
	for c: int in range(4):
		atlas.create_tile(Vector2i(c, 0))
		if c < 3:
			var td := atlas.get_tile_data(Vector2i(c, 0), 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, poly)
	tm.tile_set = ts
	add_child(tm)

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
	# 3-1 Cavernas de Lava: fossos de magma, geiseres termicos, pontes frageis e portal secreto
	_fill_ground(tm, 1, 18, 17, 23)
	_fill_bridge(tm, 10, 15, 14)

	_fill_ground(tm, 19, 25, 20, 23)
	_place_lava_spikes(tm, 19, 25, 19)
	_spawn_lava_geyser(Vector2(352.0, 296.0), 0.0)
	_fill_ground(tm, 26, 44, 17, 23)
	_fill_bridge(tm, 31, 37, 14)

	_fill_ground(tm, 45, 62, 21, 23)
	_place_lava_spikes(tm, 45, 62, 20)
	_fill_bridge(tm, 47, 51, 16)
	_fill_bridge(tm, 54, 59, 14)

	_fill_ground(tm, 63, 84, 17, 23)
	_fill_bridge(tm, 70, 77, 14)
	_spawn_lava_geyser(Vector2(1424.0, 296.0), 1.6)

	_fill_ground(tm, 85, 102, 21, 23)
	_place_lava_spikes(tm, 85, 102, 20)
	_fill_bridge(tm, 87, 91, 16)
	_fill_bridge(tm, 94, 99, 14)

	_fill_ground(tm, 103, 120, 16, 23)
	_goal_pos = Vector2(1832.0, 230.0)

	# Portal Secreto para o Reino Aquatico (Mundo 4) sobre a ponte vulcanica elevada natural
	var sp := SECRET_PORTAL_SCENE.instantiate()
	sp.name = "SecretPortalAquatic"
	sp.position = Vector2(204.0, 202.0)
	sp.portal_id = "core_to_aquatic_1"
	sp.target_scene = "res://Scenes/world4_stage1.tscn"
	sp.target_world_id = "world_4"
	sp.prompt_text = "[W/CIMA] PORTAL AQUÁTICO"
	sp.portal_color = Color("#06b6d4")
	add_child(sp)

	var coins: Array[Vector2] = [
		Vector2(180, 206), Vector2(204, 206), Vector2(228, 206),
		Vector2(476, 250), Vector2(500, 250), Vector2(524, 206), Vector2(548, 206),
		Vector2(780, 234), Vector2(896, 202), Vector2(920, 202),
		Vector2(1148, 206), Vector2(1172, 206), Vector2(1196, 206),
		Vector2(1424, 230), Vector2(1536, 202), Vector2(1690, 232),
	]
	_spawn_coins(coins, "w3s1")

	_spawn_enemy(MAGMA_CRAWLER_SCENE, Vector2(560.0, 264.0))
	_spawn_enemy(EMBER_WISP_SCENE, Vector2(850.0, 180.0))
	_spawn_enemy(MAGMA_CRAWLER_SCENE, Vector2(1150.0, 264.0))
	_spawn_enemy(OBSIDIAN_GOLEM_SCENE, Vector2(1270.0, 264.0))
	_spawn_enemy(EMBER_WISP_SCENE, Vector2(1520.0, 172.0))
	_add_checkpoint_marker(Vector2(1040.0, 264.0))


func _build_stage_2(tm: TileMapLayer) -> void:
	# 3-2 Forja Vulcanica: pontes solidas sobre magma, jump pads e golems de obsidiana
	_fill_ground(tm, 1, 16, 17, 23)
	_fill_ground(tm, 17, 36, 21, 23)
	_place_lava_spikes(tm, 17, 36, 20)
	_fill_bridge(tm, 19, 23, 16)
	_fill_bridge(tm, 24, 26, 15)
	_fill_bridge(tm, 27, 32, 14)

	_fill_ground(tm, 37, 54, 17, 23)
	var jp := JUMP_PAD_SCENE.instantiate()
	jp.position = Vector2(736.0, 264.0)
	jp.scale = Vector2(2.0, 2.0)
	add_child(jp)
	_fill_bridge(tm, 46, 53, 12)

	_fill_ground(tm, 55, 72, 21, 23)
	_place_lava_spikes(tm, 55, 72, 20)
	_fill_bridge(tm, 57, 62, 15)
	_fill_bridge(tm, 63, 65, 14)
	_fill_bridge(tm, 66, 70, 13)
	_spawn_lava_geyser(Vector2(1024.0, 296.0), 0.7)

	_fill_ground(tm, 73, 92, 16, 23)
	_fill_ground(tm, 93, 105, 21, 23)
	_place_lava_spikes(tm, 93, 105, 20)
	_fill_bridge(tm, 95, 101, 15)
	_spawn_lava_geyser(Vector2(1590.0, 296.0), 1.9)

	_fill_ground(tm, 106, 120, 15, 23)
	_goal_pos = Vector2(1832.0, 214.0)

	var coins: Array[Vector2] = [
		Vector2(328, 234), Vector2(352, 234), Vector2(468, 202), Vector2(492, 202),
		Vector2(768, 170), Vector2(792, 170), Vector2(816, 170),
		Vector2(948, 218), Vector2(1080, 186), Vector2(1240, 234), Vector2(1264, 234),
		Vector2(1380, 234), Vector2(1560, 216), Vector2(1720, 218), Vector2(1744, 218),
	]
	_spawn_coins(coins, "w3s2")

	_spawn_enemy(EMBER_WISP_SCENE, Vector2(420.0, 172.0))
	_spawn_enemy(OBSIDIAN_GOLEM_SCENE, Vector2(670.0, 264.0))
	_spawn_enemy(MAGMA_CRAWLER_SCENE, Vector2(1220.0, 248.0))
	_spawn_enemy(OBSIDIAN_GOLEM_SCENE, Vector2(1360.0, 248.0))
	_spawn_enemy(EMBER_WISP_SCENE, Vector2(1560.0, 172.0))
	_add_checkpoint_marker(Vector2(1190.0, 248.0))


func _build_stage_3(tm: TileMapLayer) -> void:
	# 3-3 Coracao Magmatico: desafio vulcanico final antes da Arena do Tita Magmatico
	_fill_ground(tm, 1, 17, 17, 23)
	_fill_ground(tm, 18, 28, 21, 23)
	_place_lava_spikes(tm, 18, 28, 20)
	_fill_bridge(tm, 20, 25, 15)
	_spawn_lava_geyser(Vector2(370.0, 296.0), 0.3)

	_fill_ground(tm, 29, 48, 16, 23)
	_fill_bridge(tm, 34, 42, 13)
	_fill_ground(tm, 49, 64, 21, 23)
	_place_lava_spikes(tm, 49, 64, 20)
	_fill_bridge(tm, 51, 55, 15)
	_fill_bridge(tm, 58, 62, 13)

	_fill_ground(tm, 65, 84, 16, 23)
	_fill_ground(tm, 85, 100, 21, 23)
	_place_lava_spikes(tm, 85, 100, 20)
	_fill_bridge(tm, 87, 92, 15)
	_fill_bridge(tm, 94, 98, 13)
	_spawn_lava_geyser(Vector2(1488.0, 296.0), 1.4)

	_fill_ground(tm, 101, 120, 15, 23)
	_goal_pos = Vector2(1832.0, 214.0)

	var coins: Array[Vector2] = [
		Vector2(204, 248), Vector2(348, 218), Vector2(560, 186), Vector2(584, 186), Vector2(608, 186),
		Vector2(840, 218), Vector2(960, 186), Vector2(1100, 234), Vector2(1124, 234),
		Vector2(1420, 218), Vector2(1536, 186), Vector2(1660, 218), Vector2(1684, 218), Vector2(1708, 218),
		Vector2(1748, 218),
	]
	_spawn_coins(coins, "w3s3")

	_spawn_enemy(OBSIDIAN_GOLEM_SCENE, Vector2(580.0, 248.0))
	_spawn_enemy(EMBER_WISP_SCENE, Vector2(880.0, 166.0))
	_spawn_enemy(MAGMA_CRAWLER_SCENE, Vector2(1140.0, 248.0))
	_spawn_enemy(OBSIDIAN_GOLEM_SCENE, Vector2(1260.0, 248.0))
	_spawn_enemy(EMBER_WISP_SCENE, Vector2(1490.0, 166.0))
	_spawn_enemy(OBSIDIAN_GOLEM_SCENE, Vector2(1710.0, 232.0))
	_add_checkpoint_marker(Vector2(1070.0, 248.0))


func _spawn_lava_geyser(base_pos: Vector2, phase_offset: float) -> void:
	var area := Area2D.new()
	area.name = "LavaGeyser"
	area.position = base_pos
	area.collision_layer = 16
	area.collision_mask = 2

	var col_rect := ColorRect.new()
	col_rect.offset_left = -8.0
	col_rect.offset_top = -84.0
	col_rect.offset_right = 8.0
	col_rect.offset_bottom = 0.0
	col_rect.color = Color(1.0, 0.42, 0.08, 0.0)
	area.add_child(col_rect)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(14.0, 80.0)
	cs.shape = sh
	cs.position = Vector2(0.0, -40.0)
	cs.disabled = true
	area.add_child(cs)

	area.body_entered.connect(func(body: Node2D) -> void:
		if body.is_in_group("player"):
			var pm := GameProgress.ensure(get_tree())
			if pm:
				pm.handle_player_death(body, base_pos)
	)
	add_child(area)
	_geysers.append({"rect": col_rect, "shape": cs, "phase": phase_offset})


func _update_geysers() -> void:
	for g: Dictionary in _geysers:
		var cycle := fmod(_time + float(g["phase"]), 3.6)
		var rect := g["rect"] as ColorRect
		var shape := g["shape"] as CollisionShape2D
		if not is_instance_valid(rect) or not is_instance_valid(shape):
			continue
		if cycle < 1.8:
			# Inativo
			rect.color = Color(1.0, 0.42, 0.08, 0.0)
			shape.disabled = true
		elif cycle < 2.4:
			# Aviso visual (calor subindo)
			rect.color = Color(1.0, 0.85, 0.25, 0.35)
			shape.disabled = true
		else:
			# Erupcao ativa
			rect.color = Color(1.0, 0.35, 0.05, 0.88)
			shape.disabled = false


func _fill_ground(tm: TileMapLayer, x0: int, x1: int, y_top: int, y_bot: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_top), 0, Vector2i(0, 0))
		for y: int in range(y_top + 1, y_bot + 1):
			tm.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))


func _fill_bridge(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_row), 0, Vector2i(2, 0))


func _place_lava_spikes(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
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
	cp_area.name = "CoreCheckpoint"
	cp_area.position = pos
	cp_area.collision_layer = 0
	cp_area.collision_mask = 2
	var rect := ColorRect.new()
	rect.offset_left = -4
	rect.offset_top = -24
	rect.offset_right = 4
	rect.offset_bottom = 0
	rect.color = Color("#f97316")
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
	area.name = "CoreExitPortal"
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2

	var ring := ColorRect.new()
	ring.offset_left = -16
	ring.offset_top = -24
	ring.offset_right = 16
	ring.offset_bottom = 24
	ring.pivot_offset = Vector2(16, 24)
	ring.color = Color(0.98, 0.45, 0.09, 0.88)
	area.add_child(ring)
	_portal_ring = ring

	var core := ColorRect.new()
	core.offset_left = -8
	core.offset_top = -14
	core.offset_right = 8
	core.offset_bottom = 14
	core.color = Color(1.0, 0.94, 0.55, 0.94)
	area.add_child(core)

	var light := PointLight2D.new()
	light.texture = LIGHT_GLOW_TEX
	light.color = Color("#fb923c")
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


func _setup_volcanic_embers() -> void:
	if not is_instance_valid(player):
		return
	var embers := CPUParticles2D.new()
	embers.name = "VolcanicEmbers"
	embers.z_index = 2
	embers.amount = 14 if GameSettings.is_low_perf_mode() else 30
	embers.lifetime = 3.8
	embers.preprocess = 1.5
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(220.0, 110.0)
	embers.direction = Vector2(0.15, -1.0)
	embers.spread = 35.0
	embers.gravity = Vector2(0.0, -14.0)
	embers.initial_velocity_min = 12.0
	embers.initial_velocity_max = 28.0
	embers.color = Color(1.0, 0.62, 0.16, 0.65)
	player.add_child(embers)


func _on_exit_portal_entered(body: Node2D) -> void:
	if stage_completed or not body.is_in_group("player"):
		return
	complete_core_stage()


func complete_core_stage() -> void:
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
