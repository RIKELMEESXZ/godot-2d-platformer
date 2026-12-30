class_name PetController
extends Node2D

signal state_changed(state_label: String)
signal teleported_to_player

const TEX_PET: Texture2D = preload("res://pastas/kyra/kyra_pet_3d.png")
const TEX_BARYON: Texture2D = preload("res://pastas/kyra/kyra_baryon_3d.png")
const TEX_MOUNT: Texture2D = preload("res://pastas/kyra/kyra_mount_3d.png")
const TEX_MANTLE: Texture2D = preload("res://pastas/kyra/kyra_mantle_3d.png")
const TEX_IGNIS: Texture2D = preload("res://pastas/mascots/ignis_sheet.png")
const TEX_BOREAL: Texture2D = preload("res://pastas/mascots/boreal_sheet.png")
const TEX_ASTRAL: Texture2D = preload("res://pastas/mascots/astral_sheet.png")
const SFX_EVOLVE: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_evolve.wav")
const SFX_MANTLE: AudioStreamWAV = preload("res://pastas/audio/sfx_kyra_mantle.wav")

const FOLLOW_OFFSET_X: float = 26.0
const FOLLOW_SMOOTH: float = 6.8
const RECOVERY_TELEPORT_DIST: float = 190.0
const PET_BASE_SCALE: Vector2 = Vector2(0.56, 0.56)
const MOUNT_BASE_SCALE: Vector2 = Vector2(0.68, 0.68)
const PIXEL_PET_SCALE: Vector2 = Vector2(0.95, 0.95)
const PIXEL_MOUNT_SCALE: Vector2 = Vector2(1.24, 1.24)

@export var current_biome: String = "cavern"
@export var mascot_id: String = "kyra"

@onready var sprite: Sprite2D = $Sprite2D
@onready var aura_particles: CPUParticles2D = $AuraParticles

var mascot_spec: Dictionary = {}
var energy: NaturalEnergy = null
var evolution: PetEvolution = null
var abilities: PetAbilities = null
var mount_ctrl: MountController = null
var mantle: ChakraMantle = null

var player: CharacterBody2D = null
var facing_dir: float = 1.0
var _time: float = 0.0
var _is_moving: bool = false
var _last_state_label: String = ""
var is_sensing_secret: bool = false


func _ready() -> void:
	add_to_group("kyra_pet")
	add_to_group("active_mascot")

	var pm := GameProgress.ensure(get_tree())
	if (mascot_id.is_empty() or mascot_id == "none") and pm != null and pm.has_active_mascot():
		mascot_id = pm.get_active_mascot_id()
	if not CustomizationCatalog.has_mascot(mascot_id):
		mascot_id = "kyra"
	mascot_spec = CustomizationCatalog.get_mascot(mascot_id)

	energy = NaturalEnergy.new()
	energy.name = "NaturalEnergy"
	add_child(energy)

	evolution = PetEvolution.new()
	evolution.name = "PetEvolution"
	add_child(evolution)

	abilities = PetAbilities.new()
	abilities.name = "PetAbilities"
	abilities.mascot_id = mascot_id
	add_child(abilities)

	mount_ctrl = MountController.new()
	mount_ctrl.name = "MountController"
	mount_ctrl.configure_for_mascot(mascot_spec)
	add_child(mount_ctrl)

	mantle = ChakraMantle.new()
	mantle.name = "ChakraMantle"
	add_child(mantle)

	evolution.evolution_started.connect(_on_evolution_started)
	evolution.evolution_completed.connect(_on_evolution_completed)
	abilities.baryon_activated.connect(_sync_visual_form)
	abilities.baryon_deactivated.connect(_sync_visual_form)
	mantle.mantle_activated.connect(_on_mantle_activated)
	mantle.mantle_deactivated.connect(_sync_visual_form)
	mount_ctrl.mount_state_changed.connect(_on_mount_state_changed)

	var init_energy := pm.kyra_energy if pm else 35.0
	var init_evolved := pm.kyra_evolved if pm else false
	var init_coins := pm.kyra_evolution_coins if pm else 0

	energy.setup(init_energy, current_biome)
	evolution.setup(init_evolved, init_coins)

	player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if is_instance_valid(player):
		global_position = player.global_position + Vector2(-FOLLOW_OFFSET_X, -2.0)
		mount_ctrl.bind(player, self)
	_sync_visual_form()


func bind_player(p: CharacterBody2D, biome: String = "cavern") -> void:
	player = p
	current_biome = biome
	if energy:
		energy.current_biome = biome
	if is_instance_valid(player):
		global_position = player.global_position + Vector2(-FOLLOW_OFFSET_X, -2.0)
		if mount_ctrl:
			mount_ctrl.bind(player, self)
	_sync_visual_form()


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player") as CharacterBody2D
		if is_instance_valid(player) and mount_ctrl:
			mount_ctrl.bind(player, self)
		return

	evolution.tick(delta)
	abilities.tick(delta, energy)
	mantle.tick(delta)
	energy.tick_passive(delta, abilities.is_baryon_active)

	if player.input_locked:
		# Durante portais/transicoes, desmontar com seguranca e acompanhar suavemente sem travar em paredes/portais
		if mount_ctrl.is_mounted:
			mount_ctrl.dismount(true)
		global_position = global_position.lerp(player.global_position + Vector2(-facing_dir * 16.0, -4.0), 1.0 - exp(-8.0 * delta))
		_update_animation()
		queue_redraw()
		return

	_handle_player_commands()

	if mount_ctrl.is_mounted:
		facing_dir = 1.0 if player.look_dir.x >= 0.0 else -1.0
		_is_moving = absf(player.velocity.x) > 10.0
		mount_ctrl.sync_mounted_transform(mantle.is_active)
	else:
		_update_companion_follow(delta)
		mount_ctrl.sync_player_mantle_aura(mantle.is_active)

	_update_animation()
	_update_secret_sense()
	queue_redraw()
	_sync_progress_snapshot()


func _handle_player_commands() -> void:
	var aim := Vector2(facing_dir, 0.0)
	if is_instance_valid(player) and absf(player.look_dir.x) > 0.1:
		aim = Vector2(signf(player.look_dir.x), 0.0)

	if InputMap.has_action("kyra_bijuu") and Input.is_action_just_pressed("kyra_bijuu"):
		abilities.cast_bijuu_bomb(global_position + Vector2(0.0, -8.0), aim, energy, mantle, self)

	if InputMap.has_action("kyra_super") and Input.is_action_just_pressed("kyra_super"):
		abilities.cast_super_bijuu(global_position + Vector2(0.0, -8.0), aim, energy, mantle, self)

	if InputMap.has_action("kyra_shockwave") and Input.is_action_just_pressed("kyra_shockwave"):
		abilities.cast_shockwave(global_position, energy, mantle, self)

	if InputMap.has_action("kyra_mode") and Input.is_action_just_pressed("kyra_mode"):
		activate_special_mode()

	if InputMap.has_action("kyra_mount") and Input.is_action_just_pressed("kyra_mount"):
		toggle_mount()


func activate_special_mode() -> bool:
	if evolution.is_evolved():
		return mantle.activate(evolution, energy, abilities.is_baryon_active)
	return abilities.activate_baryon(evolution, energy, mantle, self)


func toggle_mount() -> bool:
	if not evolution.is_evolved():
		return false
	if mount_ctrl.is_mounted:
		return mount_ctrl.dismount(false)
	return mount_ctrl.mount(evolution)


func force_safe_dismount() -> void:
	if mount_ctrl and mount_ctrl.is_mounted:
		mount_ctrl.dismount(true)


func recover_to_player() -> void:
	force_safe_dismount()
	if not is_instance_valid(player):
		return
	var p_face := 1.0 if player.look_dir.x >= 0.0 else -1.0
	facing_dir = p_face
	global_position = player.global_position + Vector2(-p_face * FOLLOW_OFFSET_X, -4.0)
	teleported_to_player.emit()


func absorb_natural_energy(amount: float, biome: String = "") -> float:
	if energy == null:
		return 0.0
	var gained := energy.absorb(amount, biome if not biome.is_empty() else current_biome)
	_sync_progress_snapshot()
	return gained


func on_coin_collected(amount: int = 1) -> bool:
	if evolution == null:
		return false
	if energy != null:
		energy.absorb(float(amount) * 2.5, current_biome)
	var started := evolution.add_coin_progress(amount)
	_sync_progress_snapshot()
	return started


func try_defensive_counter(attacker_pos: Vector2) -> bool:
	if not is_instance_valid(player):
		return false
	var defending: bool = player.has_method("is_shielding") and player.is_shielding()
	var orb := abilities.trigger_defensive_counter(global_position + Vector2(0.0, -8.0), attacker_pos, defending, energy, self)
	return orb != null


func try_mantle_absorb() -> bool:
	if mantle != null and mantle.try_absorb_impact():
		CombatVFX.spawn_portal_burst(self, global_position, mascot_spec.get("aura_color", Color("#fbbf24")))
		return true
	return false


func _update_companion_follow(delta: float) -> void:
	if not is_instance_valid(player):
		return
	var p_face := 1.0 if player.look_dir.x >= 0.0 else -1.0
	var target := player.global_position + Vector2(-p_face * FOLLOW_OFFSET_X, -4.0 + sin(_time * 2.6) * 2.2)
	var dist := global_position.distance_to(player.global_position)
	var fell_below_player := (global_position.y - player.global_position.y) > 48.0

	if dist > RECOVERY_TELEPORT_DIST or fell_below_player:
		global_position = target
		CombatVFX.spawn_portal_burst(self, global_position, mascot_spec.get("accent", NaturalEnergy.get_biome_color(current_biome)))
		teleported_to_player.emit()
		return

	var follow_rate := FOLLOW_SMOOTH * (PetAbilities.BARYON_SPEED_MULT if abilities.is_baryon_active else 1.0)
	var prev := global_position
	global_position = global_position.lerp(target, 1.0 - exp(-follow_rate * delta))
	var moved := global_position - prev
	_is_moving = moved.length() > 0.35
	if absf(moved.x) > 0.25:
		facing_dir = signf(moved.x)
	else:
		facing_dir = p_face


func _update_animation() -> void:
	if sprite == null:
		return
	sprite.flip_h = (facing_dir < 0.0)
	var fps := 8.0 if _is_moving else 4.0
	if abilities.is_baryon_active or mantle.is_active:
		fps = 10.0
	var col_idx := int(_time * fps) % 4
	if mascot_id == "kyra":
		sprite.frame = col_idx
	else:
		var row_offset := 4 if (evolution != null and evolution.is_evolved()) else 0
		sprite.frame = row_offset + col_idx


func _draw() -> void:
	# Sombra suave de contato para leitura de profundidade sem custo de textura
	var sw := 8.5 if (evolution != null and evolution.is_evolved()) else 6.0
	draw_rect(Rect2(-sw, 1.5, sw * 2.0, 2.0), Color(0.0, 0.0, 0.0, 0.28))

	var accent: Color = mascot_spec.get("accent", Color("#ff9838"))
	if abilities and abilities.is_baryon_active:
		accent = Color("#ef4444")
	elif mantle and mantle.is_active:
		accent = Color("#fbbf24")
	var evolved := evolution != null and evolution.is_evolved()
	var dir_sign := -facing_dir

	if mascot_id == "kyra":
		var base_len := 24.0 if evolved else 16.0
		for i: int in range(9):
			var spread := -0.78 + float(i) * 0.195
			var sway := sin(_time * (5.2 if (abilities and abilities.is_baryon_active) else 3.2) + float(i) * 0.65) * 0.14
			var ang := spread + sway
			var p0 := Vector2(dir_sign * 6.0, -4.0)
			var p1 := p0 + Vector2(dir_sign * cos(ang) * base_len, sin(ang) * base_len - 4.0)
			var alpha := 0.75 if (mantle and mantle.is_active) or (abilities and abilities.is_baryon_active) else 0.42
			draw_line(p0, p1, Color(accent.r, accent.g, accent.b, alpha), 2.0)
	elif mascot_id == "ignis":
		var rad := 17.0 if evolved else 12.0
		for i: int in range(5):
			var ang := _time * 4.5 + float(i) * (TAU / 5.0)
			var pt := Vector2(cos(ang) * rad, -8.0 + sin(ang) * (rad * 0.55))
			draw_circle(pt, 2.2 if evolved else 1.7, Color(accent.r, accent.g, accent.b, 0.72))
	elif mascot_id == "boreal":
		var rad := 18.0 if evolved else 13.0
		draw_arc(Vector2(0.0, -8.0), rad, _time * 1.6, _time * 1.6 + TAU * 0.75, 16, Color(accent.r, accent.g, accent.b, 0.55), 1.6)
	elif mascot_id == "astral":
		var rad := 19.0 if evolved else 14.0
		draw_arc(Vector2(0.0, -8.0), rad, -_time * 2.2, -_time * 2.2 + TAU * 0.85, 18, Color(accent.r, accent.g, accent.b, 0.62), 1.8)
		for i: int in range(4):
			var ang := _time * 3.4 + float(i) * (TAU / 4.0)
			draw_circle(Vector2(cos(ang) * rad, -8.0 + sin(ang) * (rad * 0.5)), 1.9, Color("#fef08a"))

	if is_sensing_secret:
		var sy: float = -34.0 + sin(_time * 7.0) * 2.5
		var pulse_c := Color("#38bdf8") if int(_time * 6.0) % 2 == 0 else Color("#fbbf24")
		draw_circle(Vector2(0.0, sy), 6.5, Color(0.04, 0.08, 0.18, 0.85))
		draw_arc(Vector2(0.0, sy), 6.5, 0.0, TAU, 14, pulse_c, 1.5)
		draw_line(Vector2(0.0, sy - 3.5), Vector2(0.0, sy + 1.0), pulse_c, 2.0)
		draw_circle(Vector2(0.0, sy + 3.2), 1.2, pulse_c)


func _update_secret_sense() -> void:
	is_sensing_secret = false
	if not is_inside_tree():
		return
	for sz in get_tree().get_nodes_in_group("secret_zone"):
		if is_instance_valid(sz) and sz is Node2D and sz.get("discovered") == false:
			if (sz as Node2D).global_position.distance_to(global_position) <= 165.0:
				is_sensing_secret = true
				return


func _on_evolution_started() -> void:
	if abilities and abilities.is_baryon_active:
		abilities.deactivate_baryon()
	CombatVFX.spawn_portal_burst(self, global_position, Color("#fbbf24"))
	_play_sfx(SFX_EVOLVE, -3.5)
	if sprite:
		var target_sc := MOUNT_BASE_SCALE if mascot_id == "kyra" else PIXEL_MOUNT_SCALE
		var tw := create_tween()
		tw.tween_property(sprite, "scale", target_sc * 1.18, 0.45)
		tw.tween_property(sprite, "scale", target_sc, 0.35)
	_sync_visual_form()


func _on_evolution_completed() -> void:
	CombatVFX.spawn_portal_burst(self, global_position, Color("#3ddc84"))
	_sync_visual_form()
	_sync_progress_snapshot()


func _on_mantle_activated() -> void:
	CombatVFX.spawn_portal_burst(self, global_position, Color("#fbbf24"))
	_play_sfx(SFX_MANTLE, -4.0)
	_sync_visual_form()


func _on_mount_state_changed(_mounted: bool) -> void:
	_sync_visual_form()


func _get_custom_mascot_texture() -> Texture2D:
	match mascot_id:
		"ignis":
			return TEX_IGNIS
		"boreal":
			return TEX_BOREAL
		"astral":
			return TEX_ASTRAL
		_:
			return TEX_PET


func _sync_visual_form() -> void:
	if sprite == null:
		return
	var evolved := evolution != null and evolution.is_evolved()
	var baryon := abilities != null and abilities.is_baryon_active
	var m_active := mantle != null and mantle.is_active

	if mascot_id == "kyra":
		sprite.hframes = 4
		sprite.vframes = 1
		sprite.self_modulate = Color.WHITE
		if evolved:
			sprite.texture = TEX_MANTLE if m_active else TEX_MOUNT
			sprite.scale = MOUNT_BASE_SCALE
			sprite.position = Vector2(0.0, -18.0)
		else:
			sprite.texture = TEX_BARYON if baryon else TEX_PET
			sprite.scale = PET_BASE_SCALE
			sprite.position = Vector2(0.0, -10.0)
	else:
		sprite.texture = _get_custom_mascot_texture()
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.hframes = 4
		sprite.vframes = 2
		if evolved:
			sprite.scale = PIXEL_MOUNT_SCALE
			sprite.position = Vector2(0.0, -16.0)
		else:
			sprite.scale = PIXEL_PET_SCALE
			sprite.position = Vector2(0.0, -10.0)
		if baryon:
			sprite.self_modulate = Color(1.30, 0.72, 0.65, 1.0)
		elif m_active:
			sprite.self_modulate = Color(1.25, 1.16, 0.75, 1.0)
		else:
			sprite.self_modulate = Color.WHITE

	if aura_particles:
		aura_particles.emitting = baryon or m_active or (evolution != null and evolution.is_evolving())
		if baryon:
			aura_particles.color = Color(1.0, 0.35, 0.12, 0.85)
		elif m_active:
			aura_particles.color = Color(0.99, 0.84, 0.22, 0.88)
		else:
			aura_particles.color = mascot_spec.get("aura_color", NaturalEnergy.get_biome_color(current_biome))

	var lbl := get_status_label()
	if lbl != _last_state_label:
		_last_state_label = lbl
		state_changed.emit(lbl)


func get_status_label() -> String:
	if evolution != null and evolution.is_evolving():
		return "EVOLUINDO..."
	if mantle != null and mantle.is_active:
		return "MANTO ATIVO"
	if abilities != null and abilities.is_baryon_active:
		return "MODO BARYON" if mascot_id == "kyra" else "FÚRIA ESPIRITUAL"
	if mount_ctrl != null and mount_ctrl.is_mounted:
		return "MONTARIA ATIVA"
	if evolution != null and evolution.is_evolved():
		return "MONTARIA PRONTA"
	return "MASCOTE"


func _sync_progress_snapshot() -> void:
	var pm := GameProgress.current
	if pm == null:
		return
	pm.kyra_energy = energy.current_energy if energy else pm.kyra_energy
	pm.kyra_evolved = evolution.is_evolved() if evolution else pm.kyra_evolved
	pm.kyra_evolution_coins = evolution.evolution_coins if evolution else pm.kyra_evolution_coins


func _play_sfx(stream: AudioStreamWAV, vol_db: float) -> void:
	if GameSettings.is_audio_muted() or stream == null or not is_inside_tree():
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = "SFX"
	p.volume_db = vol_db
	get_tree().current_scene.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
