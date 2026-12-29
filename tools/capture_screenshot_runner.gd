extends Node

## Espera unos fotogramas y guarda la ventana como PNG.
## Argumentos: --screenshot-output=ruta.png [--screenshot-scene=res://...]

const OUTPUT_ARG := "--screenshot-output"
const SCENE_ARG := "--screenshot-scene"
const FRAMES_TO_WAIT := 90

var _output_path: String = ""
var _scene_path: String = "res://scenes/world/costa_apocalipsis_sala01.tscn"
var _frames_left: int = FRAMES_TO_WAIT


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for arg in args:
		if arg.begins_with(OUTPUT_ARG + "="):
			_output_path = arg.substr(OUTPUT_ARG.length() + 1)
		elif arg.begins_with(SCENE_ARG + "="):
			_scene_path = arg.substr(SCENE_ARG.length() + 1)
	if _output_path.is_empty():
		push_error("Falta --screenshot-output=ruta.png")
		get_tree().quit(1)
		return
	var packed: PackedScene = load(_scene_path)
	if packed == null:
		push_error("No se pudo cargar %s" % _scene_path)
		get_tree().quit(1)
		return
	add_child(packed.instantiate())


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left > 0:
		return
	var viewport: Viewport = get_viewport()
	var image: Image = viewport.get_texture().get_image()
	if image == null or _is_mostly_black(image):
		push_error("La captura está vacía o negra")
		get_tree().quit(1)
		return
	var err := image.save_png(_output_path)
	if err != OK:
		push_error("No se pudo guardar captura: %s" % str(err))
		get_tree().quit(1)
	else:
		print("[screenshot] Guardado en ", _output_path, " size=", image.get_width(), "x", image.get_height())
		get_tree().quit(0)


func _is_mostly_black(image: Image) -> bool:
	var w := image.get_width()
	var h := image.get_height()
	if w <= 0 or h <= 0:
		return true
	var lit := 0
	var samples := 0
	for y in range(0, h, 8):
		for x in range(0, w, 8):
			var c := image.get_pixel(x, y)
			samples += 1
			if c.r + c.g + c.b > 0.08:
				lit += 1
	return lit < maxi(8, samples / 40)
