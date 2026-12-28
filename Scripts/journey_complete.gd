extends Control

@onready var anim_player: AnimationPlayer = $anim
@onready var hero_anim: AnimationPlayer = $UI/Center/Panel/Content/HeroBox/HeroHolder/AndroidHero/HeroAnim
@onready var summary_label: Label = $UI/Center/Panel/Content/SummaryLabel
@onready var new_journey_btn: Button = $UI/Center/Panel/Content/Buttons/new_journey_btn


func _ready() -> void:
	get_tree().paused = false
	if anim_player and anim_player.has_animation("fade_in"):
		anim_player.play("fade_in")
	if hero_anim and hero_anim.has_animation("idle"):
		hero_anim.play("idle")

	var pm := GameProgress.ensure(get_tree())
	if pm and summary_label:
		var done_count := pm.completed_stages.size()
		summary_label.text = "FASES CONCLUÍDAS: %d/3  |  VIDAS RESTANTES: %d" % [done_count, pm.lives]

	if new_journey_btn:
		new_journey_btn.grab_focus()


func _on_new_journey_btn_pressed() -> void:
	var target := "res://Scenes/Main.tscn"
	var pm := GameProgress.ensure(get_tree())
	if pm:
		target = pm.start_new_journey()
	get_tree().change_scene_to_file(target)


func _on_credits_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/titlescream.tscn")


func _on_menu_btn_pressed() -> void:
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
