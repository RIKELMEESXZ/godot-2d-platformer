extends Node2D

const is_special_stage: bool = true

const XMAS_TILESET_TEX: Texture2D = preload("res://pastas/christmas/xmas_tileset.png")
const XMAS_TREE_TEX: Texture2D = preload("res://pastas/christmas/xmas_tree.png")
const XMAS_GIFT_TEX: Texture2D = preload("res://pastas/christmas/xmas_gift.png")
const XMAS_CRYSTAL_TEX: Texture2D = preload("res://pastas/christmas/xmas_crystal.png")
const XMAS_GOAL_TEX: Texture2D = preload("res://pastas/christmas/xmas_goal_tree.png")
const XMAS_LAMP_TEX: Texture2D = preload("res://pastas/christmas/xmas_lamp.png")
const LIGHT_GLOW_TEX: Texture2D = preload("res://pastas/underground/modern/light_glow_soft.png")
const XMAS_MUSIC: AudioStreamWAV = preload("res://pastas/audio/music_christmas.wav")
const JUMP_PAD_SCENE: PackedScene = preload("res://Scenes/jump_pad.tscn")
const GROUND_PATROLLER_SCENE: PackedScene = preload("res://Scenes/ground_patroller.tscn")
const FLYING_ENEMY_SCENE: PackedScene = preload("res://Scenes/flying_enemy.tscn")

const SPAWN_POS: Vector2 = Vector2(72.0, 240.0)
const GOAL_POS: Vector2 = Vector2(1800.0, 200.0)

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var gift_label: Label = $ChristmasHUD/Root/Margin/TopBar/RightPanel/RightContent/GiftLabel
@onready var crystal_label: Label = $ChristmasHUD/Root/Margin/TopBar/RightPanel/RightContent/CrystalLabel
@onready var time_label: Label = $ChristmasHUD/Root/Margin/TopBar/RightPanel/RightContent/TimeLabel
@onready var lives_label: Label = $ChristmasHUD/Root/Margin/TopBar/LeftPanel/LeftContent/LivesLabel
@onready var victory_overlay: Control = $ChristmasHUD/VictoryOverlay
@onready var victory_stats: Label = $ChristmasHUD/VictoryOverlay/Center/Panel/Content/StatsLabel
@onready var replay_btn: Button = $ChristmasHUD/VictoryOverlay/Center/Panel/Content/Actions/ReplayBtn
@onready var menu_btn: Button = $ChristmasHUD/VictoryOverlay/Center/Panel/Content/Actions/MenuBtn

var gifts_collected: int = 0
var gifts_total: int = 6
var crystals_collected: int = 0
var crystals_total: int = 6
var local_lives: int = 5
var local_elapsed: float = 0.0
var stage_completed: bool = false

var _bob_items: Array[Dictionary] = []
var _pulsing_lights: Array[Dictionary] = []
var _music_player: AudioStreamPlayer = null
var _time: float = 0.0
var _local_respawn: Vector2 = SPAWN_POS


func _ready() -> void:
	get_tree().paused = false
	# Pausar cronometro da campanha principal sem apagar nem salvar nada
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()

	if victory_overlay:
		victory_overlay.visible = false

	_build_christmas_world()
	_setup_snow_and_music()

	if is_instance_valid(player):
		player.global_position = SPAWN_POS
		player.scale = Vector2(2.0, 2.0)
		# Pulo especial exclusivo da Fase de Natal: clique rapido ~2x altura, segurar ~4x altura
		player.jump_height_scale = 2.0
		player.jump_cut_override = 0.64

	_update_hud()


func _process(delta: float) -> void:
	_time += delta
	if not stage_completed and not get_tree().paused:
		local_elapsed += delta
		_update_hud()

	for item in _bob_items:
		var raw_node = item["node"]
		if is_instance_valid(raw_node):
			var node := raw_node as Node2D
			node.position.y = float(item["base_y"]) + sin(_time * 3.0 + float(item["phase"])) * 3.0

	for litem in _pulsing_lights:
		var raw_light = litem["light"]
		if is_instance_valid(raw_light):
			var l := raw_light as PointLight2D
			l.energy = float(litem["base"]) + sin(_time * 2.4 + float(litem["phase"])) * 0.12

	# Queda abaixo do abismo gelado retorna ao spawn local sem afetar a campanha
	if not stage_completed and is_instance_valid(player) and player.global_position.y > 420.0:
		handle_special_stage_death(player)


func handle_special_stage_death(body: Node) -> void:
	if stage_completed:
		return
	if is_instance_valid(body) and body.has_method("is_invulnerable") and body.is_invulnerable():
		return
	local_lives = maxi(1, local_lives - 1) if local_lives > 1 else 5
	_update_hud()
	if is_instance_valid(body) and body.has_method("respawn_at"):
		body.call_deferred("respawn_at", _local_respawn)


func _build_christmas_world() -> void:
	var tm := TileMapLayer.new()
	tm.name = "ChristmasTerrain"
	tm.z_index = -2
	tm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = XMAS_TILESET_TEX
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)
	var poly := PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)])
	for c in range(4):
		atlas.create_tile(Vector2i(c, 0))
		if c < 3:
			var td := atlas.get_tile_data(Vector2i(c, 0), 0)
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, poly)
	tm.tile_set = ts
	add_child(tm)

	# Construir layout completo de plataforma natalina (x = 0..124 tiles = 0..1984px, chao base y=17 -> 272px)
	# Parede esquerda e direita
	for y in range(4, 24):
		tm.set_cell(Vector2i(0, y), 0, Vector2i(1, 0))
		tm.set_cell(Vector2i(121, y), 0, Vector2i(1, 0))

	# Trecho 1: Inicio nevado seguro (x=1..20, y=17..23)
	_fill_ground(tm, 1, 20, 17, 23)
	# Plataforma elevada inicial (x=11..16, y=14)
	_fill_bridge(tm, 11, 16, 14)

	# Trecho 2: Fosso gelado com espinhos e ponte festiva (x=21..25 fosso, x=26..42 chao)
	_fill_ground(tm, 21, 25, 20, 23)
	_place_ice_spikes(tm, 21, 25, 19)
	_fill_ground(tm, 26, 42, 17, 23)
	_fill_bridge(tm, 29, 34, 14)
	_fill_bridge(tm, 36, 40, 12)

	# Trecho 3: Sequencia de plataformas suspensas sobre abismo de gelo (x=43..61)
	_fill_ground(tm, 43, 61, 21, 23)
	_place_ice_spikes(tm, 43, 61, 20)
	_fill_bridge(tm, 45, 49, 16)
	_fill_bridge(tm, 52, 56, 14)
	_fill_bridge(tm, 58, 61, 16)

	# Trecho 4: Patamar intermediario com Jump Pad e Patrulheiro (x=62..82)
	_fill_ground(tm, 62, 82, 17, 23)
	_fill_bridge(tm, 72, 79, 12)
	var jp1 := JUMP_PAD_SCENE.instantiate()
	jp1.position = Vector2(68.0 * 16.0, 17.0 * 16.0 - 8.0)
	jp1.scale = Vector2(2.0, 2.0)
	add_child(jp1)

	# Trecho 5: Desfiladeiro gelado com inimigo voador e pontes (x=83..102)
	_fill_ground(tm, 83, 102, 21, 23)
	_place_ice_spikes(tm, 83, 102, 20)
	_fill_bridge(tm, 85, 89, 15)
	_fill_bridge(tm, 92, 96, 13)
	_fill_bridge(tm, 98, 101, 15)

	# Trecho 6: Santuario Natalino Final (x=103..120, y=15..23)
	_fill_ground(tm, 103, 120, 15, 23)

	# Decoracoes natalinas: Arvores de Natal e postes de luz com PointLight2D quentes
	for tx in [148.0, 488.0, 1072.0, 1692.0]:
		var tree_y := 240.0 if tx < 1600.0 else 208.0
		var sp := Sprite2D.new()
		sp.texture = XMAS_TREE_TEX
		sp.position = Vector2(tx, tree_y)
		sp.z_index = -1
		add_child(sp)
		_add_xmas_light(Vector2(tx, tree_y - 22.0), Color("#fde047"), 0.58, 2.0, tx * 0.01)

	for lx in [268.0, 628.0, 1244.0, 1748.0]:
		var lamp_y := 252.0 if lx < 1600.0 else 220.0
		var lp := Sprite2D.new()
		lp.texture = XMAS_LAMP_TEX
		lp.position = Vector2(lx, lamp_y)
		lp.z_index = -1
		add_child(lp)
		_add_xmas_light(Vector2(lx, lamp_y - 12.0), Color("#fbbf24"), 0.52, 1.8, lx * 0.01)

	# 6 Presentes Colecionaveis
	var gift_positions := [
		Vector2(216.0, 206.0),
		Vector2(504.0, 206.0),
		Vector2(760.0, 236.0),
		Vector2(1208.0, 172.0),
		Vector2(1504.0, 188.0),
		Vector2(1716.0, 222.0)
	]
	gifts_total = gift_positions.size()
	for i in range(gift_positions.size()):
		_spawn_collectible(gift_positions[i], true, i)

	# 6 Cristais Tematicos de Natal
	var cry_positions := [
		Vector2(376.0, 238.0),
		Vector2(608.0, 172.0),
		Vector2(872.0, 204.0),
		Vector2(1060.0, 252.0),
		Vector2(1392.0, 218.0),
		Vector2(1600.0, 218.0)
	]
	crystals_total = cry_positions.size()
	for i in range(cry_positions.size()):
		_spawn_collectible(cry_positions[i], false, i + 10)

	# 2 Inimigos modernizados (1 Patrulheiro Terrestre + 1 Inimigo Voador)
	var gp := GROUND_PATROLLER_SCENE.instantiate()
	gp.position = Vector2(1152.0, 272.0)
	gp.scale = Vector2(2.0, 2.0)
	add_child(gp)

	var fe := FLYING_ENEMY_SCENE.instantiate()
	fe.position = Vector2(1472.0, 170.0)
	fe.scale = Vector2(2.0, 2.0)
	fe.patrol_radius_x = 56.0
	add_child(fe)

	# Arvore-Portal Estrela de Natal (Objetivo Final da Fase Especial)
	var goal_sp := Sprite2D.new()
	goal_sp.name = "ChristmasGoalTree"
	goal_sp.texture = XMAS_GOAL_TEX
	goal_sp.position = GOAL_POS
	goal_sp.z_index = -1
	add_child(goal_sp)
	_add_xmas_light(GOAL_POS + Vector2(0.0, -24.0), Color("#fef08a"), 0.85, 2.8, 0.2)

	var goal_area := Area2D.new()
	goal_area.name = "ChristmasGoalArea"
	goal_area.position = GOAL_POS + Vector2(0.0, 12.0)
	goal_area.collision_layer = 0
	goal_area.collision_mask = 2
	var gcs := CollisionShape2D.new()
	var gshape := RectangleShape2D.new()
	gshape.size = Vector2(52.0, 64.0)
	gcs.shape = gshape
	goal_area.add_child(gcs)
	goal_area.body_entered.connect(_on_goal_entered)
	add_child(goal_area)


func _fill_ground(tm: TileMapLayer, x0: int, x1: int, y_top: int, y_bot: int) -> void:
	for x in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_top), 0, Vector2i(0, 0))
		for y in range(y_top + 1, y_bot + 1):
			tm.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))


func _fill_bridge(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
	for x in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_row), 0, Vector2i(2, 0))


func _place_ice_spikes(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
	for x in range(x0, x1 + 1):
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


func _spawn_collectible(pos: Vector2, is_gift: bool, idx: int) -> void:
	var area := Area2D.new()
	area.name = ("ChristmasGift_%d" % idx) if is_gift else ("ChristmasCrystal_%d" % idx)
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2
	area.add_to_group("christmas_gift" if is_gift else "christmas_crystal")

	var sp := Sprite2D.new()
	sp.texture = XMAS_GIFT_TEX if is_gift else XMAS_CRYSTAL_TEX
	area.add_child(sp)

	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 12.0
	cs.shape = sh
	area.add_child(cs)

	area.body_entered.connect(func(body: Node2D) -> void:
		if not body.is_in_group("player") or area.is_queued_for_deletion():
			return
		if is_gift:
			gifts_collected += 1
		else:
			crystals_collected += 1
		CombatVFX.play_crystal_sfx(self)
		CombatVFX.spawn_crystal_burst(self, area.global_position)
		_update_hud()
		area.queue_free()
	)
	add_child(area)
	_bob_items.append({"node": area, "base_y": pos.y, "phase": float(idx) * 0.8})


func _add_xmas_light(pos: Vector2, col: Color, base_e: float, scale_v: float, phase: float) -> void:
	var l := PointLight2D.new()
	l.texture = LIGHT_GLOW_TEX
	l.color = col
	l.energy = base_e
	l.texture_scale = scale_v
	l.position = pos
	l.blend_mode = Light2D.BLEND_MODE_ADD
	add_child(l)
	_pulsing_lights.append({"light": l, "base": base_e, "phase": phase})


func _setup_snow_and_music() -> void:
	if is_instance_valid(player):
		var snow := CPUParticles2D.new()
		snow.name = "ChristmasSnowParticles"
		snow.z_index = 2
		var is_mob := GameSettings.is_low_perf_mode()
		snow.amount = 18 if is_mob else 38
		snow.lifetime = 4.6
		snow.preprocess = 2.0
		snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		snow.emission_rect_extents = Vector2(220.0, 110.0)
		snow.direction = Vector2(-0.25, 1.0)
		snow.spread = 28.0
		snow.gravity = Vector2(-4.0, 18.0)
		snow.initial_velocity_min = 12.0
		snow.initial_velocity_max = 26.0
		snow.scale_amount_min = 1.0
		snow.scale_amount_max = 2.2
		snow.color = Color(0.94, 0.98, 1.0, 0.78)
		player.add_child(snow)

	# Musica natalina chiptune de dominio publico ("Jingle Bells", 1857)
	if XMAS_MUSIC != null:
		var music_stream: AudioStreamWAV = XMAS_MUSIC.duplicate() as AudioStreamWAV
		if music_stream != null:
			music_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			music_stream.loop_begin = 0
			music_stream.loop_end = int(music_stream.data.size() / 2)
			GameSettings.ensure_audio_buses()
			_music_player = AudioStreamPlayer.new()
			_music_player.name = "ChristmasMusicPlayer"
			_music_player.stream = music_stream
			_music_player.bus = "Music"
			_music_player.volume_db = -12.0
			add_child(_music_player)
			if not GameSettings.is_audio_muted() and not GameSettings.is_music_muted():
				_music_player.play()


func _update_hud() -> void:
	if gift_label:
		gift_label.text = "PRESENTES %d/%d" % [gifts_collected, gifts_total]
	if crystal_label:
		crystal_label.text = "CRISTAIS %d/%d" % [crystals_collected, crystals_total]
	if lives_label:
		lives_label.text = "VIDAS: %d" % local_lives
	if time_label:
		time_label.text = GameProgress.format_time_ms(int(local_elapsed * 1000.0))


func _on_goal_entered(body: Node2D) -> void:
	if stage_completed or not body.is_in_group("player"):
		return
	complete_christmas_stage()


func complete_christmas_stage() -> void:
	if stage_completed:
		return
	stage_completed = true
	if is_instance_valid(player) and player.has_method("set_input_locked"):
		player.set_input_locked(true)
	CombatVFX.play_boss_victory_sfx(self)
	if gifts_collected >= gifts_total:
		var pm := GameProgress.current
		if pm != null:
			pm.unlock_achievement("christmas_spirit")
	CombatVFX.spawn_crystal_burst(self, GOAL_POS)
	if victory_stats:
		victory_stats.text = "PRESENTES: %d/%d   |   CRISTAIS: %d/%d\nTEMPO LOCAL: %s" % [
			gifts_collected, gifts_total,
			crystals_collected, crystals_total,
			GameProgress.format_time_ms(int(local_elapsed * 1000.0))
		]
	if victory_overlay:
		victory_overlay.visible = true
	if menu_btn:
		menu_btn.grab_focus()


func _on_replay_btn_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_btn_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
