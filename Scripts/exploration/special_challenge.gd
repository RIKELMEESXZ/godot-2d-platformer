class_name SpecialChallengeRoom
extends Node2D

const LUNAR_TILESET_TEX: Texture2D = preload("res://pastas/lunar/lunar_tileset.png")
const CORE_TILESET_TEX: Texture2D = preload("res://pastas/core/core_tileset.png")
const AQUATIC_TILESET_TEX: Texture2D = preload("res://pastas/aquatic/aquatic_tileset.png")
const CAVERN_SKY_TEX: Texture2D = preload("res://pastas/underground/bg_cavern_far.png")
const LUNAR_SKY_TEX: Texture2D = preload("res://pastas/lunar/bg_lunar_sky.png")
const CORE_SKY_TEX: Texture2D = preload("res://pastas/core/bg_core_sky.png")
const AQUATIC_SKY_TEX: Texture2D = preload("res://pastas/aquatic/bg_aquatic_sky.png")
const LUNAR_JUMPER_SCENE: PackedScene = preload("res://Scenes/lunar_jumper.tscn")
const LUNAR_DRONE_SCENE: PackedScene = preload("res://Scenes/lunar_drone.tscn")
const JUMP_PAD_SCENE: PackedScene = preload("res://Scenes/jump_pad.tscn")
const UI_THEME: Theme = preload("res://pastas/ui/underground_theme.tres")

static var requested_challenge_id: String = "challenge_cavern_precision"
static var requested_return_scene: String = "res://Scenes/exploration_journal.tscn"

const SPAWN_POS: Vector2 = Vector2(56.0, 232.0)

@onready var player: CharacterBody2D = $CharacterBody2D
@onready var bg_sprite: Sprite2D = $BG/LayerSky/Sprite2D
@onready var title_label: Label = $ChallengeHUD/Root/Margin/TopBar/LeftPanel/LeftContent/TitleLabel
@onready var obj_label: Label = $ChallengeHUD/Root/Margin/TopBar/LeftPanel/LeftContent/ObjectiveLabel
@onready var timer_label: Label = $ChallengeHUD/Root/Margin/TopBar/RightPanel/RightContent/TimerLabel

var is_special_stage: bool = true
var active_challenge_id: String = "challenge_cavern_precision"
var active_data: Dictionary = {}
var return_scene: String = "res://Scenes/exploration_journal.tscn"

var time_remaining: float = 40.0
var progress_count: int = 0
var target_count: int = 6
var finished: bool = false
var victory: bool = false

var _tracked_enemies: Array[Node] = []
var _goal_area: Area2D = null
var _barrier: SpiritBarrier = null
var _overlay: CanvasLayer = null


static func configure_challenge(challenge_id: String, return_path: String = "res://Scenes/exploration_journal.tscn") -> void:
	if not ExplorationCatalog.get_challenge(challenge_id).is_empty():
		requested_challenge_id = challenge_id
	if not return_path.is_empty():
		requested_return_scene = return_path


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()

	active_challenge_id = requested_challenge_id
	return_scene = requested_return_scene
	active_data = ExplorationCatalog.get_challenge(active_challenge_id)
	if active_data.is_empty():
		active_challenge_id = "challenge_cavern_precision"
		active_data = ExplorationCatalog.get_challenge(active_challenge_id)

	target_count = int(active_data.get("target_count", 6))
	time_remaining = float(active_data.get("time_limit", 40.0))
	progress_count = 0
	finished = false
	victory = false

	var biome: String = str(active_data.get("biome", "cavern"))
	_apply_biome_bg(biome)
	_build_room_geometry(biome, str(active_data.get("mode", "collect")))

	if is_instance_valid(player):
		player.global_position = SPAWN_POS
		player.scale = Vector2(2.0, 2.0)
		player.water_mode = (biome == "aquatic")
		player.gravity_scale = 0.24 if biome == "aquatic" else (0.56 if biome == "lunar" else 1.0)
	_update_hud()


func _process(delta: float) -> void:
	if finished or get_tree().paused:
		return

	time_remaining = maxf(0.0, time_remaining - delta)

	# Checar inimigos derrotados no modo combate
	if str(active_data.get("mode", "")) == "combat":
		var dead_count: int = 0
		for e: Node in _tracked_enemies:
			if not is_instance_valid(e) or e.is_queued_for_deletion():
				dead_count += 1
		if dead_count != progress_count:
			progress_count = mini(target_count, dead_count)
			if progress_count >= target_count:
				_finish_challenge(true)
				return

	# Queda fora dos limites retorna ao inicio do desafio sem perder vidas da campanha
	if is_instance_valid(player) and player.global_position.y > 410.0:
		player.global_position = SPAWN_POS
		player.velocity = Vector2.ZERO

	_update_hud()
	if time_remaining <= 0.0:
		_finish_challenge(false)


func handle_special_stage_death(body: Node) -> void:
	if finished:
		return
	if is_instance_valid(body) and body.has_method("respawn_at"):
		body.call_deferred("respawn_at", SPAWN_POS)


func _apply_biome_bg(biome: String) -> void:
	if bg_sprite == null:
		return
	match biome:
		"lunar":
			bg_sprite.texture = LUNAR_SKY_TEX
		"core":
			bg_sprite.texture = CORE_SKY_TEX
		"aquatic":
			bg_sprite.texture = AQUATIC_SKY_TEX
		_:
			bg_sprite.texture = CAVERN_SKY_TEX


func _build_room_geometry(biome: String, mode: String) -> void:
	var tm := TileMapLayer.new()
	tm.name = "ChallengeTiles"
	tm.scale = Vector2(2.0, 2.0)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = _tileset_for_biome(biome)
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)
	for tx: int in range(2):
		atlas.create_tile(Vector2i(tx, 0))
		var td := atlas.get_tile_data(Vector2i(tx, 0), 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, PackedVector2Array([
			Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
		]))
	tm.tile_set = ts
	add_child(tm)

	# Paredes laterais de seguranca
	for wy: int in range(0, 10):
		tm.set_cell(Vector2i(0, wy), 0, Vector2i(0, 0))
		tm.set_cell(Vector2i(39, wy), 0, Vector2i(0, 0))

	# Base solida inicial e final
	for gx: int in range(1, 6):
		tm.set_cell(Vector2i(gx, 9), 0, Vector2i(0, 0))
	for gx: int in range(34, 39):
		tm.set_cell(Vector2i(gx, 9), 0, Vector2i(0, 0))

	if mode == "collect":
		# Plataformas suspensas com 6 orbes de precisao
		var plats: Array[Array] = [
			[7, 10, 8], [12, 15, 7], [17, 20, 6], [22, 25, 7], [27, 30, 6], [31, 33, 8]
		]
		var idx: int = 0
		for p: Array in plats:
			for px: int in range(int(p[0]), int(p[1]) + 1):
				tm.set_cell(Vector2i(px, int(p[2])), 0, Vector2i(1, 0))
			var mid_x: float = (float(int(p[0]) + int(p[1])) * 0.5 + 0.5) * 32.0
			var oy: float = float(int(p[2])) * 32.0 - 24.0
			_spawn_challenge_orb(Vector2(mid_x, oy), idx, Color("#38bdf8"))
			idx += 1
		var jp := JUMP_PAD_SCENE.instantiate()
		jp.position = Vector2(168.0, 280.0)
		add_child(jp)

	elif mode == "combat":
		# Arena ampla de baixa gravidade com 4 inimigos lunares
		for gx: int in range(6, 34):
			tm.set_cell(Vector2i(gx, 9), 0, Vector2i(0, 0))
		for px: int in range(10, 16):
			tm.set_cell(Vector2i(px, 6), 0, Vector2i(1, 0))
		for px: int in range(22, 28):
			tm.set_cell(Vector2i(px, 6), 0, Vector2i(1, 0))
		var spots: Array[Vector2] = [
			Vector2(340.0, 260.0),
			Vector2(540.0, 260.0),
			Vector2(420.0, 152.0),
			Vector2(760.0, 152.0),
		]
		for i: int in range(spots.size()):
			var scene_e: PackedScene = LUNAR_JUMPER_SCENE if i % 2 == 0 else LUNAR_DRONE_SCENE
			var en := scene_e.instantiate()
			en.name = "ChallengeEnemy_%d" % (i + 1)
			en.position = spots[i]
			add_child(en)
			_tracked_enemies.append(en)

	elif mode == "time_trial":
		# Corrida magmática com saltos rapidos e portal final
		var segs: Array[Array] = [
			[6, 10, 9], [12, 16, 8], [18, 22, 7], [24, 28, 8], [30, 33, 9]
		]
		for s: Array in segs:
			for px: int in range(int(s[0]), int(s[1]) + 1):
				tm.set_cell(Vector2i(px, int(s[2])), 0, Vector2i(0, 0))
		var jp := JUMP_PAD_SCENE.instantiate()
		jp.position = Vector2(320.0, 280.0)
		add_child(jp)
		_spawn_goal_portal(Vector2(1140.0, 264.0), Color("#f97316"))

	elif mode == "kyra_dive":
		# Camara subaquatica com barreira espiritual da Kyra + 5 perolas submersas
		for gx: int in range(6, 34):
			tm.set_cell(Vector2i(gx, 9), 0, Vector2i(0, 0))
		for gy: int in range(1, 7):
			tm.set_cell(Vector2i(14, gy), 0, Vector2i(1, 0))
		_barrier = SpiritBarrier.new()
		_barrier.name = "ChallengeSpiritBarrier"
		_barrier.barrier_id = ""
		_barrier.position = Vector2(464.0, 288.0)
		add_child(_barrier)
		var pearls: Array[Vector2] = [
			Vector2(240.0, 180.0),
			Vector2(360.0, 140.0),
			Vector2(600.0, 190.0),
			Vector2(780.0, 140.0),
			Vector2(980.0, 200.0),
		]
		for i: int in range(pearls.size()):
			_spawn_challenge_orb(pearls[i], i, Color("#06b6d4"))


func _tileset_for_biome(biome: String) -> Texture2D:
	match biome:
		"lunar":
			return LUNAR_TILESET_TEX
		"core":
			return CORE_TILESET_TEX
		"aquatic":
			return AQUATIC_TILESET_TEX
		_:
			return LUNAR_TILESET_TEX


func _spawn_challenge_orb(pos: Vector2, idx: int, col_accent: Color) -> void:
	var orb := Area2D.new()
	orb.name = "ChallengeOrb_%d" % (idx + 1)
	orb.add_to_group("challenge_orb")
	orb.position = pos
	orb.collision_layer = 0
	orb.collision_mask = 2
	var col := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 12.0
	col.shape = sh
	orb.add_child(col)

	var dot := ColorRect.new()
	dot.size = Vector2(14.0, 14.0)
	dot.position = Vector2(-7.0, -7.0)
	dot.color = col_accent
	orb.add_child(dot)

	var core := ColorRect.new()
	core.size = Vector2(6.0, 6.0)
	core.position = Vector2(-3.0, -3.0)
	core.color = Color("#fef08a")
	orb.add_child(core)

	orb.body_entered.connect(func(body: Node2D) -> void:
		if finished or body == null or not body.is_in_group("player"):
			return
		collect_orb(orb)
	)
	add_child(orb)


func collect_orb(orb: Node) -> void:
	if finished or orb == null or not is_instance_valid(orb) or orb.is_queued_for_deletion():
		return
	var pos := (orb as Node2D).global_position if orb is Node2D else SPAWN_POS
	CombatVFX.spawn_portal_burst(self, pos, Color("#fbbf24"))
	orb.queue_free()
	progress_count += 1
	_update_hud()
	if progress_count >= target_count:
		_finish_challenge(true)


func _spawn_goal_portal(pos: Vector2, accent: Color) -> void:
	_goal_area = Area2D.new()
	_goal_area.name = "ChallengeGoalPortal"
	_goal_area.position = pos
	_goal_area.collision_layer = 0
	_goal_area.collision_mask = 2
	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(36.0, 48.0)
	col.shape = sh
	_goal_area.add_child(col)

	var glow := ColorRect.new()
	glow.size = Vector2(28.0, 44.0)
	glow.position = Vector2(-14.0, -22.0)
	glow.color = Color(accent.r, accent.g, accent.b, 0.85)
	_goal_area.add_child(glow)

	var lbl := Label.new()
	lbl.text = "CHEGADA"
	lbl.position = Vector2(-28.0, -38.0)
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", Color("#fef08a"))
	_goal_area.add_child(lbl)

	_goal_area.body_entered.connect(func(body: Node2D) -> void:
		if finished or body == null or not body.is_in_group("player"):
			return
		progress_count = target_count
		_finish_challenge(true)
	)
	add_child(_goal_area)


func force_complete_for_test() -> void:
	progress_count = target_count
	_finish_challenge(true)


func _finish_challenge(did_win: bool) -> void:
	if finished:
		return
	finished = true
	victory = did_win
	if is_instance_valid(player) and player.has_method("set_input_locked"):
		player.set_input_locked(true)
	var reward_info: Dictionary = {}
	if did_win:
		var em := ExplorationManager.ensure(get_tree())
		if em != null:
			reward_info = em.complete_challenge(active_challenge_id)
	_show_result_overlay(did_win, reward_info)


func _update_hud() -> void:
	if title_label:
		title_label.text = str(active_data.get("name", "DESAFIO ESPECIAL"))
	if obj_label:
		obj_label.text = "META: %d/%d" % [progress_count, target_count]
	if timer_label:
		timer_label.text = "TEMPO: %.1fS" % time_remaining
		timer_label.add_theme_color_override("font_color", Color("#fb7185") if time_remaining <= 10.0 else Color("#fef08a"))


func _show_result_overlay(did_win: bool, reward_info: Dictionary) -> void:
	if is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = CanvasLayer.new()
	_overlay.name = "ChallengeResultOverlay"
	_overlay.layer = 34
	add_child(_overlay)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UI_THEME
	_overlay.add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.09, 0.72)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320.0, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.16, 0.96)
	style.border_color = Color("#3ddc84") if did_win else Color("#fb7185")
	style.set_border_width_all(2)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var head := Label.new()
	head.text = "DESAFIO CONCLUÍDO!" if did_win else "TEMPO ESGOTADO!"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_color_override("font_color", Color("#3ddc84") if did_win else Color("#fb7185"))
	vbox.add_child(head)

	var desc := Label.new()
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if did_win:
		if bool(reward_info.get("first_time", false)):
			var extra_txt := " + 1 VIDA EXTRA!" if bool(reward_info.get("extra_life", false)) else ""
			desc.text = "RECOMPENSA: +%d MOEDAS E +%.0f ENERGIA DA KYRA%s" % [
				int(reward_info.get("coins", 0)),
				float(reward_info.get("energy", 0.0)),
				extra_txt,
			]
		else:
			desc.text = "DESAFIO JÁ CONCLUÍDO ANTERIORMENTE. EXCELENTE TREINO!"
	else:
		desc.text = "TENTE NOVAMENTE PARA CONQUISTAR AS RECOMPENSAS DO PORTAL."
	vbox.add_child(desc)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	var retry_btn := Button.new()
	retry_btn.text = "REPETIR"
	retry_btn.pressed.connect(func() -> void: get_tree().reload_current_scene())
	row.add_child(retry_btn)

	var back_btn := Button.new()
	back_btn.text = "VOLTAR"
	back_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(return_scene))
	row.add_child(back_btn)
	back_btn.grab_focus()
