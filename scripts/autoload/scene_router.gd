extends Node

## Enrutador de escenas. Registra la Costa y la Catedral de las Almas.

const COSTA_SCENE: String = "res://scenes/world/costa_apocalipsis_sala01.tscn"
const CATHEDRAL_SCENE: String = "res://scenes/world/catedral_almas_sala01.tscn"
const FADE_SEC: float = 0.4
const CATHEDRAL_ENTRANCE: Vector2 = Vector2(80, 304)

## Zonas jugables conocidas por el enrutador.
var zones: Dictionary = {
	"costa": COSTA_SCENE,
	"catedral_almas": CATHEDRAL_SCENE,
}

var arrive_at_cathedral_entrance: bool = false
var _pending_energy: float = -1.0
var _pending_max_energy: float = 100.0
var _restore_energy: bool = false
var _fading: bool = false
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect


func change_scene(scene_path: String) -> void:
	EventBus.scene_change_requested.emit(scene_path)
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("No se pudo cambiar a la escena: %s" % scene_path)


func zone_scene(zone_id: String) -> String:
	return str(zones.get(zone_id, ""))


## Entrada jugable y de depuración a la Catedral. Conserva el progreso de ALIA.
func enter_cathedral() -> void:
	if _fading:
		return
	var current: Node = get_tree().current_scene
	if current != null and current.scene_file_path == CATHEDRAL_SCENE:
		return
	_carry_alia_state()
	arrive_at_cathedral_entrance = true
	_fading = true
	_fade_then_change(CATHEDRAL_SCENE)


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
	enter_cathedral()
	get_viewport().set_input_as_handled()


## Conserva salud, energía, almas, reliquias y poderes al cruzar de sala.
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
	save.soul_count_runtime = save.collected_souls
	SaveManager.write_save(save)


func _fade_then_change(scene_path: String) -> void:
	_ensure_fade()
	_fade_rect.modulate.a = 0.0
	var fade_out: Tween = create_tween()
	fade_out.tween_property(_fade_rect, "modulate:a", 1.0, FADE_SEC)
	await fade_out.finished
	change_scene(scene_path)
	await get_tree().process_frame
	await get_tree().process_frame
	_restore_carried_energy()
	var fade_in: Tween = create_tween()
	fade_in.tween_property(_fade_rect, "modulate:a", 0.0, FADE_SEC)
	await fade_in.finished
	_fading = false


func _ensure_fade() -> void:
	if _fade_layer != null and is_instance_valid(_fade_layer):
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "SceneFade"
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.color = Color(0.02, 0.02, 0.04, 1.0)
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)


func _process(_delta: float) -> void:
	_restore_carried_energy()


func _restore_carried_energy() -> void:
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
