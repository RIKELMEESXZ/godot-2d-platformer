class_name ProgressionCatalog
extends RefCounted

const MAX_LEVEL: int = 50
const MAX_SKILL_TOMES: int = 3

const SLOT_ORDER: Array[String] = ["weapon", "shield", "armor", "amulet", "core", "kyra_gear"]
const SLOT_NAMES: Dictionary = {
	"weapon": "ESPADA",
	"shield": "ESCUDO",
	"armor": "ARMADURA",
	"amulet": "AMULETO",
	"core": "NÚCLEO",
	"kyra_gear": "KYRA",
}

const RARITY_NAMES: Dictionary = {
	"COMMON": "COMUM",
	"RARE": "RARO",
	"EPIC": "ÉPICO",
	"LEGENDARY": "LENDÁRIO",
}

const RARITY_COLORS: Dictionary = {
	"COMMON": Color("#cbd5e1"),
	"RARE": Color("#38bdf8"),
	"EPIC": Color("#c084fc"),
	"LEGENDARY": Color("#fbbf24"),
}

const SKILL_CATEGORIES: Array[String] = ["mobility", "sword", "shield", "kyra"]
const SKILL_CAT_NAMES: Dictionary = {
	"mobility": "MOBILIDADE",
	"sword": "ESPADA",
	"shield": "ESCUDO",
	"kyra": "KYRA",
}

const SKILLS: Array[Dictionary] = [
	# MOBILIDADE (4)
	{"id": "mob_sprint", "cat": "mobility", "name": "PASSO VELOZ", "desc": "+10 PCT VELOCIDADE DE CORRIDA E CONTROLE AÉREO.", "cost_sp": 1, "req_skill": "", "req_level": 1},
	{"id": "mob_double_jump", "cat": "mobility", "name": "SALTO DUPLO", "desc": "LIBERA 1 PULO EXTRA NO AR DURANTE A FASE.", "cost_sp": 1, "req_skill": "mob_sprint", "req_level": 2},
	{"id": "mob_wall_slide", "cat": "mobility", "name": "AGILIDADE EM PAREDES", "desc": "DESLIZAMENTO SUAVE E SALTO DE PAREDE (WALL JUMP).", "cost_sp": 2, "req_skill": "mob_double_jump", "req_level": 3},
	{"id": "mob_aqua_dash", "cat": "mobility", "name": "FLUXO ABISSAL E DASH", "desc": "-15 PCT RECARGA DO DASH E +20 PCT NATAÇÃO.", "cost_sp": 2, "req_skill": "mob_wall_slide", "req_level": 4},
	# ESPADA (4)
	{"id": "swd_combo", "cat": "sword", "name": "COMBO TRIPLO", "desc": "ENCADEIA 3 GOLPES CONSECUTIVOS COM FINALIZADOR.", "cost_sp": 1, "req_skill": "", "req_level": 1},
	{"id": "swd_air_pogo", "cat": "sword", "name": "GOLPE AÉREO E POGO", "desc": "ATAQUE DESCENDENTE NO AR COM IMPULSO AO ACERTAR.", "cost_sp": 1, "req_skill": "swd_combo", "req_level": 2},
	{"id": "swd_charged", "cat": "sword", "name": "GOLPE CARREGADO", "desc": "SEGURAR X CARREGA GOLPE DE IMPACTO AMPLIADO.", "cost_sp": 2, "req_skill": "swd_air_pogo", "req_level": 3},
	{"id": "swd_wave", "cat": "sword", "name": "ONDA DE ENERGIA", "desc": "FINALIZADOR DO COMBO DISPARA ONDA DE LÂMINA.", "cost_sp": 2, "req_skill": "swd_charged", "req_level": 4},
	# ESCUDO (4)
	{"id": "shd_battery", "cat": "shield", "name": "NÚCLEO DO ESCUDO", "desc": "+30 PCT CAPACIDADE E RECARGA DO ESCUDO FRONTAL.", "cost_sp": 1, "req_skill": "", "req_level": 1},
	{"id": "shd_perfect", "cat": "shield", "name": "DEFESA PERFEITA", "desc": "BLOQUEAR NO INSTANTE EXATO ZERA CUSTO E GERA XP.", "cost_sp": 1, "req_skill": "shd_battery", "req_level": 2},
	{"id": "shd_reflect", "cat": "shield", "name": "REFLEXO ESPIRITUAL", "desc": "DEFESA PERFEITA REFLETE PROJÉTEIS COMPATÍVEIS.", "cost_sp": 2, "req_skill": "shd_perfect", "req_level": 3},
	{"id": "shd_fortitude", "cat": "shield", "name": "ÉGIDE TEMPORÁRIA", "desc": "BLOQUEIO CONCEDE +0.35S DE RESISTÊNCIA EXTRA.", "cost_sp": 2, "req_skill": "shd_reflect", "req_level": 4},
	# KYRA (4)
	{"id": "kyr_pool", "cat": "kyra", "name": "RESERVA ESPIRITUAL", "desc": "+20 ENERGIA NATURAL MÁXIMA E +20 PCT REGENERAÇÃO.", "cost_sp": 1, "req_skill": "", "req_level": 1},
	{"id": "kyr_orbs", "cat": "kyra", "name": "BIJUU APRIMORADA", "desc": "-15 PCT RECARGA EM BIJUU E ATAQUE SOBRECARREGADO.", "cost_sp": 1, "req_skill": "kyr_pool", "req_level": 2},
	{"id": "kyr_shock", "cat": "kyra", "name": "ONDA E CONTRA-ATAQUE", "desc": "+20 PCT RAIO DA ONDA DE CHOQUE E CONTRA-ATAQUE ÁGIL.", "cost_sp": 2, "req_skill": "kyr_orbs", "req_level": 3},
	{"id": "kyr_mount_mastery", "cat": "kyra", "name": "MESTRIA DA MONTARIA", "desc": "+12 PCT VELOCIDADE MONTADA E +2.5S MANTO ESPIRITUAL.", "cost_sp": 2, "req_skill": "kyr_shock", "req_level": 4},
]

const EQUIPMENT: Array[Dictionary] = [
	{
		"id": "eq_cavern_blade",
		"name": "ESPADA CRISTALINA",
		"slot": "weapon",
		"rarity": "COMMON",
		"world_origin": "MUNDO 1 - CAVERNAS",
		"req_level": 1,
		"shop_price": 20,
		"desc": "LÂMINA DE QUARTZO AZUL DAS CAVERNAS SUBTERRÂNEAS.",
		"stats": {"damage": 1, "speed": 0.03},
	},
	{
		"id": "eq_cavern_aegis",
		"name": "ÉGIDE DE QUARTZO",
		"slot": "shield",
		"rarity": "RARE",
		"world_origin": "MUNDO 1 - CAVERNAS",
		"req_level": 1,
		"shop_price": 30,
		"desc": "ESCUDO CRISTALINO QUE AMPLIA A DEFESA NAS CAVERNAS.",
		"stats": {"shield": 0.25},
	},
	{
		"id": "eq_lunar_amulet",
		"name": "AMULETO GRAVITACIONAL",
		"slot": "amulet",
		"rarity": "RARE",
		"world_origin": "MUNDO 2 - LUNAR",
		"req_level": 2,
		"shop_price": 35,
		"desc": "REDUZ O PESO DOS SALTOS COM ENERGIA LUNAR.",
		"stats": {"jump": 0.08, "speed": 0.06},
	},
	{
		"id": "eq_lunar_core",
		"name": "NÚCLEO CÓSMICO",
		"slot": "core",
		"rarity": "EPIC",
		"world_origin": "MUNDO 2 - LUNAR",
		"req_level": 3,
		"shop_price": 50,
		"desc": "CONCENTRADOR ESTELAR QUE ACELERA A ENERGIA NATURAL.",
		"stats": {"kyra_regen": 0.25, "dash_cd": -0.10},
	},
	{
		"id": "eq_core_blade",
		"name": "LÂMINA MAGMÁTICA",
		"slot": "weapon",
		"rarity": "EPIC",
		"world_origin": "MUNDO 3 - NÚCLEO",
		"req_level": 3,
		"shop_price": 55,
		"desc": "ESPADA FORJADA EM LAVA COM GOLPES DE ENERGIA TÉRMICA.",
		"stats": {"damage": 1, "speed": 0.05},
	},
	{
		"id": "eq_core_armor",
		"name": "ARMADURA DE OBSIDIANA",
		"slot": "armor",
		"rarity": "EPIC",
		"world_origin": "MUNDO 3 - NÚCLEO",
		"req_level": 3,
		"shop_price": 55,
		"desc": "PROTEÇÃO VULCÂNICA RESISTENTE AO CALOR DO NÚCLEO.",
		"stats": {"shield": 0.20, "invuln": 0.15},
	},
	{
		"id": "eq_aqua_amulet",
		"name": "BRÂNQUIA ABISSAL",
		"slot": "amulet",
		"rarity": "EPIC",
		"world_origin": "MUNDO 4 - AQUÁTICO",
		"req_level": 4,
		"shop_price": 60,
		"desc": "MELHORA A NATAÇÃO E RESISTÊNCIA A CORRENTES SUBMERSAS.",
		"stats": {"swim": 0.22, "speed": 0.05},
	},
	{
		"id": "eq_aqua_kyra_ribbon",
		"name": "FITA DAS MARÉS (KYRA)",
		"slot": "kyra_gear",
		"rarity": "LEGENDARY",
		"world_origin": "MUNDO 4 - AQUÁTICO",
		"req_level": 4,
		"shop_price": 75,
		"desc": "ACESSÓRIO LENDÁRIO QUE HARMONIZA AS 9 CAUDAS DA KYRA.",
		"stats": {"kyra_regen": 0.35, "kyra_cd": -0.15},
	},
	{
		"id": "eq_iron_shield",
		"name": "ESCUDO DO EXPLORADOR",
		"slot": "shield",
		"rarity": "COMMON",
		"world_origin": "LOJA DE EXPEDIÇÃO",
		"req_level": 1,
		"shop_price": 18,
		"desc": "ESCUDO EQUILIBRADO PARA NOVOS EXPLORADORES.",
		"stats": {"shield": 0.15},
	},
	{
		"id": "eq_spirit_armor",
		"name": "MALHA ESPIRITUAL",
		"slot": "armor",
		"rarity": "RARE",
		"world_origin": "LOJA DE EXPEDIÇÃO",
		"req_level": 2,
		"shop_price": 32,
		"desc": "ARMADURA LEVE QUE AMPLIFICA A RESSONÂNCIA COM KYRA.",
		"stats": {"kyra_regen": 0.18, "invuln": 0.10},
	},
	{
		"id": "eq_kyra_bell",
		"name": "SINO DO NÚCLEO (KYRA)",
		"slot": "kyra_gear",
		"rarity": "RARE",
		"world_origin": "LOJA DE EXPEDIÇÃO",
		"req_level": 1,
		"shop_price": 28,
		"desc": "SINO ESPIRITUAL QUE ACELERA AS HABILIDADES DA KYRA.",
		"stats": {"kyra_regen": 0.20, "kyra_cd": -0.08},
	},
	{
		"id": "eq_sanctuary_core",
		"name": "NÚCLEO DO SANTUÁRIO",
		"slot": "core",
		"rarity": "LEGENDARY",
		"world_origin": "CHEFES E DESAFIOS",
		"req_level": 5,
		"shop_price": 90,
		"desc": "ARTEFATO SUPREMO QUE ELEVA VELOCIDADE, ESCUDO E KYRA.",
		"stats": {"speed": 0.08, "shield": 0.20, "kyra_regen": 0.30},
	},
]

const SHOP_CONSUMABLES: Array[Dictionary] = [
	{"id": "shop_pu_shield", "kind": "powerup", "target": "SHIELD_CRYSTAL", "name": "CRISTAL DE PROTEÇÃO", "desc": "ATIVA PROTEÇÃO IMEDIATA PARA A PRÓXIMA EXPEDIÇÃO.", "price": 15},
	{"id": "shop_pu_kyra", "kind": "powerup", "target": "KYRA_ESSENCE", "name": "ESSÊNCIA DA KYRA", "desc": "RECARGA ESPIRITUAL E ACELERAÇÃO DA KYRA.", "price": 18},
	{"id": "shop_pu_force", "kind": "powerup", "target": "FORCE_FRAGMENT", "name": "FRAGMENTO DE FORÇA", "desc": "AUMENTO TEMPORÁRIO DE PODER DE COMBATE.", "price": 15},
	{"id": "shop_energy_refill", "kind": "energy", "target": "100", "name": "ELIXIR DE ENERGIA KYRA", "desc": "RESTAURA 100 PCT DA ENERGIA NATURAL DA KYRA.", "price": 12},
	{"id": "shop_skill_tome", "kind": "skill_point", "target": "1", "name": "TOMO DE HABILIDADE (+1 SP)", "desc": "CONCEDE +1 PONTO PARA A ÁRVORE (LIMITE 3).", "price": 40},
	{"id": "cos_starlight", "kind": "cosmetic", "target": "starlight_aura", "name": "AURA ESTELAR (COSMÉTICO)", "desc": "EFEITO VISUAL VIOLETA-DOURADO NO PROTAGONISTA.", "price": 25},
	{"id": "cos_magma", "kind": "cosmetic", "target": "magma_aura", "name": "AURA MAGMÁTICA (COSMÉTICO)", "desc": "EFEITO VISUAL ÍGNEO NO PROTAGONISTA.", "price": 25},
	{"id": "cos_abyssal", "kind": "cosmetic", "target": "abyssal_aura", "name": "AURA ABISSAL (COSMÉTICO)", "desc": "EFEITO VISUAL CIANO OCEÂNICO NO PROTAGONISTA.", "price": 25},
]


static func xp_for_next_level(level: int) -> int:
	return 60 + maxi(0, level - 1) * 35


static func get_skill(skill_id: String) -> Dictionary:
	for s: Dictionary in SKILLS:
		if str(s["id"]) == skill_id:
			return s
	return {}


static func get_equipment(item_id: String) -> Dictionary:
	for e: Dictionary in EQUIPMENT:
		if str(e["id"]) == item_id:
			return e
	return {}


static func get_shop_offer(offer_id: String) -> Dictionary:
	for o: Dictionary in SHOP_CONSUMABLES:
		if str(o["id"]) == offer_id:
			return o
	return {}


static func get_cosmetic_color(cosmetic_id: String) -> Color:
	match cosmetic_id:
		"starlight_aura":
			return Color("#c084fc")
		"magma_aura":
			return Color("#f97316")
		"abyssal_aura":
			return Color("#06b6d4")
		_:
			return Color("#3ddc84")
