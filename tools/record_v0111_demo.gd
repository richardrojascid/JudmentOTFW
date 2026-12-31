extends Node

## Graba una demostración corta de V0.1.11 en PNG, sin reescalar.
## godot --path . --scene res://tools/record_v0111_demo.tscn -- --isolated-save --out-dir=/ruta --clip=entrada|arena|giro|aleteo|ataques|cristal|poder

const CLIPS: PackedStringArray = ["entrada", "arena", "giro", "aleteo", "ataques", "cristal", "poder"]

var _out_dir: String = "/tmp/v0111-demo"
var _clip: String = "entrada"
var _scene: Node
var _alia: AliaMarker
var _frame: int = 0
var _armed: bool = false
var _limit: int = 90


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for arg: String in args:
		if arg.begins_with("--out-dir="):
			_out_dir = arg.substr("--out-dir=".length())
		elif arg.begins_with("--clip="):
			_clip = arg.substr("--clip=".length())
	if not CLIPS.has(_clip):
		push_error("Clip desconocido")
		get_tree().quit(1)
		return
	if _clip == "poder":
		# El disparo, el vuelo, el impacto y el sello abierto tienen que caber en el clip.
		_limit = 150
	if _clip == "cristal" or _clip == "poder":
		var save := SaveManager.read_save(0)
		save.herald_defeated = true
		save.boss_defeated = true
		save.crystal_pending = _clip == "cristal"
		save.crystal_collected = _clip == "poder"
		save.ability_unlocked = _clip == "poder"
		save.seal_opened = false
		SaveManager.write_save(save)
	_scene = (load("res://scenes/world/costa_apocalipsis_sala01.tscn") as PackedScene).instantiate()
	add_child(_scene)
	call_deferred("_start")


func _start() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame
	_alia = _scene.get_node_or_null("World/AliaMarker") as AliaMarker
	var camera := _scene.get_node_or_null("World/FollowCamera") as FollowCamera
	var arena := _scene.get_node_or_null("World/HeraldArena") as HeraldArena
	match _clip:
		"entrada":
			_place(1600.0)
		"arena":
			_place(1788.0)
		"giro":
			# Empieza lejos del borde izquierdo para que el giro entero quede en cuadro.
			_place(560.0)
		"aleteo", "ataques":
			_place(168.0)
		"cristal":
			_place(1820.0)
		"poder":
			# Dispara desde donde aparece el cristal, con ALIA y el sello en el mismo encuadre.
			_place(1852.0)
	if camera != null:
		camera.snap_to_target()
	if _clip == "arena" and arena != null:
		arena.activate()
	if _clip == "cristal" and arena != null:
		arena.call("_restore_unclaimed_reward")
	if _clip == "giro":
		_hide_normal_enemies()
	elif _clip in ["aleteo", "ataques"]:
		_freeze_enemies()
	for _i in 20:
		await get_tree().physics_frame
	DirAccess.make_dir_recursive_absolute(_out_dir.path_join(_clip))
	var overlay := _scene.get_node_or_null("UI/FpsOverlay") as CanvasLayer
	if overlay != null:
		overlay.visible = false
	_armed = true


func _freeze_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null:
			continue
		enemy.set_physics_process(false)
		enemy.velocity = Vector2.ZERO


func _hide_normal_enemies() -> void:
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as EnemyBase
		if enemy == null or (enemy.stats != null and enemy.stats.is_miniboss):
			continue
		enemy.visible = false
		enemy.set_physics_process(false)
		enemy.velocity = Vector2.ZERO


func _place(x: float) -> void:
	if _alia == null:
		return
	_alia.global_position = Vector2(x, 318.0)
	_alia.velocity = Vector2.ZERO
	_alia.scripted_input_enabled = true


func _physics_process(_delta: float) -> void:
	if not _armed or _alia == null:
		return
	match _clip:
		"entrada":
			_alia.scripted_axis = 1.0
		"giro":
			if _frame <= 16:
				_alia.scripted_axis = 1.0
			elif _frame <= 40:
				_alia.scripted_axis = -1.0
			else:
				_alia.scripted_axis = 0.0
			# No dejar que la carrera llegue al borde de la cámara.
			if _alia.global_position.x < 430.0:
				_alia.global_position.x = 430.0
				_alia.velocity.x = 0.0
				_alia.scripted_axis = 0.0
		"aleteo":
			if _frame == 8 or _frame == 22:
				Input.action_press("jump")
			elif _frame == 12 or _frame == 28:
				Input.action_release("jump")
			if _frame > 34:
				Input.action_press("jump")
		"ataques":
			if _frame == 10:
				_alia.combat.try_light_attack()
			elif _frame == 28:
				_alia.combat.try_heavy_attack()
		"cristal":
			var crystal := _scene.get_node_or_null("World/AbyssFireCrystal") as Node2D
			var goal: float = crystal.global_position.x - 18.0 if crystal != null else 1834.0
			if crystal != null and _alia.global_position.x < goal:
				_alia.scripted_axis = 1.0
			else:
				_alia.scripted_axis = 0.0
				if _frame % 12 == 0:
					Input.action_press("interact")
				elif _frame % 12 == 2:
					Input.action_release("interact")
		"poder":
			_alia.scripted_axis = 0.0
			_alia.set("_facing", 1.0)
			if _frame == 24:
				var flame := _alia.get_node_or_null("AbyssFlame") as AbyssFlame
				if flame != null:
					if _alia.energy != null:
						_alia.energy.current_energy = _alia.energy.max_energy
					flame.try_fire(_alia)
		_:
			pass


func _process(_delta: float) -> void:
	if not _armed or _saving:
		return
	_saving = true
	_capture_frame()


var _saving: bool = false


func _capture_frame() -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if image != null:
		var path := _out_dir.path_join(_clip).path_join("f%03d.png" % _frame)
		image.save_png(path)
	_frame += 1
	_saving = false
	if _frame >= _limit:
		get_tree().quit(0)
