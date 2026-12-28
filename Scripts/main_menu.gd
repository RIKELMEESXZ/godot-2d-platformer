extends Control

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var hero_anim: AnimationPlayer = $ShowcaseLayer/HeroAnchor/AndroidHero/HeroAnim
@onready var blue_light: PointLight2D = $ShowcaseLayer/HeroAnchor/BlueCrystalLight
@onready var crimson_light: PointLight2D = $ShowcaseLayer/HeroAnchor/CrimsonCrystalLight
@onready var start_btn: Button = $UI/Margin/Layout/MenuPanel/MenuButtons/START_btn
@onready var sair_btn: Button = $UI/Margin/Layout/MenuPanel/MenuButtons/sair_btn

var _time: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	if anim_player and anim_player.has_animation("reveal"):
		anim_player.play("reveal")
	if hero_anim and hero_anim.has_animation("idle"):
		hero_anim.play("idle")
	if OS.has_feature("web"):
		if sair_btn:
			sair_btn.visible = false
	if start_btn:
		start_btn.grab_focus()


func _process(delta: float) -> void:
	_time += delta
	if parallax_bg:
		parallax_bg.scroll_offset.x -= 16.0 * delta
	if blue_light:
		blue_light.energy = 0.65 + sin(_time * 2.1) * 0.12
	if crimson_light:
		crimson_light.energy = 0.60 + sin(_time * 2.1 + 1.4) * 0.12


func _on_start_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/Main.tscn")


func _on_options_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/options_menu.tscn")


func _on_creditos_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/titlescream.tscn")


func _on_sair_btn_pressed() -> void:
	get_tree().quit()
