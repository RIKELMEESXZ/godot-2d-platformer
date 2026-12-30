class_name ChallengePortal
extends Area2D

@export var challenge_id: String = "challenge_cavern_precision"
@export var return_scene_path: String = "res://Scenes/Main.tscn"

var _prompt_label: Label = null
var _title_label: Label = null
var _player_inside: CharacterBody2D = null
var _entering: bool = false
var _time: float = 0.0
var _accent: Color = Color("#fbbf24")


func _ready() -> void:
	add_to_group("challenge_portal")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	set_meta("interact_label", "DESAFIO")

	var ch: Dictionary = ExplorationCatalog.get_challenge(challenge_id)
	var wid: String = str(ch.get("world_id", "world_1"))
	_accent = ExplorationCatalog.WORLD_ACCENTS.get(wid, Color("#fbbf24"))

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(40.0, 46.0)
	col.shape = shape
	col.position = Vector2(0.0, -20.0)
	add_child(col)

	_title_label = Label.new()
	var em := ExplorationManager.ensure(get_tree())
	var done: bool = em != null and em.is_challenge_completed(challenge_id)
	_title_label.text = "DESAFIO [OK]" if done else "PORTAL DESAFIO"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.position = Vector2(-46.0, -48.0)
	_title_label.size = Vector2(92.0, 14.0)
	_title_label.add_theme_font_size_override("font_size", 7)
	_title_label.add_theme_color_override("font_color", Color("#3ddc84") if done else _accent)
	add_child(_title_label)

	_prompt_label = Label.new()
	_prompt_label.text = "[W/CIMA] ENTRAR"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.position = Vector2(-46.0, -60.0)
	_prompt_label.size = Vector2(92.0, 14.0)
	_prompt_label.add_theme_font_size_override("font_size", 7)
	_prompt_label.add_theme_color_override("font_color", Color("#fbbf24"))
	_prompt_label.visible = false
	add_child(_prompt_label)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	if is_in_group("active_interactable"):
		remove_from_group("active_interactable")


func _process(delta: float) -> void:
	_time += delta
	if not _entering and is_instance_valid(_player_inside):
		if _prompt_label:
			_prompt_label.visible = true
			_prompt_label.position.y = -60.0 + sin(_time * 5.0) * 2.0
		if (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_up")) and not _player_inside.input_locked:
			trigger_interaction(_player_inside)
	elif _prompt_label:
		_prompt_label.visible = false
	queue_redraw()


func _draw() -> void:
	var c := Vector2(0.0, -18.0)
	var pulse := 1.0 + sin(_time * 4.2) * 0.12
	draw_circle(c, 15.0 * pulse, Color(_accent.r, _accent.g, _accent.b, 0.24))
	draw_arc(c, 12.0 * pulse, 0.0, TAU, 20, Color(_accent.r, _accent.g, _accent.b, 0.90), 2.0)
	draw_arc(c, 7.0, _time * 3.0, _time * 3.0 + PI * 1.4, 14, Color(1.0, 0.95, 0.65, 0.85), 1.5)


func _on_body_entered(body: Node2D) -> void:
	if body is CharacterBody2D and body.is_in_group("player"):
		_player_inside = body as CharacterBody2D
		if not _entering:
			add_to_group("active_interactable")


func _on_body_exited(body: Node2D) -> void:
	if body == _player_inside:
		_player_inside = null
		if is_in_group("active_interactable"):
			remove_from_group("active_interactable")


func trigger_interaction(player: Node2D = null) -> bool:
	var target_p := player if is_instance_valid(player) else _player_inside
	if _entering or (target_p is CharacterBody2D and (target_p as CharacterBody2D).input_locked):
		return false
	enter_challenge()
	return true


func enter_challenge() -> void:
	if _entering:
		return
	_entering = true
	if is_in_group("active_interactable"):
		remove_from_group("active_interactable")
	var em := ExplorationManager.ensure(get_tree())
	if em != null:
		var safe_pos := _player_inside.global_position if is_instance_valid(_player_inside) else global_position
		em.set_challenge_return_anchor(return_scene_path, safe_pos)
	CombatVFX.play_portal_sfx(self)
	SpecialChallengeRoom.configure_challenge(challenge_id, return_scene_path)
	get_tree().change_scene_to_file("res://Scenes/special_challenge.tscn")
