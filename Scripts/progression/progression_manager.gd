class_name ProgressionManager
extends Node

static var current: ProgressionManager = null

signal xp_gained(hero_lvl: int, kyra_lvl: int, gems: int)
signal leveled_up(target: String, new_level: int, sp_total: int)
signal skill_unlocked(skill_id: String, skill_name: String)
signal equipment_changed(slot: String, item_id: String)
signal shop_purchased(item_id: String)

const SAVE_PATH: String = "user://progression_v1.json"
const SAVE_TMP_PATH: String = "user://progression_v1.tmp"
const WEB_STORAGE_KEY: String = "android_cavern_progression_v1"
const SAVE_VERSION: int = 1

var hero_level: int = 1
var hero_xp: int = 0
var kyra_level: int = 1
var kyra_xp: int = 0
var skill_points: int = 1 # 1 ponto inicial para experimentar a arvore
var expedition_gems: int = 25 # Carteira propria de loja (nunca conflita com moedas de vida/evolucao)
var skill_tomes_bought: int = 0

var unlocked_skills: Array[String] = []
var owned_equipment: Array[String] = []
var equipped_slots: Dictionary = {
	"weapon": "",
	"shield": "",
	"armor": "",
	"amulet": "",
	"core": "",
	"kyra_gear": "",
}
var owned_cosmetics: Array[String] = ["default"]
var active_cosmetic: String = "default"
var granted_xp_sources: Array[String] = []

# Regra Etapa 22: Kyra opcional no Menu Principal (padrao: false = DESATIVADO)
var kyra_companion_enabled: bool = false


static func ensure(tree: SceneTree) -> ProgressionManager:
	if current != null and is_instance_valid(current):
		return current
	if tree != null and tree.root != null:
		var found := tree.root.get_node_or_null("Progression")
		if found is ProgressionManager:
			current = found
			return current
	var inst := ProgressionManager.new()
	inst.name = "Progression"
	current = inst
	if tree != null and tree.root != null:
		tree.root.add_child(inst)
	return inst


func _ready() -> void:
	current = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_progression()


func reset_progression(persist: bool = true) -> void:
	hero_level = 1
	hero_xp = 0
	kyra_level = 1
	kyra_xp = 0
	skill_points = 1
	expedition_gems = 25
	skill_tomes_bought = 0
	unlocked_skills.clear()
	owned_equipment.clear()
	equipped_slots = {"weapon": "", "shield": "", "armor": "", "amulet": "", "core": "", "kyra_gear": ""}
	owned_cosmetics = ["default"]
	active_cosmetic = "default"
	granted_xp_sources.clear()
	kyra_companion_enabled = GameSettings.is_kyra_enabled()
	if persist:
		save_progression()


func award_xp(source_id: String, base_hero_xp: int, base_kyra_xp: int = 0, base_gems: int = 0) -> bool:
	# Protecao anti-farming: mesma fonte unica (inimigo/bau/reliquia/segredo/missao) so concede XP 1 vez
	if not source_id.is_empty():
		if source_id in granted_xp_sources:
			return false
		granted_xp_sources.append(source_id)
		if granted_xp_sources.size() > 600:
			granted_xp_sources = granted_xp_sources.slice(granted_xp_sources.size() - 400)

	var xp_mult: float = GameSettings.get_difficulty_xp_mult()
	var gem_mult: float = GameSettings.get_difficulty_gem_mult()
	var add_h: int = maxi(0, int(round(float(base_hero_xp) * xp_mult)))
	var add_k: int = maxi(0, int(round(float(base_kyra_xp) * xp_mult)))
	var add_g: int = maxi(0, int(round(float(base_gems) * gem_mult)))

	expedition_gems += add_g
	if add_h > 0 and hero_level < ProgressionCatalog.MAX_LEVEL:
		hero_xp += add_h
		while hero_level < ProgressionCatalog.MAX_LEVEL and hero_xp >= ProgressionCatalog.xp_for_next_level(hero_level):
			hero_xp -= ProgressionCatalog.xp_for_next_level(hero_level)
			hero_level += 1
			skill_points += 1
			expedition_gems += 10
			leveled_up.emit("hero", hero_level, skill_points)

	if add_k > 0 and kyra_level < ProgressionCatalog.MAX_LEVEL:
		kyra_xp += add_k
		while kyra_level < ProgressionCatalog.MAX_LEVEL and kyra_xp >= ProgressionCatalog.xp_for_next_level(kyra_level):
			kyra_xp -= ProgressionCatalog.xp_for_next_level(kyra_level)
			kyra_level += 1
			if kyra_level % 2 == 0:
				skill_points += 1
			leveled_up.emit("kyra", kyra_level, skill_points)

	save_progression()
	xp_gained.emit(hero_level, kyra_level, expedition_gems)
	return true


func has_skill(skill_id: String) -> bool:
	return not skill_id.is_empty() and skill_id in unlocked_skills


func can_unlock_skill(skill_id: String) -> Dictionary:
	var sk: Dictionary = ProgressionCatalog.get_skill(skill_id)
	if sk.is_empty():
		return {"ok": false, "reason": "HABILIDADE INVÁLIDA."}
	if skill_id in unlocked_skills:
		return {"ok": false, "reason": "JÁ DESBLOQUEADA."}
	var req_s: String = str(sk.get("req_skill", ""))
	if not req_s.is_empty() and req_s not in unlocked_skills:
		return {"ok": false, "reason": "REQUER HABILIDADE ANTERIOR."}
	var req_l: int = int(sk.get("req_level", 1))
	if hero_level < req_l:
		return {"ok": false, "reason": "REQUER NÍVEL %d." % req_l}
	var cost: int = int(sk.get("cost_sp", 1))
	if skill_points < cost:
		return {"ok": false, "reason": "REQUER %d SP." % cost}
	return {"ok": true, "reason": ""}


func unlock_skill(skill_id: String) -> bool:
	var check := can_unlock_skill(skill_id)
	if not bool(check["ok"]):
		return false
	var sk: Dictionary = ProgressionCatalog.get_skill(skill_id)
	skill_points -= int(sk.get("cost_sp", 1))
	unlocked_skills.append(skill_id)
	save_progression()
	skill_unlocked.emit(skill_id, str(sk["name"]))
	return true


func grant_equipment(item_id: String) -> bool:
	var eq: Dictionary = ProgressionCatalog.get_equipment(item_id)
	if eq.is_empty() or item_id in owned_equipment:
		return false
	owned_equipment.append(item_id)
	save_progression()
	return true


func equip_item(item_id: String) -> bool:
	var eq: Dictionary = ProgressionCatalog.get_equipment(item_id)
	if eq.is_empty() or item_id not in owned_equipment:
		return false
	if hero_level < int(eq.get("req_level", 1)):
		return false
	var slot: String = str(eq["slot"])
	equipped_slots[slot] = item_id
	save_progression()
	equipment_changed.emit(slot, item_id)
	return true


func unequip_slot(slot: String) -> void:
	if equipped_slots.has(slot):
		equipped_slots[slot] = ""
		save_progression()
		equipment_changed.emit(slot, "")


func buy_equipment(item_id: String) -> Dictionary:
	var eq: Dictionary = ProgressionCatalog.get_equipment(item_id)
	if eq.is_empty():
		return {"ok": false, "reason": "ITEM INVÁLIDO."}
	if item_id in owned_equipment:
		return {"ok": false, "reason": "JÁ POSSUI ESTE ITEM."}
	var price: int = int(eq.get("shop_price", 25))
	if expedition_gems < price:
		return {"ok": false, "reason": "GEMAS INSUFICIENTES (%d)." % price}
	expedition_gems -= price
	owned_equipment.append(item_id)
	save_progression()
	shop_purchased.emit(item_id)
	return {"ok": true, "reason": "COMPRADO!"}


func buy_shop_offer(offer_id: String) -> Dictionary:
	var off: Dictionary = ProgressionCatalog.get_shop_offer(offer_id)
	if off.is_empty():
		return {"ok": false, "reason": "OFERTA INVÁLIDA."}
	var price: int = int(off.get("price", 15))
	var kind: String = str(off.get("kind", ""))
	var target: String = str(off.get("target", ""))

	if kind == "skill_point" and skill_tomes_bought >= ProgressionCatalog.MAX_SKILL_TOMES:
		return {"ok": false, "reason": "LIMITE DE 3 TOMOS ATINGIDO."}
	if kind == "cosmetic" and target in owned_cosmetics:
		active_cosmetic = target
		save_progression()
		return {"ok": true, "reason": "COSMÉTICO EQUIPADO!"}
	if expedition_gems < price:
		return {"ok": false, "reason": "GEMAS INSUFICIENTES (%d)." % price}

	expedition_gems -= price
	match kind:
		"powerup":
			if PowerupManager.current != null:
				PowerupManager.current.activate_powerup(target)
		"energy":
			var pm := GameProgress.current
			if pm != null:
				pm.kyra_energy = 100.0
		"skill_point":
			skill_tomes_bought += 1
			skill_points += 1
		"cosmetic":
			owned_cosmetics.append(target)
			active_cosmetic = target

	save_progression()
	shop_purchased.emit(offer_id)
	return {"ok": true, "reason": "COMPRA CONCLUÍDA!"}


func _sum_equipped_stat(stat_key: String) -> float:
	var total: float = 0.0
	for slot_var: Variant in equipped_slots.keys():
		var item_id: String = str(equipped_slots[slot_var])
		if item_id.is_empty():
			continue
		var eq: Dictionary = ProgressionCatalog.get_equipment(item_id)
		var stats: Dictionary = eq.get("stats", {})
		if stats.has(stat_key):
			total += float(stats[stat_key])
	return total


func get_speed_multiplier() -> float:
	var mult: float = 1.0 + _sum_equipped_stat("speed")
	if has_skill("mob_sprint"):
		mult += 0.10
	return minf(mult, 1.32)


func get_jump_multiplier() -> float:
	return minf(1.0 + _sum_equipped_stat("jump"), 1.16)


func get_melee_damage_bonus() -> int:
	return mini(int(round(_sum_equipped_stat("damage"))), 2)


func get_shield_capacity_multiplier() -> float:
	var m: float = GameSettings.get_difficulty_shield_mult() + _sum_equipped_stat("shield")
	if has_skill("shd_battery"):
		m += 0.30
	return clampf(m, 0.70, 1.85)


func get_dash_cooldown_multiplier() -> float:
	var m: float = 1.0 + _sum_equipped_stat("dash_cd")
	if has_skill("mob_aqua_dash"):
		m -= 0.15
	return clampf(m, 0.65, 1.0)


func get_swim_multiplier() -> float:
	var m: float = 1.0 + _sum_equipped_stat("swim")
	if has_skill("mob_aqua_dash"):
		m += 0.20
	return minf(m, 1.45)


func get_invuln_multiplier() -> float:
	return clampf(GameSettings.get_difficulty_invuln_mult() + _sum_equipped_stat("invuln"), 0.70, 1.45)


func get_kyra_max_energy() -> float:
	return 120.0 if has_skill("kyr_pool") else 100.0


func get_kyra_regen_multiplier() -> float:
	var m: float = GameSettings.get_difficulty_kyra_regen_mult() + _sum_equipped_stat("kyra_regen")
	if has_skill("kyr_pool"):
		m += 0.20
	return minf(m, 2.2)


func get_kyra_cooldown_multiplier() -> float:
	var m: float = 1.0 + _sum_equipped_stat("kyra_cd")
	if has_skill("kyr_orbs"):
		m -= 0.15
	return clampf(m, 0.60, 1.0)


func _serialize() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"hero_level": hero_level,
		"hero_xp": hero_xp,
		"kyra_level": kyra_level,
		"kyra_xp": kyra_xp,
		"skill_points": skill_points,
		"expedition_gems": expedition_gems,
		"skill_tomes_bought": skill_tomes_bought,
		"unlocked_skills": unlocked_skills,
		"owned_equipment": owned_equipment,
		"equipped_slots": equipped_slots,
		"owned_cosmetics": owned_cosmetics,
		"active_cosmetic": active_cosmetic,
		"granted_xp_sources": granted_xp_sources,
		"kyra_companion_enabled": kyra_companion_enabled,
	}


func save_progression() -> bool:
	var txt := JSON.stringify(_serialize())
	if OS.has_feature("web"):
		var safe := JSON.stringify(txt)
		JavaScriptBridge.eval("try { window.localStorage.setItem('%s', %s); } catch(e) {}" % [WEB_STORAGE_KEY, safe])
		return true
	var f := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(txt)
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE_TMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
	return true


func load_progression() -> bool:
	var raw: String = ""
	if OS.has_feature("web"):
		var v: Variant = JavaScriptBridge.eval("try { window.localStorage.getItem('%s') || ''; } catch(e) { '' }" % WEB_STORAGE_KEY)
		raw = str(v) if v != null else ""
	else:
		if not FileAccess.file_exists(SAVE_PATH):
			return false
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f == null:
			return false
		raw = f.get_as_text()
		f.close()
	if raw.is_empty():
		return false
	var parsed: Variant = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed
	hero_level = clampi(int(d.get("hero_level", 1)), 1, ProgressionCatalog.MAX_LEVEL)
	hero_xp = maxi(0, int(d.get("hero_xp", 0)))
	kyra_level = clampi(int(d.get("kyra_level", 1)), 1, ProgressionCatalog.MAX_LEVEL)
	kyra_xp = maxi(0, int(d.get("kyra_xp", 0)))
	skill_points = maxi(0, int(d.get("skill_points", 1)))
	expedition_gems = maxi(0, int(d.get("expedition_gems", 25)))
	skill_tomes_bought = clampi(int(d.get("skill_tomes_bought", 0)), 0, ProgressionCatalog.MAX_SKILL_TOMES)
	unlocked_skills = _str_arr(d.get("unlocked_skills", []))
	owned_equipment = _str_arr(d.get("owned_equipment", []))
	owned_cosmetics = _str_arr(d.get("owned_cosmetics", ["default"]))
	if "default" not in owned_cosmetics:
		owned_cosmetics.insert(0, "default")
	active_cosmetic = str(d.get("active_cosmetic", "default"))
	granted_xp_sources = _str_arr(d.get("granted_xp_sources", []))
	kyra_companion_enabled = GameSettings.is_kyra_enabled()
	var raw_eq: Variant = d.get("equipped_slots", {})
	if raw_eq is Dictionary:
		for slot: String in ProgressionCatalog.SLOT_ORDER:
			equipped_slots[slot] = str((raw_eq as Dictionary).get(slot, ""))
	return true


func _str_arr(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Array:
		for item: Variant in (v as Array):
			var s := str(item)
			if not s.is_empty() and s not in out:
				out.append(s)
	return out
