extends Control

const DEVELOPER_NAME: String = "RK7 TTS & MR. MAGOO"
const SANITY_PERCENT: float = 2.0

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var version_value: Label = $UI/Margin/Layout/HeaderRow/VersionValue
@onready var developer_value: Label = $UI/Margin/Layout/RealityPanel/RealityContent/CreditsGrid/DevValue
@onready var sanity_bar: ProgressBar = $UI/Margin/Layout/RealityPanel/RealityContent/CreditsGrid/SanityBox/SanityBar
@onready var back_btn: Button = $UI/Margin/Layout/Footer/back_btn


func _ready() -> void:
	get_tree().paused = false
	if developer_value:
		developer_value.text = DEVELOPER_NAME
	if version_value:
		version_value.text = "VERSÃO: " + GameProgress.get_display_version()
	if sanity_bar:
		sanity_bar.min_value = 0.0
		sanity_bar.max_value = 100.0
		sanity_bar.value = SANITY_PERCENT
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
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
