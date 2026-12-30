class_name WorldRegistry
extends RefCounted

const WORLDS: Array[Dictionary] = [
	{
		"id": "world_1",
		"number": 1,
		"name": "CAVERNAS SUBTERRÂNEAS",
		"subtitle": "EXPEDIÇÃO CLÁSSICA - GRAVIDADE 1.0X",
		"playable": true,
		"gravity_scale": 1.0,
		"accent": Color("#38bdf8"),
		"badge_id": "sanctuary_victor",
		"badge_title": "LENDA DO SANTUÁRIO",
		"stages": [
			{"key": "stage_1", "label": "1-1 CAVERNA AZUL", "scene": "res://Scenes/Main.tscn"},
			{"key": "stage_2", "label": "1-2 GRUTA CARMESIM", "scene": "res://Scenes/stage_2_crimson.tscn"},
			{"key": "stage_3", "label": "1-3 PROFUNDEZAS", "scene": "res://Scenes/stage_3_depths.tscn"},
		],
		"arena": {"key": "stage_3_boss", "label": "ARENA: SENHOR DO SANTUÁRIO", "scene": "res://Scenes/sanctuary_boss_arena.tscn"},
	},
	{
		"id": "world_2",
		"number": 2,
		"name": "SUPERFÍCIE LUNAR",
		"subtitle": "BAIXA GRAVIDADE 0.56X - CRATERAS E ÓRBITA",
		"playable": true,
		"gravity_scale": 0.56,
		"accent": Color("#c084fc"),
		"badge_id": "lunar_conqueror",
		"badge_title": "CONQUISTADOR LUNAR",
		"stages": [
			{"key": "world_2_1", "label": "2-1 CRATERAS DA LUA", "scene": "res://Scenes/world2_stage1.tscn"},
			{"key": "world_2_2", "label": "2-2 PLATAFORMAS ORBITAIS", "scene": "res://Scenes/world2_stage2.tscn"},
			{"key": "world_2_3", "label": "2-3 CIDADELA ESTELAR", "scene": "res://Scenes/world2_stage3.tscn"},
		],
		"arena": {"key": "world_2_boss", "label": "ARENA: GUARDIÃO ORBITAL", "scene": "res://Scenes/world2_boss_arena.tscn"},
	},
	{
		"id": "world_3",
		"number": 3,
		"name": "NÚCLEO DA TERRA",
		"subtitle": "LAVA E GÊISERES - CALOR VULCÂNICO",
		"playable": true,
		"gravity_scale": 1.0,
		"accent": Color("#f97316"),
		"badge_id": "core_master",
		"badge_title": "SENHOR DO MAGMA",
		"stages": [
			{"key": "world_3_1", "label": "3-1 CAVERNAS DE LAVA", "scene": "res://Scenes/world3_stage1.tscn"},
			{"key": "world_3_2", "label": "3-2 FORJA VULCÂNICA", "scene": "res://Scenes/world3_stage2.tscn"},
			{"key": "world_3_3", "label": "3-3 CORAÇÃO MAGMÁTICO", "scene": "res://Scenes/world3_stage3.tscn"},
		],
		"arena": {"key": "world_3_boss", "label": "ARENA: TITÃ MAGMÁTICO", "scene": "res://Scenes/world3_boss_arena.tscn"},
	},
	{
		"id": "world_4",
		"number": 4,
		"name": "REINO AQUÁTICO",
		"subtitle": "NADO SUBMERSO 0.24X - RECIFES E ABISMO",
		"playable": true,
		"gravity_scale": 0.24,
		"accent": Color("#06b6d4"),
		"badge_id": "abyss_master",
		"badge_title": "MESTRE DOS ABISMOS",
		"stages": [
			{"key": "world_4_1", "label": "4-1 RECIFE SUBMERSO", "scene": "res://Scenes/world4_stage1.tscn"},
			{"key": "world_4_2", "label": "4-2 RUÍNAS AFUNDADAS", "scene": "res://Scenes/world4_stage2.tscn"},
			{"key": "world_4_3", "label": "4-3 FOSSA ABISSAL", "scene": "res://Scenes/world4_stage3.tscn"},
		],
		"arena": {"key": "world_4_boss", "label": "ARENA: LEVIATÃ ABISSAL", "scene": "res://Scenes/world4_boss_arena.tscn"},
	},
]


static func get_world(world_id: String) -> Dictionary:
	for w: Dictionary in WORLDS:
		if str(w["id"]) == world_id:
			return w
	return {}


static func get_playable_world_ids() -> Array[String]:
	var ids: Array[String] = []
	for w: Dictionary in WORLDS:
		if bool(w["playable"]):
			ids.append(str(w["id"]))
	return ids
