class_name MusicManager
extends Node

static var current: MusicManager = null

const BGM_MENU: AudioStreamWAV = preload("res://pastas/audio/bgm_menu.wav")
const BGM_STAGE_1: AudioStreamWAV = preload("res://pastas/audio/bgm_stage1_blue.wav")
const BGM_STAGE_2: AudioStreamWAV = preload("res://pastas/audio/bgm_stage2_crimson.wav")
const BGM_STAGE_3: AudioStreamWAV = preload("res://pastas/audio/bgm_stage3_depths.wav")
const BGM_BOSS: AudioStreamWAV = preload("res://pastas/audio/bgm_boss.wav")
const BGM_WORLD2_LUNAR: AudioStreamWAV = preload("res://pastas/audio/bgm_world2_lunar.wav")
const BGM_WORLD2_BOSS: AudioStreamWAV = preload("res://pastas/audio/bgm_world2_boss.wav")
const BGM_WORLD3_CORE: AudioStreamWAV = preload("res://pastas/audio/bgm_world3_core.wav")
const BGM_WORLD3_BOSS: AudioStreamWAV = preload("res://pastas/audio/bgm_world3_boss.wav")
const BGM_WORLD4_AQUATIC: AudioStreamWAV = preload("res://pastas/audio/bgm_world4_aquatic.wav")
const BGM_WORLD4_BOSS: AudioStreamWAV = preload("res://pastas/audio/bgm_world4_boss.wav")
const AMB_CAVERN: AudioStreamWAV = preload("res://pastas/audio/amb_cavern_drip.wav")
const AMB_LUNAR: AudioStreamWAV = preload("res://pastas/audio/amb_lunar_space.wav")
const AMB_CORE: AudioStreamWAV = preload("res://pastas/audio/amb_core_lava.wav")
const AMB_AQUATIC: AudioStreamWAV = preload("res://pastas/audio/amb_aquatic_deep.wav")

const BASE_MUSIC_DB: float = -12.0
const BASE_AMBIENT_DB: float = -21.0
const FADE_DURATION: float = 0.42

var current_track_id: String = ""
var current_ambient_id: String = ""
var _last_scene_path: String = ""
var _player_a: AudioStreamPlayer = null
var _player_b: AudioStreamPlayer = null
var _ambient_player: AudioStreamPlayer = null
var _active_player: AudioStreamPlayer = null
var _fade_tween: Tween = null
var _pending_web_unlock: bool = false


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


static func ensure(tree: SceneTree = null) -> MusicManager:
	if is_instance_valid(current):
		return current
	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("AudioManager") as MusicManager
		if existing != null:
			current = existing
			return current
		var created := MusicManager.new()
		created.name = "AudioManager"
		tree.root.add_child(created)
		current = created
		return current
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameSettings.ensure_audio_buses()
	GameSettings.load_audio_settings()

	_player_a = AudioStreamPlayer.new()
	_player_a.name = "BGMPlayerA"
	_player_a.bus = "Music"
	_player_a.volume_db = -40.0
	add_child(_player_a)

	_player_b = AudioStreamPlayer.new()
	_player_b.name = "BGMPlayerB"
	_player_b.bus = "Music"
	_player_b.volume_db = -40.0
	add_child(_player_b)

	_ambient_player = AudioStreamPlayer.new()
	_ambient_player.name = "AmbientPlayer"
	_ambient_player.bus = "Music"
	_ambient_player.volume_db = BASE_AMBIENT_DB
	add_child(_ambient_player)

	_active_player = _player_a
	_pending_web_unlock = OS.has_feature("web")


func _input(event: InputEvent) -> void:
	# Em navegadores Web, retomar a trilha no primeiro gesto caso autoplay tenha sido bloqueado
	if _pending_web_unlock and (event is InputEventKey or event is InputEventMouseButton or event is InputEventScreenTouch):
		_pending_web_unlock = false
		if not current_track_id.is_empty() and is_instance_valid(_active_player) and not _active_player.playing:
			if not GameSettings.is_music_muted() and not GameSettings.is_audio_muted():
				_active_player.play()


func _process(_delta: float) -> void:
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var scene_path := tree.current_scene.scene_file_path
	if scene_path != _last_scene_path:
		_last_scene_path = scene_path
		_sync_track_for_scene(scene_path)


func _sync_track_for_scene(scene_path: String) -> void:
	if scene_path.ends_with("stage_christmas.tscn"):
		# A Fase Especial de Natal usa seu proprio ChristmasMusicPlayer no bus Music
		stop_music()
		return
	if scene_path.ends_with("gameover.tscn") or scene_path.ends_with("journey_complete.tscn"):
		stop_music()
		return

	var target := _resolve_track_id(scene_path)
	if not target.is_empty():
		play_track(target)
	_sync_ambient_for_scene(scene_path)


func _sync_ambient_for_scene(scene_path: String) -> void:
	if _ambient_player == null:
		return
	var amb_id := ""
	var src: AudioStreamWAV = null
	if scene_path.ends_with("Main.tscn") or scene_path.ends_with("stage_2_crimson.tscn") or scene_path.ends_with("stage_3_depths.tscn"):
		amb_id = "cavern"
		src = AMB_CAVERN
	elif scene_path.contains("world2_stage"):
		amb_id = "lunar"
		src = AMB_LUNAR
	elif scene_path.contains("world3_stage"):
		amb_id = "core"
		src = AMB_CORE
	elif scene_path.contains("world4_stage"):
		amb_id = "aquatic"
		src = AMB_AQUATIC

	if amb_id.is_empty() or src == null:
		current_ambient_id = ""
		if _ambient_player.playing:
			_ambient_player.stop()
		return
	if amb_id == current_ambient_id and _ambient_player.playing:
		return
	current_ambient_id = amb_id
	var dup := src.duplicate() as AudioStreamWAV
	if dup != null:
		dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
		dup.loop_begin = 0
		dup.loop_end = int(dup.data.size() / 2)
		_ambient_player.stream = dup
		_ambient_player.volume_db = BASE_AMBIENT_DB
		_ambient_player.play()


func _resolve_track_id(scene_path: String) -> String:
	if scene_path.ends_with("Main.tscn"):
		return "stage_1"
	if scene_path.ends_with("stage_2_crimson.tscn"):
		return "stage_2"
	if scene_path.ends_with("stage_3_depths.tscn"):
		return "stage_3"
	if scene_path.ends_with("sanctuary_boss_arena.tscn"):
		return "boss"
	if scene_path.ends_with("world2_boss_arena.tscn"):
		return "world2_boss"
	if scene_path.contains("world2_stage"):
		return "world2_lunar"
	if scene_path.ends_with("world3_boss_arena.tscn"):
		return "world3_boss"
	if scene_path.contains("world3_stage"):
		return "world3_core"
	if scene_path.ends_with("world4_boss_arena.tscn"):
		return "world4_boss"
	if scene_path.contains("world4_stage"):
		return "world4_aquatic"
	if scene_path.ends_with("procedural_stage.tscn"):
		const ProcScript = preload("res://Scripts/procedural_stage.gd")
		var pb: String = ProcScript.requested_biome
		if pb == "lunar":
			return "world2_lunar"
		if pb == "core":
			return "world3_core"
		if pb == "aquatic":
			return "world4_aquatic"
		return "stage_1"
	if scene_path.ends_with("MainMenu.tscn") or scene_path.ends_with("options_menu.tscn") or scene_path.ends_with("ranking.tscn") or scene_path.ends_with("titlescream.tscn") or scene_path.ends_with("stage_select.tscn") or scene_path.ends_with("world_select.tscn"):
		return "menu"
	return ""


func _get_stream_for_id(track_id: String) -> AudioStreamWAV:
	var src: AudioStreamWAV = null
	match track_id:
		"menu":
			src = BGM_MENU
		"stage_1":
			src = BGM_STAGE_1
		"stage_2":
			src = BGM_STAGE_2
		"stage_3":
			src = BGM_STAGE_3
		"boss":
			src = BGM_BOSS
		"world2_lunar":
			src = BGM_WORLD2_LUNAR
		"world2_boss":
			src = BGM_WORLD2_BOSS
		"world3_core":
			src = BGM_WORLD3_CORE
		"world3_boss":
			src = BGM_WORLD3_BOSS
		"world4_aquatic":
			src = BGM_WORLD4_AQUATIC
		"world4_boss":
			src = BGM_WORLD4_BOSS
		_:
			return null
	if src == null:
		return null
	var dup := src.duplicate() as AudioStreamWAV
	if dup != null:
		dup.loop_mode = AudioStreamWAV.LOOP_FORWARD
		dup.loop_begin = 0
		dup.loop_end = int(dup.data.size() / 2)
	return dup


func play_track(track_id: String) -> void:
	if track_id == current_track_id and is_instance_valid(_active_player) and _active_player.playing:
		return
	var stream := _get_stream_for_id(track_id)
	if stream == null:
		return

	current_track_id = track_id
	var incoming := _player_b if _active_player == _player_a else _player_a
	var outgoing := _active_player
	_active_player = incoming

	incoming.stop()
	incoming.stream = stream
	incoming.pitch_scale = 1.0
	incoming.volume_db = -36.0
	incoming.play()

	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = create_tween().set_parallel(true)
	_fade_tween.tween_property(incoming, "volume_db", BASE_MUSIC_DB, FADE_DURATION)
	if is_instance_valid(outgoing) and outgoing.playing:
		_fade_tween.tween_property(outgoing, "volume_db", -40.0, FADE_DURATION)
		_fade_tween.chain().tween_callback(outgoing.stop)


func stop_music() -> void:
	current_track_id = ""
	current_ambient_id = ""
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	for p in [_player_a, _player_b, _ambient_player]:
		if is_instance_valid(p) and p.playing:
			p.stop()


static func set_boss_phase_intensity(phase: int) -> void:
	if not is_instance_valid(current):
		return
	if current.current_track_id != "boss" or not is_instance_valid(current._active_player):
		return
	var target_pitch := 1.0
	if phase == 2:
		target_pitch = 1.05
	elif phase >= 3:
		target_pitch = 1.11
	var tw := current.create_tween()
	tw.tween_property(current._active_player, "pitch_scale", target_pitch, 0.35)
