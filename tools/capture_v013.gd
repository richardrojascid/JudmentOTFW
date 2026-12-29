extends Node

## Captura Costa con ALIA junto a cada criatura. Uso:
## godot --path . --scene res://tools/capture_v013.tscn -- --out-dir=/ruta --shot=alia|soldier|winged|guardian|soul|herald

const FRAMES_TO_WAIT := 80

var _out_dir: String = "/tmp"
var _shot: String = "alia"
var _frames_left: int = FRAMES_TO_WAIT
var _scene: Node


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for arg in args:
		if arg.begins_with("--out-dir="):
			_out_dir = arg.substr("--out-dir=".length())
		elif arg.begins_with("--shot="):
			_shot = arg.substr("--shot=".length())
	var packed: PackedScene = load("res://scenes/world/costa_apocalipsis_sala01.tscn")
	if packed == null:
		push_error("No se pudo cargar la Costa")
		get_tree().quit(1)
		return
	_scene = packed.instantiate()
	add_child(_scene)
	call_deferred("_place_shot")


func _place_shot() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var alia := _scene.get_node_or_null("World/AliaMarker") as Node2D
	var camera := _scene.get_node_or_null("World/FollowCamera") as Camera2D
	var target := Vector2(120, 304)
	match _shot:
		"soldier":
			target = Vector2(260, 304)
		"winged":
			target = Vector2(540, 200)
		"guardian":
			target = Vector2(1340, 304)
		"soul":
			target = Vector2(900, 220)
		"herald":
			target = Vector2(1788, 304)
			var arena := _scene.get_node_or_null("World/HeraldArena") as HeraldArena
			if arena != null:
				arena.activate()
				await get_tree().process_frame
				await get_tree().process_frame
				if arena.herald != null:
					arena.herald.global_position = Vector2(1888, 304)
					arena.herald.z_index = 8
		_:
			target = Vector2(120, 304)
	if alia != null:
		alia.global_position = target
	if camera != null:
		camera.global_position = target + Vector2(36, -28)
		if camera.has_method("reset_smoothing"):
			camera.reset_smoothing()
		camera.position_smoothing_enabled = false
		camera.zoom = Vector2(1.85, 1.85) if _shot == "herald" else Vector2(1.55, 1.55)


func _process(_delta: float) -> void:
	_frames_left -= 1
	if _frames_left > 0:
		return
	var image: Image = get_viewport().get_texture().get_image()
	if image == null or _is_mostly_black(image):
		push_error("La captura está vacía o negra")
		get_tree().quit(1)
		return
	var path := _out_dir.path_join("v013-%s.png" % _shot)
	var err := image.save_png(path)
	if err != OK:
		push_error("No se pudo guardar %s" % path)
		get_tree().quit(1)
		return
	print("[screenshot] Guardado en ", path, " size=", image.get_width(), "x", image.get_height())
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
