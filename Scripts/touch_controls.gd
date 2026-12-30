extends CanvasLayer

const TOUCH_TEX: Texture2D = preload("res://pastas/ui/touch_buttons.png")
const HIT_PADDING: float = 6.5

@onready var root_control: Control = $Root
@onready var gameplay_controls: Control = $Root/GameplayControls
@onready var left_btn: TextureRect = $Root/GameplayControls/LeftBtn
@onready var right_btn: TextureRect = $Root/GameplayControls/RightBtn
@onready var up_btn: TextureRect = $Root/GameplayControls/UpBtn
@onready var down_btn: TextureRect = $Root/GameplayControls/DownBtn
@onready var attack_btn: TextureRect = $Root/GameplayControls/AttackBtn
@onready var shield_btn: TextureRect = $Root/GameplayControls/ShieldBtn
@onready var jump_btn: TextureRect = $Root/GameplayControls/JumpBtn
@onready var dash_btn: TextureRect = $Root/GameplayControls/DashBtn
@onready var pause_btn: TextureRect = $Root/PauseBtn

var controls_enabled: bool = false
var _force_visible: bool = false

var _active_touches: Dictionary = {} # finger_index (int) -> button_key (String)
var _touch_order: Array[int] = []
var _dpad_finger: int = -1
var _dpad_dir_state: Dictionary = {
	"dir": "neutral",
	"vec": Vector2i.ZERO,
	"left": false,
	"right": false,
	"up": false,
	"down": false,
}
var dpad_8way: DPad8Way = null
var _touch_holding: Dictionary = {
	"ui_left": false,
	"ui_right": false,
	"interact": false,
	"ui_up": false,
	"ui_down": false,
	"jump": false,
	"attack": false,
	"shield": false,
	"dash": false,
	"kyra_bijuu": false,
	"kyra_mode": false,
	"kyra_mount": false,
}
var _pause_finger: int = -1
var _was_paused: bool = false
var _web_poll_accum: float = 0.0
var _context_btn: Button = null
var _context_target: Node = null
var kyra_bijuu_btn: PanelContainer = null
var kyra_mode_btn: PanelContainer = null
var kyra_mount_btn: PanelContainer = null

var _tex_normal: Dictionary = {}
var _tex_pressed: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_button_textures()
	_create_dpad_8way()
	_create_mascot_touch_buttons()
	_create_context_interact_button()
	_apply_button_visuals()

	controls_enabled = _detect_touch_device()
	_apply_visibility()

	var vp := get_viewport()
	if vp and not vp.size_changed.is_connected(_update_safe_layout):
		vp.size_changed.connect(_update_safe_layout)
	_update_safe_layout()
	call_deferred("_deferred_init_check")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_release_all_gameplay_touches()
		_pause_finger = -1
		_apply_button_visuals()


func _create_dpad_8way() -> void:
	if gameplay_controls == null or dpad_8way != null:
		return
	dpad_8way = DPad8Way.new()
	dpad_8way.name = "DPad8Way"
	dpad_8way.anchor_left = 0.0
	dpad_8way.anchor_top = 1.0
	dpad_8way.anchor_right = 0.0
	dpad_8way.anchor_bottom = 1.0
	dpad_8way.grow_vertical = Control.GROW_DIRECTION_BEGIN
	gameplay_controls.add_child(dpad_8way)
	# Manter nos legados invisiveis apenas como ancoras nao sobrepostas para compatibilidade
	for legacy_dir: TextureRect in [left_btn, right_btn, up_btn, down_btn]:
		if legacy_dir != null:
			legacy_dir.modulate.a = 0.0


func get_dpad_control() -> DPad8Way:
	return dpad_8way


func get_dpad_direction() -> String:
	return str(_dpad_dir_state.get("dir", "neutral"))


func _deferred_init_check() -> void:
	if not controls_enabled and _detect_touch_device():
		set_touch_enabled(true)
	_update_safe_layout()


func _exit_tree() -> void:
	_release_all_gameplay_touches()
	_active_touches.clear()
	_touch_order.clear()
	_pause_finger = -1


func _process(delta: float) -> void:
	if OS.has_feature("web") and not controls_enabled:
		_web_poll_accum += delta
		if _web_poll_accum >= 0.25:
			_web_poll_accum = 0.0
			if _check_web_touch_bridge():
				set_touch_enabled(true)

	var is_paused := get_tree().paused
	if is_paused != _was_paused:
		_was_paused = is_paused
		if is_paused:
			_release_all_gameplay_touches()
		_apply_visibility()
		_apply_button_visuals()
	elif root_control and root_control.visible:
		var want_mascot := _has_active_mascot()
		if kyra_bijuu_btn and kyra_bijuu_btn.visible != want_mascot:
			_apply_visibility()
	_refresh_contextual_interact()


func set_touch_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not is_visible_active():
		_release_all_gameplay_touches()
	_apply_visibility()


func set_force_visible(enabled: bool) -> void:
	_force_visible = enabled
	if not is_visible_active():
		_release_all_gameplay_touches()
	_apply_visibility()


func is_visible_active() -> bool:
	return controls_enabled or _force_visible


func _detect_touch_device() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	if OS.has_feature("web"):
		return _check_web_touch_bridge()
	return false


func _check_web_touch_bridge() -> bool:
	if not OS.has_feature("web"):
		return false
	var js_expr := "(() => { try { if (window.__acTouchState && window.__acTouchState.check()) return 1; if ((navigator.maxTouchPoints || 0) > 0 || (navigator.msMaxTouchPoints || 0) > 0 || ('ontouchstart' in window)) return 1; if (window.matchMedia && (window.matchMedia('(pointer: coarse)').matches || window.matchMedia('(any-pointer: coarse)').matches || window.matchMedia('(hover: none) and (any-hover: none)').matches)) return 1; return 0; } catch (e) { return 0; } })()"
	var res = JavaScriptBridge.eval(js_expr)
	return int(res) == 1


func _build_button_textures() -> void:
	var keys := ["left", "right", "jump", "pause", "attack", "dash", "up", "down", "shield"]
	for i in range(keys.size()):
		var k: String = keys[i]
		var n := AtlasTexture.new()
		n.atlas = TOUCH_TEX
		n.region = Rect2(i * 32, 0, 32, 32)
		_tex_normal[k] = n

		var p := AtlasTexture.new()
		p.atlas = TOUCH_TEX
		p.region = Rect2(i * 32, 32, 32, 32)
		_tex_pressed[k] = p


func _has_active_mascot() -> bool:
	var pm := GameProgress.current
	return pm != null and pm.has_active_mascot()


func _apply_visibility() -> void:
	var active := is_visible_active()
	if root_control:
		root_control.visible = active
	if gameplay_controls:
		gameplay_controls.visible = active and not get_tree().paused
	var show_mascot := active and not get_tree().paused and _has_active_mascot()
	if kyra_bijuu_btn:
		kyra_bijuu_btn.visible = show_mascot
	if kyra_mode_btn:
		kyra_mode_btn.visible = show_mascot
	if kyra_mount_btn:
		kyra_mount_btn.visible = show_mascot


func _update_safe_layout() -> void:
	if root_control == null:
		return
	var vp := get_viewport()
	if vp == null:
		return

	var pad_left := 14.0
	var pad_right := 14.0
	var pad_bottom := 14.0
	var pad_top_pause := 32.0

	# Na Web, o canvas ja ocupa a area segura do navegador (100dvh); evitar subtrair window.screen de canvas
	# (que diverge em Opera/Chrome Android com barras de endereco ou DPR alto e pode empurrar botoes para fora).
	if not OS.has_feature("web"):
		var win_size := DisplayServer.window_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if win_size.x > 0 and win_size.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var vp_rect := vp.get_visible_rect().size
			var sx := vp_rect.x / float(win_size.x)
			var sy := vp_rect.y / float(win_size.y)
			pad_left = clampf(float(safe.position.x) * sx + 8.0, 14.0, 48.0)
			pad_right = clampf(float(win_size.x - (safe.position.x + safe.size.x)) * sx + 8.0, 14.0, 48.0)
			pad_bottom = clampf(float(win_size.y - (safe.position.y + safe.size.y)) * sy + 8.0, 14.0, 48.0)
			pad_top_pause = clampf(float(safe.position.y) * sy + 32.0, 32.0, 64.0)

	if left_btn:
		left_btn.offset_left = pad_left - 2.0
		left_btn.offset_right = pad_left + 32.0
		left_btn.offset_bottom = -(pad_bottom + 32.0)
		left_btn.offset_top = -(pad_bottom + 66.0)

	if right_btn:
		right_btn.offset_left = pad_left + 70.0
		right_btn.offset_right = pad_left + 104.0
		right_btn.offset_bottom = -(pad_bottom + 32.0)
		right_btn.offset_top = -(pad_bottom + 66.0)

	if up_btn:
		up_btn.offset_left = pad_left + 34.0
		up_btn.offset_right = pad_left + 68.0
		up_btn.offset_bottom = -(pad_bottom + 66.0)
		up_btn.offset_top = -(pad_bottom + 100.0)

	if down_btn:
		down_btn.offset_left = pad_left + 34.0
		down_btn.offset_right = pad_left + 68.0
		down_btn.offset_bottom = -(pad_bottom - 2.0)
		down_btn.offset_top = -(pad_bottom + 32.0)

	if dpad_8way:
		dpad_8way.offset_left = pad_left - 2.0
		dpad_8way.offset_right = pad_left + 104.0
		dpad_8way.offset_bottom = -(pad_bottom - 2.0)
		dpad_8way.offset_top = -(pad_bottom + 104.0)
		dpad_8way.queue_redraw()

	if jump_btn:
		jump_btn.offset_right = -pad_right
		jump_btn.offset_left = -(pad_right + 46.0)
		jump_btn.offset_bottom = -pad_bottom
		jump_btn.offset_top = -(pad_bottom + 46.0)

	if attack_btn:
		attack_btn.offset_right = -(pad_right + 56.0)
		attack_btn.offset_left = -(pad_right + 100.0)
		attack_btn.offset_bottom = -pad_bottom
		attack_btn.offset_top = -(pad_bottom + 44.0)

	if shield_btn:
		shield_btn.offset_right = -(pad_right + 58.0)
		shield_btn.offset_left = -(pad_right + 96.0)
		shield_btn.offset_bottom = -(pad_bottom + 54.0)
		shield_btn.offset_top = -(pad_bottom + 92.0)

	if dash_btn:
		dash_btn.offset_right = -pad_right
		dash_btn.offset_left = -(pad_right + 38.0)
		dash_btn.offset_bottom = -(pad_bottom + 54.0)
		dash_btn.offset_top = -(pad_bottom + 92.0)

	if pause_btn:
		pause_btn.offset_right = -maxf(8.0, pad_right - 4.0)
		pause_btn.offset_left = pause_btn.offset_right - 28.0
		pause_btn.offset_top = pad_top_pause
		pause_btn.offset_bottom = pad_top_pause + 28.0

	if _context_btn:
		_context_btn.offset_left = -52.0
		_context_btn.offset_right = 52.0
		_context_btn.offset_bottom = -(pad_bottom + 14.0)
		_context_btn.offset_top = -(pad_bottom + 42.0)

	if kyra_bijuu_btn:
		kyra_bijuu_btn.offset_right = -(pad_right + 110.0)
		kyra_bijuu_btn.offset_left = -(pad_right + 146.0)
		kyra_bijuu_btn.offset_bottom = -pad_bottom
		kyra_bijuu_btn.offset_top = -(pad_bottom + 32.0)

	if kyra_mode_btn:
		kyra_mode_btn.offset_right = -(pad_right + 110.0)
		kyra_mode_btn.offset_left = -(pad_right + 146.0)
		kyra_mode_btn.offset_bottom = -(pad_bottom + 46.0)
		kyra_mode_btn.offset_top = -(pad_bottom + 78.0)

	if kyra_mount_btn:
		kyra_mount_btn.offset_right = -(pad_right + 154.0)
		kyra_mount_btn.offset_left = -(pad_right + 190.0)
		kyra_mount_btn.offset_bottom = -pad_bottom
		kyra_mount_btn.offset_top = -(pad_bottom + 32.0)


func _create_mascot_touch_buttons() -> void:
	if gameplay_controls == null or kyra_bijuu_btn != null:
		return
	kyra_bijuu_btn = _make_mascot_pill("KyraBijuuBtn", "HAB", Color("#c084fc"))
	kyra_mode_btn = _make_mascot_pill("KyraModeBtn", "MOD", Color("#fbbf24"))
	kyra_mount_btn = _make_mascot_pill("KyraMountBtn", "MNT", Color("#fb923c"))


func _make_mascot_pill(btn_name: String, caption: String, border_col: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = btn_name
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.anchor_left = 1.0
	p.anchor_top = 1.0
	p.anchor_right = 1.0
	p.anchor_bottom = 1.0
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.06, 0.14, 0.72)
	st.border_color = border_col
	st.set_border_width_all(2)
	st.content_margin_left = 2.0
	st.content_margin_right = 2.0
	st.content_margin_top = 2.0
	st.content_margin_bottom = 2.0
	p.add_theme_stylebox_override("panel", st)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = caption
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_color", border_col)
	lbl.add_theme_font_size_override("font_size", 8)
	p.add_child(lbl)
	gameplay_controls.add_child(p)
	return p


func _create_context_interact_button() -> void:
	if gameplay_controls == null or is_instance_valid(_context_btn):
		return
	var btn := Button.new()
	btn.name = "ContextInteractBtn"
	btn.text = "PORTAL"
	btn.visible = false
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.14, 0.24, 0.88)
	style.border_color = Color("#3ddc84")
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)
	btn.add_theme_stylebox_override("pressed", style)
	btn.add_theme_color_override("font_color", Color("#fef08a"))
	btn.add_theme_font_size_override("font_size", 9)
	btn.pressed.connect(func() -> void:
		GameSettings.trigger_haptic_event("menu")
		_fire_active_interactable()
	)
	gameplay_controls.add_child(btn)
	_context_btn = btn


func _find_active_interactable() -> Node:
	var nodes := get_tree().get_nodes_in_group("active_interactable")
	for n: Node in nodes:
		if is_instance_valid(n) and n.has_method("trigger_interaction"):
			return n
	return null


func _refresh_contextual_interact() -> void:
	if not is_instance_valid(_context_btn):
		return
	if not is_visible_active() or get_tree().paused:
		_context_target = null
		_context_btn.visible = false
		return
	var target := _find_active_interactable()
	_context_target = target
	if is_instance_valid(target):
		var lbl := str(target.get_meta("interact_label", "ENTRAR"))
		_context_btn.text = lbl
		_context_btn.visible = true
	else:
		_context_btn.visible = false


func _fire_active_interactable() -> bool:
	var target := _find_active_interactable()
	if not is_instance_valid(target):
		return false
	var player := get_tree().get_first_node_in_group("player") as Node2D
	return bool(target.call("trigger_interaction", player))


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if not controls_enabled and touch.pressed:
			# Suporte automatico a dispositivos hibridos (toque + teclado)
			set_touch_enabled(true)

		if not is_visible_active():
			return

		if touch.pressed:
			_handle_touch_down(touch.index, touch.position)
		else:
			_handle_touch_up(touch.index)
	elif event is InputEventScreenDrag:
		if not is_visible_active():
			return
		var drag: InputEventScreenDrag = event
		_handle_touch_drag(drag.index, drag.position)


func _hit_test_button(pos: Vector2, allow_pause: bool) -> String:
	if allow_pause and pause_btn and pause_btn.visible and pause_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "pause"
	if get_tree().paused:
		return ""
	if is_instance_valid(_context_btn) and _context_btn.visible and _context_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "context_interact"
	if jump_btn and jump_btn.visible and jump_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "jump"
	if attack_btn and attack_btn.visible and attack_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "attack"
	if shield_btn and shield_btn.visible and shield_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "shield"
	if dash_btn and dash_btn.visible and dash_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "dash"
	if kyra_bijuu_btn and kyra_bijuu_btn.visible and kyra_bijuu_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "kyra_bijuu"
	if kyra_mode_btn and kyra_mode_btn.visible and kyra_mode_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "kyra_mode"
	if kyra_mount_btn and kyra_mount_btn.visible and kyra_mount_btn.get_global_rect().grow(HIT_PADDING).has_point(pos):
		return "kyra_mount"
	if dpad_8way and dpad_8way.visible and dpad_8way.contains_touch_point(pos):
		return "dpad"
	return ""


func _handle_touch_down(finger_idx: int, pos: Vector2) -> void:
	var hit := _hit_test_button(pos, true)
	if hit.is_empty():
		return

	get_viewport().set_input_as_handled()

	if hit == "pause":
		if _pause_finger == -1:
			_pause_finger = finger_idx
			GameSettings.trigger_haptic_event("menu")
			_apply_button_visuals()
			_trigger_pause_toggle()
		return

	if hit == "context_interact":
		GameSettings.trigger_haptic_event("menu")
		_fire_active_interactable()
		return

	if hit == "dpad" and dpad_8way != null:
		_dpad_finger = finger_idx
		_update_dpad_from_point(pos, true)
		return

	_active_touches[finger_idx] = hit
	_touch_order.erase(finger_idx)
	_touch_order.append(finger_idx)
	_sync_input_actions()
	_apply_button_visuals()


func _update_dpad_from_point(pos: Vector2, is_initial_press: bool) -> void:
	if dpad_8way == null:
		return
	var prev_dir := str(_dpad_dir_state.get("dir", "neutral"))
	var next_state := dpad_8way.update_from_global_point(pos)
	var next_dir := str(next_state.get("dir", "neutral"))
	_dpad_dir_state = next_state
	if next_dir != prev_dir:
		if next_dir != "neutral" and (is_initial_press or prev_dir != "neutral"):
			GameSettings.trigger_haptic_event("menu")
		if next_dir == "up" and is_initial_press:
			_fire_active_interactable()
	_sync_input_actions()
	_apply_button_visuals()


func _handle_touch_drag(finger_idx: int, pos: Vector2) -> void:
	if finger_idx == _pause_finger:
		return
	if finger_idx == _dpad_finger:
		get_viewport().set_input_as_handled()
		_update_dpad_from_point(pos, false)
		return
	if not _active_touches.has(finger_idx):
		return

	var hit := _hit_test_button(pos, false)
	var prev: String = _active_touches[finger_idx]

	# Permitir deslizar suavemente o polegar entre botoes de acao ou soltar ao sair
	if hit == prev:
		get_viewport().set_input_as_handled()
		return

	if hit in ["jump", "attack", "shield", "dash", "kyra_bijuu", "kyra_mode", "kyra_mount"]:
		_active_touches[finger_idx] = hit
		_touch_order.erase(finger_idx)
		_touch_order.append(finger_idx)
	else:
		_active_touches.erase(finger_idx)
		_touch_order.erase(finger_idx)

	get_viewport().set_input_as_handled()
	_sync_input_actions()
	_apply_button_visuals()


func _handle_touch_up(finger_idx: int) -> void:
	var handled := false
	if finger_idx == _pause_finger:
		_pause_finger = -1
		handled = true

	if finger_idx == _dpad_finger:
		_dpad_finger = -1
		_dpad_dir_state = {"dir": "neutral", "vec": Vector2i.ZERO, "left": false, "right": false, "up": false, "down": false}
		if dpad_8way != null:
			dpad_8way.reset_state()
		_sync_input_actions()
		handled = true

	if _active_touches.has(finger_idx):
		_active_touches.erase(finger_idx)
		_touch_order.erase(finger_idx)
		_sync_input_actions()
		handled = true

	if handled:
		get_viewport().set_input_as_handled()
		_apply_button_visuals()


func _sync_input_actions() -> void:
	var want_left := false
	var want_right := false
	var want_up := false
	var want_down := false
	var want_jump := false
	var want_attack := false
	var want_shield := false
	var want_dash := false
	var want_kb := false
	var want_km := false
	var want_kt := false

	if not get_tree().paused and is_visible_active():
		if _dpad_finger != -1:
			want_left = bool(_dpad_dir_state.get("left", false))
			want_right = bool(_dpad_dir_state.get("right", false))
			want_up = bool(_dpad_dir_state.get("up", false))
			want_down = bool(_dpad_dir_state.get("down", false))
		for idx in _touch_order:
			var k: String = _active_touches.get(idx, "")
			if k == "jump":
				want_jump = true
			elif k == "attack":
				want_attack = true
			elif k == "shield":
				want_shield = true
			elif k == "dash":
				want_dash = true
			elif k == "kyra_bijuu":
				want_kb = true
			elif k == "kyra_mode":
				want_km = true
			elif k == "kyra_mount":
				want_kt = true

	var want_pure_up := (not get_tree().paused and is_visible_active() and _dpad_finger != -1 and str(_dpad_dir_state.get("dir", "")) == "up")
	_set_touch_action("ui_left", want_left)
	_set_touch_action("ui_right", want_right)
	_set_touch_action("interact", want_pure_up)
	_set_touch_action("ui_up", want_up)
	_set_touch_action("ui_down", want_down)
	_set_touch_action("jump", want_jump)
	_set_touch_action("attack", want_attack)
	_set_touch_action("shield", want_shield)
	_set_touch_action("dash", want_dash)
	_set_touch_action("kyra_bijuu", want_kb)
	_set_touch_action("kyra_mode", want_km)
	_set_touch_action("kyra_mount", want_kt)


func _set_touch_action(action_name: String, pressed: bool) -> void:
	var was_pressed: bool = _touch_holding.get(action_name, false)
	if pressed == was_pressed:
		return
	_touch_holding[action_name] = pressed
	if pressed:
		Input.action_press(action_name)
	else:
		Input.action_release(action_name)


func _release_all_gameplay_touches() -> void:
	_active_touches.clear()
	_touch_order.clear()
	_dpad_finger = -1
	_dpad_dir_state = {"dir": "neutral", "vec": Vector2i.ZERO, "left": false, "right": false, "up": false, "down": false}
	if dpad_8way != null:
		dpad_8way.reset_state()
	_set_touch_action("ui_left", false)
	_set_touch_action("ui_right", false)
	_set_touch_action("interact", false)
	_set_touch_action("ui_up", false)
	_set_touch_action("ui_down", false)
	_set_touch_action("jump", false)
	_set_touch_action("attack", false)
	_set_touch_action("shield", false)
	_set_touch_action("dash", false)
	_set_touch_action("kyra_bijuu", false)
	_set_touch_action("kyra_mode", false)
	_set_touch_action("kyra_mount", false)


func _trigger_pause_toggle() -> void:
	var parent_scene := get_parent()
	if parent_scene:
		var pm := parent_scene.get_node_or_null("PauseMenu")
		if pm and pm.has_method("toggle_pause"):
			pm.toggle_pause()
			return
	# Fallback padrao usando a acao ui_cancel existente
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)


func _apply_button_visuals() -> void:
	if _tex_normal.is_empty():
		return
	if left_btn:
		left_btn.texture = _tex_pressed["left"] if _touch_holding["ui_left"] else _tex_normal["left"]
	if right_btn:
		right_btn.texture = _tex_pressed["right"] if _touch_holding["ui_right"] else _tex_normal["right"]
	if up_btn:
		up_btn.texture = _tex_pressed["up"] if _touch_holding["interact"] else _tex_normal["up"]
	if down_btn:
		down_btn.texture = _tex_pressed["down"] if _touch_holding["ui_down"] else _tex_normal["down"]
	if jump_btn:
		jump_btn.texture = _tex_pressed["jump"] if _touch_holding["jump"] else _tex_normal["jump"]
	if attack_btn:
		attack_btn.texture = _tex_pressed["attack"] if _touch_holding["attack"] else _tex_normal["attack"]
	if shield_btn:
		shield_btn.texture = _tex_pressed["shield"] if _touch_holding["shield"] else _tex_normal["shield"]
	if dash_btn:
		dash_btn.texture = _tex_pressed["dash"] if _touch_holding["dash"] else _tex_normal["dash"]
	if pause_btn:
		var pause_active := (_pause_finger != -1) or get_tree().paused
		pause_btn.texture = _tex_pressed["pause"] if pause_active else _tex_normal["pause"]
	if kyra_bijuu_btn:
		kyra_bijuu_btn.modulate = Color(1.35, 1.35, 1.35, 1.0) if _touch_holding["kyra_bijuu"] else Color.WHITE
	if kyra_mode_btn:
		kyra_mode_btn.modulate = Color(1.35, 1.35, 1.35, 1.0) if _touch_holding["kyra_mode"] else Color.WHITE
	if kyra_mount_btn:
		kyra_mount_btn.modulate = Color(1.35, 1.35, 1.35, 1.0) if _touch_holding["kyra_mount"] else Color.WHITE
