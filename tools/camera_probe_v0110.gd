extends Node

## Recorre la Costa y registra la cámara cuadro a cuadro.
## godot --headless --path . --fixed-fps 60 res://tools/camera_probe_v0110.tscn -- csv=/ruta.csv [cross=N] [at=X]

var out_path: String = "user://camera_probe.csv"
var crossings: int = 0
var at_x: float = 290.0
var room: CostaApocalipsisSala01
var alia: AliaMarker
var cam: FollowCamera
var file: FileAccess
var label: String = ""
var frame: int = 0
var logging: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("csv="):
			out_path = arg.substr(4)
		elif arg.begins_with("cross="):
			crossings = int(arg.substr(6))
		elif arg.begins_with("at="):
			at_x = float(arg.substr(3))
	process_physics_priority = 1000
	_run.call_deferred()


func _run() -> void:
	SaveManager.isolate()
	CombatFeedback.shake_enabled = false
	room = (load(CostaApocalipsisSala01.SCENE_PATH) as PackedScene).instantiate() as CostaApocalipsisSala01
	add_child(room)
	alia = room.get_node("World/AliaMarker") as AliaMarker
	cam = room.follow_camera
	room.director.process_mode = Node.PROCESS_MODE_DISABLED
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		e.free()
	room.herald_arena.set_physics_process(false)
	alia.scripted_input_enabled = true
	file = FileAccess.open(out_path, FileAccess.WRITE)
	file.store_line("frame,mode,alia_x,alia_y,cam_x,cam_y,node_x,zoom,active,limit_l,limit_r,lookahead,sector,framing,sky_x,mid_x,state")
	await _wait(90)
	logging = true
	if crossings == 0:
		label = "run"
		await _go(1900.0, 1.0)
		await _wait(30)
		await _go(100.0, 1.0)
		label = "walk"
		await _go(1900.0, 0.8)
		await _go(100.0, 0.8)
	else:
		alia.global_position = Vector2(at_x - 40.0, 318)
		logging = false
		await _wait(90)
		logging = true
		for mode: String in ["walk", "run", "jump", "dash"]:
			label = mode
			for i in crossings * 2:
				var dir: float = 1.0 if i % 2 == 0 else -1.0
				await _go(at_x + dir * 110.0, 0.8 if mode == "walk" else 1.0, mode)
		label = "jitter"
		await _go(at_x - 14.0, 1.0)
		for i in 12:
			alia.scripted_axis = 1.0 if i % 2 == 0 else -1.0
			await _wait(16)
		alia.scripted_axis = 0.0
		label = "stop"
		await _wait(90)
	logging = false
	file.close()
	print("[probe] done ", frame)
	get_tree().quit()


func _go(x: float, axis: float, mode: String = "") -> void:
	var dir: float = signf(x - alia.global_position.x)
	alia.scripted_axis = dir * axis
	var acted: bool = false
	var hold: int = 0
	for _i in (3000 if mode == "" else 400):
		if (x - alia.global_position.x) * dir <= 0.0:
			break
		if hold == 0 and alia.is_on_wall() and alia.is_on_floor():
			Input.action_press("jump")
			hold = 16
		if mode != "" and not acted and absf(x - dir * 110.0 - alia.global_position.x) < 30.0:
			acted = true
			if mode == "jump":
				Input.action_press("jump")
				hold = 20
			elif mode == "dash":
				Input.action_press("dash")
				hold = 2
		if hold > 0:
			hold -= 1
			if hold == 0:
				Input.action_release("jump")
				Input.action_release("dash")
		await get_tree().physics_frame
	Input.action_release("jump")
	Input.action_release("dash")
	alia.scripted_axis = 0.0


func _wait(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _physics_process(_d: float) -> void:
	if not logging:
		return
	var sector: String = "-"
	var lim_l: float = cam.limit_left
	var lim_r: float = cam.limit_right
	if cam.has_method("debug_snapshot"):
		var snap: Dictionary = cam.call("debug_snapshot")
		sector = snap["sector"]
		lim_l = snap["limit_left"]
		lim_r = snap["limit_right"]
	else:
		for z: Node in get_tree().get_nodes_in_group("camera_zone"):
			if (z as CameraZone).is_player_inside():
				sector = z.name
	var c: Vector2 = cam.get_screen_center_position()
	var sky: Node2D = room.find_child("SkyHorizon", true, false) as Node2D
	var mid: Node2D = room.find_child("MidArchitecture", true, false) as Node2D
	file.store_line("%d,%s,%.2f,%.2f,%.2f,%.2f,%.2f,%.4f,%s,%.0f,%.0f,%.2f,%s,%s,%.2f,%.2f,%s" % [frame, label, alia.global_position.x, alia.global_position.y, c.x, c.y, cam.global_position.x, cam.zoom.x, get_viewport().get_camera_2d().name, lim_l, lim_r, float(cam.get("_look_ahead_offset")), sector, cam.current_framing(), sky.global_position.x, mid.global_position.x, alia.get_move_state_name()])
	frame += 1
