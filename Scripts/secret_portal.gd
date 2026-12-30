extends Area2D

signal portal_entered(portal_id: String, target_scene: String)

@export var portal_id: String = "secret_portal_1"
@export var target_scene: String = "res://Scenes/world2_stage1.tscn"
@export var target_world_id: String = "world_2"
@export var prompt_text: String = "[W/CIMA] PORTAL SECRETO"
@export var portal_color: Color = Color("#c084fc")

@onready var outer_ring: ColorRect = $OuterRing
@onready var inner_core: ColorRect = $InnerCore
@onready var prompt_label: Label = $PromptLabel

var _player_inside: CharacterBody2D = null
var _activating: bool = false
var _time: float = 0.0


func _ready() -> void:
	add_to_group("secret_portal")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	set_meta("interact_label", "VOLTAR" if prompt_text.to_upper().contains("VOLTAR") else "PORTAL")
	if prompt_label:
		prompt_label.text = prompt_text.replace("[W]", "[W/CIMA]").replace("↑", "CIMA")
		prompt_label.visible = false
	if outer_ring:
		outer_ring.color = Color(portal_color.r, portal_color.g, portal_color.b, 0.72)
	if inner_core:
		inner_core.color = Color(0.88, 0.96, 1.0, 0.92)


func _exit_tree() -> void:
	if is_in_group("active_interactable"):
		remove_from_group("active_interactable")


func _process(delta: float) -> void:
	_time += delta
	if outer_ring:
		outer_ring.rotation = _time * 1.8
		var sc := 1.0 + sin(_time * 4.0) * 0.08
		outer_ring.scale = Vector2(sc, sc)
	if inner_core:
		inner_core.rotation = -_time * 2.6

	if _activating or not is_instance_valid(_player_inside):
		return
	if _player_inside.input_locked:
		return
	if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_up"):
		trigger_interaction(_player_inside)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body is CharacterBody2D:
		_player_inside = body as CharacterBody2D
		if not _activating:
			add_to_group("active_interactable")
		if prompt_label:
			prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body == _player_inside:
		_player_inside = null
		if is_in_group("active_interactable"):
			remove_from_group("active_interactable")
		if prompt_label:
			prompt_label.visible = false


func trigger_interaction(player: Node2D = null) -> bool:
	var target_p: Node2D = player if is_instance_valid(player) else _player_inside
	if _activating or target_scene.is_empty() or not is_instance_valid(target_p):
		return false
	if target_p is CharacterBody2D and (target_p as CharacterBody2D).input_locked:
		return false
	activate_portal(target_p)
	return true


func activate_portal(player: Node2D) -> bool:
	if _activating or target_scene.is_empty():
		return false
	_activating = true
	if is_in_group("active_interactable"):
		remove_from_group("active_interactable")
	if prompt_label:
		prompt_label.visible = false

	# Preservar moedas, cristais e conquistas; NAO alterar ranking nem desbloquear fases oficiais da campanha
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if not target_world_id.is_empty():
			pm.unlock_world(target_world_id)
		pm.award_world_badge("secret_traveler")

	if is_instance_valid(player) and player.has_method("set_input_locked"):
		player.set_input_locked(true)

	CombatVFX.play_portal_sfx(self)
	CombatVFX.spawn_portal_burst(self, global_position, portal_color)
	portal_entered.emit(portal_id, target_scene)

	# Pequena animacao do protagonista sendo sugado pelo portal
	if is_instance_valid(player):
		var tw := create_tween().set_parallel(true)
		tw.tween_property(player, "global_position", global_position, 0.32)
		tw.tween_property(player, "scale", Vector2(0.15, 0.15), 0.32)
		tw.tween_property(player, "rotation", TAU * 0.75, 0.32)
		await tw.finished

	if not is_inside_tree():
		return true

	var st := PortalTransition.ensure(get_tree())
	if st != null:
		st.begin_stage_transition("", target_scene, player, global_position)
	else:
		get_tree().call_deferred("change_scene_to_file", target_scene)
	return true
