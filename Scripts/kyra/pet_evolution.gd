class_name PetEvolution
extends Node

signal evolution_started
signal evolution_completed
signal progress_updated(coins_cur: int, coins_req: int, stage: int)

enum Stage { COMPANION = 0, EVOLVING = 1, MOUNT_READY = 2 }

## Requisito equilibrado de evolucao: acumular 15 moedas na jornada/fase (ou restaurar do save).
## Ao evoluir, SOMENTE Kyra cresce e libera a Montaria + Manto de Chakra; o protagonista mantem tamanho normal.
const COINS_REQUIRED: int = 15
const EVOLUTION_DURATION: float = 0.85

var current_stage: Stage = Stage.COMPANION
var evolution_coins: int = 0
var _evolve_timer: float = 0.0


func setup(already_evolved: bool, saved_coins: int = 0) -> void:
	evolution_coins = maxi(0, saved_coins)
	current_stage = Stage.MOUNT_READY if already_evolved else Stage.COMPANION
	_evolve_timer = 0.0
	progress_updated.emit(evolution_coins, COINS_REQUIRED, int(current_stage))


func is_evolved() -> bool:
	return current_stage == Stage.MOUNT_READY


func is_evolving() -> bool:
	return current_stage == Stage.EVOLVING


func is_companion_only() -> bool:
	return current_stage == Stage.COMPANION


func add_coin_progress(amount: int = 1) -> bool:
	if amount <= 0:
		return false
	evolution_coins += amount
	progress_updated.emit(evolution_coins, COINS_REQUIRED, int(current_stage))
	if current_stage == Stage.COMPANION and evolution_coins >= COINS_REQUIRED:
		return start_evolution()
	return false


func start_evolution(instant: bool = false) -> bool:
	if current_stage != Stage.COMPANION:
		return false
	if instant:
		current_stage = Stage.MOUNT_READY
		_evolve_timer = 0.0
		evolution_started.emit()
		evolution_completed.emit()
		progress_updated.emit(evolution_coins, COINS_REQUIRED, int(current_stage))
		return true
	current_stage = Stage.EVOLVING
	_evolve_timer = EVOLUTION_DURATION
	evolution_started.emit()
	progress_updated.emit(evolution_coins, COINS_REQUIRED, int(current_stage))
	return true


func tick(delta: float) -> void:
	if current_stage != Stage.EVOLVING:
		return
	_evolve_timer = maxf(0.0, _evolve_timer - delta)
	if _evolve_timer <= 0.0:
		current_stage = Stage.MOUNT_READY
		evolution_completed.emit()
		progress_updated.emit(evolution_coins, COINS_REQUIRED, int(current_stage))


func get_evolution_ratio() -> float:
	if is_evolved():
		return 1.0
	return clampf(float(evolution_coins) / float(COINS_REQUIRED), 0.0, 1.0)
