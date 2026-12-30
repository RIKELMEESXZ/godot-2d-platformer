extends Control

const CLASSIC_2D_HERO_TEX: Texture2D = preload("res://pastas/player/android/android_player.png")

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var android_hero: Sprite2D = $ShowcaseLayer/HeroAnchor/AndroidHero
@onready var hero_anim: AnimationPlayer = $ShowcaseLayer/HeroAnchor/AndroidHero/HeroAnim
@onready var blue_light: PointLight2D = $ShowcaseLayer/HeroAnchor/BlueCrystalLight
@onready var crimson_light: PointLight2D = $ShowcaseLayer/HeroAnchor/CrimsonCrystalLight
@onready var start_btn: Button = $UI/Margin/Layout/MenuPanel/MenuButtons/START_btn
@onready var new_game_btn: Button = $UI/Margin/Layout/MenuPanel/MenuButtons/new_game_btn
@onready var shop_btn: Button = $UI/Margin/Layout/MenuPanel/MenuButtons/shop_btn
@onready var sair_btn: Button = $UI/Margin/Layout/MenuPanel/MenuButtons/sair_btn
@onready var mascot_btn: Button = $UI/Margin/Layout/BrandArea/QuickStatusRow/MascotBtn
@onready var wallet_label: Label = $UI/Margin/Layout/BrandArea/QuickStatusRow/WalletPanel/WalletLabel
@onready var commands_panel: PanelContainer = $UI/CommandsMargin/CommandsPanel
@onready var confirm_overlay: Control = $ConfirmNewGameOverlay
@onready var confirm_yes_btn: Button = $ConfirmNewGameOverlay/Center/Panel/Content/Actions/ConfirmYesBtn
@onready var confirm_no_btn: Button = $ConfirmNewGameOverlay/Center/Panel/Content/Actions/ConfirmNoBtn
@onready var exit_confirm_overlay: Control = get_node_or_null("ExitConfirmOverlay")
@onready var exit_yes_btn: Button = get_node_or_null("ExitConfirmOverlay/Center/Panel/Content/Actions/ExitYesBtn")
@onready var exit_no_btn: Button = get_node_or_null("ExitConfirmOverlay/Center/Panel/Content/Actions/ExitNoBtn")

var _time: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.set_boss_plus_active(false)
		if pm.is_practice_mode():
			pm.exit_practice_mode()
		pm.pause_journey_timer()
	if anim_player and anim_player.has_animation("reveal"):
		anim_player.play("reveal")
	if android_hero:
		android_hero.texture = CLASSIC_2D_HERO_TEX
		android_hero.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if pm:
			CustomizationCatalog.apply_skin_to_canvas_item(android_hero, pm.selected_skin_id)
	if hero_anim and hero_anim.has_animation("idle"):
		hero_anim.play("idle")
	if confirm_overlay:
		confirm_overlay.visible = false
	if exit_confirm_overlay:
		exit_confirm_overlay.visible = false
	if OS.has_feature("web"):
		if sair_btn:
			sair_btn.visible = false
	_refresh_save_buttons()
	_refresh_customization_ui()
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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		handle_back_request()


func handle_back_request() -> String:
	if confirm_overlay and confirm_overlay.visible:
		_on_confirm_no_btn_pressed()
		return "closed_new_game_confirm"
	if exit_confirm_overlay and exit_confirm_overlay.visible:
		_on_exit_no_btn_pressed()
		return "closed_exit_confirm"
	if OS.has_feature("web"):
		return "ignored_web_menu"
	_open_exit_confirm()
	return "opened_exit_confirm"


func _open_exit_confirm() -> void:
	if exit_confirm_overlay:
		exit_confirm_overlay.visible = true
		if exit_no_btn:
			exit_no_btn.grab_focus()


func _on_exit_yes_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.save_all_before_exit()
	get_tree().quit()


func _on_exit_no_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	if exit_confirm_overlay:
		exit_confirm_overlay.visible = false
	if start_btn:
		start_btn.grab_focus()


func _refresh_save_buttons() -> void:
	var pm := GameProgress.ensure(get_tree())
	var has_save := pm != null and pm.has_valid_save()
	if has_save:
		start_btn.text = "CONTINUAR"
		new_game_btn.visible = true
	else:
		start_btn.text = "JOGAR"
		new_game_btn.visible = false


func _refresh_customization_ui() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm == null:
		return
	if android_hero:
		CustomizationCatalog.apply_skin_to_canvas_item(android_hero, pm.selected_skin_id)
	if mascot_btn:
		var m_name := CustomizationCatalog.get_mascot_display_name(pm.selected_mascot_id)
		mascot_btn.text = "MASCOTE: %s" % m_name
		var acc := Color("#94a3b8")
		if pm.has_active_mascot():
			var spec := CustomizationCatalog.get_mascot(pm.selected_mascot_id)
			acc = spec.get("accent", Color("#fb923c"))
		mascot_btn.add_theme_color_override("font_color", acc)
	if wallet_label:
		wallet_label.text = "CARTEIRA: %d" % pm.coin_wallet


func _on_mascot_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.cycle_selected_mascot()
		_refresh_customization_ui()


func _on_shop_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/shop_menu.tscn")


func _on_start_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	var target_scene := "res://Scenes/Main.tscn"
	var pm := GameProgress.ensure(get_tree())
	if pm:
		if pm.has_valid_save():
			target_scene = pm.continue_journey()
		else:
			target_scene = pm.start_new_journey()
	get_tree().change_scene_to_file(target_scene)


func _on_new_game_btn_pressed() -> void:
	var pm := GameProgress.ensure(get_tree())
	if pm and pm.has_valid_save():
		if confirm_overlay:
			confirm_overlay.visible = true
			if confirm_no_btn:
				confirm_no_btn.grab_focus()
		return
	_start_fresh_game()


func _on_confirm_yes_btn_pressed() -> void:
	if confirm_overlay:
		confirm_overlay.visible = false
	_start_fresh_game()


func _on_confirm_no_btn_pressed() -> void:
	if confirm_overlay:
		confirm_overlay.visible = false
	if new_game_btn and new_game_btn.visible:
		new_game_btn.grab_focus()
	elif start_btn:
		start_btn.grab_focus()


func _start_fresh_game() -> void:
	var target_scene := "res://Scenes/Main.tscn"
	var pm := GameProgress.ensure(get_tree())
	if pm:
		target_scene = pm.start_new_journey()
	get_tree().change_scene_to_file(target_scene)


func _on_worlds_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/world_select.tscn")


func _on_christmas_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	# Acesso direto e independente a Fase Especial de Natal sem alterar o progresso da campanha
	get_tree().change_scene_to_file("res://Scenes/stage_christmas.tscn")


func _on_challenges_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/stage_select.tscn")


func _on_exploration_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/exploration_journal.tscn")


func _on_ranking_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/ranking.tscn")


func _on_options_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/options_menu.tscn")


func _on_creditos_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/titlescream.tscn")


func _on_sair_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	if exit_confirm_overlay:
		_open_exit_confirm()
	else:
		_on_exit_yes_btn_pressed()
