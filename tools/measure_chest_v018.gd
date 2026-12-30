extends Node

## Mide sobre píxeles reales que el desplazamiento del pecho queda dentro de su región.
## Requiere ventana (el render headless no dibuja).
## Uso: godot --path . res://tools/measure_chest_v018.tscn -- [--out=ruta.json] [--shots=carpeta]

const POSES: PackedStringArray = ["idle_0", "run_0", "run_1", "run_2", "run_3", "jump", "double_jump", "fall", "land", "attack_1", "attack_2_clean"]
const SIZE: int = 384

var _vp: SubViewport
var _view: AliaBodyRenderer
var _motion: AliaSecondaryMotion


func _ready() -> void:
	var out_path: String = ""
	var shots: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.substr(6)
		elif arg.begins_with("--shots="):
			shots = arg.substr(8)
			DirAccess.make_dir_recursive_absolute(shots)
	_vp = SubViewport.new()
	_vp.size = Vector2i(SIZE, SIZE)
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_view = AliaBodyRenderer.new()
	_vp.add_child(_view)
	_view.setup(null)
	_view.position = Vector2(SIZE, SIZE) * 0.5
	_view.set_active(true)
	_motion = AliaSecondaryMotion.new()
	var rows: Array = []
	var ok: bool = true
	for pose: String in POSES:
		_view.show_pose(pose, 1.0)
		var rest: Image = await _grab(Vector2.ZERO)
		var moved: Image = await _grab(Vector2(0, AliaSecondaryMotion.CHEST_LIMIT))
		var row: Dictionary = _compare(pose, rest, moved)
		rows.append(row)
		ok = ok and int(row["inside"]) > 50 and int(row["outside"]) == 0
		print("[chest] %-16s dentro=%d fuera=%d desplazamiento=%.2f px" % [pose, row["inside"], row["outside"], row["shift_px"]])
		if shots != "":
			rest.save_png("%s/%s_rest.png" % [shots, pose])
			moved.save_png("%s/%s_moved.png" % [shots, pose])
	if out_path != "":
		var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify({"commit": BuildIdentity.commit, "ok": ok, "poses": rows}, "  "))
	print("[chest] ", "OK" if ok else "FALLO")
	get_tree().quit(0 if ok else 1)


func _grab(chest: Vector2) -> Image:
	_motion.spring("chest").offset = chest
	_view.apply_motion(_motion)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	return _vp.get_texture().get_image()


func _compare(pose: String, a: Image, b: Image) -> Dictionary:
	var size: Vector2 = AliaBodyRenderer.pose_textures(pose)[2]
	var origin: Vector2i = Vector2i((Vector2(SIZE, SIZE) - size) * 0.5)
	var r: Vector4 = AliaBodyRenderer.chest_region(pose)
	var inside: int = 0
	var outside: int = 0
	var da: PackedByteArray = a.get_data()
	var db: PackedByteArray = b.get_data()
	for y in SIZE:
		for x in SIZE:
			var i: int = (y * SIZE + x) * 4
			var diff: int = absi(da[i] - db[i]) + absi(da[i + 1] - db[i + 1]) + absi(da[i + 2] - db[i + 2]) + absi(da[i + 3] - db[i + 3])
			if diff <= 3:
				continue
			var t: Vector2 = Vector2(x - origin.x, y - origin.y) + Vector2(0.5, 0.5)
			var dist: float = ((t - Vector2(r.x, r.y)) / Vector2(r.z + 1.5, r.w + 1.5)).length()
			if dist <= 1.0:
				inside += 1
			else:
				outside += 1
	# Busca el desplazamiento vertical que mejor explica el núcleo de la región.
	var best: int = 0
	var best_err: float = INF
	var c: Vector2i = origin + Vector2i(int(r.x), int(r.y))
	for s in range(-10, 11):
		var err: float = 0.0
		for y in range(-6, 7):
			for x in range(-6, 7):
				err += absf(a.get_pixel(c.x + x, c.y + y).get_luminance() - b.get_pixel(c.x + x, c.y + y + s).get_luminance())
		if err < best_err:
			best_err = err
			best = s
	return {"pose": pose, "inside": inside, "outside": outside, "shift_px": best * VisualRecoveryCatalog.alia_scale()}
