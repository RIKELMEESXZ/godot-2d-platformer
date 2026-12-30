class_name MountController
extends Node

signal mount_state_changed(mounted: bool)

const SFX_MOUNT: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_mount.wav")

const MOUNT_MAX_DISTANCE: float = 96.0
const MOUNT_SPEED_MULTIPLIER: float = 1.28
const MOUNT_JUMP_MULTIPLIER: float = 1.12
const SEAT_OFFSET_Y: float = -16.0

var is_mounted: bool = false
var _player: CharacterBody2D = null
var _pet: Node2D = null
var _player_mantle_aura: ColorRect = null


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
		_player.set_meta("kyra_speed_mult", MOUNT_SPEED_MULTIPLIER)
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
	# Desmontar automaticamente se o jogador ficar travado em transicao/morte
	if _player.input_locked:
		dismount(true)
		return
	var speed_mult := MOUNT_SPEED_MULTIPLIER * (ChakraMantle.SPEED_MULTIPLIER if mantle_active else 1.0)
	_player.set_meta("kyra_speed_mult", speed_mult)
	# Posicionar Kyra logo abaixo do protagonista (protagonista cavalgando nas costas!)
	_pet.global_position = _player.global_position + Vector2(0.0, -SEAT_OFFSET_Y)
	sync_player_mantle_aura(mantle_active)


func _ensure_player_mantle_aura() -> void:
	if not is_instance_valid(_player):
		return
	var existing := _player.get_node_or_null("ChakraMantleAura") as ColorRect
	if existing != null:
		_player_mantle_aura = existing
		return
	var aura := ColorRect.new()
	aura.name = "ChakraMantleAura"
	aura.size = Vector2(18.0, 22.0)
	aura.position = Vector2(-9.0, -14.0)
	aura.color = Color(0.99, 0.84, 0.22, 0.34)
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
