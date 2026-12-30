class_name ExplorationCatalog
extends RefCounted

const WORLD_IDS: Array[String] = ["world_1", "world_2", "world_3", "world_4"]

const WORLD_NAMES: Dictionary = {
	"world_1": "MUNDO 1 - CAVERNAS SUBTERRÂNEAS",
	"world_2": "MUNDO 2 - SUPERFÍCIE LUNAR",
	"world_3": "MUNDO 3 - NÚCLEO DA TERRA",
	"world_4": "MUNDO 4 - REINO AQUÁTICO",
}

const WORLD_ACCENTS: Dictionary = {
	"world_1": Color("#38bdf8"),
	"world_2": Color("#c084fc"),
	"world_3": Color("#f97316"),
	"world_4": Color("#06b6d4"),
}

const RELICS: Array[Dictionary] = [
	{
		"id": "relic_w1_prism",
		"world_id": "world_1",
		"name": "PRISMA ANCESTRAL",
		"desc": "CRISTAL LAPIDADO NAS GALERIAS DA CAVERNA AZUL.",
		"icon_idx": 0,
		"spiritual": false,
		"reward_coins": 12,
		"reward_energy": 20.0,
	},
	{
		"id": "relic_w1_seal",
		"world_id": "world_1",
		"name": "SELO DAS PROFUNDEZAS",
		"desc": "ARTEFATO RÚNICO QUE RESSOA COM A ENERGIA DA KYRA.",
		"icon_idx": 1,
		"spiritual": true,
		"reward_coins": 15,
		"reward_energy": 35.0,
	},
	{
		"id": "relic_w2_fragment",
		"world_id": "world_2",
		"name": "FRAGMENTO LUNAR",
		"desc": "ROCHA LUMINOSA DE BAIXA GRAVIDADE DAS CRATERAS.",
		"icon_idx": 2,
		"spiritual": false,
		"reward_coins": 14,
		"reward_energy": 20.0,
	},
	{
		"id": "relic_w2_astrolabe",
		"world_id": "world_2",
		"name": "ASTROLÁBIO ESTELAR",
		"desc": "BÚSSOLA CÓSMICA PROTEGIDA POR SELO ESPIRITUAL.",
		"icon_idx": 3,
		"spiritual": true,
		"reward_coins": 18,
		"reward_energy": 35.0,
	},
	{
		"id": "relic_w3_ember",
		"world_id": "world_3",
		"name": "CORAÇÃO DE BRASA",
		"desc": "NÚCLEO VULCÂNICO FORJADO NO CALOR DO MAGMA.",
		"icon_idx": 4,
		"spiritual": false,
		"reward_coins": 16,
		"reward_energy": 25.0,
	},
	{
		"id": "relic_w3_anvil",
		"world_id": "world_3",
		"name": "RUNA DA FORJA",
		"desc": "RELÍQUIA ÍGNEA QUE AMPLIFICA O ESPÍRITO DA KYRA.",
		"icon_idx": 5,
		"spiritual": true,
		"reward_coins": 20,
		"reward_energy": 40.0,
	},
	{
		"id": "relic_w4_pearl",
		"world_id": "world_4",
		"name": "PÉROLA ABISSAL",
		"desc": "TESOURO LUMINOSO DAS CORRENTES SUBMERSAS.",
		"icon_idx": 6,
		"spiritual": false,
		"reward_coins": 18,
		"reward_energy": 25.0,
	},
	{
		"id": "relic_w4_trident",
		"world_id": "world_4",
		"name": "COROA DAS MARÉS",
		"desc": "EMBLEMA DO REINO AQUÁTICO LIGADO AO NÚCLEO ESPIRITUAL.",
		"icon_idx": 7,
		"spiritual": true,
		"reward_coins": 22,
		"reward_energy": 45.0,
	},
]

const SECRETS: Array[Dictionary] = [
	{"id": "secret_w1_1", "world_id": "world_1", "name": "CÂMARA DOS CRISTAIS", "hint": "PROCURE RUNAS AZUIS NA CAVERNA AZUL.", "needs_kyra": false},
	{"id": "secret_w1_2", "world_id": "world_1", "name": "SANTUÁRIO SELADO", "hint": "USE A BOMBA BIJUU OU ONDA DA KYRA NA BARREIRA ESPIRITUAL.", "needs_kyra": true},
	{"id": "secret_w2_1", "world_id": "world_2", "name": "CRATERA OCULTA", "hint": "SALTE COM BAIXA GRAVIDADE PERTO DAS CRATERAS.", "needs_kyra": false},
	{"id": "secret_w2_2", "world_id": "world_2", "name": "COFRE ORBITAL", "hint": "QUEBRE A BARREIRA RÚNICA LUNAR COM A KYRA.", "needs_kyra": true},
	{"id": "secret_w3_1", "world_id": "world_3", "name": "GALERIA DE MAGMA", "hint": "OBSERVE O BRILHO DOURADO NAS CAVERNAS DE LAVA.", "needs_kyra": false},
	{"id": "secret_w3_2", "world_id": "world_3", "name": "ALTAR DA FORJA", "hint": "ROMPA O SELO VULCÂNICO COM HABILIDADE ESPIRITUAL.", "needs_kyra": true},
	{"id": "secret_w4_1", "world_id": "world_4", "name": "GRUTA CORAL", "hint": "NADE PELAS RUNAS CIANO DO RECIFE SUBMERSO.", "needs_kyra": false},
	{"id": "secret_w4_2", "world_id": "world_4", "name": "TEMPLO ABISSAL", "hint": "DESFAÇA O SELO DAS MARÉS COM A ENERGIA DA KYRA.", "needs_kyra": true},
]

const CHESTS: Array[Dictionary] = [
	{"id": "chest_w1_common", "world_id": "world_1", "tier": "COMMON", "coins": 10, "energy": 15.0, "extra_life": false},
	{"id": "chest_w1_spiritual", "world_id": "world_1", "tier": "SPIRITUAL", "coins": 16, "energy": 45.0, "extra_life": false},
	{"id": "chest_w2_rare", "world_id": "world_2", "tier": "RARE", "coins": 18, "energy": 25.0, "extra_life": false},
	{"id": "chest_w2_spiritual", "world_id": "world_2", "tier": "SPIRITUAL", "coins": 20, "energy": 50.0, "extra_life": false},
	{"id": "chest_w3_rare", "world_id": "world_3", "tier": "RARE", "coins": 20, "energy": 30.0, "extra_life": false},
	{"id": "chest_w3_legendary", "world_id": "world_3", "tier": "LEGENDARY", "coins": 30, "energy": 40.0, "extra_life": true},
	{"id": "chest_w4_common", "world_id": "world_4", "tier": "COMMON", "coins": 12, "energy": 20.0, "extra_life": false},
	{"id": "chest_w4_legendary", "world_id": "world_4", "tier": "LEGENDARY", "coins": 35, "energy": 50.0, "extra_life": true},
]

const NPCS: Array[Dictionary] = [
	{
		"id": "npc_lumen",
		"world_id": "world_1",
		"name": "ANCIÃO LÚMEN",
		"role": "GUARDIÃO DAS CAVERNAS",
		"npc_idx": 0,
		"quest_id": "q_secret_hunter",
		"challenge_id": "challenge_cavern_precision",
		"lines": [
			"BEM-VINDO ÀS CAVERNAS, EXPLORADOR! EU SOU O ANCIÃO LÚMEN.",
			"AS RUNAS ANTIGAS ESCONDEM CÂMARAS SECRETAS E BAÚS ESQUECIDOS.",
			"A RAPOSA KYRA SENTE SEGREDOS PRÓXIMOS E PODE QUEBRAR BARREIRAS RÚNICAS COM Q OU R!",
			"ACEITE A MISSÃO DE EXPLORAÇÃO E ENFRENTE O PORTAL DE DESAFIO ADIANTE."
		],
		"repeat_lines": [
			"CONTINUE EXPLORANDO! USE A KYRA PERTO DE BARREIRAS ROXAS PARA LIBERAR RELÍQUIAS."
		],
	},
	{
		"id": "npc_lyra",
		"world_id": "world_2",
		"name": "ASTRÔNOMA LYRA",
		"role": "CARTÓGRAFA LUNAR",
		"npc_idx": 1,
		"quest_id": "q_relic_collector",
		"challenge_id": "challenge_lunar_combat",
		"lines": [
			"SAUDAÇÕES DA SUPERFÍCIE LUNAR! EU SOU LYRA, GUARDIÃ DOS MAPAS ESTELARES.",
			"OITO RELÍQUIAS RARAS FORAM DISPERSAS PELOS QUATRO MUNDOS.",
			"A BAIXA GRAVIDADE PERMITE ALCANÇAR ROTAS ALTAS E O PORTAL DE COMBATE ORBITAL.",
			"TRAGA AS RELÍQUIAS PARA O DIÁRIO DE EXPLORAÇÃO E RECEBA RECOMPENSAS!"
		],
		"repeat_lines": [
			"CONSULTE O DIÁRIO DE EXPLORAÇÃO NO MENU PARA VER RELÍQUIAS E MISSÕES."
		],
	},
	{
		"id": "npc_ignis",
		"world_id": "world_3",
		"name": "FERREIRO IGNIS",
		"role": "MESTRE DA FORJA",
		"npc_idx": 2,
		"quest_id": "q_chest_raider",
		"challenge_id": "challenge_core_survival",
		"lines": [
			"O CALOR DO NÚCLEO FORJOU TESOUROS INCRÍVEIS! EU SOU O FERREIRO IGNIS.",
			"EXISTEM QUATRO TIPOS DE BAÚS: COMUM, RARO, ESPIRITUAL E LENDÁRIO.",
			"OS BAÚS ESPIRITUAIS REAGEM À ENERGIA DA KYRA E OS LENDÁRIOS CONCEDEM VIDAS EXTRAS!",
			"SE TIVER CORAGEM, ENTRE NO DESAFIO MAGMÁTICO CONTRA O TEMPO."
		],
		"repeat_lines": [
			"CADA BAÚ SÓ PODE SER ABERTO UMA VEZ, MAS AS RECOMPENSAS FICAM SALVAS!"
		],
	},
	{
		"id": "npc_maris",
		"world_id": "world_4",
		"name": "ORÁCULO MARIS",
		"role": "VOZ DAS MARÉS",
		"npc_idx": 3,
		"quest_id": "q_kyra_spirit",
		"challenge_id": "challenge_aquatic_kyra",
		"lines": [
			"AS ÁGUAS PROFUNDAS RECONHECEM O NÚCLEO ESPIRITUAL... EU SOU MARIS.",
			"A ENERGIA NATURAL DO REINO AQUÁTICO FORTALECE KYRA COMO NENHUM OUTRO LUGAR.",
			"USE AS HABILIDADES DA KYRA PARA ROMPER SELOS ANTIGOS E CONCLUIR O MERGULHO ESPIRITUAL.",
			"DOMINE TODOS OS SEGREDOS PARA ALCANÇAR 100 POR CENTO DE EXPLORAÇÃO!"
		],
		"repeat_lines": [
			"A CONEXÃO ENTRE VOCÊ E KYRA REVELA TODOS OS TESOUROS DOS QUATRO MUNDOS."
		],
	},
]

const CHALLENGES: Array[Dictionary] = [
	{
		"id": "challenge_cavern_precision",
		"world_id": "world_1",
		"biome": "cavern",
		"mode": "collect",
		"name": "DESAFIO 1 - PRECISÃO SUBTERRÂNEA",
		"desc": "COLETE 6 ORBES EM PLATAFORMAS SUSPENSAS ANTES DO TEMPO ACABAR.",
		"target_count": 6,
		"time_limit": 40.0,
		"reward_coins": 25,
		"reward_energy": 35.0,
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
		"reward_energy": 40.0,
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
		"reward_energy": 40.0,
		"extra_life": false,
	},
	{
		"id": "challenge_aquatic_kyra",
		"world_id": "world_4",
		"biome": "aquatic",
		"mode": "kyra_dive",
		"name": "DESAFIO 4 - MERGULHO ESPIRITUAL",
		"desc": "QUEBRE A BARREIRA COM KYRA E COLETE 5 PÉROLAS SUBMERSAS.",
		"target_count": 5,
		"time_limit": 50.0,
		"reward_coins": 40,
		"reward_energy": 55.0,
		"extra_life": true,
	},
]

const QUESTS: Array[Dictionary] = [
	{
		"id": "q_first_expedition",
		"category": "PRINCIPAL",
		"title": "PRIMEIRA EXPEDIÇÃO",
		"desc": "DESCUBRA 1 ÁREA SECRETA OU CONVERSE COM UM PERSONAGEM.",
		"goal": 1,
		"auto_active": true,
		"reward_coins": 15,
		"reward_energy": 20.0,
		"extra_life": false,
	},
	{
		"id": "q_secret_hunter",
		"category": "EXPLORAÇÃO",
		"title": "CAÇADOR DE SEGREDOS",
		"desc": "DESCUBRA 3 ÁREAS SECRETAS NOS MUNDOS.",
		"goal": 3,
		"auto_active": true,
		"reward_coins": 35,
		"reward_energy": 30.0,
		"extra_life": false,
	},
	{
		"id": "q_coin_vault",
		"category": "COLETA",
		"title": "TESOURO DOS MUNDOS",
		"desc": "COLETE 30 MOEDAS EM SUAS EXPEDIÇÕES.",
		"goal": 30,
		"auto_active": true,
		"reward_coins": 25,
		"reward_energy": 25.0,
		"extra_life": false,
	},
	{
		"id": "q_cavern_warden",
		"category": "COMBATE",
		"title": "GUARDIÃO DO COMBATE",
		"desc": "DERROTE 5 INIMIGOS EM QUALQUER MUNDO.",
		"goal": 5,
		"auto_active": true,
		"reward_coins": 30,
		"reward_energy": 20.0,
		"extra_life": false,
	},
	{
		"id": "q_kyra_spirit",
		"category": "KYRA",
		"title": "LAÇO ESPIRITUAL",
		"desc": "USE 3 HABILIDADES DA KYRA OU ROMPA BARREIRAS RÚNICAS.",
		"goal": 3,
		"auto_active": true,
		"reward_coins": 25,
		"reward_energy": 40.0,
		"extra_life": false,
	},
	{
		"id": "q_kyra_rider",
		"category": "KYRA",
		"title": "CAVALEIRO DA RAPOSA",
		"desc": "EVOLUA OU MONTE NA KYRA DURANTE UMA FASE.",
		"goal": 1,
		"auto_active": true,
		"reward_coins": 40,
		"reward_energy": 50.0,
		"extra_life": false,
	},
	{
		"id": "q_relic_collector",
		"category": "RELÍQUIAS",
		"title": "COLECIONADOR DE RELÍQUIAS",
		"desc": "COLETE 4 RELÍQUIAS RARAS PELOS QUATRO MUNDOS.",
		"goal": 4,
		"auto_active": true,
		"reward_coins": 50,
		"reward_energy": 35.0,
		"extra_life": false,
	},
	{
		"id": "q_chest_raider",
		"category": "TESOURO",
		"title": "EXPLORADOR DE BAÚS",
		"desc": "ABRA 4 BAÚS DE TESOURO DIFERENTES.",
		"goal": 4,
		"auto_active": true,
		"reward_coins": 40,
		"reward_energy": 30.0,
		"extra_life": false,
	},
	{
		"id": "q_npc_chronicles",
		"category": "ENCONTROS",
		"title": "CRÔNICAS DOS MUNDOS",
		"desc": "CONVERSE COM OS 4 EXPLORADORES DOS MUNDOS.",
		"goal": 4,
		"auto_active": true,
		"reward_coins": 45,
		"reward_energy": 30.0,
		"extra_life": false,
	},
	{
		"id": "q_challenge_champion",
		"category": "DESAFIO",
		"title": "CAMPEÃO DOS DESAFIOS",
		"desc": "CONCLUA 2 DESAFIOS ESPECIAIS EM PORTAIS.",
		"goal": 2,
		"auto_active": true,
		"reward_coins": 60,
		"reward_energy": 50.0,
		"extra_life": true,
	},
	{
		"id": "q_hero_evolution",
		"category": "EVOLUÇÃO",
		"title": "DESPERTAR DO NÚCLEO",
		"desc": "ALCANCE A FORMA AMPLIADA OU ESPIRITUAL COM MOEDAS.",
		"goal": 1,
		"auto_active": true,
		"reward_coins": 30,
		"reward_energy": 35.0,
		"extra_life": false,
	},
	{
		"id": "q_powerup_collector",
		"category": "POWER-UPS",
		"title": "MESTRE DOS POWER-UPS",
		"desc": "COLETE 3 POWER-UPS PELOS MUNDOS.",
		"goal": 3,
		"auto_active": true,
		"reward_coins": 35,
		"reward_energy": 35.0,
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


static func get_chest(chest_id: String) -> Dictionary:
	for c: Dictionary in CHESTS:
		if str(c["id"]) == chest_id:
			return c
	return {}


static func get_npc(npc_id: String) -> Dictionary:
	for n: Dictionary in NPCS:
		if str(n["id"]) == npc_id:
			return n
	return {}


static func get_challenge(challenge_id: String) -> Dictionary:
	for ch: Dictionary in CHALLENGES:
		if str(ch["id"]) == challenge_id:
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
