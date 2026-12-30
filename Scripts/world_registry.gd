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
		"subtitle": "MAGMA E GÊISERES - ETAPA 17B (EM BREVE)",
		"playable": false,
		"gravity_scale": 1.0,
		"accent": Color("#f97316"),
		"stages": [],
		"arena": {},
	},
	{
		"id": "world_4",
		"number": 4,
		"name": "ABISMO AQUÁTICO",
		"subtitle": "RUÍNAS SUBMERSAS - ETAPA 17C (EM BREVE)",
		"playable": false,
		"gravity_scale": 0.45,
		"accent": Color("#06b6d4"),
		"stages": [],
		"arena": {},
	},
]


static func get_world(world_id: String) -> Dictionary:
	for w in WORLDS:
		if str(w["id"]) == world_id:
			return w
	return {}


static func get_playable_world_ids() -> Array[String]:
	var ids: Array[String] = []
	for w in WORLDS:
		if bool(w["playable"]):
			ids.append(str(w["id"]))
	return ids
