class_name ExplorerNPC
extends Area2D

const NPCS_TEX: Texture2D = preload("res://pastas/exploration/npcs_sheet.png")

@export var npc_id: String = "npc_lumen"

var _sprite: Sprite2D = null
var _name_label: Label = null
var _prompt_label: Label = null
var _npc_idx: int = 0
var _npc_data: Dictionary = {}
var _player_inside: CharacterBody2D = null
var _active_dialog: DialogBox = null
var _time: float = 0.0


func _ready() -> void:
	add_to_group("explorer_npc")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false

	_npc_data = ExplorationCatalog.get_npc(npc_id)
	_npc_idx = int(_npc_data.get("npc_idx", 0))

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(30.0, 44.0)
	col.shape = shape
	col.position = Vector2(0.0, -20.0)
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.texture = NPCS_TEX
	_sprite.hframes = 4
	_sprite.vframes = 2
	_sprite.frame = clampi(_npc_idx, 0, 3)
	_sprite.flip_h = false
	_sprite.scale = Vector2(0.56, 0.56)
	_sprite.position = Vector2(0.0, -18.0)
	add_child(_sprite)

	_name_label = Label.new()
	_name_label.text = str(_npc_data.get("name", "EXPLORADOR"))
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-52.0, -48.0)
	_name_label.size = Vector2(104.0, 14.0)
	_name_label.add_theme_font_size_override("font_size", 7)
	_name_label.add_theme_color_override("font_color", Color("#fbbf24"))
	add_child(_name_label)

	_prompt_label = Label.new()
	_prompt_label.text = "[W/CIMA] CONVERSAR"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.position = Vector2(-50.0, -60.0)
	_prompt_label.size = Vector2(100.0, 14.0)
	_prompt_label.add_theme_font_size_override("font_size", 7)
	_prompt_label.add_theme_color_override("font_color", Color("#3ddc84"))
	_prompt_label.visible = false
	add_child(_prompt_label)
	set_meta("interact_label", "CONVERSAR")

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	if is_in_group("active_interactable"):
		remove_from_group("active_interactable")


func _process(delta: float) -> void:
	_time += delta
	if _sprite:
		var anim_row: int = 1 if (int(_time * 2.2) % 2 == 1) else 0
		_sprite.frame = anim_row * 4 + clampi(_npc_idx, 0, 3)
	if is_instance_valid(_player_inside) and not is_instance_valid(_active_dialog):
		if _prompt_label:
			_prompt_label.visible = true
			_prompt_label.position.y = -60.0 + sin(_time * 5.0) * 2.0
		if Input.is_action_just_pressed("interact") and not _player_inside.input_locked:
			start_conversation(_player_inside)
	elif _prompt_label:
		_prompt_label.visible = false
	queue_redraw()


func _draw() -> void:
	# Sombra de contato 2.5D sob o NPC
	draw_set_transform(Vector2(0.0, -1.0), 0.0, Vector2(1.0, 0.34))
	draw_circle(Vector2.ZERO, 13.0, Color(0.0, 0.0, 0.0, 0.38))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.is_in_group("player"):
		_player_inside = body as CharacterBody2D
		add_to_group("active_interactable")


func _on_body_exited(body: Node2D) -> void:
	if body == _player_inside:
		_player_inside = null
		if is_in_group("active_interactable"):
			remove_from_group("active_interactable")


func trigger_interaction(player: Node2D = null) -> bool:
	var target_p := player if (player is CharacterBody2D) else _player_inside
	if not is_instance_valid(target_p) or (target_p as CharacterBody2D).input_locked or is_instance_valid(_active_dialog):
		return false
	start_conversation(target_p as CharacterBody2D)
	return true


func start_conversation(player: CharacterBody2D = null) -> DialogBox:
	if is_instance_valid(_active_dialog):
		return _active_dialog
	var em := ExplorationManager.ensure(get_tree())
	var already_talked: bool = em != null and em.is_npc_talked(npc_id)
	var raw_lines: Variant = _npc_data.get("repeat_lines" if already_talked else "lines", ["OLA, EXPLORADOR!"])
	var lines: Array[String] = []
	if raw_lines is Array:
		for item: Variant in (raw_lines as Array):
			lines.append(str(item))
	if em != null:
		em.record_npc_talk(npc_id)

	var dlg := DialogBox.new()
	dlg.name = "ActiveDialogBox"
	get_tree().current_scene.add_child(dlg)
	dlg.open_dialog(
		str(_npc_data.get("name", "EXPLORADOR")),
		str(_npc_data.get("role", "GUIA")),
		_npc_idx,
		lines,
		player
	)
	_active_dialog = dlg
	dlg.dialog_finished.connect(func() -> void: _active_dialog = null)
	return dlg
