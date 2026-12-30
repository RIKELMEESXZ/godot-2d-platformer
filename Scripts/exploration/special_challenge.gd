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

const SPAWN_POS: Vector2 = Vector2(104.0, 260.0)
const START_RETURN_PORTAL_POS: Vector2 = Vector2(54.0, 272.0)
const END_RETURN_PORTAL_POS: Vector2 = Vector2(1140.0, 272.0)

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
var _returning: bool = false

var _tracked_enemies: Array[Node] = []
var _start_return_portal: _ChallengeReturnPortal = null
var _end_return_portal: _ChallengeReturnPortal = null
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
	_returning = false

	var biome: String = str(active_data.get("biome", "cavern"))
	_apply_biome_bg(biome)
	_build_room_geometry(biome, str(active_data.get("mode", "collect")))
	_spawn_start_and_end_return_portals(biome, str(active_data.get("mode", "collect")))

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

	# Base solida inicial (abriga o portal de retorno inicial + spawn) e base solida final (abriga o portal de retorno final)
	for gx: int in range(1, 6):
		tm.set_cell(Vector2i(gx, 9), 0, Vector2i(0, 0))
	for gx: int in range(34, 39):
		tm.set_cell(Vector2i(gx, 9), 0, Vector2i(0, 0))

	if mode == "collect":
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
		var segs: Array[Array] = [
			[6, 10, 9], [12, 16, 8], [18, 22, 7], [24, 28, 8], [30, 33, 9]
		]
		for s: Array in segs:
			for px: int in range(int(s[0]), int(s[1]) + 1):
				tm.set_cell(Vector2i(px, int(s[2])), 0, Vector2i(0, 0))
		var jp := JUMP_PAD_SCENE.instantiate()
		jp.position = Vector2(320.0, 280.0)
		add_child(jp)

	elif mode == "aquatic_dive":
		# Desafio 4 - Mergulho Abissal (100% jogavel solo com fisica subaquatica, sem barreiras ou Kyra)
		for gx: int in range(6, 34):
			tm.set_cell(Vector2i(gx, 9), 0, Vector2i(0, 0))
		for px: int in range(11, 16):
			tm.set_cell(Vector2i(px, 6), 0, Vector2i(1, 0))
		for px: int in range(22, 27):
			tm.set_cell(Vector2i(px, 5), 0, Vector2i(1, 0))
		var pearls: Array[Vector2] = [
			Vector2(240.0, 180.0),
			Vector2(420.0, 140.0),
			Vector2(620.0, 190.0),
			Vector2(800.0, 130.0),
			Vector2(980.0, 200.0),
		]
		for i: int in range(pearls.size()):
			_spawn_challenge_orb(pearls[i], i, Color("#06b6d4"))


func _spawn_start_and_end_return_portals(biome: String, mode: String) -> void:
	var is_menu_return := return_scene.contains("stage_select") or return_scene.contains("exploration_journal") or return_scene.contains("MainMenu")
	var ret_prompt := "[W/CIMA] VOLTAR AO MENU" if is_menu_return else "[W/CIMA] VOLTAR À FASE"

	# 1. Portal Inicial de Retorno: sempre ativo ao lado do inicio, permite desistir imediatamente sem perder progresso
	_start_return_portal = _ChallengeReturnPortal.new()
	_start_return_portal.name = "ChallengeStartReturnPortal"
	_start_return_portal.position = START_RETURN_PORTAL_POS
	_start_return_portal.is_end_portal = false
	_start_return_portal.title_text = "SAIR / VOLTAR"
	_start_return_portal.prompt_text = ret_prompt
	_start_return_portal.accent_color = Color("#38bdf8")
	_start_return_portal.portal_activated.connect(exit_via_start_portal)
	add_child(_start_return_portal)

	# 2. Portal Final de Retorno: sempre presente no final do desafio (registra vitoria em time_trial ou retorna apos concluir)
	var end_accent := Color("#f97316") if biome == "core" else Color("#3ddc84")
	_end_return_portal = _ChallengeReturnPortal.new()
	_end_return_portal.name = "ChallengeEndReturnPortal"
	_end_return_portal.position = END_RETURN_PORTAL_POS
	_end_return_portal.is_end_portal = true
	_end_return_portal.completes_on_touch = (mode == "time_trial")
	_end_return_portal.title_text = "CHEGADA / RETORNAR" if mode == "time_trial" else "PORTAL FINAL"
	_end_return_portal.prompt_text = "[W/CIMA] CONCLUIR E SAIR" if mode == "time_trial" else ret_prompt
	_end_return_portal.accent_color = end_accent
	_end_return_portal.touched_goal.connect(func() -> void:
		if not finished and mode == "time_trial":
			progress_count = target_count
			_finish_challenge(true)
	)
	_end_return_portal.portal_activated.connect(exit_via_end_portal)
	add_child(_end_return_portal)


func exit_via_start_portal() -> void:
	# Desistir a qualquer momento sem conceder recompensa de vitoria e preservando todo progresso da campanha
	_return_to_origin()


func exit_via_end_portal() -> void:
	# Se em time_trial e ainda nao concluiu, registra conclusao 1 unica vez antes de sair
	if not finished and str(active_data.get("mode", "")) == "time_trial":
		progress_count = target_count
		_finish_challenge(true)
		return
	_return_to_origin()


func _return_to_origin() -> void:
	if _returning:
		return
	_returning = true
	CombatVFX.play_portal_sfx(self)
	var dest: String = return_scene if not return_scene.is_empty() else "res://Scenes/Main.tscn"
	get_tree().change_scene_to_file(dest)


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


func force_complete_for_test() -> void:
	progress_count = target_count
	_finish_challenge(true)


func _finish_challenge(did_win: bool) -> void:
	if finished:
		return
	finished = true
	victory = did_win
	var reward_info: Dictionary = {}
	if did_win:
		var em := ExplorationManager.ensure(get_tree())
		if em != null:
			reward_info = em.complete_challenge(active_challenge_id)
		if is_instance_valid(_end_return_portal):
			_end_return_portal.mark_victory_ready()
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
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI_THEME
	_overlay.add_child(root)

	# Em derrota (tempo esgotado), exibe overlay central; em vitoria, exibe painel superior nao-bloqueante para permitir sair pelo Portal Final ou botao VOLTAR
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(320.0, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.08, 0.16, 0.94)
	style.border_color = Color("#3ddc84") if did_win else Color("#fb7185")
	style.set_border_width_all(2)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)

	if did_win:
		var top_box := CenterContainer.new()
		top_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
		top_box.offset_top = 34.0
		top_box.offset_bottom = 148.0
		top_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(top_box)
		top_box.add_child(panel)
	else:
		if is_instance_valid(player) and player.has_method("set_input_locked"):
			player.set_input_locked(true)
		var dim := ColorRect.new()
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.color = Color(0.02, 0.04, 0.09, 0.72)
		root.add_child(dim)
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		root.add_child(center)
		center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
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
			desc.text = "RECOMPENSA: +%d MOEDAS.%s USE O PORTAL FINAL OU VOLTAR." % [
				int(reward_info.get("coins", 0)),
				extra_txt,
			]
		else:
			desc.text = "DESAFIO JÁ CONCLUÍDO. USE O PORTAL DE RETORNO OU VOLTAR."
		if ExplorationManager.current != null:
			ExplorationManager.current.clear_toast()
	else:
		desc.text = "TENTE NOVAMENTE OU RETORNE À FASE DE ORIGEM."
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
	back_btn.pressed.connect(_return_to_origin)
	row.add_child(back_btn)
	if not did_win:
		back_btn.grab_focus()


class _ChallengeReturnPortal extends Area2D:
	signal portal_activated
	signal touched_goal

	var is_end_portal: bool = false
	var completes_on_touch: bool = false
	var title_text: String = "SAIR / VOLTAR"
	var prompt_text: String = "[W/CIMA] VOLTAR"
	var accent_color: Color = Color("#38bdf8")

	var _title_lbl: Label = null
	var _prompt_lbl: Label = null
	var _player_inside: CharacterBody2D = null
	var _triggered: bool = false
	var _time: float = 0.0

	func _ready() -> void:
		add_to_group("challenge_return_portal")
		collision_layer = 0
		collision_mask = 2
		monitoring = true
		monitorable = false
		set_meta("interact_label", "VOLTAR")

		var col := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(40.0, 48.0)
		col.shape = sh
		col.position = Vector2(0.0, -20.0)
		add_child(col)

		_title_lbl = Label.new()
		_title_lbl.text = title_text
		_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_title_lbl.position = Vector2(-58.0, -48.0)
		_title_lbl.size = Vector2(116.0, 14.0)
		_title_lbl.add_theme_font_size_override("font_size", 7)
		_title_lbl.add_theme_color_override("font_color", accent_color)
		add_child(_title_lbl)

		_prompt_lbl = Label.new()
		_prompt_lbl.text = prompt_text
		_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt_lbl.position = Vector2(-60.0, -60.0)
		_prompt_lbl.size = Vector2(120.0, 14.0)
		_prompt_lbl.add_theme_font_size_override("font_size", 7)
		_prompt_lbl.add_theme_color_override("font_color", Color("#fef08a"))
		_prompt_lbl.visible = false
		add_child(_prompt_lbl)

		body_entered.connect(_on_body_entered)
		body_exited.connect(_on_body_exited)

	func _exit_tree() -> void:
		if is_in_group("active_interactable"):
			remove_from_group("active_interactable")

	func mark_victory_ready() -> void:
		accent_color = Color("#3ddc84")
		if _title_lbl:
			_title_lbl.text = "CONCLUÍDO! SAIR"
			_title_lbl.add_theme_color_override("font_color", accent_color)
		if _prompt_lbl:
			_prompt_lbl.text = "[W/CIMA] VOLTAR À FASE"

	func _process(delta: float) -> void:
		_time += delta
		if not _triggered and is_instance_valid(_player_inside):
			if _prompt_lbl:
				_prompt_lbl.visible = true
				_prompt_lbl.position.y = -60.0 + sin(_time * 5.0) * 2.0
			if (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_up")) and not _player_inside.input_locked:
				trigger_interaction(_player_inside)
		elif _prompt_lbl:
			_prompt_lbl.visible = false
		queue_redraw()

	func _draw() -> void:
		var c := Vector2(0.0, -18.0)
		var pulse := 1.0 + sin(_time * 4.0) * 0.10
		draw_circle(c, 15.0 * pulse, Color(accent_color.r, accent_color.g, accent_color.b, 0.25))
		draw_arc(c, 12.5 * pulse, 0.0, TAU, 22, Color(accent_color.r, accent_color.g, accent_color.b, 0.92), 2.2)
		draw_arc(c, 7.5, -_time * 3.0, -_time * 3.0 + PI * 1.4, 14, Color(0.95, 0.98, 1.0, 0.88), 1.6)

	func _on_body_entered(body: Node2D) -> void:
		if body is CharacterBody2D and body.is_in_group("player"):
			_player_inside = body as CharacterBody2D
			add_to_group("active_interactable")
			if completes_on_touch:
				touched_goal.emit()

	func _on_body_exited(body: Node2D) -> void:
		if body == _player_inside:
			_player_inside = null
			if is_in_group("active_interactable"):
				remove_from_group("active_interactable")

	func trigger_interaction(player_node: Node2D = null) -> bool:
		var target_p := player_node if is_instance_valid(player_node) else _player_inside
		if _triggered or (target_p is CharacterBody2D and (target_p as CharacterBody2D).input_locked):
			return false
		_triggered = true
		if is_in_group("active_interactable"):
			remove_from_group("active_interactable")
		portal_activated.emit()
		return true
