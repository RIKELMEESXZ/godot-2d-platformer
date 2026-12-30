class_name DialogBox
extends CanvasLayer

signal dialog_finished

const NPCS_TEX: Texture2D = preload("res://pastas/exploration/npcs_sheet.png")
const UI_THEME: Theme = preload("res://pastas/ui/underground_theme.tres")
const SFX_DIALOG: AudioStreamWAV = preload("res://pastas/audio/sfx_exp_dialog.wav")

var _lines: Array[String] = []
var _line_idx: int = 0
var _char_vis: float = 0.0
var _is_open: bool = false
var _speaker_label: Label = null
var _role_label: Label = null
var _body_label: Label = null
var _next_btn: Button = null
var _portrait_atlas: AtlasTexture = null
var _portrait_rect: TextureRect = null
var _locked_player: CharacterBody2D = null


func _ready() -> void:
	layer = 35
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.name = "DialogRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UI_THEME
	add_child(root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.03, 0.07, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	root.add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	margin.offset_top = -104.0
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 10)
	root.add_child(margin)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.06, 0.13, 0.96)
	style.border_color = Color("#38bdf8")
	style.set_border_width_all(2)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", style)
	margin.add_child(panel)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	panel.add_child(hbox)

	_portrait_atlas = AtlasTexture.new()
	_portrait_atlas.atlas = NPCS_TEX
	_portrait_atlas.region = Rect2(0, 0, 64, 64)

	_portrait_rect = TextureRect.new()
	_portrait_rect.texture = _portrait_atlas
	_portrait_rect.custom_minimum_size = Vector2(64.0, 64.0)
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(_portrait_rect)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	vbox.add_child(header)

	_speaker_label = Label.new()
	_speaker_label.add_theme_color_override("font_color", Color("#fbbf24"))
	header.add_child(_speaker_label)

	_role_label = Label.new()
	_role_label.add_theme_color_override("font_color", Color("#7dd3fc"))
	header.add_child(_role_label)

	_body_label = Label.new()
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_color_override("font_color", Color("#f1f5f9"))
	vbox.add_child(_body_label)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(footer)

	_next_btn = Button.new()
	_next_btn.name = "DialogNextBtn"
	_next_btn.text = "CONTINUAR [ENTER]"
	_next_btn.pressed.connect(advance_or_close)
	footer.add_child(_next_btn)


func open_dialog(speaker_name: String, role: String, npc_idx: int, lines: Array[String], player: CharacterBody2D = null) -> void:
	_lines = lines.duplicate()
	if _lines.is_empty():
		_lines = ["..."]
	_line_idx = 0
	_char_vis = 0.0
	_is_open = true
	_locked_player = player
	if is_instance_valid(_locked_player) and _locked_player.has_method("set_input_locked"):
		_locked_player.set_input_locked(true)
	if _speaker_label:
		_speaker_label.text = speaker_name
	if _role_label:
		_role_label.text = "- %s" % role
	if _portrait_atlas:
		_portrait_atlas.region = Rect2(clampi(npc_idx, 0, 3) * 64, 0, 64, 64)
	_apply_current_line()
	_play_blip()
	if _next_btn:
		_next_btn.grab_focus()


func _process(delta: float) -> void:
	if not _is_open or _body_label == null:
		return
	var full_len := _body_label.text.length()
	if _body_label.visible_characters >= 0 and _body_label.visible_characters < full_len:
		_char_vis += delta * 110.0
		_body_label.visible_characters = mini(full_len, int(_char_vis))


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		advance_or_close()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_dialog()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		advance_or_close()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		advance_or_close()


func advance_or_close() -> void:
	if not _is_open:
		return
	if _body_label != null and _body_label.visible_characters >= 0 and _body_label.visible_characters < _body_label.text.length():
		_body_label.visible_characters = _body_label.text.length()
		return
	_line_idx += 1
	if _line_idx >= _lines.size():
		close_dialog()
	else:
		_apply_current_line()
		_play_blip()


func _apply_current_line() -> void:
	if _body_label == null:
		return
	_body_label.text = _lines[_line_idx]
	_body_label.visible_characters = 0
	_char_vis = 0.0
	if _next_btn:
		_next_btn.text = "FECHAR" if _line_idx >= _lines.size() - 1 else "CONTINUAR"


func close_dialog() -> void:
	if not _is_open:
		return
	_is_open = false
	if is_instance_valid(_locked_player) and _locked_player.has_method("set_input_locked"):
		_locked_player.set_input_locked(false)
	dialog_finished.emit()
	queue_free()


func _play_blip() -> void:
	if GameSettings.is_audio_muted() or SFX_DIALOG == null or not is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = SFX_DIALOG
	p.bus = "SFX"
	p.volume_db = -8.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
