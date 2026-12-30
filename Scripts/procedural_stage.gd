extends Node2D

const LUNAR_TILESET_TEX: Texture2D = preload("res://pastas/lunar/lunar_tileset.png")
const CORE_TILESET_TEX: Texture2D = preload("res://pastas/core/core_tileset.png")
const AQUATIC_TILESET_TEX: Texture2D = preload("res://pastas/aquatic/aquatic_tileset.png")
const XMAS_TILESET_TEX: Texture2D = preload("res://pastas/christmas/xmas_tileset.png")
const CAVERN_SKY_TEX: Texture2D = preload("res://pastas/underground/bg_cavern_far.png")
const LUNAR_SKY_TEX: Texture2D = preload("res://pastas/lunar/bg_lunar_sky.png")
const CORE_SKY_TEX: Texture2D = preload("res://pastas/core/bg_core_sky.png")
const AQUATIC_SKY_TEX: Texture2D = preload("res://pastas/aquatic/bg_aquatic_sky.png")
const COIN_SCENE: PackedScene = preload("res://Scenes/coin.tscn")
const JUMP_PAD_SCENE: PackedScene = preload("res://Scenes/jump_pad.tscn")
const GROUND_PATROLLER_SCENE: PackedScene = preload("res://Scenes/ground_patroller.tscn")
const FLYING_ENEMY_SCENE: PackedScene = preload("res://Scenes/flying_enemy.tscn")
const LUNAR_JUMPER_SCENE: PackedScene = preload("res://Scenes/lunar_jumper.tscn")
const LUNAR_DRONE_SCENE: PackedScene = preload("res://Scenes/lunar_drone.tscn")
const MAGMA_CRAWLER_SCENE: PackedScene = preload("res://Scenes/magma_crawler.tscn")
const EMBER_WISP_SCENE: PackedScene = preload("res://Scenes/ember_wisp.tscn")
const CORAL_CRAB_SCENE: PackedScene = preload("res://Scenes/coral_crab.tscn")
const ABYSSAL_JELLY_SCENE: PackedScene = preload("res://Scenes/abyssal_jelly.tscn")

static var requested_seed: int = 0
static var requested_biome: String = "cavern"

const SPAWN_POS: Vector2 = Vector2(64.0, 232.0)

@export var stage_seed: int = 0
@export var biome: String = "cavern"

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var bg_sprite: Sprite2D = $BG/LayerSky/Sprite2D
@onready var seed_label: Label = $ProcHUD/Root/Margin/TopBar/LeftPanel/LeftContent/SeedLabel
@onready var lives_label: Label = $ProcHUD/Root/Margin/TopBar/LeftPanel/LeftContent/LivesLabel
@onready var coins_label: Label = $ProcHUD/Root/Margin/TopBar/RightPanel/RightContent/CoinsLabel
@onready var time_label: Label = $ProcHUD/Root/Margin/TopBar/RightPanel/RightContent/TimeLabel

var active_seed: int = 0
var active_biome: String = "cavern"
var generated_modules: Array[String] = []
var generated_layout_signature: String = ""
var local_lives: int = 5
var local_elapsed: float = 0.0
var stage_completed: bool = false
var _goal_pos: Vector2 = Vector2(1600.0, 224.0)
var _overlay: CanvasLayer = null


static func configure_next_run(new_seed: int, new_biome: String = "cavern") -> void:
	requested_seed = new_seed
	requested_biome = new_biome if new_biome in ["cavern", "lunar", "core", "aquatic"] else "cavern"


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()
		if not pm.coins_changed.is_connected(_on_coins_changed):
			pm.coins_changed.connect(_on_coins_changed)

	active_biome = requested_biome if not requested_biome.is_empty() else biome
	if stage_seed > 0:
		active_seed = stage_seed
	elif requested_seed > 0:
		active_seed = requested_seed
	else:
		var tmp_rng := RandomNumberGenerator.new()
		tmp_rng.randomize()
		active_seed = tmp_rng.randi_range(100000, 999999)

	_apply_biome_visuals()
	_generate_deterministic_stage(active_seed, active_biome)

	if is_instance_valid(player):
		player.global_position = SPAWN_POS
		player.scale = Vector2(2.0, 2.0)
		player.water_mode = (active_biome == "aquatic")
		player.gravity_scale = 0.24 if active_biome == "aquatic" else (0.56 if active_biome == "lunar" else 1.0)
	_update_hud()


func _process(delta: float) -> void:
	if not stage_completed and not get_tree().paused:
		local_elapsed += delta
		_update_hud()
	if not stage_completed and is_instance_valid(player) and player.global_position.y > 416.0:
		handle_special_stage_death(player)


func handle_special_stage_death(body: Node) -> void:
	if stage_completed:
		return
	if is_instance_valid(body) and body.has_method("is_invulnerable") and body.is_invulnerable():
		return
	local_lives = maxi(1, local_lives - 1) if local_lives > 1 else 5
	_update_hud()
	if is_instance_valid(body) and body.has_method("respawn_at"):
		body.call_deferred("respawn_at", SPAWN_POS)


func _on_coins_changed(_new_val: int) -> void:
	_update_hud()


func _apply_biome_visuals() -> void:
	if bg_sprite:
		if active_biome == "lunar":
			bg_sprite.texture = LUNAR_SKY_TEX
			bg_sprite.modulate = Color.WHITE
		elif active_biome == "core":
			bg_sprite.texture = CORE_SKY_TEX
			bg_sprite.modulate = Color.WHITE
		elif active_biome == "aquatic":
			bg_sprite.texture = AQUATIC_SKY_TEX
			bg_sprite.modulate = Color.WHITE
		else:
			bg_sprite.texture = CAVERN_SKY_TEX
			bg_sprite.modulate = Color(0.86, 0.92, 1.0, 1.0)


func _generate_deterministic_stage(seed_val: int, biome_id: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	generated_modules.clear()

	var tm := TileMapLayer.new()
	tm.name = "ProceduralTerrain"
	tm.z_index = -2
	tm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	if biome_id == "lunar":
		atlas.texture = LUNAR_TILESET_TEX
	elif biome_id == "core":
		atlas.texture = CORE_TILESET_TEX
	elif biome_id == "aquatic":
		atlas.texture = AQUATIC_TILESET_TEX
	else:
		atlas.texture = XMAS_TILESET_TEX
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

	# Parede esquerda segura
	for y: int in range(2, 24):
		tm.set_cell(Vector2i(0, y), 0, Vector2i(1, 0))

	# Segmento inicial seguro (x = 1..14, y = 17)
	_fill_ground(tm, 1, 14, 17, 23)
	var cursor_x: int = 15
	var cur_y: int = 17
	var coin_count: int = 0
	var enemy_count: int = 0
	var sig_parts: Array[String] = ["seed=%d" % seed_val, "biome=%s" % biome_id]

	# 6 modulos com dificuldade progressiva e alcova secreta bonus alcancavel (saltos <= 3 tiles, degraus <= 3 tiles)
	var early_pool: Array[String] = ["coin_run", "bridge_arc", "safe_gap"]
	var late_pool: Array[String] = ["bridge_arc", "safe_gap", "twin_ledges", "enemy_arena", "jump_pad_climb", "secret_bonus"]
	for seg_idx: int in range(6):
		var pool: Array[String] = early_pool if seg_idx < 2 else late_pool
		var m_name: String = pool[rng.randi_range(0, pool.size() - 1)]
		generated_modules.append(m_name)
		var next_y := clampi(cur_y + rng.randi_range(-1, 1), 14, 18)
		sig_parts.append("%d:%s@%d,%d" % [seg_idx, m_name, cursor_x, next_y])

		match m_name:
			"secret_bonus":
				_fill_ground(tm, cursor_x, cursor_x + 15, next_y, 23)
				_fill_bridge(tm, cursor_x + 3, cursor_x + 12, next_y - 3)
				for ci: int in range(5):
					_spawn_coin(Vector2(float(cursor_x + 4 + ci * 2) * 16.0, float(next_y - 4) * 16.0), "proc_%d_%d" % [seed_val, coin_count])
					coin_count += 1
				cursor_x += 16
			"bridge_arc":
				_fill_ground(tm, cursor_x, cursor_x + 15, next_y, 23)
				_fill_bridge(tm, cursor_x + 4, cursor_x + 11, next_y - 3)
				for ci: int in range(3):
					_spawn_coin(Vector2(float(cursor_x + 5 + ci * 2) * 16.0, float(next_y - 4) * 16.0), "proc_%d_%d" % [seed_val, coin_count])
					coin_count += 1
				cursor_x += 16
			"safe_gap":
				# Fosso seguro de 3 tiles (48px - facilmente pulavel)
				var gap := rng.randi_range(2, 3)
				_fill_ground(tm, cursor_x + gap, cursor_x + gap + 12, next_y, 23)
				_spawn_coin(Vector2(float(cursor_x + 1) * 16.0 + 8.0, float(next_y - 3) * 16.0), "proc_%d_%d" % [seed_val, coin_count])
				coin_count += 1
				_spawn_biome_enemy(biome_id, Vector2(float(cursor_x + gap + 7) * 16.0, float(next_y - 1) * 16.0), false)
				enemy_count += 1
				cursor_x += gap + 13
			"twin_ledges":
				_fill_ground(tm, cursor_x, cursor_x + 15, 19, 23)
				_fill_bridge(tm, cursor_x + 2, cursor_x + 6, 16)
				_fill_bridge(tm, cursor_x + 9, cursor_x + 13, 14)
				_spawn_coin(Vector2(float(cursor_x + 4) * 16.0, 14.5 * 16.0), "proc_%d_%d" % [seed_val, coin_count])
				coin_count += 1
				_spawn_coin(Vector2(float(cursor_x + 11) * 16.0, 12.5 * 16.0), "proc_%d_%d" % [seed_val, coin_count])
				coin_count += 1
				_spawn_biome_enemy(biome_id, Vector2(float(cursor_x + 8) * 16.0, 10.5 * 16.0), true)
				enemy_count += 1
				next_y = 16
				cursor_x += 16
			"enemy_arena":
				_fill_ground(tm, cursor_x, cursor_x + 16, next_y, 23)
				_spawn_biome_enemy(biome_id, Vector2(float(cursor_x + 7) * 16.0, float(next_y - 1) * 16.0), false)
				enemy_count += 1
				_spawn_coin(Vector2(float(cursor_x + 12) * 16.0, float(next_y - 2) * 16.0), "proc_%d_%d" % [seed_val, coin_count])
				coin_count += 1
				cursor_x += 17
			"jump_pad_climb":
				_fill_ground(tm, cursor_x, cursor_x + 6, 18, 23)
				var jp := JUMP_PAD_SCENE.instantiate()
				jp.position = Vector2(float(cursor_x + 4) * 16.0, 18.0 * 16.0 - 8.0)
				jp.scale = Vector2(2.0, 2.0)
				add_child(jp)
				_fill_ground(tm, cursor_x + 7, cursor_x + 15, 14, 23)
				_spawn_coin(Vector2(float(cursor_x + 11) * 16.0, 12.0 * 16.0), "proc_%d_%d" % [seed_val, coin_count])
				coin_count += 1
				next_y = 14
				cursor_x += 16
			"coin_run":
				_fill_ground(tm, cursor_x, cursor_x + 14, next_y, 23)
				for ci: int in range(4):
					_spawn_coin(Vector2(float(cursor_x + 3 + ci * 2) * 16.0, float(next_y - 2) * 16.0), "proc_%d_%d" % [seed_val, coin_count])
					coin_count += 1
				cursor_x += 15
		cur_y = next_y

	# Segmento final seguro + Portal de chegada
	_fill_ground(tm, cursor_x, cursor_x + 14, 16, 23)
	for y: int in range(2, 24):
		tm.set_cell(Vector2i(cursor_x + 15, y), 0, Vector2i(1, 0))
	_goal_pos = Vector2(float(cursor_x + 9) * 16.0, 14.5 * 16.0)
	_spawn_finish_goal(_goal_pos)

	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.limit_left = 0
		cam.limit_top = -32
		cam.limit_right = (cursor_x + 16) * 16
		cam.limit_bottom = 352

	sig_parts.append("coins=%d" % coin_count)
	sig_parts.append("enemies=%d" % enemy_count)
	sig_parts.append("goal=%.0f" % _goal_pos.x)
	generated_layout_signature = "|".join(sig_parts)


func _fill_ground(tm: TileMapLayer, x0: int, x1: int, y_top: int, y_bot: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_top), 0, Vector2i(0, 0))
		for y: int in range(y_top + 1, y_bot + 1):
			tm.set_cell(Vector2i(x, y), 0, Vector2i(1, 0))


func _fill_bridge(tm: TileMapLayer, x0: int, x1: int, y_row: int) -> void:
	for x: int in range(x0, x1 + 1):
		tm.set_cell(Vector2i(x, y_row), 0, Vector2i(2, 0))


func _spawn_coin(pos: Vector2, cid: String) -> void:
	var c := COIN_SCENE.instantiate()
	c.position = pos
	c.coin_id = cid
	add_child(c)


func _spawn_biome_enemy(biome_id: String, pos: Vector2, flying: bool) -> void:
	var scene: PackedScene = null
	if biome_id == "lunar":
		scene = LUNAR_DRONE_SCENE if flying else LUNAR_JUMPER_SCENE
	elif biome_id == "core":
		scene = EMBER_WISP_SCENE if flying else MAGMA_CRAWLER_SCENE
	elif biome_id == "aquatic":
		scene = ABYSSAL_JELLY_SCENE if flying else CORAL_CRAB_SCENE
	else:
		scene = FLYING_ENEMY_SCENE if flying else GROUND_PATROLLER_SCENE
	var e := scene.instantiate()
	e.position = pos
	e.scale = Vector2(2.0, 2.0)
	add_child(e)


func _spawn_finish_goal(pos: Vector2) -> void:
	var area := Area2D.new()
	area.name = "ProceduralGoal"
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2

	var rect := ColorRect.new()
	rect.offset_left = -14
	rect.offset_top = -22
	rect.offset_right = 14
	rect.offset_bottom = 22
	rect.color = Color("#3ddc84")
	area.add_child(rect)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(32, 44)
	cs.shape = sh
	area.add_child(cs)
	area.body_entered.connect(_on_goal_entered)
	add_child(area)


func _on_goal_entered(body: Node2D) -> void:
	if stage_completed or not body.is_in_group("player"):
		return
	complete_procedural_stage()


func complete_procedural_stage() -> void:
	if stage_completed:
		return
	stage_completed = true
	if is_instance_valid(player) and player.has_method("set_input_locked"):
		player.set_input_locked(true)
	CombatVFX.play_boss_victory_sfx(self)
	_show_completion_overlay()


func _update_hud() -> void:
	var pm := GameProgress.current
	var cur_coins := pm.coins if pm else 0
	var bname := "CAVERNA"
	if active_biome == "lunar":
		bname = "LUNAR"
	elif active_biome == "core":
		bname = "NÚCLEO"
	elif active_biome == "aquatic":
		bname = "AQUÁTICO"
	if seed_label:
		seed_label.text = "ALEATÓRIA #%d - %s" % [active_seed, bname]
	if lives_label:
		lives_label.text = "VIDAS: %d" % local_lives
	if coins_label:
		coins_label.text = "MOEDAS: %d" % cur_coins
	if time_label:
		time_label.text = GameProgress.format_time_ms(int(local_elapsed * 1000.0))


func _show_completion_overlay() -> void:
	if is_instance_valid(_overlay):
		return
	var layer := CanvasLayer.new()
	layer.name = "ProceduralCompleteOverlay"
	layer.layer = 25
	add_child(layer)
	_overlay = layer

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.78)
	layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(390, 0)
	panel.theme = load("res://pastas/ui/underground_theme.tres")
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = "FASE PROCEDURAL CONCLUÍDA!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("#3ddc84"))
	box.add_child(title)

	var info := Label.new()
	info.text = "SEED #%d  |  BIOMA: %s  |  TEMPO: %s" % [
		active_seed,
		"SUPERFÍCIE LUNAR" if active_biome == "lunar" else "CAVERNA",
		GameProgress.format_time_ms(int(local_elapsed * 1000.0)),
	]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", Color("#7dd3fc"))
	box.add_child(info)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)

	var same_btn := Button.new()
	same_btn.text = "MESMA SEED"
	same_btn.pressed.connect(func() -> void:
		configure_next_run(active_seed, active_biome)
		get_tree().reload_current_scene()
	)
	row.add_child(same_btn)

	var new_btn := Button.new()
	new_btn.text = "NOVA SEED"
	new_btn.pressed.connect(func() -> void:
		configure_next_run(0, active_biome)
		get_tree().reload_current_scene()
	)
	row.add_child(new_btn)

	var next_biomes := {"cavern": "lunar", "lunar": "core", "core": "aquatic", "aquatic": "cavern"}
	var next_b: String = str(next_biomes.get(active_biome, "cavern"))
	var bio_btn := Button.new()
	bio_btn.text = "PRÓX. BIOMA"
	bio_btn.pressed.connect(func() -> void:
		configure_next_run(0, next_b)
		get_tree().reload_current_scene()
	)
	row.add_child(bio_btn)

	var back_btn := Button.new()
	back_btn.text = "MUNDOS"
	back_btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://Scenes/world_select.tscn")
	)
	row.add_child(back_btn)
	new_btn.grab_focus()
