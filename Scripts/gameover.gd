extends Control

const AUTO_RESTART_DELAY: float = 2.2

@onready var anim_player: AnimationPlayer = $anim
@onready var hero_sprite: Sprite2D = $UI/Center/Panel/Content/HeroBox/HeroHolder/AndroidDefeated
@onready var hero_anim: AnimationPlayer = $UI/Center/Panel/Content/HeroBox/HeroHolder/AndroidDefeated/DeathAnim
@onready var message_lbl: Label = $UI/Center/Panel/Content/Message
@onready var retry_stage3_btn: Button = $UI/Center/Panel/Content/Buttons/retry_stage3_btn
@onready var restart_btn: Button = $UI/Center/Panel/Content/Buttons/restart_btn
@onready var quit_btn: Button = $UI/Center/Panel/Content/Buttons/quitgame

var _countdown: float = AUTO_RESTART_DELAY
var _restarting: bool = false
var auto_restart_enabled: bool = true


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm and hero_sprite:
		CustomizationCatalog.apply_skin_to_canvas_item(hero_sprite, pm.selected_skin_id)
	if anim_player and anim_player.has_animation("fade_in"):
		anim_player.play("fade_in")
	if hero_anim and hero_anim.has_animation("death"):
		hero_anim.play("death")
	if OS.has_feature("web") and quit_btn:
		quit_btn.visible = false
	# Nova regra oficial (Etapa 25): Game Over nunca permite continuar na fase em que perdeu a ultima vida
	if retry_stage3_btn:
		retry_stage3_btn.visible = false
	if restart_btn:
		restart_btn.text = "REINICIAR AGORA (FASE 1)"
		restart_btn.grab_focus()
	_update_countdown_label()


func _process(delta: float) -> void:
	if _restarting or not auto_restart_enabled:
		return
	_countdown = maxf(0.0, _countdown - delta)
	_update_countdown_label()
	if _countdown <= 0.0:
		_trigger_campaign_restart()


func _update_countdown_label() -> void:
	if message_lbl == null:
		return
	var secs := maxi(1, int(ceil(_countdown)))
	message_lbl.text = "REINICIANDO EM FASE 1 - CAVERNA AZUL (%dS)..." % secs


func _trigger_campaign_restart() -> void:
	if _restarting:
		return
	_restarting = true
	get_tree().paused = false
	var target_scene := "res://Scenes/Main.tscn"
	var pm := GameProgress.ensure(get_tree())
	if pm:
		target_scene = pm.start_new_journey()
	get_tree().change_scene_to_file(target_scene)


func _on_retry_stage3_btn_pressed() -> void:
	_trigger_campaign_restart()


func _on_restart_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	_trigger_campaign_restart()


func _on_menu_btn_pressed() -> void:
	_restarting = true
	GameSettings.trigger_haptic_event("menu")
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")


func _on_quitgame_pressed() -> void:
	_restarting = true
	get_tree().quit()
