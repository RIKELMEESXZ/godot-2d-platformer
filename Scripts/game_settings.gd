class_name GameSettings
extends RefCounted

const WINDOW_PRESETS: Array[Dictionary] = [
	{"label": "640x320 (1X)", "size": Vector2i(640, 320)},
	{"label": "1280x720 (HD)", "size": Vector2i(1280, 720)},
	{"label": "1920x1080 (FHD)", "size": Vector2i(1920, 1080)},
]

static var window_preset_index: int = 1 # Padrao 1280x720 (HD) conforme project.godot


static func is_web() -> bool:
	return OS.has_feature("web")


static func is_fullscreen() -> bool:
	var mode := DisplayServer.window_get_mode()
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


static func toggle_fullscreen() -> bool:
	if is_fullscreen():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		if not is_web():
			apply_window_preset(window_preset_index)
		return false
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return true


static func get_current_window_preset_label() -> String:
	return WINDOW_PRESETS[clampi(window_preset_index, 0, WINDOW_PRESETS.size() - 1)]["label"]


static func cycle_window_preset() -> String:
	if is_web() or is_fullscreen():
		return get_current_window_preset_label()
	window_preset_index = (window_preset_index + 1) % WINDOW_PRESETS.size()
	apply_window_preset(window_preset_index)
	return get_current_window_preset_label()


static func apply_window_preset(idx: int) -> void:
	window_preset_index = clampi(idx, 0, WINDOW_PRESETS.size() - 1)
	if is_web() or is_fullscreen():
		return
	var target_size: Vector2i = WINDOW_PRESETS[window_preset_index]["size"]
	DisplayServer.window_set_size(target_size)
	# Centralizar janela no monitor atual quando em modo janela
	var screen_idx := DisplayServer.window_get_current_screen()
	var usable := DisplayServer.screen_get_usable_rect(screen_idx)
	if usable.size.x >= target_size.x and usable.size.y >= target_size.y:
		var centered := usable.position + (usable.size - target_size) / 2
		DisplayServer.window_set_position(centered)


static func is_integer_scale(win: Window) -> bool:
	if win == null:
		return true
	return win.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_INTEGER


static func toggle_scale_mode(win: Window) -> bool:
	if win == null:
		return true
	if is_integer_scale(win):
		win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
		return false
	else:
		win.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
		return true


static func is_vsync_enabled() -> bool:
	return DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED


static func toggle_vsync() -> bool:
	if is_web():
		return true
	if is_vsync_enabled():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		return false
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
		return true
