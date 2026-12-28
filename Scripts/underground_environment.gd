extends Node2D

const STONE_VARIATIONS_TEX: Texture2D = preload("res://pastas/underground/stone_variations.png")
const CAVE_PROPS_TEX: Texture2D = preload("res://pastas/underground/cave_props.png")
const LIGHT_GLOW_TEX: Texture2D = preload("res://pastas/underground/light_glow.png")

@export_enum("stage_1", "crimson", "depths") var region_theme: String = "stage_1"
@export var ambient_tint: Color = Color(0.87, 0.90, 0.96, 1.0)
@export var enable_lighting: bool = true
@export var enable_particles: bool = true

var _pulsing_lights: Array[Dictionary] = []
var _time: float = 0.0
var _player_ref: Node2D = null
var _bg_far_sprite: Sprite2D = null
var _bg_mid_sprite: Sprite2D = null


func _ready() -> void:
	var main := get_parent()
	if main == null:
		return

	var tilemap := _find_tilemap(main)
	if tilemap == null:
		return

	_player_ref = main.get_node_or_null("CharacterBody2D")
	_bg_far_sprite = main.get_node_or_null("BG/ParallaxLayerFar/Sprite2D")
	_bg_mid_sprite = main.get_node_or_null("BG/ParallaxLayerMid/Sprite2D")

	_apply_region_parallax_tint()
	_build_decorative_layers(main, tilemap)

	if enable_lighting:
		_setup_lighting(main)

	if enable_particles:
		_setup_ambient_particles(main)


func _find_tilemap(main: Node) -> TileMapLayer:
	var tm := main.get_node_or_null("word_1") as TileMapLayer
	if tm != null:
		return tm
	for child in main.get_children():
		if child is TileMapLayer:
			return child
	return null


func _apply_region_parallax_tint() -> void:
	if not is_instance_valid(_bg_far_sprite) or not is_instance_valid(_bg_mid_sprite):
		return
	if region_theme == "crimson":
		_bg_far_sprite.modulate = Color(1.18, 0.62, 0.56, 1.0)
		_bg_mid_sprite.modulate = Color(1.12, 0.54, 0.48, 1.0)
	elif region_theme == "depths":
		_bg_far_sprite.modulate = Color(0.72, 0.56, 1.08, 1.0)
		_bg_mid_sprite.modulate = Color(0.62, 0.46, 0.98, 1.0)


func _process(delta: float) -> void:
	_time += delta
	for item in _pulsing_lights:
		var light: PointLight2D = item["light"]
		if is_instance_valid(light):
			light.energy = item["base"] + sin(_time * item["speed"] + item["phase"]) * item["amp"]

	# Na Fase 1, transicao sutil de atmosfera conforme a profundidade da caverna
	if region_theme == "stage_1" and is_instance_valid(_player_ref) and is_instance_valid(_bg_far_sprite) and is_instance_valid(_bg_mid_sprite):
		var depth_t := clampf((_player_ref.global_position.y - 480.0) / 260.0, 0.0, 1.0)
		var target_far := Color(1.0, 1.0, 1.0, 1.0).lerp(Color(1.08, 0.72, 0.84, 1.0), depth_t)
		var target_mid := Color(1.0, 1.0, 1.0, 1.0).lerp(Color(1.05, 0.70, 0.82, 1.0), depth_t)
		_bg_far_sprite.modulate = _bg_far_sprite.modulate.lerp(target_far, minf(1.0, delta * 4.0))
		_bg_mid_sprite.modulate = _bg_mid_sprite.modulate.lerp(target_mid, minf(1.0, delta * 4.0))


func _hash2(x: int, y: int) -> int:
	var n: int = (x * 374761393 + y * 668265263) ^ 0x5bf03635
	n = (n ^ (n >> 13)) * 1274126177
	return absi(n ^ (n >> 16))


func _create_visual_tileset(tex: Texture2D, cols: int, rows: int) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var atlas := TileSetAtlasSource.new()
	atlas.texture = tex
	atlas.texture_region_size = Vector2i(16, 16)
	for r in range(rows):
		for c in range(cols):
			atlas.create_tile(Vector2i(c, r))
	ts.add_source(atlas, 0)
	return ts


func _resolve_prop_row(src: int) -> int:
	if region_theme == "depths":
		return 2
	if region_theme == "crimson":
		return 1
	return 0 if src == 1 else 1


func _build_decorative_layers(main: Node, tilemap: TileMapLayer) -> void:
	# 1. Camada de variacoes sutis nas pedras internas (sem colisao)
	var stone_layer := TileMapLayer.new()
	stone_layer.name = "StoneDetailLayer"
	stone_layer.tile_set = _create_visual_tileset(STONE_VARIATIONS_TEX, 8, 3)
	stone_layer.z_index = 0
	stone_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(stone_layer)

	# 2. Camada de props de caverna (estalactites, rochas, pedregulhos, cristais) atras de entidades
	var props_layer := TileMapLayer.new()
	props_layer.name = "CavePropsLayer"
	props_layer.tile_set = _create_visual_tileset(CAVE_PROPS_TEX, 8, 3)
	props_layer.z_index = -1
	props_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(props_layer)

	# Mapear celulas ocupadas e zonas a evitar (espinhos, esteiras, molas, ventos, inimigos, jogador, checkpoints, portais)
	var used_cells := tilemap.get_used_cells()
	var solid_set: Dictionary = {}
	var hazard_or_special: Dictionary = {}

	for cell in used_cells:
		var src := tilemap.get_cell_source_id(cell)
		var ac := tilemap.get_cell_atlas_coords(cell)
		solid_set[cell] = src
		if (src == 1 and ac == Vector2i(16, 0)) or src == 2:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					hazard_or_special[cell + Vector2i(dx, dy)] = true

	for child in main.get_children():
		if child is Node2D and child != self and child != tilemap:
			var cname: String = child.name
			if cname.begins_with("jump_pad") or cname.begins_with("Wind") or cname.begins_with("CharacterBody2D") or cname.begins_with("Checkpoint") or cname.begins_with("StagePortal") or cname.begins_with("EntrancePortal") or cname.begins_with("FinishAre"):
				var cpos := tilemap.local_to_map(tilemap.to_local(child.global_position))
				for dx in range(-2, 3):
					for dy in range(-2, 3):
						hazard_or_special[cpos + Vector2i(dx, dy)] = true

	var crystal_positions: Array[Dictionary] = []
	var last_floor_prop_x: Dictionary = {}
	var last_ceil_prop_x: Dictionary = {}

	for cell in used_cells:
		var src := tilemap.get_cell_source_id(cell)
		var ac := tilemap.get_cell_atlas_coords(cell)
		if src != 1 and src != 3 and src != 4:
			continue
		if src == 1 and ac == Vector2i(16, 0):
			continue

		var row := _resolve_prop_row(src)
		var h := _hash2(cell.x, cell.y)

		# A. Variacoes visuais sutis nos blocos internos solidos (atlas 1:1)
		if ac == Vector2i(1, 1):
			if (h % 100) < 42:
				var variant := (h / 100) % 8
				if variant == 7 and (h % 5 != 0):
					variant = (h / 17) % 6
				stone_layer.set_cell(cell, 0, Vector2i(variant, row))
			continue

		# B. Decoracoes apoiadas sobre pisos livres (celula acima vazia e segura)
		var above := cell + Vector2i(0, -1)
		if not solid_set.has(above) and not hazard_or_special.has(above) and not hazard_or_special.has(cell):
			var prev_fx: int = last_floor_prop_x.get(cell.y, -9999)
			if cell.x - prev_fx >= 3:
				var roll := h % 100
				if roll < 10:
					props_layer.set_cell(above, 0, Vector2i(3, row))
					last_floor_prop_x[cell.y] = cell.x
				elif roll < 16:
					props_layer.set_cell(above, 0, Vector2i(2, row))
					last_floor_prop_x[cell.y] = cell.x
				elif roll < (24 if region_theme == "depths" else 20):
					var too_close := false
					var world_p := tilemap.to_global(tilemap.map_to_local(above))
					var min_dist := 180.0 if region_theme == "depths" else 220.0
					for cp in crystal_positions:
						if cp["pos"].distance_to(world_p) < min_dist:
							too_close = true
							break
					if not too_close:
						var crystal_tile := 6 if ((h / 7) % 2 == 0 or region_theme == "depths") else 5
						props_layer.set_cell(above, 0, Vector2i(crystal_tile, row))
						last_floor_prop_x[cell.y] = cell.x + 2
						crystal_positions.append({
							"pos": world_p,
							"zone": row
						})

		# C. Estalactites e liquen pendurados sob tetos (2 celulas livres abaixo)
		var below1 := cell + Vector2i(0, 1)
		var below2 := cell + Vector2i(0, 2)
		if not solid_set.has(below1) and not solid_set.has(below2) and not hazard_or_special.has(below1):
			var prev_cx: int = last_ceil_prop_x.get(cell.y, -9999)
			if cell.x - prev_cx >= 3:
				var croll := (h / 13) % 100
				if croll < 12:
					props_layer.set_cell(below1, 0, Vector2i(0, row))
					last_ceil_prop_x[cell.y] = cell.x
				elif croll < 22:
					props_layer.set_cell(below1, 0, Vector2i(1, row))
					last_ceil_prop_x[cell.y] = cell.x
				elif croll < 28:
					props_layer.set_cell(below1, 0, Vector2i(4, row))
					last_ceil_prop_x[cell.y] = cell.x
				elif croll < 32:
					var world_cp := tilemap.to_global(tilemap.map_to_local(below1))
					var too_close_c := false
					for cp in crystal_positions:
						if cp["pos"].distance_to(world_cp) < 200.0:
							too_close_c = true
							break
					if not too_close_c:
						props_layer.set_cell(below1, 0, Vector2i(7, row))
						last_ceil_prop_x[cell.y] = cell.x + 2
						crystal_positions.append({
							"pos": world_cp,
							"zone": row
						})

	# Criar luzes pontuais sutis nos cristais gerados (maximo de 18 para otima performance)
	if enable_lighting:
		var count := 0
		for cp in crystal_positions:
			if count >= 18:
				break
			var lcolor := Color("#56ccf2")
			if cp["zone"] == 1:
				lcolor = Color("#fb923c") if (region_theme == "crimson" and count % 2 == 0) else Color("#fb7185")
			elif cp["zone"] == 2:
				lcolor = Color("#a855f7") if (count % 3 != 0) else Color("#38bdf8")
			var lenergy := 0.70 if cp["zone"] == 2 else 0.55
			var lscale := 2.6 if cp["zone"] == 2 else 2.2
			_add_glow_light(self, cp["pos"], lcolor, lenergy, lscale, 0.10, 1.8, float(count) * 0.9)
			count += 1


func _setup_lighting(main: Node) -> void:
	var canvas_mod := CanvasModulate.new()
	canvas_mod.name = "CavernAmbientModulate"
	if region_theme == "crimson":
		canvas_mod.color = Color(0.92, 0.80, 0.78, 1.0)
	elif region_theme == "depths":
		canvas_mod.color = Color(0.74, 0.72, 0.88, 1.0)
	else:
		canvas_mod.color = ambient_tint
	add_child(canvas_mod)

	# Luz sutil no jogador para preservar alta legibilidade em todas as regioes
	var player := main.get_node_or_null("CharacterBody2D")
	if player:
		var p_energy := 0.52 if region_theme == "depths" else 0.38
		var p_col := Color(0.88, 0.94, 1.0, 1.0) if region_theme != "crimson" else Color(1.0, 0.92, 0.86, 1.0)
		_add_glow_light(player, Vector2.ZERO, p_col, p_energy, 1.8, 0.03, 1.4, 0.0)

	# Destaque visual luminoso na passagem de saida (FinishAre)
	var finish_area := main.get_node_or_null("FinishAre")
	if finish_area:
		var finish_cs := finish_area.get_node_or_null("CollisionShape2D")
		var fpos: Vector2 = finish_cs.global_position if finish_cs else finish_area.global_position
		var fcol := Color("#fb7185") if region_theme == "stage_1" else (Color("#c084fc") if region_theme == "crimson" else Color("#3ddc84"))
		_add_glow_light(self, fpos, fcol, 0.90, 3.2, 0.14, 2.4, 0.5)


func _add_glow_light(parent_node: Node, pos: Vector2, col: Color, base_energy: float, scale_val: float, amp: float, speed: float, phase: float) -> void:
	var light := PointLight2D.new()
	light.texture = LIGHT_GLOW_TEX
	light.color = col
	light.energy = base_energy
	light.texture_scale = scale_val
	light.position = pos if parent_node == self else Vector2.ZERO
	light.blend_mode = Light2D.BLEND_MODE_ADD
	parent_node.add_child(light)
	_pulsing_lights.append({
		"light": light,
		"base": base_energy,
		"amp": amp,
		"speed": speed,
		"phase": phase
	})


func _setup_ambient_particles(main: Node) -> void:
	var player := main.get_node_or_null("CharacterBody2D")
	if player == null:
		return

	var dust := CPUParticles2D.new()
	dust.name = "CavernDustParticles"
	dust.z_index = -1
	dust.amount = 18 if region_theme != "stage_1" else 16
	dust.lifetime = 5.0
	dust.preprocess = 2.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(200.0, 110.0)
	dust.direction = Vector2(0.0, -1.0)
	dust.spread = 180.0
	dust.gravity = Vector2(0.0, -4.0 if region_theme == "crimson" else -2.0)
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 7.0 if region_theme == "crimson" else 6.0
	dust.scale_amount_min = 1.0
	dust.scale_amount_max = 1.6
	if region_theme == "crimson":
		dust.color = Color(1.0, 0.58, 0.34, 0.34)
	elif region_theme == "depths":
		dust.color = Color(0.76, 0.56, 1.0, 0.34)
	else:
		dust.color = Color(0.75, 0.88, 1.0, 0.28)
	player.add_child(dust)
