extends SceneTree

## Captura un fotograma de la sala jugable V0.0.2 y guarda un PNG.

const SCENE := "res://scenes/world/costa_apocalipsis_sala01.tscn"
const OUTPUT_ARG := "--screenshot-output"
const FRAMES_TO_WAIT := 45

var _output_path: String = ""
var _frames_left: int = FRAMES_TO_WAIT


func _initialize() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with(OUTPUT_ARG + "="):
			_output_path = arg.substr(OUTPUT_ARG.length() + 1)
	if _output_path.is_empty():
		printerr("Falta argumento ", OUTPUT_ARG, "=ruta.png")
		quit(1)
		return
	var packed: PackedScene = load(SCENE)
	if packed == null:
		printerr("No se pudo cargar ", SCENE)
		quit(1)
		return
	var root: Node = packed.instantiate()
	root.name = "ScreenshotRoot"
	get_root().add_child(root)


func _process(_delta: float) -> bool:
	_frames_left -= 1
	if _frames_left > 0:
		return true
	var viewport: Viewport = get_root()
	var image: Image = viewport.get_texture().get_image()
	var err := image.save_png(_output_path)
	if err != OK:
		printerr("Error al guardar captura: ", err)
		quit(1)
	else:
		print("[screenshot] Guardado en ", _output_path)
		quit(0)
	return false