class_name PowerupCatalog
extends RefCounted

const MAX_ACTIVE_TIMED_BUFFS: int = 2

const HERO_FORM_NORMAL: int = 0
const HERO_FORM_AMPLIFIED: int = 1
const HERO_FORM_SPIRITUAL: int = 2

const COINS_FOR_AMPLIFIED: int = 25
const COINS_FOR_SPIRITUAL: int = 50
const COINS_FOR_EXPEDITION_BONUS: int = 75

const POWERUPS: Dictionary = {
	"ENERGY_CORE": {
		"id": "ENERGY_CORE",
		"name": "NÚCLEO DE ENERGIA",
		"short": "ENERGIA",
		"desc": "RECUPERA +40 ENERGIA DA KYRA E RECARREGA O DASH.",
		"icon_idx": 0,
		"duration": 0.0,
		"color": Color("#3ddc84"),
	},
	"SHIELD_CRYSTAL": {
		"id": "SHIELD_CRYSTAL",
		"name": "CRISTAL DE PROTEÇÃO",
		"short": "PROTEÇÃO",
		"desc": "ABSORVE 1 IMPACTO TEMPORARIAMENTE E RESTAURA ESCUDO.",
		"icon_idx": 1,
		"duration": 12.0,
		"color": Color("#38bdf8"),
	},
	"SPEED_ESSENCE": {
		"id": "SPEED_ESSENCE",
		"name": "ESSÊNCIA DE VELOCIDADE",
		"short": "VELOCIDADE",
		"desc": "+26 PCT DE VELOCIDADE DE CORRIDA POR 10 SEGUNDOS.",
		"icon_idx": 2,
		"duration": 10.0,
		"color": Color("#60a5fa"),
	},
	"JUMP_ORB": {
		"id": "JUMP_ORB",
		"name": "ORBE DE SALTO",
		"short": "SALTO",
		"desc": "+20 PCT DE IMPULSO DE SALTO POR 10 SEGUNDOS.",
		"icon_idx": 3,
		"duration": 10.0,
		"color": Color("#fbbf24"),
	},
	"FORCE_FRAGMENT": {
		"id": "FORCE_FRAGMENT",
		"name": "FRAGMENTO DE FORÇA",
		"short": "FORÇA",
		"desc": "+1 DE DANO DE COMBATE CORPO A CORPO POR 10 SEGUNDOS.",
		"icon_idx": 4,
		"duration": 10.0,
		"color": Color("#fb7185"),
	},
	"KYRA_ESSENCE": {
		"id": "KYRA_ESSENCE",
		"name": "ESSÊNCIA DA KYRA",
		"short": "KYRA+",
		"desc": "+30 ENERGIA E RECARGA ACELERADA DAS HABILIDADES DA KYRA.",
		"icon_idx": 5,
		"duration": 12.0,
		"color": Color("#c084fc"),
	},
}


static func get_powerup(powerup_id: String) -> Dictionary:
	return POWERUPS.get(powerup_id, {})


static func get_form_name(tier: int) -> String:
	match tier:
		HERO_FORM_SPIRITUAL:
			return "ESPIRITUAL"
		HERO_FORM_AMPLIFIED:
			return "AMPLIADA"
		_:
			return "NORMAL"


static func get_form_color(tier: int) -> Color:
	match tier:
		HERO_FORM_SPIRITUAL:
			return Color("#fbbf24")
		HERO_FORM_AMPLIFIED:
			return Color("#3ddc84")
		_:
			return Color("#7dd3fc")
