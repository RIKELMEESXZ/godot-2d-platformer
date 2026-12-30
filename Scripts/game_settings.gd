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

const MUSIC_PRESETS: Array[Dictionary] = [
	{"label": "ALTO", "db": 0.0, "muted": false},
	{"label": "MÉDIO", "db": -6.0, "muted": false},
	{"label": "BAIXO", "db": -12.0, "muted": false},
	{"label": "MUDO", "db": -80.0, "muted": true},
]

const QUALITY_PRESETS: Array[Dictionary] = [
	{"label": "AUTO", "key": "auto"},
	{"label": "ALTO", "key": "high"},
	{"label": "LEVE", "key": "low"},
]

const DIFFICULTY_PRESETS: Array[Dictionary] = [
	{
		"label": "EXPLORADOR",
		"key": "explorador",
		"enemy_speed": 0.85,
		"shield_mult": 1.25,
		"invuln_mult": 1.20,
		"kyra_regen": 1.20,
		"xp_mult": 0.90,
		"gem_mult": 0.90,
	},
	{
		"label": "NORMAL",
		"key": "normal",
		"enemy_speed": 1.0,
		"shield_mult": 1.0,
		"invuln_mult": 1.0,
		"kyra_regen": 1.0,
		"xp_mult": 1.0,
		"gem_mult": 1.0,
	},
	{
		"label": "VETERANO",
		"key": "veterano",
		"enemy_speed": 1.18,
		"shield_mult": 0.85,
		"invuln_mult": 0.78,
		"kyra_regen": 0.95,
		"xp_mult": 1.35,
		"gem_mult": 1.40,
	},
]

const TOUCH_OPACITY_PRESETS: Array[Dictionary] = [
	{"label": "100 PCT", "alpha": 1.0},
	{"label": "80 PCT", "alpha": 0.80},
	{"label": "60 PCT", "alpha": 0.60},
]

static var audio_preset_index: int = 0
static var music_preset_index: int = 0
static var window_preset_index: int = 1 # Padrao 1280x720 (HD) conforme project.godot
static var quality_preset_index: int = 0 # 0=AUTO, 1=ALTO, 2=LEVE
static var difficulty_index: int = 1 # 0=EXPLORADOR, 1=NORMAL, 2=VETERANO
static var haptic_enabled: bool = true
static var kyra_enabled: bool = false # Padrao oficial v1.22.0: DESATIVADO no inicio (opcional no Menu Principal)
static var screen_shake_enabled: bool = true
static var touch_opacity_index: int = 0 # 0=100%, 1=80%, 2=60%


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


static func ensure_audio_buses() -> void:
	if AudioServer.get_bus_index("Music") < 0:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("SFX") < 0:
		var sidx := AudioServer.bus_count
		AudioServer.add_bus(sidx)
		AudioServer.set_bus_name(sidx, "SFX")
		AudioServer.set_bus_send(sidx, "Master")


static func get_music_preset_label() -> String:
	return str(MUSIC_PRESETS[clampi(music_preset_index, 0, MUSIC_PRESETS.size() - 1)]["label"])


static func is_music_muted() -> bool:
	return bool(MUSIC_PRESETS[clampi(music_preset_index, 0, MUSIC_PRESETS.size() - 1)]["muted"])


static func apply_music_preset(idx: int, persist: bool = true, custom_path: String = SETTINGS_PATH) -> void:
	ensure_audio_buses()
	music_preset_index = clampi(idx, 0, MUSIC_PRESETS.size() - 1)
	var preset: Dictionary = MUSIC_PRESETS[music_preset_index]
	var music_idx := AudioServer.get_bus_index("Music")
	if music_idx >= 0:
		AudioServer.set_bus_mute(music_idx, bool(preset["muted"]))
		AudioServer.set_bus_volume_db(music_idx, float(preset["db"]))
	if persist:
		save_audio_settings(custom_path)


static func cycle_music_preset(custom_path: String = SETTINGS_PATH) -> String:
	var next_idx := (music_preset_index + 1) % MUSIC_PRESETS.size()
	apply_music_preset(next_idx, true, custom_path)
	return get_music_preset_label()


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


static func is_mobile_web_touch() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"):
		return true
	if OS.has_feature("web"):
		var js_expr := "(() => { try { if (window.__acTouchState && window.__acTouchState.check()) return 1; if ((navigator.maxTouchPoints || 0) > 0 || (navigator.msMaxTouchPoints || 0) > 0 || ('ontouchstart' in window)) return 1; if (window.matchMedia && (window.matchMedia('(pointer: coarse)').matches || window.matchMedia('(any-pointer: coarse)').matches || window.matchMedia('(hover: none) and (any-hover: none)').matches)) return 1; return 0; } catch (e) { return 0; } })()"
		var res = JavaScriptBridge.eval(js_expr)
		return int(res) == 1
	return false


static func get_quality_preset_label() -> String:
	return str(QUALITY_PRESETS[clampi(quality_preset_index, 0, QUALITY_PRESETS.size() - 1)]["label"])


static func is_low_perf_mode() -> bool:
	var idx := clampi(quality_preset_index, 0, QUALITY_PRESETS.size() - 1)
	if idx == 2:
		return true
	if idx == 1:
		return false
	return OS.has_feature("web") and is_mobile_web_touch()


static func apply_quality_preset(idx: int, persist: bool = true, custom_path: String = SETTINGS_PATH) -> void:
	quality_preset_index = clampi(idx, 0, QUALITY_PRESETS.size() - 1)
	if persist:
		save_audio_settings(custom_path)


static func cycle_quality_preset(custom_path: String = SETTINGS_PATH) -> String:
	var next_idx := (quality_preset_index + 1) % QUALITY_PRESETS.size()
	apply_quality_preset(next_idx, true, custom_path)
	return get_quality_preset_label()


static func get_difficulty_dict() -> Dictionary:
	return DIFFICULTY_PRESETS[clampi(difficulty_index, 0, DIFFICULTY_PRESETS.size() - 1)]


static func get_difficulty_key() -> String:
	return str(get_difficulty_dict()["key"])


static func get_difficulty_label() -> String:
	return str(get_difficulty_dict()["label"])


static func apply_difficulty(idx: int, persist: bool = true, custom_path: String = SETTINGS_PATH) -> void:
	difficulty_index = clampi(idx, 0, DIFFICULTY_PRESETS.size() - 1)
	if persist:
		save_audio_settings(custom_path)


static func cycle_difficulty(custom_path: String = SETTINGS_PATH) -> String:
	var next_idx := (difficulty_index + 1) % DIFFICULTY_PRESETS.size()
	apply_difficulty(next_idx, true, custom_path)
	return get_difficulty_label()


static func get_difficulty_enemy_speed_mult() -> float:
	return float(get_difficulty_dict()["enemy_speed"])


static func get_difficulty_shield_mult() -> float:
	return float(get_difficulty_dict()["shield_mult"])


static func get_difficulty_invuln_mult() -> float:
	return float(get_difficulty_dict()["invuln_mult"])


static func get_difficulty_kyra_regen_mult() -> float:
	return float(get_difficulty_dict()["kyra_regen"])


static func get_difficulty_xp_mult() -> float:
	return float(get_difficulty_dict()["xp_mult"])


static func get_difficulty_gem_mult() -> float:
	return float(get_difficulty_dict()["gem_mult"])


static func is_kyra_enabled() -> bool:
	return kyra_enabled


static func set_kyra_enabled(enabled: bool, persist: bool = true, custom_path: String = SETTINGS_PATH) -> bool:
	kyra_enabled = enabled
	if ProgressionManager.current != null:
		ProgressionManager.current.kyra_companion_enabled = enabled
		if persist:
			ProgressionManager.current.save_progression()
	if persist:
		save_audio_settings(custom_path)
	return kyra_enabled


static func toggle_kyra_enabled(persist: bool = true, custom_path: String = SETTINGS_PATH) -> bool:
	return set_kyra_enabled(not kyra_enabled, persist, custom_path)


static func is_screen_shake_enabled() -> bool:
	return screen_shake_enabled


static func toggle_screen_shake(persist: bool = true, custom_path: String = SETTINGS_PATH) -> bool:
	screen_shake_enabled = not screen_shake_enabled
	if persist:
		save_audio_settings(custom_path)
	return screen_shake_enabled


static func get_touch_opacity() -> float:
	return float(TOUCH_OPACITY_PRESETS[clampi(touch_opacity_index, 0, TOUCH_OPACITY_PRESETS.size() - 1)]["alpha"])


static func get_touch_opacity_label() -> String:
	return str(TOUCH_OPACITY_PRESETS[clampi(touch_opacity_index, 0, TOUCH_OPACITY_PRESETS.size() - 1)]["label"])


static func cycle_touch_opacity(persist: bool = true, custom_path: String = SETTINGS_PATH) -> String:
	touch_opacity_index = (touch_opacity_index + 1) % TOUCH_OPACITY_PRESETS.size()
	if persist:
		save_audio_settings(custom_path)
	return get_touch_opacity_label()


static func trigger_haptic(duration_ms: int = 12) -> void:
	if not haptic_enabled or duration_ms <= 0:
		return
	if OS.has_feature("web") and is_mobile_web_touch():
		JavaScriptBridge.eval("try { if (navigator && navigator.vibrate) navigator.vibrate(%d); } catch (e) {}" % clampi(duration_ms, 5, 45))


static func save_audio_settings(custom_path: String = SETTINGS_PATH) -> bool:
	var data := {
		"version": 3,
		"audio_preset_index": clampi(audio_preset_index, 0, AUDIO_PRESETS.size() - 1),
		"music_preset_index": clampi(music_preset_index, 0, MUSIC_PRESETS.size() - 1),
		"quality_preset_index": clampi(quality_preset_index, 0, QUALITY_PRESETS.size() - 1),
		"difficulty_index": clampi(difficulty_index, 0, DIFFICULTY_PRESETS.size() - 1),
		"haptic_enabled": haptic_enabled,
		"kyra_enabled": kyra_enabled,
		"screen_shake_enabled": screen_shake_enabled,
		"touch_opacity_index": clampi(touch_opacity_index, 0, TOUCH_OPACITY_PRESETS.size() - 1),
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
		apply_music_preset(0, false)
		quality_preset_index = 0
		haptic_enabled = true
		kyra_enabled = false
		screen_shake_enabled = true
		touch_opacity_index = 0
		return false

	var json := JSON.new()
	if json.parse(raw_text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		apply_audio_preset(0, false)
		apply_music_preset(0, false)
		quality_preset_index = 0
		haptic_enabled = true
		kyra_enabled = false
		screen_shake_enabled = true
		touch_opacity_index = 0
		return false

	var dict: Dictionary = json.data
	var loaded_idx := clampi(int(dict.get("audio_preset_index", 0)), 0, AUDIO_PRESETS.size() - 1)
	apply_audio_preset(loaded_idx, false)
	var loaded_music_idx := clampi(int(dict.get("music_preset_index", 0)), 0, MUSIC_PRESETS.size() - 1)
	apply_music_preset(loaded_music_idx, false)
	quality_preset_index = clampi(int(dict.get("quality_preset_index", 0)), 0, QUALITY_PRESETS.size() - 1)
	difficulty_index = clampi(int(dict.get("difficulty_index", 1)), 0, DIFFICULTY_PRESETS.size() - 1)
	haptic_enabled = bool(dict.get("haptic_enabled", true))
	kyra_enabled = bool(dict.get("kyra_enabled", false))
	screen_shake_enabled = bool(dict.get("screen_shake_enabled", true))
	touch_opacity_index = clampi(int(dict.get("touch_opacity_index", 0)), 0, TOUCH_OPACITY_PRESETS.size() - 1)
	return true
