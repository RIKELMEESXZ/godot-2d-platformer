class_name PortalTransition
extends CanvasLayer

static var current: PortalTransition = null

signal transition_started(from_stage_id: String, target_scene: String)
signal transition_midpoint(target_scene: String)
signal transition_finished(target_scene: String)

const LIGHT_GLOW_TEX: Texture2D = preload("res://pastas/underground/light_glow.png")
const FONT_LARGE: FontFile = preload("res://pastas/ui/ui_font_large.fnt")

var fade_out_duration: float = 0.30
var fade_in_duration: float = 0.30
var midpoint_hold: float = 0.08

var is_transitioning: bool = false
var transition_count: int = 0
var peak_fade_alpha: float = 0.0

var _root: Control = null
var _fade_rect: ColorRect = null
var _vortex_glow: TextureRect = null
var _banner_label: Label = null
var _vortex_particles: CPUParticles2D = null


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null


static func ensure(tree: SceneTree = null) -> PortalTransition:
	if is_instance_valid(current):
		return current
	if tree != null and tree.root != null:
		var existing := tree.root.get_node_or_null("StageTransition") as PortalTransition
		if existing != null:
			current = existing
			return current
		var created := PortalTransition.new()
		created.name = "StageTransition"
		tree.root.add_child(created)
		current = created
		return current
	return null


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()


func _build_overlay() -> void:
	_root = Control.new()
	_root.name = "TransitionRoot"
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.visible = false
	add_child(_root)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.color = Color(0.02, 0.03, 0.08, 0.0)
	_root.add_child(_fade_rect)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(360, 120)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(holder)

	_vortex_glow = TextureRect.new()
	_vortex_glow.name = "PortalVortex"
	_vortex_glow.texture = LIGHT_GLOW_TEX
	_vortex_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vortex_glow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_vortex_glow.custom_minimum_size = Vector2(180, 180)
	_vortex_glow.size = Vector2(180, 180)
	_vortex_glow.position = Vector2(90, -30)
	_vortex_glow.pivot_offset = Vector2(90, 90)
	_vortex_glow.modulate = Color(0.35, 0.86, 1.0, 0.0)
	_vortex_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_vortex_glow)

	_vortex_particles = CPUParticles2D.new()
	_vortex_particles.name = "PortalEnergyParticles"
	_vortex_particles.position = Vector2(180, 60)
	_vortex_particles.emitting = false
	_vortex_particles.one_shot = true
	_vortex_particles.explosiveness = 0.72
	_vortex_particles.amount = 22
	_vortex_particles.lifetime = 0.42
	_vortex_particles.spread = 180.0
	_vortex_particles.gravity = Vector2.ZERO
	_vortex_particles.initial_velocity_min = 42.0
	_vortex_particles.initial_velocity_max = 128.0
	_vortex_particles.scale_amount_min = 2.0
	_vortex_particles.scale_amount_max = 3.5
	_vortex_particles.color = Color("#7dd3fc")
	holder.add_child(_vortex_particles)

	_banner_label = Label.new()
	_banner_label.name = "BannerLabel"
	_banner_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_override("font", FONT_LARGE)
	_banner_label.add_theme_font_size_override("font_size", 16)
	_banner_label.add_theme_color_override("font_color", Color("#7dd3fc"))
	_banner_label.modulate.a = 0.0
	_banner_label.text = ""
	_banner_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(_banner_label)


func _style_for_target(target_scene: String) -> Dictionary:
	if target_scene.ends_with("Main.tscn"):
		return {"text": "FASE 1 - CAVERNA AZUL", "color": Color("#38bdf8")}
	if target_scene.ends_with("stage_2_crimson.tscn"):
		return {"text": "FASE 2 - GRUTA CARMESIM", "color": Color("#fb7185")}
	if target_scene.ends_with("stage_3_depths.tscn"):
		return {"text": "FASE 3 - PROFUNDEZAS SUBTERRÂNEAS", "color": Color("#c084fc")}
	if target_scene.ends_with("sanctuary_boss_arena.tscn"):
		return {"text": "SENHOR DO SANTUÁRIO", "color": Color("#c084fc")}
	if target_scene.ends_with("world2_boss_arena.tscn"):
		return {"text": "GUARDIÃO ORBITAL", "color": Color("#c084fc")}
	if target_scene.contains("world2_stage"):
		return {"text": "MUNDO 2 - SUPERFÍCIE LUNAR", "color": Color("#a855f7")}
	if target_scene.ends_with("world3_boss_arena.tscn"):
		return {"text": "TITÃ MAGMÁTICO", "color": Color("#f97316")}
	if target_scene.contains("world3_stage"):
		return {"text": "MUNDO 3 - NÚCLEO DA TERRA", "color": Color("#fb923c")}
	if target_scene.ends_with("world4_boss_arena.tscn"):
		return {"text": "LEVIATÃ ABISSAL", "color": Color("#06b6d4")}
	if target_scene.contains("world4_stage"):
		return {"text": "MUNDO 4 - REINO AQUÁTICO", "color": Color("#22d3ee")}
	if target_scene.ends_with("stage_christmas.tscn"):
		return {"text": "FASE ESPECIAL DE NATAL", "color": Color("#fbbf24")}
	if target_scene.ends_with("journey_complete.tscn"):
		return {"text": "SANTUÁRIO ALCANÇADO!", "color": Color("#3ddc84")}
	return {"text": "AVANÇANDO...", "color": Color("#7dd3fc")}


func begin_stage_transition(from_stage_id: String, target_scene: String, player: Node2D = null, portal_pos: Vector2 = Vector2.ZERO) -> bool:
	if is_transitioning or target_scene.is_empty():
		return false

	is_transitioning = true
	transition_count += 1
	peak_fade_alpha = 0.0
	transition_started.emit(from_stage_id, target_scene)

	# Bloquear comandos do jogador imediatamente e impedir contagem de tempo durante a transicao
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.pause_journey_timer()

	if is_instance_valid(player) and player.has_method("set_input_locked"):
		player.set_input_locked(true)

	var style := _style_for_target(target_scene)
	var accent: Color = style["color"]

	CombatVFX.play_portal_sfx(self)
	if portal_pos != Vector2.ZERO:
		CombatVFX.spawn_portal_burst(self, portal_pos, accent)
	elif is_instance_valid(player):
		CombatVFX.spawn_portal_burst(self, player.global_position, accent)

	_run_transition_sequence(target_scene, player, accent, str(style["text"]))
	return true


func _run_transition_sequence(target_scene: String, player: Node2D, accent: Color, banner_text: String) -> void:
	if _root == null:
		_build_overlay()

	_root.visible = true
	_fade_rect.color = Color(0.02, 0.03, 0.08, 0.0)
	_banner_label.text = banner_text
	_banner_label.add_theme_color_override("font_color", accent)
	_banner_label.modulate.a = 0.0
	_vortex_glow.modulate = Color(accent.r, accent.g, accent.b, 0.0)
	_vortex_glow.scale = Vector2(0.35, 0.35)
	_vortex_particles.amount = 10 if GameSettings.is_low_perf_mode() else 20
	_vortex_particles.color = accent
	_vortex_particles.restart()
	_vortex_particles.emitting = true

	# Animacao de absorcao no portal no protagonista + fade-out progressivo
	if is_instance_valid(player):
		var p_tw := create_tween().set_parallel(true)
		p_tw.tween_property(player, "modulate", Color(accent.r * 1.6, accent.g * 1.6, accent.b * 1.6, 0.0), fade_out_duration * 0.85)
		p_tw.tween_property(player, "scale", player.scale * 0.65, fade_out_duration * 0.85)

	var out_tw := create_tween().set_parallel(true)
	out_tw.tween_property(_fade_rect, "color:a", 1.0, fade_out_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	out_tw.tween_property(_vortex_glow, "modulate:a", 0.85, fade_out_duration * 0.75)
	out_tw.tween_property(_vortex_glow, "scale", Vector2(1.35, 1.35), fade_out_duration)
	out_tw.tween_property(_banner_label, "modulate:a", 1.0, fade_out_duration * 0.75)
	await out_tw.finished

	peak_fade_alpha = _fade_rect.color.a
	transition_midpoint.emit(target_scene)

	# Carregar a proxima fase SOMENTE apos concluir o fade-out
	var tree := get_tree()
	if tree == null:
		is_transitioning = false
		return
	tree.paused = false
	var err := tree.change_scene_to_file(target_scene)
	if err != OK:
		push_error("StageTransition: falha ao carregar cena %s (err=%d)" % [target_scene, err])
		_fade_rect.color.a = 0.0
		_root.visible = false
		is_transitioning = false
		return

	# Aguardar a nova cena concluir _ready() (checkpoint automatico + restauracao de 5 vidas)
	await tree.process_frame
	await tree.process_frame

	# Manter controles travados durante o fade-in da nova fase + brilho de chegada do portal
	var new_players := tree.get_nodes_in_group("player")
	for np in new_players:
		if is_instance_valid(np) and np.has_method("set_input_locked"):
			np.set_input_locked(true)
			if np is Node2D:
				CombatVFX.spawn_portal_burst(np, (np as Node2D).global_position, accent)

	if midpoint_hold > 0.0:
		await tree.create_timer(midpoint_hold, true).timeout

	# Fade-in suave na nova fase
	var in_tw := create_tween().set_parallel(true)
	in_tw.tween_property(_fade_rect, "color:a", 0.0, fade_in_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	in_tw.tween_property(_vortex_glow, "modulate:a", 0.0, fade_in_duration * 0.8)
	in_tw.tween_property(_vortex_glow, "scale", Vector2(1.8, 1.8), fade_in_duration)
	in_tw.tween_property(_banner_label, "modulate:a", 0.0, fade_in_duration * 0.75)
	await in_tw.finished

	_root.visible = false
	is_transitioning = false

	# Liberar controles SOMENTE apos a nova fase estar pronta e visivel
	for np in tree.get_nodes_in_group("player"):
		if is_instance_valid(np) and np.has_method("set_input_locked"):
			np.set_input_locked(false)

	# Iniciar cronometro da nova fase somente apos o fim da transicao
	var pm := GameProgress.ensure(tree)
	if pm:
		var next_stage_id := pm.get_stage_id_for_scene(target_scene)
		if not next_stage_id.is_empty():
			pm.begin_stage_timer(next_stage_id)

	transition_finished.emit(target_scene)
