class_name AliaExpressionController
extends RefCounted

## Elige la expresión del retrato a partir de eventos.
## Prioridad: muerte > daño > victoria > ataque > amenaza > neutral.

signal changed(expression: String)

const PRIORITY: Dictionary = {"neutral": 0, "surprised": 1, "attack_rage": 2, "victory_smile": 3, "hurt_angry": 4}

var config: AliaExpressionConfig
var current: String = "neutral"
var dead: bool = false
var critical: bool = false
var _timers: Dictionary = {}
var _held: float = 10.0
var _surprise_wait: float = 0.0


func _init(cfg: AliaExpressionConfig = null) -> void:
	config = cfg if cfg != null else AliaExpressionConfig.new()


func trigger(expression: String) -> void:
	if dead:
		return
	match expression:
		"hurt_angry":
			_timers[expression] = config.hurt_sec * (1.6 if critical else 1.0)
			_timers.erase("attack_rage")
			_timers.erase("surprised")
		"victory_smile":
			_timers[expression] = config.victory_sec
		"attack_rage":
			_timers[expression] = config.attack_sec
		"surprised":
			if _surprise_wait > 0.0:
				return
			_surprise_wait = config.surprise_cooldown_sec
			_timers[expression] = config.surprise_sec
		_:
			return
	_resolve()


func set_dead(value: bool) -> void:
	dead = value
	_timers.clear()
	_surprise_wait = 0.0
	_show("hurt_angry" if value else "neutral")


func set_health(ratio: float) -> void:
	critical = ratio > 0.0 and ratio <= config.critical_ratio


func tick(delta: float) -> void:
	_held += delta
	_surprise_wait = maxf(_surprise_wait - delta, 0.0)
	if dead:
		return
	for key: String in _timers.keys():
		# Una victoria en espera detrás del daño no se consume.
		if key != current and int(PRIORITY[key]) < int(PRIORITY[current]) and key == "victory_smile":
			continue
		_timers[key] = float(_timers[key]) - delta
		if float(_timers[key]) <= 0.0:
			_timers.erase(key)
	_resolve()


func _resolve() -> void:
	var best: String = "neutral"
	for key: String in _timers.keys():
		if int(PRIORITY[key]) > int(PRIORITY[best]):
			best = key
	if best == current:
		return
	if int(PRIORITY[best]) < int(PRIORITY[current]) and _held < config.min_hold_sec:
		return
	_show(best)


func _show(expression: String) -> void:
	_held = 0.0
	if expression != current:
		current = expression
		changed.emit(expression)
