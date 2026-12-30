class_name BiomeAtmosphere25D
extends Node2D

var biome: String = "cavern"
var _time: float = 0.0
var _player: Node2D = null
var _low_perf: bool = false
var _vignette_layer: CanvasLayer = null
var _vignette_node: _BiomeVignetteOverlay = null


static func infer_biome(scene: Node) -> String:
	if scene == null:
		return "cavern"
	var p: String = scene.scene_file_path
	if p.contains("stage_christmas"):
		return "christmas"
	if p.contains("stage_2_crimson"):
		return "crimson"
	if p.contains("stage_3_depths") or p.contains("sanctuary_boss"):
		return "depths"
	if p.contains("world2"):
		return "lunar"
	if p.contains("world3"):
		return "core"
	if p.contains("world4"):
		return "aquatic"
	if p.ends_with("procedural_stage.tscn") and "active_biome" in scene:
		return str(scene.active_biome)
	return "cavern"


static func attach_to_stage(stage: Node, player: Node2D) -> BiomeAtmosphere25D:
	if stage == null:
		return null
	var existing := stage.get_node_or_null("BiomeAtmosphere25D")
	if existing is BiomeAtmosphere25D:
		return existing as BiomeAtmosphere25D
	var inst := BiomeAtmosphere25D.new()
	inst.name = "BiomeAtmosphere25D"
	inst.biome = infer_biome(stage)
	inst._player = player
	inst.z_index = -1
	stage.call_deferred("add_child", inst)
	return inst


func _ready() -> void:
	add_to_group("biome_atmosphere_25d")
	_low_perf = GameSettings.is_low_perf_mode()
	_setup_screen_atmosphere()


func _setup_screen_atmosphere() -> void:
	if _vignette_layer != null:
		return
	_vignette_layer = CanvasLayer.new()
	_vignette_layer.name = "AtmosphereOverlay25D"
	_vignette_layer.layer = 5
	add_child(_vignette_layer)

	_vignette_node = _BiomeVignetteOverlay.new()
	_vignette_node.name = "BiomeOverlayDraw"
	_vignette_node.biome = biome
	_vignette_node.low_perf = _low_perf
	_vignette_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_layer.add_child(_vignette_node)


func _process(delta: float) -> void:
	_time += delta
	var cur_low := GameSettings.is_low_perf_mode()
	if cur_low != _low_perf:
		_low_perf = cur_low
		if is_instance_valid(_vignette_node):
			_vignette_node.low_perf = _low_perf
	if is_instance_valid(_vignette_node):
		_vignette_node.anim_time = _time
		_vignette_node.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# 1. Sombras de contato 2.5D sob protagonista, Kyra, inimigos, chefes e baus
	var tree := get_tree()
	if tree == null:
		return

	if is_instance_valid(_player):
		var grounded := _player is CharacterBody2D and (_player as CharacterBody2D).is_on_floor()
		var sc := 1.0 if grounded else 0.72
		var alpha := 0.42 if grounded else 0.22
		_draw_contact_shadow(_player.global_position + Vector2(0.0, 9.0), 13.0 * sc, alpha)

	var kpet := tree.get_first_node_in_group("kyra_pet")
	if is_instance_valid(kpet) and kpet is Node2D:
		_draw_contact_shadow((kpet as Node2D).global_position + Vector2(0.0, 12.0), 12.0, 0.30)

	for e: Node in tree.get_nodes_in_group("enemy"):
		if is_instance_valid(e) and e is Node2D:
			var en := e as Node2D
			var is_boss := en.is_in_group("boss")
			var rad := 28.0 if is_boss else 11.0
			var y_off := 20.0 if is_boss else 9.0
			_draw_contact_shadow(en.global_position + Vector2(0.0, y_off), rad, 0.44 if is_boss else 0.34)

	for ch: Node in tree.get_nodes_in_group("treasure_chest"):
		if is_instance_valid(ch) and ch is Node2D:
			_draw_contact_shadow((ch as Node2D).global_position + Vector2(0.0, 1.0), 13.0, 0.36)

	# 2. Raios volumetricos sutis ancorados ao redor do protagonista no mundo 2.5D
	if _low_perf or not is_instance_valid(_player):
		return
	var cx := floorf(_player.global_position.x / 220.0) * 220.0
	var ray_col := _get_ray_color()
	for i: int in range(-1, 3):
		var bx := cx + float(i) * 220.0 + sin(_time * 0.45 + float(i)) * 12.0
		var top_y := _player.global_position.y - 210.0
		var bot_y := _player.global_position.y + 110.0
		var pulse := 0.72 + 0.28 * sin(_time * 1.15 + float(i) * 1.7)
		var col := Color(ray_col.r, ray_col.g, ray_col.b, ray_col.a * pulse)
		var poly := PackedVector2Array([
			Vector2(bx - 14.0, top_y),
			Vector2(bx + 18.0, top_y),
			Vector2(bx + 62.0, bot_y),
			Vector2(bx + 14.0, bot_y),
		])
		draw_colored_polygon(poly, col)


func _draw_contact_shadow(world_pos: Vector2, radius: float, alpha: float) -> void:
	var local_p := to_local(world_pos)
	draw_set_transform(local_p, 0.0, Vector2(1.0, 0.32))
	draw_circle(Vector2.ZERO, radius, Color(0.0, 0.0, 0.0, alpha))
	draw_circle(Vector2.ZERO, radius * 0.60, Color(0.0, 0.0, 0.0, alpha * 0.55))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _get_ray_color() -> Color:
	match biome:
		"crimson":
			return Color(0.95, 0.34, 0.46, 0.055)
		"depths":
			return Color(0.64, 0.48, 0.98, 0.060)
		"lunar":
			return Color(0.76, 0.80, 1.0, 0.050)
		"core":
			return Color(1.0, 0.52, 0.16, 0.062)
		"aquatic":
			return Color(0.24, 0.92, 1.0, 0.072)
		"christmas":
			return Color(1.0, 0.92, 0.62, 0.058)
		_:
			return Color(0.38, 0.82, 1.0, 0.058)


class _BiomeVignetteOverlay extends Control:
	var biome: String = "cavern"
	var low_perf: bool = false
	var anim_time: float = 0.0

	func _draw() -> void:
		var sz := size
		if sz.x <= 1.0 or sz.y <= 1.0:
			return
		# Vinheta atmosferica 2.5D nas bordas superior/inferior para profundidade cinematografica sem prejudicar legibilidade
		var top_col := Color(0.02, 0.05, 0.12, 0.24)
		var bot_col := Color(0.01, 0.03, 0.08, 0.28)
		match biome:
			"crimson":
				top_col = Color(0.14, 0.02, 0.06, 0.24)
				bot_col = Color(0.10, 0.02, 0.05, 0.28)
			"depths":
				top_col = Color(0.06, 0.02, 0.14, 0.28)
				bot_col = Color(0.03, 0.01, 0.09, 0.30)
			"lunar":
				top_col = Color(0.03, 0.03, 0.12, 0.20)
				bot_col = Color(0.05, 0.04, 0.14, 0.22)
			"core":
				var heat := 0.20 + 0.05 * sin(anim_time * 3.1)
				top_col = Color(0.12, 0.03, 0.01, 0.20)
				bot_col = Color(0.95, 0.28, 0.04, heat)
			"aquatic":
				top_col = Color(0.04, 0.42, 0.56, 0.16)
				bot_col = Color(0.01, 0.10, 0.18, 0.32)
			"christmas":
				top_col = Color(0.04, 0.10, 0.22, 0.18)
				bot_col = Color(0.18, 0.12, 0.04, 0.14)

		draw_rect(Rect2(0.0, 0.0, sz.x, 18.0), top_col, true)
		draw_rect(Rect2(0.0, sz.y - 22.0, sz.x, 22.0), bot_col, true)

		# Causticas aquaticas sutis no topo da tela em modo ALTO/AUTO
		if biome == "aquatic" and not low_perf:
			for i: int in range(6):
				var cx := fmod(float(i) * 115.0 + sin(anim_time * 1.4 + float(i)) * 18.0, sz.x)
				var cw := 44.0 + sin(anim_time * 2.1 + float(i) * 1.3) * 10.0
				draw_rect(Rect2(cx, 0.0, cw, 6.0), Color(0.55, 0.96, 1.0, 0.14), true)
