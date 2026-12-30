class_name ExplorationCatalog
extends RefCounted

const WORLD_IDS: Array[String] = ["world_1", "world_2", "world_3", "world_4"]

const WORLD_NAMES: Dictionary = {
	"world_1": "MUNDO 1 - CAVERNAS SUBTERRÂNEAS",
	"world_2": "MUNDO 2 - SUPERFÍCIE LUNAR",
	"world_3": "MUNDO 3 - NÚCLEO DA TERRA",
	"world_4": "MUNDO 4 - REINO AQUÁTICO",
}

const WORLD_SHORT_NAMES: Dictionary = {
	"world_1": "M1 SUBTERRÂNEO",
	"world_2": "M2 LUNAR",
	"world_3": "M3 NÚCLEO",
	"world_4": "M4 AQUÁTICO",
}

const WORLD_ACCENTS: Dictionary = {
	"world_1": Color("#38bdf8"),
	"world_2": Color("#c084fc"),
	"world_3": Color("#f97316"),
	"world_4": Color("#06b6d4"),
}

# Conexoes reais de portais secretos existentes dentro das fases
const WORLD_PORTAL_LINKS: Array[Dictionary] = [
	{"from": "world_1", "to": "world_2", "label": "FASE 1-1 <-> FASE 2-1 (PORTAL LUNAR)"},
	{"from": "world_2", "to": "world_3", "label": "FASE 2-3 -> FASE 3-1 (PORTAL DO NÚCLEO)"},
	{"from": "world_3", "to": "world_4", "label": "FASE 3-1 -> FASE 4-1 (PORTAL AQUÁTICO)"},
	{"from": "world_4", "to": "world_1", "label": "FASE 4-1 -> FASE 1-1 (RETORNO À CAVERNA)"},
]

# Reliquias reais disponiveis e coletaveis nos 4 mundos (1 por mundo, sem dependencia de Kyra ou barreiras)
const RELICS: Array[Dictionary] = [
	{
		"id": "relic_w1_prism",
		"world_id": "world_1",
		"name": "PRISMA ANCESTRAL",
		"desc": "CRISTAL LAPIDADO NAS GALERIAS DA CAVERNA AZUL.",
		"icon_idx": 0,
		"reward_coins": 12,
	},
	{
		"id": "relic_w2_fragment",
		"world_id": "world_2",
		"name": "FRAGMENTO LUNAR",
		"desc": "ROCHA LUMINOSA DE BAIXA GRAVIDADE DAS CRATERAS.",
		"icon_idx": 2,
		"reward_coins": 14,
	},
	{
		"id": "relic_w3_ember",
		"world_id": "world_3",
		"name": "CORAÇÃO DE BRASA",
		"desc": "NÚCLEO VULCÂNICO FORJADO NO CALOR DO MAGMA.",
		"icon_idx": 4,
		"reward_coins": 16,
	},
	{
		"id": "relic_w4_pearl",
		"world_id": "world_4",
		"name": "PÉROLA ABISSAL",
		"desc": "TESOURO LUMINOSO DAS CORRENTES SUBMERSAS.",
		"icon_idx": 6,
		"reward_coins": 18,
	},
]

# Reliquias historicas de sistemas retirados (mantidas apenas para compatibilidade de saves antigos)
const RETIRED_RELIC_IDS: Array[String] = [
	"relic_w1_seal",
	"relic_w2_astrolabe",
	"relic_w3_anvil",
	"relic_w4_trident",
]

# Areas secretas reais acessiveis nos 4 mundos (sem barreiras artificiais)
const SECRETS: Array[Dictionary] = [
	{"id": "secret_w1_1", "world_id": "world_1", "name": "CÂMARA DOS CRISTAIS", "hint": "EXPLORE A GALERIA SUPERIOR DA CAVERNA AZUL."},
	{"id": "secret_w2_1", "world_id": "world_2", "name": "CRATERA OCULTA", "hint": "SALTE COM BAIXA GRAVIDADE SOBRE AS PLATAFORMAS DAS CRATERAS."},
	{"id": "secret_w3_1", "world_id": "world_3", "name": "GALERIA DE MAGMA", "hint": "OBSERVE O BRILHO DOURADO NAS CAVERNAS DE LAVA."},
	{"id": "secret_w4_1", "world_id": "world_4", "name": "GRUTA CORAL", "hint": "NADE PELAS RUNAS CIANO DO RECIFE SUBMERSO."},
]

# Exploradores reais posicionados atras do ponto inicial (nao bloqueiam a corrida)
const NPCS: Array[Dictionary] = [
	{
		"id": "npc_lumen",
		"world_id": "world_1",
		"name": "ANCIÃO LÚMEN",
		"role": "GUARDIÃO DAS CAVERNAS",
		"npc_idx": 0,
		"lines": [
			"BEM-VINDO À CAVERNA AZUL, AVENTUREIRO!",
			"SALTE ATÉ A PLATAFORMA ELEVADA PARA O PORTAL LUNAR OU EXPLORE O PRISMA ANCESTRAL.",
			"COLETE 100 MOEDAS PARA GANHAR VIDA EXTRA E CRESCER EM COMBATE!"
		],
		"repeat_lines": [
			"OS QUATRO MUNDOS ESTÃO CONECTADOS POR PORTAIS ELEVADOS. BOA EXPLORAÇÃO!"
		],
	},
	{
		"id": "npc_lyra",
		"world_id": "world_2",
		"name": "EXPLORADORA LYRA",
		"role": "ASTRÔNOMA ORBITAL",
		"npc_idx": 1,
		"lines": [
			"A BAIXA GRAVIDADE LUNAR PERMITE SALTOS AMPLOS ENTRE AS CRATERAS.",
			"PROCURE O FRAGMENTO LUNAR E O PORTAL DO DESAFIO ORBITAL.",
			"NA CIDADELA ESTELAR (2-3) HÁ UM PORTAL PARA O NÚCLEO DA TERRA!"
		],
		"repeat_lines": [
			"CONCLUA A ARENA DO GUARDIÃO ORBITAL PARA CONQUISTAR O SELO LUNAR!"
		],
	},
	{
		"id": "npc_ignis",
		"world_id": "world_3",
		"name": "FERREIRO IGNIS",
		"role": "MESTRE DA FORJA",
		"npc_idx": 2,
		"lines": [
			"CUIDADO COM OS GÊISERES DE LAVA E OS GOLENS DE OBSIDIANA!",
			"O CORAÇÃO DE BRASA BRILHA NAS ALTURAS DAS CAVERNAS DE LAVA.",
			"O PORTAL AQUÁTICO LEVA DIRETAMENTE AO REINO SUBMERSO."
		],
		"repeat_lines": [
			"ENFRENTE O TITÃ MAGMÁTICO COM ESCUDO E DASH BEM CALIBRADOS!"
		],
	},
	{
		"id": "npc_maris",
		"world_id": "world_4",
		"name": "GUARDIÃ MARIS",
		"role": "SÁBIA DOS CORAIS",
		"npc_idx": 3,
		"lines": [
			"NAS ÁGUAS DO RECIFE VOCÊ PODE NADAR LIVREMENTE PARA CIMA E MERGULHAR.",
			"PROCURE A PÉROLA ABISSAL E O DESAFIO DO MERGULHO NAS CORRENTES.",
			"O LEVIATÃ ABISSAL GUARDA O SELO FINAL DOS QUATRO MUNDOS!"
		],
		"repeat_lines": [
			"USE O PORTAL SOBRE O CORAL PARA RETORNAR À CAVERNA AZUL QUANDO QUISER."
		],
	},
]

# 4 Desafios opcionais (1 por mundo, todos 100% jogaveis solo com portal de retorno inicial e final)
const CHALLENGES: Array[Dictionary] = [
	{
		"id": "challenge_cavern_precision",
		"world_id": "world_1",
		"biome": "cavern",
		"mode": "collect",
		"name": "DESAFIO 1 - SALTO SUBTERRÂNEO",
		"desc": "COLETE 6 ORBES EM PLATAFORMAS ANTES DO TEMPO ACABAR.",
		"target_count": 6,
		"time_limit": 40.0,
		"reward_coins": 25,
		"extra_life": false,
	},
	{
		"id": "challenge_lunar_combat",
		"world_id": "world_2",
		"biome": "lunar",
		"mode": "combat",
		"name": "DESAFIO 2 - COMBATE ORBITAL",
		"desc": "DERROTE 4 INIMIGOS LUNARES EM BAIXA GRAVIDADE DENTRO DO PRAZO.",
		"target_count": 4,
		"time_limit": 45.0,
		"reward_coins": 30,
		"extra_life": false,
	},
	{
		"id": "challenge_core_survival",
		"world_id": "world_3",
		"biome": "core",
		"mode": "time_trial",
		"name": "DESAFIO 3 - CORRIDA MAGMÁTICA",
		"desc": "ATRAVESSE A FORJA VULCÂNICA E ALCANCE O PORTAL FINAL EM 35 SEGUNDOS.",
		"target_count": 1,
		"time_limit": 35.0,
		"reward_coins": 35,
		"extra_life": false,
	},
	{
		"id": "challenge_aquatic_dive",
		"world_id": "world_4",
		"biome": "aquatic",
		"mode": "aquatic_dive",
		"name": "DESAFIO 4 - MERGULHO ABISSAL",
		"desc": "NADE PELAS CORRENTES E COLETE 5 PÉROLAS SUBMERSAS ANTES DO TEMPO ACABAR.",
		"target_count": 5,
		"time_limit": 50.0,
		"reward_coins": 40,
		"extra_life": true,
	},
]

# 10 Missoes 100% reais e alcancaveis nos 4 mundos (zero baus, zero power-ups, zero Kyra, zero barreiras)
const QUESTS: Array[Dictionary] = [
	{
		"id": "q_first_expedition",
		"category": "PRINCIPAL",
		"title": "PRIMEIRA EXPEDIÇÃO",
		"desc": "DESCUBRA 1 ÁREA SECRETA OU CONVERSE COM UM EXPLORADOR.",
		"goal": 1,
		"reward_coins": 15,
		"extra_life": false,
	},
	{
		"id": "q_secret_hunter",
		"category": "EXPLORAÇÃO",
		"title": "CAÇADOR DE SEGREDOS",
		"desc": "DESCUBRA 3 ÁREAS SECRETAS PELOS QUATRO MUNDOS.",
		"goal": 3,
		"reward_coins": 35,
		"extra_life": false,
	},
	{
		"id": "q_coin_vault",
		"category": "COLETA",
		"title": "TESOURO DOS MUNDOS",
		"desc": "COLETE 30 MOEDAS EM SUAS EXPEDIÇÕES.",
		"goal": 30,
		"reward_coins": 25,
		"extra_life": false,
	},
	{
		"id": "q_crystal_seeker",
		"category": "CRISTAIS",
		"title": "COLETOR DE CRISTAIS",
		"desc": "COLETE 8 CRISTAIS ENERGÉTICOS NA CAMPANHA.",
		"goal": 8,
		"reward_coins": 30,
		"extra_life": false,
	},
	{
		"id": "q_cavern_warden",
		"category": "COMBATE",
		"title": "GUARDIÃO DO COMBATE",
		"desc": "DERROTE 5 INIMIGOS EM QUALQUER MUNDO.",
		"goal": 5,
		"reward_coins": 30,
		"extra_life": false,
	},
	{
		"id": "q_relic_collector",
		"category": "RELÍQUIAS",
		"title": "GUARDIÃO DAS RELÍQUIAS",
		"desc": "COLETE AS 4 RELÍQUIAS DOS QUATRO MUNDOS.",
		"goal": 4,
		"reward_coins": 50,
		"extra_life": false,
	},
	{
		"id": "q_npc_chronicles",
		"category": "ENCONTROS",
		"title": "CRÔNICAS DOS MUNDOS",
		"desc": "CONVERSE COM OS 4 EXPLORADORES DOS MUNDOS.",
		"goal": 4,
		"reward_coins": 40,
		"extra_life": false,
	},
	{
		"id": "q_challenge_champion",
		"category": "DESAFIOS",
		"title": "CAMPEÃO DOS DESAFIOS",
		"desc": "CONCLUA 2 DESAFIOS ESPECIAIS EM PORTAIS.",
		"goal": 2,
		"reward_coins": 55,
		"extra_life": true,
	},
	{
		"id": "q_boss_slayer",
		"category": "CHEFES",
		"title": "DESAFIANTE DAS ARENAS",
		"desc": "DERROTE AO MENOS 1 CHEFE DE MUNDO.",
		"goal": 1,
		"reward_coins": 45,
		"extra_life": false,
	},
	{
		"id": "q_hero_growth",
		"category": "CLÁSSICO",
		"title": "FORMA AMPLIADA",
		"desc": "ALCANCE A FORMA AMPLIADA COLETANDO MOEDAS.",
		"goal": 1,
		"reward_coins": 25,
		"extra_life": false,
	},
]


static func get_relic(relic_id: String) -> Dictionary:
	for r: Dictionary in RELICS:
		if str(r["id"]) == relic_id:
			return r
	return {}


static func get_secret(secret_id: String) -> Dictionary:
	for s: Dictionary in SECRETS:
		if str(s["id"]) == secret_id:
			return s
	return {}


static func get_npc(npc_id: String) -> Dictionary:
	for n: Dictionary in NPCS:
		if str(n["id"]) == npc_id:
			return n
	return {}


static func get_challenge(challenge_id: String) -> Dictionary:
	var lookup := "challenge_aquatic_dive" if challenge_id == "challenge_aquatic_kyra" else challenge_id
	for ch: Dictionary in CHALLENGES:
		if str(ch["id"]) == lookup:
			return ch
	return {}


static func get_challenge_for_world(world_id: String) -> Dictionary:
	for ch: Dictionary in CHALLENGES:
		if str(ch["world_id"]) == world_id:
			return ch
	return {}


static func get_quest(quest_id: String) -> Dictionary:
	for q: Dictionary in QUESTS:
		if str(q["id"]) == quest_id:
			return q
	return {}


static func get_world_ids_for(list_data: Array[Dictionary], world_id: String) -> Array[String]:
	var out: Array[String] = []
	for item: Dictionary in list_data:
		if str(item.get("world_id", "")) == world_id:
			out.append(str(item["id"]))
	return out
