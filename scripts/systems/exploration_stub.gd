class_name ExplorationStub
extends Node

## Reserva de exploración, backtracking, almas, reliquias y habilidades.
## No hay mapa ni progresión jugable en V0.0.1.

var souls: int = 0
var relics: PackedStringArray = PackedStringArray()
var abilities: PackedStringArray = PackedStringArray()


func _ready() -> void:
	EventBus.relic_collected.connect(_on_relic_collected)


func _on_relic_collected(relic_id: String) -> void:
	if relic_id not in relics:
		relics.append(relic_id)
