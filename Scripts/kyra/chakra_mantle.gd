class_name ChakraMantle
extends Node

signal mantle_activated
signal mantle_deactivated
signal mantle_absorbed_hit

const ENERGY_COST: float = 35.0
const DURATION: float = 8.0
const COOLDOWN: float = 12.0
const SPEED_MULTIPLIER: float = 1.22
const BONUS_SKILL_DAMAGE: int = 1

var is_active: bool = false
var active_timer: float = 0.0
var cooldown_timer: float = 0.0
var shield_charges: int = 0


func can_activate(evolution: PetEvolution, energy: NaturalEnergy, baryon_active: bool) -> bool:
	# Exclusivo da forma evoluida; NUNCA pode ativar simultaneamente com Modo Baryon
	if evolution == null or not evolution.is_evolved():
		return false
	if baryon_active or is_active or cooldown_timer > 0.0:
		return false
	return energy != null and energy.can_spend(ENERGY_COST)


func activate(evolution: PetEvolution, energy: NaturalEnergy, baryon_active: bool) -> bool:
	if not can_activate(evolution, energy, baryon_active):
		return false
	if not energy.spend(ENERGY_COST):
		return false
	is_active = true
	active_timer = DURATION
	cooldown_timer = COOLDOWN
	shield_charges = 1
	mantle_activated.emit()
	return true


func try_absorb_impact() -> bool:
	if not is_active or shield_charges <= 0:
		return false
	shield_charges -= 1
	mantle_absorbed_hit.emit()
	return true


func deactivate() -> void:
	if not is_active:
		return
	is_active = false
	active_timer = 0.0
	shield_charges = 0
	mantle_deactivated.emit()


func tick(delta: float) -> void:
	if cooldown_timer > 0.0:
		cooldown_timer = maxf(0.0, cooldown_timer - delta)
	if is_active:
		active_timer = maxf(0.0, active_timer - delta)
		if active_timer <= 0.0:
			deactivate()


func get_active_ratio() -> float:
	if not is_active:
		return 0.0
	return clampf(active_timer / DURATION, 0.0, 1.0)
