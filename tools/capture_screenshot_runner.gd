extends Node

## Espera unos fotogramas y guarda la ventana como PNG (argumento --screenshot-output=).

const OUTPUT_ARG := "--screenshot-output"
const FRAMES_TO_WAIT := 60

var _output_path: String = ""
var _frames_left: int = FRAMES_TO_WAIT


func _ready() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with(OUTPUT_ARG + "="):
			_output_path = arg.substr(OUTPUT_ARG.length() + 1)
	if _output_path.is_empty():
		push_error("Falta --screenshot-output=ruta.png")
		get_tree().quit(1)


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left > 0:
		return
	var viewport: Viewport = get_viewport()
	var image: Image = viewport.get_texture().get_image()
	var err := image.save_png(_output_path)
	if err != OK:
		push_error("No se pudo guardar captura: %s" % str(err))
		get_tree().quit(1)
	else:
		print("[screenshot] Guardado en ", _output_path)
		get_tree().quit(0)