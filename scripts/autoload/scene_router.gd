extends Node

## Enrutador de escenas. Registra la Costa y la Catedral de las Almas.

const COSTA_SCENE: String = "res://scenes/world/costa_apocalipsis_sala01.tscn"
const CATHEDRAL_SCENE: String = "res://scenes/world/catedral_almas_sala01.tscn"

## Zonas jugables conocidas por el enrutador.
var zones: Dictionary = {
	"costa": COSTA_SCENE,
	"catedral_almas": CATHEDRAL_SCENE,
}

var _pending_energy: float = -1.0
var _pending_max_energy: float = 100.0
var _restore_energy: bool = false


func change_scene(scene_path: String) -> void:
	EventBus.scene_change_requested.emit(scene_path)
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("No se pudo cambiar a la escena: %s" % scene_path)


func zone_scene(zone_id: String) -> String:
	return str(zones.get(zone_id, ""))


## F8 entra a la Zona 2 solo en builds de depuración. CombatLab conserva su propio F8.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or key.physical_keycode != KEY_F8:
		return
	if not OS.is_debug_build():
		return
	var current: Node = get_tree().current_scene
	if current != null:
		var path: String = current.scene_file_path
		if path.ends_with("combat_lab.tscn") or path.begins_with("res://scenes/technical/"):
			return
		if path == CATHEDRAL_SCENE:
			get_viewport().set_input_as_handled()
			return
	_carry_alia_state()
	change_scene(CATHEDRAL_SCENE)
	get_viewport().set_input_as_handled()


## Conserva salud, energía, reliquias y poderes al cruzar de sala.
func _carry_alia_state() -> void:
	var alia: Node = get_tree().get_first_node_in_group("alia_marker")
	var save: SaveGameData = SaveManager.read_save(0)
	if alia != null:
		var health: HealthComponent = alia.get_node_or_null("HealthComponent") as HealthComponent
		var energy: CelestialEnergy = alia.get_node_or_null("CelestialEnergy") as CelestialEnergy
		if health != null:
			save.player_current_health = health.current_health
			save.player_max_health = health.max_health
		if energy != null:
			_pending_energy = energy.current_energy
			_pending_max_energy = energy.max_energy
			_restore_energy = true
	SaveManager.write_save(save)


func _process(_delta: float) -> void:
	if not _restore_energy:
		return
	var current: Node = get_tree().current_scene
	if current == null or current.scene_file_path != CATHEDRAL_SCENE:
		return
	var alia: Node = get_tree().get_first_node_in_group("alia_marker")
	if alia == null:
		return
	var energy: CelestialEnergy = alia.get_node_or_null("CelestialEnergy") as CelestialEnergy
	if energy == null:
		return
	energy.max_energy = _pending_max_energy
	energy.current_energy = clampf(_pending_energy, 0.0, energy.max_energy)
	energy.energy_changed.emit(energy.current_energy, energy.max_energy)
	EventBus.celestial_energy_changed.emit(energy.current_energy, energy.max_energy)
	_restore_energy = false
