class_name ProjectileCooldown
extends RefCounted

## Regra global obrigatoria: nenhum elemento pode disparar projeteis
## com intervalo real inferior a 3,0 segundos desde o disparo anterior.
const GLOBAL_MIN_INTERVAL: float = 3.0

var _configured_interval: float = GLOBAL_MIN_INTERVAL
var _game_time: float = 0.0
var _last_shot_time: float = -INF
var _remaining: float = 0.0
var _has_fired_once: bool = false


func _init(interval: float = GLOBAL_MIN_INTERVAL) -> void:
	set_interval(interval)


func set_interval(interval: float) -> void:
	_configured_interval = maxf(GLOBAL_MIN_INTERVAL, interval)


func get_effective_interval() -> float:
	return maxf(GLOBAL_MIN_INTERVAL, _configured_interval)


func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_game_time += delta
	if _remaining > 0.0:
		_remaining = maxf(0.0, _remaining - delta)


func can_fire() -> bool:
	if not _has_fired_once:
		return _remaining <= 0.0
	var min_interval := get_effective_interval()
	return _remaining <= 0.0 and (_game_time - _last_shot_time) >= min_interval


func consume_shot() -> bool:
	if not can_fire():
		return false
	var min_interval := get_effective_interval()
	_has_fired_once = true
	_last_shot_time = _game_time
	_remaining = min_interval
	return true


func get_remaining() -> float:
	return _remaining


func get_game_time() -> float:
	return _game_time


func get_time_since_last_shot() -> float:
	if not _has_fired_once:
		return INF
	return _game_time - _last_shot_time
