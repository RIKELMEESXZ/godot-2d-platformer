class_name GameSettings
extends RefCounted

const SETTINGS_PATH: String = "user://settings.json"
const WEB_SETTINGS_KEY: String = "android_cavern_settings_v1"

const AUDIO_PRESETS: Array[Dictionary] = [
	{"label": "ALTO", "db": 0.0, "muted": false},
	{"label": "MÉDIO", "db": -6.0, "muted": false},
	{"label": "MUDO", "db": -80.0, "muted": true},
]

const WINDOW_PRESETS: Array[Dictionary] = [
	{"label": "640x320 (1X)", "size": Vector2i(640, 320)},
	{"label": "1280x720 (HD)", "size": Vector2i(1280, 720)},
	{"label": "1920x1080 (FHD)", "size": Vector2i(1920, 1080)},
]

static var audio_preset_index: int = 0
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


static func get_audio_preset_label() -> String:
	return AUDIO_PRESETS[clampi(audio_preset_index, 0, AUDIO_PRESETS.size() - 1)]["label"]


static func is_audio_muted() -> bool:
	return bool(AUDIO_PRESETS[clampi(audio_preset_index, 0, AUDIO_PRESETS.size() - 1)]["muted"])


static func apply_audio_preset(idx: int, persist: bool = true, custom_path: String = SETTINGS_PATH) -> void:
	audio_preset_index = clampi(idx, 0, AUDIO_PRESETS.size() - 1)
	var preset: Dictionary = AUDIO_PRESETS[audio_preset_index]
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, bool(preset["muted"]))
		AudioServer.set_bus_volume_db(master_idx, float(preset["db"]))
	if persist:
		save_audio_settings(custom_path)


static func cycle_audio_preset(custom_path: String = SETTINGS_PATH) -> String:
	var next_idx := (audio_preset_index + 1) % AUDIO_PRESETS.size()
	apply_audio_preset(next_idx, true, custom_path)
	return get_audio_preset_label()


static func save_audio_settings(custom_path: String = SETTINGS_PATH) -> bool:
	var data := {
		"version": 1,
		"audio_preset_index": clampi(audio_preset_index, 0, AUDIO_PRESETS.size() - 1),
	}
	var json_text := JSON.stringify(data, "\t")
	if json_text.is_empty():
		return false

	var file := FileAccess.open(custom_path, FileAccess.WRITE)
	if file != null:
		file.store_string(json_text)
		file.flush()
		file.close()
	elif not is_web():
		return false

	if is_web() and custom_path == SETTINGS_PATH:
		var safe_val := JSON.stringify(json_text)
		JavaScriptBridge.eval("try { window.localStorage.setItem('%s', %s); } catch (e) {}" % [WEB_SETTINGS_KEY, safe_val])
	return true


static func load_audio_settings(custom_path: String = SETTINGS_PATH) -> bool:
	var raw_text := ""
	if FileAccess.file_exists(custom_path):
		var file := FileAccess.open(custom_path, FileAccess.READ)
		if file != null:
			raw_text = file.get_as_text()
			file.close()

	if raw_text.is_empty() and is_web() and custom_path == SETTINGS_PATH:
		var res = JavaScriptBridge.eval("(() => { try { return window.localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % WEB_SETTINGS_KEY)
		raw_text = str(res) if res != null else ""

	if raw_text.is_empty():
		apply_audio_preset(0, false)
		return false

	var json := JSON.new()
	if json.parse(raw_text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		apply_audio_preset(0, false)
		return false

	var dict: Dictionary = json.data
	var loaded_idx := clampi(int(dict.get("audio_preset_index", 0)), 0, AUDIO_PRESETS.size() - 1)
	apply_audio_preset(loaded_idx, false)
	return true
