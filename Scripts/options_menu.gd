extends Control

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var audio_btn: Button = $UI/Center/Panel/Content/Grid/AudioBtn
@onready var music_btn: Button = $UI/Center/Panel/Content/Grid/MusicBtn
@onready var quality_btn: Button = $UI/Center/Panel/Content/Grid/QualityBtn
@onready var difficulty_btn: Button = $UI/Center/Panel/Content/Grid/DifficultyBtn
@onready var shake_btn: Button = $UI/Center/Panel/Content/Grid/ShakeBtn
@onready var touch_opacity_btn: Button = $UI/Center/Panel/Content/Grid/TouchOpacityBtn
@onready var fullscreen_btn: Button = $UI/Center/Panel/Content/Grid/FullscreenBtn
@onready var window_size_btn: Button = $UI/Center/Panel/Content/Grid/WindowSizeBtn
@onready var scale_mode_btn: Button = $UI/Center/Panel/Content/Grid/ScaleModeBtn
@onready var vsync_btn: Button = $UI/Center/Panel/Content/Grid/VsyncBtn
@onready var back_btn: Button = $UI/Center/Panel/Content/BackBtn


func _ready() -> void:
	get_tree().paused = false
	_refresh_labels()
	if audio_btn:
		audio_btn.grab_focus()
	elif fullscreen_btn:
		fullscreen_btn.grab_focus()


func _process(delta: float) -> void:
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 10.0 * delta
	if GameSettings.is_web() and fullscreen_btn:
		var expected := "TELA CHEIA" if GameSettings.is_fullscreen() else "JANELA"
		if fullscreen_btn.text != expected:
			fullscreen_btn.text = expected


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_btn_pressed()


func _refresh_labels() -> void:
	var is_fs := GameSettings.is_fullscreen()
	var is_web := GameSettings.is_web()

	if audio_btn:
		audio_btn.text = GameSettings.get_audio_preset_label()

	if music_btn:
		music_btn.text = GameSettings.get_music_preset_label()

	if quality_btn:
		quality_btn.text = GameSettings.get_quality_preset_label()

	if difficulty_btn:
		difficulty_btn.text = GameSettings.get_difficulty_label()

	if shake_btn:
		shake_btn.text = "LIGADO" if GameSettings.is_screen_shake_enabled() else "DESLIGADO"

	if touch_opacity_btn:
		touch_opacity_btn.text = GameSettings.get_touch_opacity_label()

	fullscreen_btn.text = "TELA CHEIA" if is_fs else "JANELA"

	window_size_btn.text = "AUTO (WEB)" if is_web else GameSettings.get_current_window_preset_label()
	window_size_btn.disabled = is_fs or is_web

	scale_mode_btn.text = "INTEIRA" if GameSettings.is_integer_scale(get_window()) else "PROPORCIONAL"

	vsync_btn.text = "AUTO (WEB)" if is_web else ("LIGADO" if GameSettings.is_vsync_enabled() else "DESLIGADO")
	vsync_btn.disabled = is_web


func _on_audio_btn_pressed() -> void:
	GameSettings.cycle_audio_preset()
	_refresh_labels()
	if not GameSettings.is_audio_muted():
		CombatVFX.play_crystal_sfx(self)


func _on_music_btn_pressed() -> void:
	GameSettings.cycle_music_preset()
	_refresh_labels()


func _on_quality_btn_pressed() -> void:
	GameSettings.cycle_quality_preset()
	_refresh_labels()


func _on_difficulty_btn_pressed() -> void:
	GameSettings.cycle_difficulty()
	_refresh_labels()


func _on_shake_btn_pressed() -> void:
	GameSettings.toggle_screen_shake()
	_refresh_labels()


func _on_touch_opacity_btn_pressed() -> void:
	GameSettings.cycle_touch_opacity()
	_refresh_labels()


func _on_fullscreen_btn_pressed() -> void:
	GameSettings.toggle_fullscreen()
	_refresh_labels()


func _on_window_size_btn_pressed() -> void:
	GameSettings.cycle_window_preset()
	_refresh_labels()


func _on_scale_mode_btn_pressed() -> void:
	GameSettings.toggle_scale_mode(get_window())
	_refresh_labels()


func _on_vsync_btn_pressed() -> void:
	GameSettings.toggle_vsync()
	_refresh_labels()


func _on_back_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
