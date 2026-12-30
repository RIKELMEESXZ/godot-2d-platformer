class_name CustomizationCatalog
extends RefCounted

# ============================================================================
# SKINS DO ANDROID CLÁSSICO 2D (100% COSMÉTICAS — ZERO ALTERAÇÃO DE ATRIBUTOS)
# ============================================================================

const SKINS: Array[Dictionary] = [
	{
		"id": "classic_green",
		"name": "CLÁSSICA VERDE",
		"price": 0,
		"desc": "VISUAL ORIGINAL EM PIXEL ART 2D DO ANDROID VERDE.",
		"body_main": Color("#3ddc84"),
		"body_light": Color("#7ef9b4"),
		"body_dark": Color("#1ea35a"),
		"accent": Color("#3ddc84"),
	},
	{
		"id": "glacial_blue",
		"name": "GLACIAL AZUL",
		"price": 100,
		"desc": "ACABAMENTO 2D EM AZUL CRISTALINO DAS CAVERNAS GELADAS.",
		"body_main": Color("#38bdf8"),
		"body_light": Color("#93e5ff"),
		"body_dark": Color("#0284c7"),
		"accent": Color("#38bdf8"),
	},
	{
		"id": "magmatic_red",
		"name": "MAGMÁTICA VERMELHA",
		"price": 200,
		"desc": "PALETA 2D RUBI FORJADA NO CALOR DO NÚCLEO DA TERRA.",
		"body_main": Color("#ef4444"),
		"body_light": Color("#fca5a5"),
		"body_dark": Color("#b91c1c"),
		"accent": Color("#f97316"),
	},
	{
		"id": "cosmic_violet",
		"name": "CÓSMICA VIOLETA",
		"price": 300,
		"desc": "TONALIDADE 2D VIOLETA INSPIRADA NA SUPERFÍCIE LUNAR.",
		"body_main": Color("#a855f7"),
		"body_light": Color("#e9d5ff"),
		"body_dark": Color("#7e22ce"),
		"accent": Color("#c084fc"),
	},
	{
		"id": "shadow_dark",
		"name": "SOMBRIA",
		"price": 400,
		"desc": "PALETA 2D GRAFITE E OBSIDIANA COM OLHOS BRANCOS EM CONTRASTE.",
		"body_main": Color("#475569"),
		"body_light": Color("#94a3b8"),
		"body_dark": Color("#1e293b"),
		"accent": Color("#94a3b8"),
	},
	{
		"id": "golden_royal",
		"name": "DOURADA",
		"price": 500,
		"desc": "EDIÇÃO 2D EM OURO CHAPADO DOS GUARDIÕES DO SANTUÁRIO.",
		"body_main": Color("#f59e0b"),
		"body_light": Color("#fef08a"),
		"body_dark": Color("#b45309"),
		"accent": Color("#fbbf24"),
	},
]

# ============================================================================
# CATÁLOGO REUTILIZÁVEL DE MASCOTES OPCIONAIS (PADRÃO: NENHUM)
# ============================================================================

const MASCOTS: Array[Dictionary] = [
	{
		"id": "kyra",
		"name": "KYRA",
		"subtitle": "RAPOSA ESPIRITUAL",
		"price": 0,
		"desc": "RAPOSA DE 9 CAUDAS: BIJUU, ONDA, CONTRA-ATAQUE, EVOLUÇÃO E MONTARIA.",
		"accent": Color("#ff9838"),
		"orb_color": Color("#fb923c"),
		"super_color": Color("#f97316"),
		"aura_color": Color("#ffb347"),
		"element": "spirit",
		"sprite_small": "res://pastas/kyra/kyra_pet_3d.png",
		"sprite_evolved": "res://pastas/kyra/kyra_mount_3d.png",
		"sprite_baryon": "res://pastas/kyra/kyra_baryon_3d.png",
		"sprite_mantle": "res://pastas/kyra/kyra_mantle_3d.png",
		"icon": "res://pastas/kyra/kyra_icon.png",
		"normal_cd": 1.2,
		"super_cd": 3.5,
		"shockwave_cd": 3.0,
		"evolve_coins": 15,
		"normal_damage": 2,
		"super_damage": 4,
		"slow_duration": 0.0,
		"burn_ticks": 0,
		"mount_speed_mult": 1.25,
		"mount_jump_mult": 1.15,
		"mantle_speed_mult": 1.16,
	},
	{
		"id": "ignis",
		"name": "IGNIS",
		"subtitle": "DRAGÃO DE FOGO",
		"price": 300,
		"desc": "DRAGÃO ÍGNEO: CHAMAS RÁPIDAS, DEFESA TÉRMICA, EVOLUÇÃO E MONTARIA.",
		"accent": Color("#ef4444"),
		"orb_color": Color("#f97316"),
		"super_color": Color("#ef4444"),
		"aura_color": Color("#fb7185"),
		"element": "fire",
		"sprite_small": "res://pastas/mascots/ignis_sheet.png",
		"sprite_evolved": "res://pastas/mascots/ignis_sheet.png",
		"sprite_baryon": "res://pastas/mascots/ignis_sheet.png",
		"sprite_mantle": "res://pastas/mascots/ignis_sheet.png",
		"icon": "res://pastas/mascots/ignis_sheet.png",
		"normal_cd": 1.2,
		"super_cd": 3.5,
		"shockwave_cd": 3.0,
		"evolve_coins": 15,
		"normal_damage": 2,
		"super_damage": 4,
		"slow_duration": 0.0,
		"burn_ticks": 1,
		"mount_speed_mult": 1.28,
		"mount_jump_mult": 1.12,
		"mantle_speed_mult": 1.18,
	},
	{
		"id": "boreal",
		"name": "BOREAL",
		"subtitle": "LOBO GLACIAL",
		"price": 400,
		"desc": "LOBO DE GELO: PROJÉTEIS GÉLIDOS COM LENTIDÃO, DEFESA GLACIAL E MONTARIA.",
		"accent": Color("#38bdf8"),
		"orb_color": Color("#7dd3fc"),
		"super_color": Color("#0ea5e9"),
		"aura_color": Color("#bae6fd"),
		"element": "ice",
		"sprite_small": "res://pastas/mascots/boreal_sheet.png",
		"sprite_evolved": "res://pastas/mascots/boreal_sheet.png",
		"sprite_baryon": "res://pastas/mascots/boreal_sheet.png",
		"sprite_mantle": "res://pastas/mascots/boreal_sheet.png",
		"icon": "res://pastas/mascots/boreal_sheet.png",
		"normal_cd": 1.2,
		"super_cd": 3.5,
		"shockwave_cd": 3.0,
		"evolve_coins": 15,
		"normal_damage": 2,
		"super_damage": 3,
		"slow_duration": 2.4,
		"burn_ticks": 0,
		"mount_speed_mult": 1.24,
		"mount_jump_mult": 1.18,
		"mantle_speed_mult": 1.15,
	},
	{
		"id": "astral",
		"name": "ASTRAL",
		"subtitle": "DRAGÃO CÓSMICO",
		"price": 600,
		"desc": "DRAGÃO CÓSMICO: ENERGIA ESTELAR, ONDAS LUMINOSAS, DEFESA E MONTARIA.",
		"accent": Color("#c084fc"),
		"orb_color": Color("#d8b4fe"),
		"super_color": Color("#a855f7"),
		"aura_color": Color("#e879f9"),
		"element": "cosmic",
		"sprite_small": "res://pastas/mascots/astral_sheet.png",
		"sprite_evolved": "res://pastas/mascots/astral_sheet.png",
		"sprite_baryon": "res://pastas/mascots/astral_sheet.png",
		"sprite_mantle": "res://pastas/mascots/astral_sheet.png",
		"icon": "res://pastas/mascots/astral_sheet.png",
		"normal_cd": 1.2,
		"super_cd": 3.5,
		"shockwave_cd": 2.8,
		"evolve_coins": 15,
		"normal_damage": 2,
		"super_damage": 4,
		"slow_duration": 0.0,
		"burn_ticks": 0,
		"mount_speed_mult": 1.22,
		"mount_jump_mult": 1.22,
		"mantle_speed_mult": 1.17,
	},
]

static var _skin_shader: Shader = preload("res://Scripts/shaders/android_skin_2d.gdshader")


static func get_skin(skin_id: String) -> Dictionary:
	for s: Dictionary in SKINS:
		if str(s["id"]) == skin_id:
			return s
	return SKINS[0]


static func has_skin(skin_id: String) -> bool:
	for s: Dictionary in SKINS:
		if str(s["id"]) == skin_id:
			return true
	return false


static func get_mascot(mascot_id: String) -> Dictionary:
	for m: Dictionary in MASCOTS:
		if str(m["id"]) == mascot_id:
			return m
	return {}


static func has_mascot(mascot_id: String) -> bool:
	for m: Dictionary in MASCOTS:
		if str(m["id"]) == mascot_id:
			return true
	return false


static func get_mascot_display_name(mascot_id: String) -> String:
	if mascot_id.is_empty() or mascot_id == "none":
		return "NENHUM"
	var m := get_mascot(mascot_id)
	if m.is_empty():
		return "NENHUM"
	return str(m["name"])


static func apply_skin_to_canvas_item(item: CanvasItem, skin_id: String) -> void:
	if item == null:
		return
	if skin_id.is_empty() or skin_id == "classic_green":
		item.material = null
		return
	var s := get_skin(skin_id)
	var mat := ShaderMaterial.new()
	mat.shader = _skin_shader
	mat.set_shader_parameter("body_main", s["body_main"])
	mat.set_shader_parameter("body_light", s["body_light"])
	mat.set_shader_parameter("body_dark", s["body_dark"])
	item.material = mat
