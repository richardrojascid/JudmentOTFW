class_name CelestialEnergy
extends Node

## Energía Celestial provisional. Se acumula al combatir y se gasta en habilidades.
## Ganchos: notify_expiacion_hook / notify_condena_hook. Sin sistema moral completo.

signal energy_changed(current: float, maximum: float)

@export var energy_config: CelestialEnergyConfig

var current_energy: float = 20.0
var max_energy: float = 100.0


func _ready() -> void:
	if energy_config == null:
		energy_config = load("res://data/player/alia_energy_default.tres") as CelestialEnergyConfig
	if energy_config != null:
		max_energy = energy_config.max_energy
		current_energy = energy_config.start_energy
	EventBus.combat_hit_landed.connect(_on_hit_landed)
	EventBus.combat_parried.connect(_on_parried)
	_emit()


func _physics_process(delta: float) -> void:
	if energy_config == null:
		return
	if current_energy < max_energy:
		current_energy = minf(max_energy, current_energy + energy_config.regen_per_sec * delta)
		_emit()


func can_spend(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if not AbilityUnlock.is_unlocked("celestial_energy"):
		return true
	return current_energy + 0.001 >= amount


func try_spend(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if not can_spend(amount):
		return false
	if not AbilityUnlock.is_unlocked("celestial_energy"):
		return true
	current_energy = maxf(0.0, current_energy - amount)
	_emit()
	return true


func add_energy(amount: float) -> void:
	if amount <= 0.0:
		return
	current_energy = minf(max_energy, current_energy + amount)
	_emit()


func reset_energy() -> void:
	if energy_config != null:
		current_energy = energy_config.start_energy
		max_energy = energy_config.max_energy
	_emit()


func notify_expiacion_hook(amount: int) -> void:
	## Gancho para Juicio / Expiación. V0.1.2 no aplica reglas morales.
	EventBus.juicio_hook.emit(&"expiacion", amount)


func notify_condena_hook(amount: int) -> void:
	## Gancho para Juicio / Condena. V0.1.2 no aplica reglas morales.
	EventBus.juicio_hook.emit(&"condena", amount)


func _on_hit_landed(_world_pos: Vector2, team: StringName) -> void:
	if team != &"player" or energy_config == null:
		return
	add_energy(energy_config.gain_on_hit)


func _on_parried(_world_pos: Vector2) -> void:
	if energy_config == null:
		return
	add_energy(energy_config.gain_on_parry)


func _emit() -> void:
	energy_changed.emit(current_energy, max_energy)
	EventBus.celestial_energy_changed.emit(current_energy, max_energy)
