extends Control

const DEVELOPER_NAME: String = "RK7 TTS"

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var developer_value: Label = $UI/Margin/Layout/CreditsColumns/DevPanel/DevContent/DeveloperValue
@onready var version_value: Label = $UI/Margin/Layout/CreditsColumns/DevPanel/DevContent/VersionValue
@onready var name_slot_1: Label = $UI/Margin/Layout/CreditsColumns/TeamPanel/TeamContent/RoleGrid/Slot1Name
@onready var name_slot_2: Label = $UI/Margin/Layout/CreditsColumns/TeamPanel/TeamContent/RoleGrid/Slot2Name
@onready var name_slot_3: Label = $UI/Margin/Layout/CreditsColumns/TeamPanel/TeamContent/RoleGrid/Slot3Name
@onready var name_slot_4: Label = $UI/Margin/Layout/CreditsColumns/TeamPanel/TeamContent/RoleGrid/Slot4Name
@onready var back_btn: Button = $UI/Margin/Layout/Footer/back_btn


func _ready() -> void:
	get_tree().paused = false
	if developer_value:
		developer_value.text = DEVELOPER_NAME
	if version_value:
		version_value.text = GameProgress.get_display_version()
	# Campos de nomes mantidos intencionalmente em branco por enquanto
	for slot in [name_slot_1, name_slot_2, name_slot_3, name_slot_4]:
		if slot:
			slot.text = ""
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
