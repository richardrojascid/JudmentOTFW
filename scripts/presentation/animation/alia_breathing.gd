class_name AliaBreathing
extends RefCounted

## Ritmo de respiración visual. No toca la física ni las colisiones.

const NORMAL: String = "normal"
const COMBAT: String = "combat"
const TIRED: String = "tired"
## variante: [ciclos por segundo, amplitud en px lógicos]
const VARIANTS: Dictionary = {
	"normal": [0.28, 0.55],
	"combat": [0.75, 0.85],
	"tired": [0.55, 1.05],
}
const LABELS: Dictionary = {"normal": "normal", "combat": "tras combatir", "tired": "cansancio"}
const COMBAT_HOLD: float = 6.0
const TIRED_HEALTH: float = 0.3

var variant: String = NORMAL
## Variante forzada desde el laboratorio. Vacío = automática.
var forced: String = ""
var intensity: float = 1.0
var value: float = 0.0
var rate: float = 0.28
var amplitude: float = 0.55
var exertion: float = 0.0
var health_ratio: float = 1.0

var _phase: float = 0.0
var _combat_left: float = 0.0


func reset() -> void:
	_combat_left = 0.0
	exertion = 0.0


func notify_combat() -> void:
	_combat_left = COMBAT_HOLD


func resolve() -> String:
	if VARIANTS.has(forced):
		return forced
	if health_ratio <= TIRED_HEALTH or exertion >= 0.95:
		return TIRED
	if _combat_left > 0.0:
		return COMBAT
	return NORMAL


func update(delta: float, exerting: bool) -> void:
	_combat_left = maxf(_combat_left - delta, 0.0)
	exertion = clampf(exertion + delta * (0.12 if exerting else -0.1), 0.0, 1.0)
	variant = resolve()
	var v: Array = VARIANTS[variant]
	var blend: float = 1.0 - exp(-delta * 2.5)
	rate = lerpf(rate, float(v[0]) + exertion * 0.1, blend)
	amplitude = lerpf(amplitude, float(v[1]), blend)
	_phase = fmod(_phase + delta * rate * TAU, TAU)
	# Inspiración algo más corta que la espiración.
	var wave: float = sin(_phase + 0.35 * sin(_phase))
	value = wave * amplitude * intensity


func label() -> String:
	return str(LABELS.get(variant, variant))
