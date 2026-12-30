class_name MountController
extends Node

signal mount_state_changed(mounted: bool)

const SFX_MOUNT: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_mount.wav")

const MOUNT_MAX_DISTANCE: float = 96.0
const MOUNT_SPEED_MULTIPLIER: float = 1.25
const MOUNT_JUMP_MULTIPLIER: float = 1.15
const SEAT_OFFSET_Y: float = -16.0

var speed_multiplier: float = MOUNT_SPEED_MULTIPLIER
var jump_multiplier: float = MOUNT_JUMP_MULTIPLIER
var mantle_aura_color: Color = Color(0.99, 0.84, 0.22, 0.34)
var is_mounted: bool = false
var _player: CharacterBody2D = null
var _pet: Node2D = null
var _player_mantle_aura: ColorRect = null


func configure_for_mascot(spec: Dictionary) -> void:
	speed_multiplier = float(spec.get("mount_speed_mult", MOUNT_SPEED_MULTIPLIER))
	jump_multiplier = float(spec.get("mount_jump_mult", MOUNT_JUMP_MULTIPLIER))
	var acc: Color = spec.get("aura_color", Color("#fbbf24"))
	mantle_aura_color = Color(acc.r, acc.g, acc.b, 0.34)
	if is_instance_valid(_player_mantle_aura):
		_player_mantle_aura.color = mantle_aura_color


func _exit_tree() -> void:
	if is_mounted and is_instance_valid(_player):
		_player.set_meta("kyra_mounted", false)
		_player.set_meta("kyra_speed_mult", 1.0)
		_player.set_meta("kyra_jump_mult", 1.0)
	is_mounted = false


func bind(player: CharacterBody2D, pet: Node2D) -> void:
	_player = player
	_pet = pet
	_ensure_player_mantle_aura()


func can_mount(evolution: PetEvolution) -> bool:
	if is_mounted or evolution == null or not evolution.is_evolved():
		return false
	if not is_instance_valid(_player) or not is_instance_valid(_pet):
		return false
	if _player.input_locked:
		return false
	return _player.global_position.distance_to(_pet.global_position) <= MOUNT_MAX_DISTANCE


func mount(evolution: PetEvolution) -> bool:
	if not can_mount(evolution):
		return false
	is_mounted = true
	if is_instance_valid(_player):
		_player.set_meta("kyra_mounted", true)
		_player.set_meta("kyra_speed_mult", speed_multiplier)
		_player.set_meta("kyra_jump_mult", jump_multiplier)
		if is_instance_valid(_pet):
			_pet.global_position = _player.global_position + Vector2(0.0, 12.0)
	_play_mount_sfx()
	mount_state_changed.emit(true)
	return true


func dismount(force: bool = false) -> bool:
	if not is_mounted:
		return false
	is_mounted = false
	if is_instance_valid(_player):
		_player.set_meta("kyra_mounted", false)
		_player.set_meta("kyra_speed_mult", 1.0)
		_player.set_meta("kyra_jump_mult", 1.0)
		if not force:
			_player.velocity.y = minf(_player.velocity.y, -110.0)
	if not force:
		_play_mount_sfx()
	sync_player_mantle_aura(false)
	mount_state_changed.emit(false)
	return true


func sync_mounted_transform(mantle_active: bool) -> void:
	if not is_mounted or not is_instance_valid(_player) or not is_instance_valid(_pet):
		sync_player_mantle_aura(false)
		return
	if _player.input_locked:
		dismount(true)
		return
	var speed_mult := speed_multiplier * (ChakraMantle.SPEED_MULTIPLIER if mantle_active else 1.0)
	_player.set_meta("kyra_speed_mult", speed_mult)
	_player.set_meta("kyra_jump_mult", jump_multiplier)
	_pet.global_position = _player.global_position + Vector2(0.0, -SEAT_OFFSET_Y)
	sync_player_mantle_aura(mantle_active)


func _ensure_player_mantle_aura() -> void:
	if not is_instance_valid(_player):
		return
	var existing := _player.get_node_or_null("ChakraMantleAura") as ColorRect
	if existing != null:
		_player_mantle_aura = existing
		_player_mantle_aura.color = mantle_aura_color
		return
	var aura := ColorRect.new()
	aura.name = "ChakraMantleAura"
	aura.size = Vector2(18.0, 22.0)
	aura.position = Vector2(-9.0, -14.0)
	aura.color = mantle_aura_color
	aura.z_index = -1
	aura.visible = false
	_player.add_child(aura)
	_player_mantle_aura = aura


func sync_player_mantle_aura(active: bool) -> void:
	_ensure_player_mantle_aura()
	if is_instance_valid(_player_mantle_aura):
		_player_mantle_aura.visible = active


func _play_mount_sfx() -> void:
	if GameSettings.is_audio_muted() or SFX_MOUNT == null or not is_instance_valid(_pet) or not _pet.is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = SFX_MOUNT
	p.bus = "SFX"
	p.volume_db = -7.0
	_pet.get_tree().current_scene.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
