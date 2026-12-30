class_name NaturalEnergy
extends Node

signal energy_changed(current: float, maximum: float)
signal energy_absorbed(amount: float, biome: String)

const MAX_ENERGY: float = 100.0
const PASSIVE_REGEN_PER_SEC: float = 1.8

var current_energy: float = 35.0
var max_energy: float = MAX_ENERGY
var current_biome: String = "cavern"
var total_absorbed_stage: float = 0.0


func setup(initial_energy: float, biome: String = "cavern") -> void:
	max_energy = ProgressionManager.current.get_kyra_max_energy() if ProgressionManager.current != null else MAX_ENERGY
	current_energy = clampf(initial_energy, 0.0, max_energy)
	current_biome = biome
	energy_changed.emit(current_energy, max_energy)


func tick_passive(delta: float, draining: bool = false) -> void:
	if draining:
		return
	var target_max := ProgressionManager.current.get_kyra_max_energy() if ProgressionManager.current != null else MAX_ENERGY
	max_energy = target_max
	if current_energy < max_energy:
		var boost := PowerupManager.current.get_kyra_passive_regen_scale() if PowerupManager.current != null else 1.0
		var prog_boost := ProgressionManager.current.get_kyra_regen_multiplier() if ProgressionManager.current != null else 1.0
		current_energy = minf(max_energy, current_energy + PASSIVE_REGEN_PER_SEC * boost * prog_boost * delta)
		energy_changed.emit(current_energy, max_energy)


func absorb(amount: float, biome: String = "") -> float:
	if amount <= 0.0:
		return 0.0
	var before := current_energy
	current_energy = clampf(current_energy + amount, 0.0, max_energy)
	var gained := current_energy - before
	if gained > 0.001:
		total_absorbed_stage += gained
		var src_biome := biome if not biome.is_empty() else current_biome
		energy_absorbed.emit(gained, src_biome)
		energy_changed.emit(current_energy, max_energy)
	return gained


func can_spend(cost: float) -> bool:
	return cost >= 0.0 and current_energy >= cost - 0.001


func spend(cost: float) -> bool:
	if not can_spend(cost):
		return false
	current_energy = clampf(current_energy - cost, 0.0, max_energy)
	energy_changed.emit(current_energy, max_energy)
	return true


func drain(amount: float) -> void:
	if amount <= 0.0:
		return
	current_energy = clampf(current_energy - amount, 0.0, max_energy)
	energy_changed.emit(current_energy, max_energy)


func get_ratio() -> float:
	return clampf(current_energy / maxf(1.0, max_energy), 0.0, 1.0)


static func get_biome_color(biome: String) -> Color:
	match biome:
		"lunar":
			return Color("#c084fc")
		"core":
			return Color("#f97316")
		"aquatic":
			return Color("#06b6d4")
		_:
			return Color("#38bdf8")
