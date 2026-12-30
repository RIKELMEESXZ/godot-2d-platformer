class_name BossPlusController
extends Node

const HP_MULTIPLIER: int = 2
const REGEN_SECONDS_PER_HP: float = 10.0

var boss: Node = null
var boss_hud: Node = null
var base_max_health: int = 9
var doubled_max_health: int = 18
var regen_progress: float = 0.0
var total_healed_hp: int = 0


static func attach_if_enabled(arena: Node, target_boss: Node, target_hud: Node) -> BossPlusController:
	var pm := GameProgress.current
	if pm == null and arena != null and arena.get_tree() != null:
		pm = GameProgress.ensure(arena.get_tree())
	if pm == null or not pm.is_boss_plus_active():
		return null
	if not is_instance_valid(target_boss):
		return null
	var existing := target_boss.get_node_or_null("BossPlusController") as BossPlusController
	if existing != null:
		return existing
	var ctrl := BossPlusController.new()
	ctrl.name = "BossPlusController"
	ctrl.boss = target_boss
	ctrl.boss_hud = target_hud
	target_boss.add_child(ctrl)
	ctrl.apply_boss_plus_scaling()
	return ctrl


func apply_boss_plus_scaling() -> void:
	if not is_instance_valid(boss):
		return
	base_max_health = maxi(1, int(boss.get("max_health")))
	doubled_max_health = base_max_health * HP_MULTIPLIER
	boss.set("max_health", doubled_max_health)
	var hc := boss.get("health_component") as EnemyHealth
	if hc != null:
		hc.setup(doubled_max_health)
	if is_instance_valid(boss_hud):
		if boss_hud.has_method("bind_boss"):
			boss_hud.bind_boss(boss)
		if boss_hud.has_method("set_boss_plus_badge"):
			var pm := GameProgress.current
			var has_mascot := pm != null and pm.has_active_mascot()
			boss_hud.set_boss_plus_badge(true, has_mascot)


func is_mascot_regen_enabled() -> bool:
	var pm := GameProgress.current
	return pm != null and pm.has_active_mascot()


func _physics_process(delta: float) -> void:
	if get_tree() != null and get_tree().paused:
		return
	if not is_instance_valid(boss) or bool(boss.get("is_dead")):
		regen_progress = 0.0
		return
	var hc := boss.get("health_component") as EnemyHealth
	if hc == null or hc.is_dead:
		regen_progress = 0.0
		return
	if not is_mascot_regen_enabled():
		regen_progress = 0.0
		return
	if hc.current_health >= hc.max_health:
		regen_progress = 0.0
		return

	regen_progress += delta / REGEN_SECONDS_PER_HP
	if regen_progress >= 1.0:
		var gain := int(floor(regen_progress))
		regen_progress -= float(gain)
		var before := hc.current_health
		if hc.heal(gain):
			total_healed_hp += (hc.current_health - before)
			if boss.has_signal("health_updated"):
				boss.emit_signal("health_updated", hc.current_health, hc.max_health)
		if hc.current_health >= hc.max_health:
			regen_progress = 0.0

	if is_instance_valid(boss_hud) and boss_hud.has_method("set_fractional_hp"):
		var visual_hp := minf(float(hc.max_health), float(hc.current_health) + regen_progress)
		boss_hud.set_fractional_hp(visual_hp, hc.max_health)
