extends Control

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var back_btn: Button = $UI/Margin/Layout/Footer/back_btn


func _ready() -> void:
	get_tree().paused = false
	if anim_player and anim_player.has_animation("new_animation"):
		anim_player.play("new_animation")
	if back_btn:
		back_btn.grab_focus()


func _process(delta: float) -> void:
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 8.0 * delta


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func _on_back_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
