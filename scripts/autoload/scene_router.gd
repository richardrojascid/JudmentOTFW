extends Node

## Enrutador de escenas. V0.0.1 solo necesita cargar el sandbox técnico.

func change_scene(scene_path: String) -> void:
	EventBus.scene_change_requested.emit(scene_path)
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("No se pudo cambiar a la escena: %s" % scene_path)
