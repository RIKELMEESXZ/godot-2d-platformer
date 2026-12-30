extends Node2D

const MODERN_ATLAS_TEX: Texture2D = preload("res://pastas/underground/modern/modern_terrain_atlas.png")
const LIGHT_GLOW_TEX: Texture2D = preload("res://pastas/underground/modern/light_glow_soft.png")
const LIGHT_BEAM_TEX: Texture2D = preload("res://pastas/underground/modern/light_beam_shaft.png")
const ATMO_SHADER: Shader = preload("res://Shaders/cavern_atmosphere.gdshader")

const BG_BLUE_SKY: Texture2D = preload("res://pastas/underground/modern/bg_blue_sky.png")
const BG_BLUE_FAR: Texture2D = preload("res://pastas/underground/modern/bg_blue_far.png")
const BG_BLUE_MID: Texture2D = preload("res://pastas/underground/modern/bg_blue_mid.png")

const BG_CRIMSON_SKY: Texture2D = preload("res://pastas/underground/modern/bg_crimson_sky.png")
const BG_CRIMSON_FAR: Texture2D = preload("res://pastas/underground/modern/bg_crimson_far.png")
const BG_CRIMSON_MID: Texture2D = preload("res://pastas/underground/modern/bg_crimson_mid.png")

const BG_DEPTHS_SKY: Texture2D = preload("res://pastas/underground/modern/bg_depths_sky.png")
const BG_DEPTHS_FAR: Texture2D = preload("res://pastas/underground/modern/bg_depths_far.png")
const BG_DEPTHS_MID: Texture2D = preload("res://pastas/underground/modern/bg_depths_mid.png")

@export_enum("stage_1", "crimson", "depths") var region_theme: String = "stage_1"
@export var ambient_tint: Color = Color(0.86, 0.90, 0.97, 1.0)
@export var enable_lighting: bool = true
@export var enable_particles: bool = true

var _pulsing_lights: Array[Dictionary] = []
var _pulsing_beams: Array[Dictionary] = []
var _time: float = 0.0
var _player_ref: Node2D = null
var _bg_sky_sprite: Sprite2D = null
var _bg_far_sprite: Sprite2D = null
var _bg_mid_sprite: Sprite2D = null
var _atmo_mat: ShaderMaterial = null
var _is_mobile_perf: bool = false


func _ready() -> void:
	var main := get_parent()
	if main == null:
		return

	var tilemap := _find_tilemap(main)
	if tilemap == null:
		return

	_is_mobile_perf = GameSettings.is_low_perf_mode()
	_player_ref = main.get_node_or_null("CharacterBody2D")
	_bg_sky_sprite = main.get_node_or_null("BG/ParallaxLayer/Sprite2D")
	_bg_far_sprite = main.get_node_or_null("BG/ParallaxLayerFar/Sprite2D")
	_bg_mid_sprite = main.get_node_or_null("BG/ParallaxLayerMid/Sprite2D")

	# Garantir ordenacao de camadas: terreno (-3), detalhes modernos (-2), props/reflexos (-1), entidades (0+)
	tilemap.z_index = -3

	_upgrade_parallax_layers(main)
	_build_modern_terrain_and_props(main, tilemap)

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


func _upgrade_parallax_layers(main: Node) -> void:
	var bg := main.get_node_or_null("BG") as ParallaxBackground
	if bg == null:
		return

	if is_instance_valid(_bg_sky_sprite) and is_instance_valid(_bg_far_sprite) and is_instance_valid(_bg_mid_sprite):
		_bg_sky_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_bg_far_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_bg_mid_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

		if region_theme == "crimson":
			_bg_sky_sprite.texture = BG_CRIMSON_SKY
			_bg_far_sprite.texture = BG_CRIMSON_FAR
			_bg_mid_sprite.texture = BG_CRIMSON_MID
			_bg_sky_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
			_bg_far_sprite.modulate = Color(0.95, 0.92, 0.94, 0.96)
			_bg_mid_sprite.modulate = Color(0.94, 0.90, 0.92, 0.96)
		elif region_theme == "depths":
			_bg_sky_sprite.texture = BG_DEPTHS_SKY
			_bg_far_sprite.texture = BG_DEPTHS_FAR
			_bg_mid_sprite.texture = BG_DEPTHS_MID
			_bg_sky_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
			_bg_far_sprite.modulate = Color(0.94, 0.92, 1.0, 0.95)
			_bg_mid_sprite.modulate = Color(0.92, 0.88, 1.0, 0.95)
		else:
			_bg_sky_sprite.texture = BG_BLUE_SKY
			_bg_far_sprite.texture = BG_BLUE_FAR
			_bg_mid_sprite.texture = BG_BLUE_MID
			_bg_sky_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
			_bg_far_sprite.modulate = Color(0.94, 0.97, 1.0, 0.95)
			_bg_mid_sprite.modulate = Color(0.92, 0.96, 1.0, 0.96)

		# Ajustar velocidades de parallax para maior sensacao de profundidade sem alterar resolucao
		var pl_sky := bg.get_node_or_null("ParallaxLayer") as ParallaxLayer
		var pl_far := bg.get_node_or_null("ParallaxLayerFar") as ParallaxLayer
		var pl_mid := bg.get_node_or_null("ParallaxLayerMid") as ParallaxLayer
		if pl_sky:
			pl_sky.motion_scale = Vector2(0.04, 0.0)
		if pl_far:
			pl_far.motion_scale = Vector2(0.15, 0.0)
		if pl_mid:
			pl_mid.motion_scale = Vector2(0.36, 0.0)

	# Camada atmosferica leve (raios volumetricos sutis + nevoa subterranea + onda de calor na Fase 2)
	if bg.get_node_or_null("ParallaxAtmo") == null:
		var atmo_layer := ParallaxLayer.new()
		atmo_layer.name = "ParallaxAtmo"
		atmo_layer.motion_scale = Vector2(0.0, 0.0)
		bg.add_child(atmo_layer)

		var atmo_rect := ColorRect.new()
		atmo_rect.name = "AtmosphereRect"
		atmo_rect.position = Vector2.ZERO
		atmo_rect.size = Vector2(640.0, 320.0)
		atmo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_atmo_mat = ShaderMaterial.new()
		_atmo_mat.shader = ATMO_SHADER
		if region_theme == "crimson":
			_atmo_mat.set_shader_parameter("ray_color", Color(1.0, 0.45, 0.24, 1.0))
			_atmo_mat.set_shader_parameter("mist_color", Color(0.55, 0.14, 0.12, 1.0))
			_atmo_mat.set_shader_parameter("ray_strength", 0.08)
			_atmo_mat.set_shader_parameter("mist_strength", 0.20)
			_atmo_mat.set_shader_parameter("heat_wave", 0.0 if _is_mobile_perf else 0.85)
		elif region_theme == "depths":
			_atmo_mat.set_shader_parameter("ray_color", Color(0.56, 0.42, 1.0, 1.0))
			_atmo_mat.set_shader_parameter("mist_color", Color(0.18, 0.10, 0.38, 1.0))
			_atmo_mat.set_shader_parameter("ray_strength", 0.11)
			_atmo_mat.set_shader_parameter("mist_strength", 0.22)
			_atmo_mat.set_shader_parameter("heat_wave", 0.0)
		else:
			_atmo_mat.set_shader_parameter("ray_color", Color(0.38, 0.78, 1.0, 1.0))
			_atmo_mat.set_shader_parameter("mist_color", Color(0.10, 0.24, 0.46, 1.0))
			_atmo_mat.set_shader_parameter("ray_strength", 0.11)
			_atmo_mat.set_shader_parameter("mist_strength", 0.17)
			_atmo_mat.set_shader_parameter("heat_wave", 0.0)
		atmo_rect.material = _atmo_mat
		atmo_layer.add_child(atmo_rect)


func _process(delta: float) -> void:
	_time += delta
	for item in _pulsing_lights:
		var raw_light = item["light"]
		if is_instance_valid(raw_light):
			var light := raw_light as PointLight2D
			light.energy = item["base"] + sin(_time * item["speed"] + item["phase"]) * item["amp"]

	for b in _pulsing_beams:
		var raw_sp = b["sprite"]
		if is_instance_valid(raw_sp):
			var sp := raw_sp as Sprite2D
			var c: Color = b["color"]
			var a := clampf(b["base_a"] + sin(_time * b["speed"] + b["phase"]) * b["amp"], 0.03, 0.28)
			sp.modulate = Color(c.r, c.g, c.b, a)

	if _atmo_mat != null and is_instance_valid(_player_ref):
		_atmo_mat.set_shader_parameter("scroll_offset", _player_ref.global_position.x)

	# Na Fase 1, transicao atmosferica suave ao descer para a secao profunda da caverna
	if region_theme == "stage_1" and is_instance_valid(_player_ref) and is_instance_valid(_bg_far_sprite) and is_instance_valid(_bg_mid_sprite):
		var depth_t := clampf((_player_ref.global_position.y - 480.0) / 260.0, 0.0, 1.0)
		var target_far := Color(0.94, 0.97, 1.0, 0.95).lerp(Color(1.06, 0.76, 0.86, 0.96), depth_t)
		var target_mid := Color(0.92, 0.96, 1.0, 0.96).lerp(Color(1.04, 0.74, 0.84, 0.96), depth_t)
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


func _resolve_biome_index(src: int) -> int:
	if region_theme == "depths":
		return 2
	if region_theme == "crimson":
		return 1
	return 0 if src == 1 else 1


func _build_modern_terrain_and_props(main: Node, tilemap: TileMapLayer) -> void:
	var shared_ts := _create_visual_tileset(MODERN_ATLAS_TEX, 12, 9)

	# 1. Camada de rocha estratificada interna (preenche blocos internos solidos com textura moderna sem alterar colisao)
	var stone_layer := TileMapLayer.new()
	stone_layer.name = "StoneDetailLayer"
	stone_layer.tile_set = shared_ts
	stone_layer.z_index = -2
	stone_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(stone_layer)

	# 2. Camadas de acabamento de bordas/bevels (horizontal e vertical separadas para pilares estreitos) e sombras suaves AO
	var rim_layer := TileMapLayer.new()
	rim_layer.name = "ModernRimLayer"
	rim_layer.tile_set = shared_ts
	rim_layer.z_index = -2
	rim_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(rim_layer)

	var side_rim_layer := TileMapLayer.new()
	side_rim_layer.name = "ModernSideRimLayer"
	side_rim_layer.tile_set = shared_ts
	side_rim_layer.z_index = -2
	side_rim_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(side_rim_layer)

	var shadow_layer := TileMapLayer.new()
	shadow_layer.name = "ModernShadowLayer"
	shadow_layer.tile_set = shared_ts
	shadow_layer.z_index = -2
	shadow_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(shadow_layer)

	# 3. Camada de props ambientais detalhados atras de entidades
	var props_layer := TileMapLayer.new()
	props_layer.name = "CavePropsLayer"
	props_layer.tile_set = shared_ts
	props_layer.z_index = -1
	props_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(props_layer)

	# 4. Camada aditiva de reflexos luminosos nas superficies proximas a cristais e braseiros
	var refl_layer := TileMapLayer.new()
	refl_layer.name = "SurfaceReflectionLayer"
	refl_layer.tile_set = shared_ts
	refl_layer.z_index = -1
	refl_layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	refl_layer.material = add_mat
	add_child(refl_layer)

	var used_cells := tilemap.get_used_cells()
	var solid_set: Dictionary = {}
	var rock_set: Dictionary = {}
	var hazard_or_special: Dictionary = {}

	for cell in used_cells:
		var src := tilemap.get_cell_source_id(cell)
		var ac := tilemap.get_cell_atlas_coords(cell)
		solid_set[cell] = src
		if (src == 1 and ac == Vector2i(16, 0)) or src == 2:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					hazard_or_special[cell + Vector2i(dx, dy)] = true
		elif src == 1 or src == 3 or src == 4:
			rock_set[cell] = src

	for child in main.get_children():
		if child is Node2D and child != self and child != tilemap:
			var cname: String = child.name
			if cname.begins_with("jump_pad") or cname.begins_with("Wind") or cname.begins_with("CharacterBody2D") or cname.begins_with("Checkpoint") or cname.begins_with("StagePortal") or cname.begins_with("EntrancePortal") or cname.begins_with("FinishAre") or cname.begins_with("EnergyCrystal"):
				var cpos := tilemap.local_to_map(tilemap.to_local(child.global_position))
				for dx in range(-2, 3):
					for dy in range(-2, 3):
						hazard_or_special[cpos + Vector2i(dx, dy)] = true

	var crystal_positions: Array[Dictionary] = []
	var beam_candidates: Array[Vector2] = []
	var last_floor_prop_x: Dictionary = {}
	var last_ceil_prop_x: Dictionary = {}

	for cell in used_cells:
		if not rock_set.has(cell):
			continue
		var src: int = rock_set[cell]
		var ac := tilemap.get_cell_atlas_coords(cell)
		var biome := _resolve_biome_index(src)
		var r_int := biome * 3
		var r_rim := biome * 3 + 1
		var r_prop := biome * 3 + 2
		var h := _hash2(cell.x, cell.y)

		var has_up := solid_set.has(cell + Vector2i(0, -1))
		var has_down := solid_set.has(cell + Vector2i(0, 1))
		var has_left := solid_set.has(cell + Vector2i(-1, 0))
		var has_right := solid_set.has(cell + Vector2i(1, 0))

		# A. Textura estratificada moderna em TODOS os blocos solidos de rocha (internos e bordas, preservando espinhos e esteiras)
		var col_choice := h % 4
		var roll_v := (h / 11) % 100
		if not has_up:
			col_choice = 8 if (roll_v < 55) else (h % 4)
		elif not solid_set.has(cell + Vector2i(0, -2)):
			col_choice = 8
		elif solid_set.has(cell + Vector2i(0, -3)) and has_left and has_right and roll_v < 36:
			col_choice = 9
		elif roll_v < 12:
			col_choice = 4 + (h % 2)
		elif roll_v < 20:
			col_choice = 6
		elif roll_v < 24:
			col_choice = 7
		stone_layer.set_cell(cell, 0, Vector2i(col_choice, r_int))

		if ac == Vector2i(1, 1):
			continue

		# B. Acabamento moderno de bevels em todas as faces expostas (incluindo pilares estreitos e pontes finas)
		if not has_up:
			if not has_left:
				rim_layer.set_cell(cell, 0, Vector2i(2, r_rim))
			elif not has_right:
				rim_layer.set_cell(cell, 0, Vector2i(3, r_rim))
			else:
				rim_layer.set_cell(cell, 0, Vector2i(h % 2, r_rim))
		elif not has_down:
			if not has_left:
				rim_layer.set_cell(cell, 0, Vector2i(7, r_rim))
			elif not has_right:
				rim_layer.set_cell(cell, 0, Vector2i(8, r_rim))
			else:
				rim_layer.set_cell(cell, 0, Vector2i(6, r_rim))

		if not has_left:
			side_rim_layer.set_cell(cell, 0, Vector2i(4, r_rim))
		elif not has_right:
			side_rim_layer.set_cell(cell, 0, Vector2i(5, r_rim))

		# Sombras suaves de ambiente projetadas sob tetos e ao lado de paredes (em celulas de ar livres)
		var below1 := cell + Vector2i(0, 1)
		if not has_down and not solid_set.has(below1):
			shadow_layer.set_cell(below1, 0, Vector2i(9, r_rim))
		var left1 := cell + Vector2i(-1, 0)
		if not has_left and not solid_set.has(left1) and has_up and has_down:
			if shadow_layer.get_cell_source_id(left1) == -1:
				shadow_layer.set_cell(left1, 0, Vector2i(10, r_rim))
		var right1 := cell + Vector2i(1, 0)
		if not has_right and not solid_set.has(right1) and has_up and has_down:
			if shadow_layer.get_cell_source_id(right1) == -1:
				shadow_layer.set_cell(right1, 0, Vector2i(11, r_rim))

		# C. Decoracoes de piso (rochas, vegetacao/fissuras, monolitos runicos, braseiros e cristais luminosos)
		var above := cell + Vector2i(0, -1)
		if not has_up and not hazard_or_special.has(above) and not hazard_or_special.has(cell):
			var prev_fx: int = last_floor_prop_x.get(cell.y, -9999)
			var world_p := tilemap.to_global(tilemap.map_to_local(above))
			var near_sanctuary := (region_theme == "depths" and world_p.x > 1960.0)

			if cell.x - prev_fx >= 3:
				var roll := h % 100
				if near_sanctuary and roll < 22:
					# Elementos arquitetonicos antigos antecipando a Arena do Senhor do Santuario
					var arch_tile := 11 if (roll < 11) else 8
					props_layer.set_cell(above, 0, Vector2i(arch_tile, r_prop))
					refl_layer.set_cell(cell, 0, Vector2i(9, r_prop))
					last_floor_prop_x[cell.y] = cell.x + 2
					if arch_tile == 11:
						crystal_positions.append({"pos": world_p, "zone": 3}) # Dourado/violeta do Santuario
				elif roll < 9:
					props_layer.set_cell(above, 0, Vector2i(4, r_prop)) # Seixos + samambaia/fissura/ruina
					last_floor_prop_x[cell.y] = cell.x
				elif roll < 15:
					props_layer.set_cell(above, 0, Vector2i(3, r_prop)) # Afloramento rochoso em camadas
					last_floor_prop_x[cell.y] = cell.x
				elif roll < 19:
					props_layer.set_cell(above, 0, Vector2i(8, r_prop)) # Monolito/pedra runica
					last_floor_prop_x[cell.y] = cell.x + 2
				elif roll < (29 if region_theme == "depths" else 26):
					var too_close := false
					var min_dist := 165.0 if region_theme == "depths" else 195.0
					for cp in crystal_positions:
						if cp["pos"].distance_to(world_p) < min_dist:
							too_close = true
							break
					if not too_close:
						var crystal_tile := 6 if ((h / 7) % 2 == 0 or region_theme == "depths") else 5
						props_layer.set_cell(above, 0, Vector2i(crystal_tile, r_prop))
						# Reflexo luminoso suave no piso logo abaixo do cristal!
						refl_layer.set_cell(cell, 0, Vector2i(9, r_prop))
						last_floor_prop_x[cell.y] = cell.x + 2
						crystal_positions.append({"pos": world_p, "zone": biome})

		# D. Estalactites, musgo/correntes e cristais de teto (2 celulas livres abaixo)
		var below2 := cell + Vector2i(0, 2)
		if not has_down and not solid_set.has(below1) and not solid_set.has(below2) and not hazard_or_special.has(below1):
			var prev_cx: int = last_ceil_prop_x.get(cell.y, -9999)
			if cell.x - prev_cx >= 3:
				var croll := (h / 13) % 100
				if croll < 12:
					props_layer.set_cell(below1, 0, Vector2i(0, r_prop))
					last_ceil_prop_x[cell.y] = cell.x
				elif croll < 22:
					props_layer.set_cell(below1, 0, Vector2i(1, r_prop))
					last_ceil_prop_x[cell.y] = cell.x
				elif croll < 30:
					props_layer.set_cell(below1, 0, Vector2i(2, r_prop)) # Musgo/raizes/correntes
					last_ceil_prop_x[cell.y] = cell.x
				elif croll < 35:
					var world_cp := tilemap.to_global(tilemap.map_to_local(below1))
					var too_close_c := false
					for cp in crystal_positions:
						if cp["pos"].distance_to(world_cp) < 190.0:
							too_close_c = true
							break
					if not too_close_c:
						props_layer.set_cell(below1, 0, Vector2i(7, r_prop))
						last_ceil_prop_x[cell.y] = cell.x + 2
						crystal_positions.append({"pos": world_cp, "zone": biome})
						if beam_candidates.size() < 4:
							beam_candidates.append(world_cp + Vector2(0.0, 52.0))

	# Criar luzes pontuais suaves nos cristais/braseiros (otimizado para 5 em modo leve/mobile e 15 em desktop)
	if enable_lighting:
		var max_lights := 5 if _is_mobile_perf else 15
		var count := 0
		for cp in crystal_positions:
			if count >= max_lights:
				break
			var lcolor := Color("#56ccf2")
			if cp["zone"] == 1:
				lcolor = Color("#fb923c") if (count % 2 == 0) else Color("#fb7185")
			elif cp["zone"] == 2:
				lcolor = Color("#a855f7") if (count % 3 != 0) else Color("#38bdf8")
			elif cp["zone"] == 3:
				lcolor = Color("#fbbf24") if (count % 2 == 0) else Color("#c084fc")
			var lenergy := 0.72 if cp["zone"] >= 2 else 0.58
			var lscale := 2.4 if cp["zone"] >= 2 else 2.0
			_add_glow_light(self, cp["pos"], lcolor, lenergy, lscale, 0.10, 1.7 + float(count % 3) * 0.35, float(count) * 0.9)
			count += 1

		# Feixes volumetricos sutis em pontos de teto abertos (maximo 3 para nao poluir)
		var beam_col := Color("#60a5fa")
		if region_theme == "crimson":
			beam_col = Color("#fb923c")
		elif region_theme == "depths":
			beam_col = Color("#a855f7")
		for i in range(mini(3, beam_candidates.size())):
			_add_light_beam(beam_candidates[i], beam_col, 0.11, float(i) * 1.4)


func _add_light_beam(pos: Vector2, col: Color, base_alpha: float, phase: float) -> void:
	var sp := Sprite2D.new()
	sp.texture = LIGHT_BEAM_TEX
	sp.position = pos
	sp.z_index = -1
	sp.modulate = Color(col.r, col.g, col.b, base_alpha)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	add_child(sp)
	_pulsing_beams.append({
		"sprite": sp,
		"color": col,
		"base_a": base_alpha,
		"amp": 0.03,
		"speed": 0.9,
		"phase": phase
	})


func _setup_lighting(main: Node) -> void:
	var canvas_mod := CanvasModulate.new()
	canvas_mod.name = "CavernAmbientModulate"
	if region_theme == "crimson":
		canvas_mod.color = Color(0.90, 0.78, 0.76, 1.0)
	elif region_theme == "depths":
		canvas_mod.color = Color(0.76, 0.74, 0.90, 1.0)
	else:
		canvas_mod.color = ambient_tint
	add_child(canvas_mod)

	# Halo de luz suave no protagonista para garantir legibilidade impecavel sobre qualquer sombra
	var player := main.get_node_or_null("CharacterBody2D")
	if player:
		var p_energy := 0.50 if region_theme == "depths" else 0.36
		var p_col := Color(0.86, 0.95, 1.0, 1.0) if region_theme != "crimson" else Color(1.0, 0.92, 0.84, 1.0)
		_add_glow_light(player, Vector2.ZERO, p_col, p_energy, 1.8, 0.03, 1.4, 0.0)

	# Destaque luminoso na saida / portao do Santuario (FinishAre)
	var finish_area := main.get_node_or_null("FinishAre")
	if finish_area:
		var finish_cs := finish_area.get_node_or_null("CollisionShape2D")
		var fpos: Vector2 = finish_cs.global_position if finish_cs else finish_area.global_position
		var fcol := Color("#38bdf8") if region_theme == "stage_1" else (Color("#f97316") if region_theme == "crimson" else Color("#fbbf24"))
		_add_glow_light(self, fpos, fcol, 0.95, 3.0, 0.16, 2.2, 0.5)
		_add_light_beam(fpos + Vector2(0.0, -44.0), fcol, 0.14, 0.4)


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

	var dust_count := 8 if _is_mobile_perf else 18
	var mote_count := 4 if _is_mobile_perf else 10

	# Camada 1: Poeira subterranea sutil
	var dust := CPUParticles2D.new()
	dust.name = "CavernDustParticles"
	dust.z_index = -1
	dust.amount = dust_count
	dust.lifetime = 5.2
	dust.preprocess = 2.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(210.0, 115.0)
	dust.direction = Vector2(0.0, -1.0)
	dust.spread = 180.0
	dust.gravity = Vector2(0.0, -5.0 if region_theme == "crimson" else -2.0)
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 7.5 if region_theme == "crimson" else 5.5
	dust.scale_amount_min = 0.9
	dust.scale_amount_max = 1.5
	if region_theme == "crimson":
		dust.color = Color(1.0, 0.56, 0.30, 0.34)
	elif region_theme == "depths":
		dust.color = Color(0.74, 0.58, 1.0, 0.32)
	else:
		dust.color = Color(0.72, 0.90, 1.0, 0.28)
	player.add_child(dust)

	# Camada 2: Particulas luminosas de energia / brasas / esporos (aditivas e muito leves)
	var motes := CPUParticles2D.new()
	motes.name = "CavernEnergyMotes"
	motes.z_index = -1
	motes.amount = mote_count
	motes.lifetime = 4.2
	motes.preprocess = 1.5
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(190.0, 96.0)
	motes.direction = Vector2(0.0, -1.0)
	motes.spread = 75.0 if region_theme == "crimson" else 160.0
	motes.gravity = Vector2(0.0, -10.0 if region_theme == "crimson" else -3.5)
	motes.initial_velocity_min = 3.0
	motes.initial_velocity_max = 10.0 if region_theme == "crimson" else 6.0
	motes.scale_amount_min = 1.2
	motes.scale_amount_max = 2.0
	var add_m := CanvasItemMaterial.new()
	add_m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	motes.material = add_m
	if region_theme == "crimson":
		motes.color = Color(1.0, 0.72, 0.28, 0.42)
	elif region_theme == "depths":
		motes.color = Color(0.55, 0.84, 1.0, 0.38)
	else:
		motes.color = Color(0.45, 0.88, 1.0, 0.35)
	player.add_child(motes)
