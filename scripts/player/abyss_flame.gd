class_name AbyssFlame
extends Node

## Poder Llama del Abismo. No sustituye el Juicio ni los ataques J/K.
## El coste de energía se mantiene. El proyectil anima el vuelo y el impacto.

const COST: float = 12.0
const COOLDOWN: float = 0.85

var cooldown_left: float = 0.0
var shots: int = 0


func _physics_process(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)


func is_unlocked() -> bool:
	return _really_unlocked()


func try_fire(alia: AliaMarker) -> bool:
	if alia == null or cooldown_left > 0.0:
		return false
	if not _really_unlocked():
		return false
	if not ResourceLoader.exists(AbyssFlameBolt.IMPACT_ATLAS_PATH):
		push_error("Falta el atlas de impacto de la Llama del Abismo: %s" % AbyssFlameBolt.IMPACT_ATLAS_PATH)
		return false
	if alia.energy != null and not alia.energy.try_spend(COST):
		return false
	var bolt := AbyssFlameBolt.new()
	bolt.setup(alia.get_facing_sign())
	var parent: Node = alia.get_parent()
	if parent == null:
		bolt.free()
		return false
	parent.add_child(bolt)
	bolt.global_position = alia.global_position + Vector2(16.0 * alia.get_facing_sign(), -22.0)
	cooldown_left = COOLDOWN
	shots += 1
	CombatFeedback.play_sfx("fire_breath", 0.0)
	return true


## En desarrollo el flag abre habilidades, pero la Llama exige el cristal salvo prueba explícita.
func _really_unlocked() -> bool:
	var save := SaveManager.read_save(0)
	return save.ability_unlocked or save.crystal_collected
