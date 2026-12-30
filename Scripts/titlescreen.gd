extends Control

const DEVELOPER_NAME: String = "RK7 TTS & MR. MAGOO"
const SANITY_PERCENT: float = 2.0
const SECRET_TAP_TARGET: int = 7
const SECRET_TAP_WINDOW_SEC: float = 2.5

@onready var parallax_bg: ParallaxBackground = $ParallaxBackground
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var version_value: Label = $UI/Margin/Layout/HeaderRow/VersionValue
@onready var developer_value: Label = $UI/Margin/Layout/RealityPanel/RealityContent/CreditsGrid/DevValue
@onready var sanity_bar: ProgressBar = $UI/Margin/Layout/RealityPanel/RealityContent/CreditsGrid/SanityBox/SanityBar
@onready var back_btn: Button = $UI/Margin/Layout/Footer/back_btn
@onready var dev_auth_overlay: Control = get_node_or_null("DevAuthOverlay")
@onready var profile_id_label: Label = get_node_or_null("DevAuthOverlay/Center/Panel/Content/ProfileRow/ProfileIdLabel")
@onready var token_input: LineEdit = get_node_or_null("DevAuthOverlay/Center/Panel/Content/InputRow/TokenInput")
@onready var dev_status_label: Label = get_node_or_null("DevAuthOverlay/Center/Panel/Content/StatusLabel")
@onready var redeem_btn: Button = get_node_or_null("DevAuthOverlay/Center/Panel/Content/Actions/RedeemBtn")
@onready var dev_close_btn: Button = get_node_or_null("DevAuthOverlay/Center/Panel/Content/Actions/CloseBtn")

var _version_tap_count: int = 0
var _last_tap_msec: int = 0


func _ready() -> void:
	get_tree().paused = false
	if developer_value:
		developer_value.text = DEVELOPER_NAME
	if version_value:
		version_value.text = "VERSÃO: " + GameProgress.get_display_version()
		version_value.mouse_filter = Control.MOUSE_FILTER_STOP
		if not version_value.gui_input.is_connected(_on_version_gui_input):
			version_value.gui_input.connect(_on_version_gui_input)
	if sanity_bar:
		sanity_bar.min_value = 0.0
		sanity_bar.max_value = 100.0
		sanity_bar.value = SANITY_PERCENT
	if dev_auth_overlay:
		dev_auth_overlay.visible = false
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
		handle_back_request()


func handle_back_request() -> String:
	if dev_auth_overlay and dev_auth_overlay.visible:
		_on_dev_close_btn_pressed()
		return "closed_dev_auth"
	_on_back_btn_pressed()
	return "back_to_main_menu"


func _on_version_gui_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tapped = true
	elif event is InputEventScreenTouch and event.pressed:
		tapped = true
	if tapped:
		register_version_tap()


func register_version_tap() -> bool:
	var now := Time.get_ticks_msec()
	if _last_tap_msec > 0 and float(now - _last_tap_msec) / 1000.0 > SECRET_TAP_WINDOW_SEC:
		_version_tap_count = 0
	_last_tap_msec = now
	_version_tap_count += 1
	if _version_tap_count >= SECRET_TAP_TARGET:
		_version_tap_count = 0
		_open_dev_auth_modal()
		return true
	return false


func _open_dev_auth_modal() -> void:
	if dev_auth_overlay == null:
		return
	var pm := GameProgress.ensure(get_tree())
	if pm and pm.player_id.is_empty():
		pm.save_profile()
	dev_auth_overlay.visible = true
	if profile_id_label and pm:
		profile_id_label.text = "ID DO PERFIL: %s" % pm.player_id
	if token_input:
		token_input.text = ""
		token_input.editable = (pm == null or not pm.dev_grant_redeemed)
	if redeem_btn:
		redeem_btn.disabled = (pm != null and pm.dev_grant_redeemed)
	if dev_status_label:
		if pm != null and pm.dev_grant_redeemed:
			dev_status_label.text = "AUTORIZAÇÃO JÁ RESGATADA NESTE PERFIL."
			dev_status_label.add_theme_color_override("font_color", Color("#fbbf24"))
		else:
			dev_status_label.text = "INSIRA O CÓDIGO ASSINADO VINCULADO AO ID ACIMA (+5000 MOEDAS)."
			dev_status_label.add_theme_color_override("font_color", Color("#cbd5e1"))
	if token_input and token_input.editable:
		token_input.grab_focus()
	elif dev_close_btn:
		dev_close_btn.grab_focus()


func _on_copy_id_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	var pm := GameProgress.ensure(get_tree())
	if pm:
		DisplayServer.clipboard_set(pm.player_id)
		if dev_status_label:
			dev_status_label.text = "ID DO PERFIL COPIADO PARA A ÁREA DE TRANSFERÊNCIA."
			dev_status_label.add_theme_color_override("font_color", Color("#3ddc84"))


func _on_paste_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	if token_input and token_input.editable:
		var clip := DisplayServer.clipboard_get().strip_edges()
		if not clip.is_empty():
			token_input.text = clip
			if dev_status_label:
				dev_status_label.text = "CÓDIGO COLADO. TOQUE EM VALIDAR E RESGATAR."
				dev_status_label.add_theme_color_override("font_color", Color("#7dd3fc"))


func _on_redeem_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	var pm := GameProgress.ensure(get_tree())
	if pm == null or token_input == null:
		return
	var res := pm.redeem_dev_coin_grant(token_input.text)
	if bool(res.get("ok", false)):
		CombatVFX.play_extra_life_sfx(self)
		token_input.editable = false
		if redeem_btn:
			redeem_btn.disabled = true
		if dev_status_label:
			dev_status_label.text = "+%d MOEDAS CREDITADAS! CARTEIRA ATUAL: %d MOEDAS." % [
				int(res.get("amount", 5000)),
				int(res.get("wallet", pm.coin_wallet)),
			]
			dev_status_label.add_theme_color_override("font_color", Color("#3ddc84"))
	else:
		if dev_status_label:
			dev_status_label.text = str(res.get("error", "CÓDIGO DE AUTORIZAÇÃO INVÁLIDO."))
			dev_status_label.add_theme_color_override("font_color", Color("#fb7185"))


func _on_dev_close_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	if dev_auth_overlay:
		dev_auth_overlay.visible = false
	if back_btn:
		back_btn.grab_focus()


func _on_back_btn_pressed() -> void:
	GameSettings.trigger_haptic_event("menu")
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
