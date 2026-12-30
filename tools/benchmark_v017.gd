extends Node

## Medición de rendimiento de V0.1.7 en la Costa.
## No lee ni escribe guardados (SaveManager en memoria) y no genera eventos de entrada:
## mueve a ALIA con `scripted_axis` y llama directamente a AliaCombat.
## Uso: godot --path . res://tools/benchmark_v017.tscn -- --isolated-save [--seconds=8] [--out=ruta.json] [--uncapped] [--turns]

const SCENE: String = "res://scenes/world/costa_apocalipsis_sala01.tscn"
## [nombre, perfil, render clásico, física secundaria]
const CASES: Array = [
	["clasico_sin_secundaria", "medium", true, "off"],
	["nitido_sin_secundaria", "medium", false, "off"],
	["nitido_con_secundaria", "medium", false, "full"],
	["perfil_low", "low", true, "full"],
	["perfil_high", "high", false, "full"],
]

var seconds: float = 8.0
var out_path: String = ""
var uncapped: bool = false
var only: String = ""
## Recorrido de ida y vuelta para medir giros y transferencia.
var turns: bool = false
var _room: CostaApocalipsisSala01
var _alia: AliaMarker
var _view: AliaPresentation
var _clock: float = 0.0
var _next_action: float = 0.0
var _action: int = 0


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			seconds = maxf(float(arg.get_slice("=", 1)), 0.5)
		elif arg.begins_with("--out="):
			out_path = arg.substr(6)
		elif arg == "--turns":
			turns = true
		elif arg == "--uncapped":
			uncapped = true
		elif arg.begins_with("--case="):
			only = arg.get_slice("=", 1)
	if not SaveManager.isolated:
		SaveManager.isolate()
		JudgmentSystem.load_from_save()
		Bestiary.set("_entries", {})
		Bestiary.call("_seed_catalog")
	# La ventana ignora teclado, ratón y mando durante la medición.
	get_tree().root.gui_disable_input = true
	# El juego consulta InputMap directamente: se desvinculan las teclas solo en este proceso.
	for action: StringName in InputMap.get_actions():
		InputMap.action_erase_events(action)
	_room = (load(SCENE) as PackedScene).instantiate() as CostaApocalipsisSala01
	add_child(_room)
	_alia = _room.get_node("World/AliaMarker") as AliaMarker
	_view = _alia.get_node("AliaPresentation") as AliaPresentation
	_alia.scripted_input_enabled = true
	_alia.health.max_health = 100000
	_alia.health.current_health = 100000
	if uncapped:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run.call_deferred()


func _physics_process(delta: float) -> void:
	if _alia == null:
		return
	_clock += delta
	var x: float = _alia.global_position.x
	if x > 1300.0 or x < 300.0:
		_alia.global_position = Vector2(500, 318)
		_alia.velocity = Vector2.ZERO
	_alia.scripted_axis = 1.0 if fmod(_clock, 4.0) < 2.4 else 0.0
	if turns:
		var leg: float = fmod(_clock, 3.0)
		_alia.scripted_axis = 1.0 if leg < 1.2 else (-1.0 if leg < 2.4 else 0.0)
	if _clock < _next_action:
		return
	_next_action = _clock + 0.45
	_action += 1
	_alia.energy.current_energy = _alia.energy.max_energy
	match _action % 6:
		0:
			_alia.combat.try_heavy_attack()
		1, 2, 3:
			_alia.combat.try_light_attack()
		4:
			_alia.set("_jump_buffer_timer", 0.1)
		5:
			_alia.combat.try_dodge()


func _run() -> void:
	var report: Dictionary = {
		"version": App.GAME_VERSION, "commit": BuildIdentity.commit,
		"gpu": RenderingServer.get_video_adapter_name(), "os": OS.get_name(),
		"window": "%dx%d" % [get_window().size.x, get_window().size.y],
		"uncapped": uncapped, "seconds": seconds, "isolated_save": SaveManager.isolated,
		"secondary_cpu_us": _cpu_cost(), "turn_cpu_us": _turn_cost(), "turns": turns, "cases": [],
	}
	print("[bench] V%s %s gpu=%s ventana=%s sin_limite=%s guardado_aislado=%s" % [report["version"], report["commit"], report["gpu"], report["window"], uncapped, SaveManager.isolated])
	print("[bench] coste CPU de la física secundaria: %.1f us por fotograma" % report["secondary_cpu_us"])
	print("[bench] coste CPU de giro, paso y anclajes: %.1f us por fotograma" % report["turn_cpu_us"])
	for c: Array in CASES:
		if only != "" and only != str(c[0]):
			continue
		SettingsManager.apply_profile(str(c[1]))
		SettingsManager.set_render_override(0 if bool(c[2]) else 1)
		SettingsManager.set_secondary_motion_level(str(c[3]))
		_view.set_legacy_mode(bool(c[2]) and str(c[1]) == "medium")
		if uncapped:
			Engine.max_fps = 0
		_alia.global_position = Vector2(500, 318)
		_clock = 0.0
		_next_action = 0.0
		_action = 0
		await _collect(minf(1.5, seconds))
		var times: PackedFloat32Array = await _collect(seconds)
		var row: Dictionary = _stats(str(c[0]), times)
		(report["cases"] as Array).append(row)
		print("[bench] %-24s media=%6.1f fps  p50=%6.2f ms  p95=%6.2f ms  p99=%6.2f ms  1%%bajo=%6.1f fps  n=%d" % [row["case"], row["avg_fps"], row["p50_ms"], row["p95_ms"], row["p99_ms"], row["low1_fps"], row["frames"]])
	if out_path != "":
		var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(report, "  "))
			f.close()
			print("[bench] informe: " + ProjectSettings.globalize_path(out_path))
		else:
			printerr("[bench] no se pudo escribir " + out_path)
	print("[bench] FIN")
	get_tree().quit(0)


func _collect(duration: float) -> PackedFloat32Array:
	var times: PackedFloat32Array = PackedFloat32Array()
	await get_tree().process_frame
	var start: int = Time.get_ticks_usec()
	var last: int = start
	while float(last - start) < duration * 1000000.0:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		last = now
	return times


func _stats(case_name: String, times: PackedFloat32Array) -> Dictionary:
	var total: float = 0.0
	for t: float in times:
		total += t
	times.sort()
	var n: int = times.size()
	var p99: float = times[mini(int(n * 0.99), n - 1)]
	return {
		"case": case_name, "frames": n, "avg_fps": 1000.0 * n / maxf(total, 0.001),
		"p50_ms": times[n / 2], "p95_ms": times[mini(int(n * 0.95), n - 1)], "p99_ms": p99,
		"low1_fps": 1000.0 / maxf(p99, 0.001),
	}


func _turn_cost() -> float:
	var t: AliaTurnController = AliaTurnController.new()
	var g: AliaGait = AliaGait.new()
	var start: int = Time.get_ticks_usec()
	for i in 600:
		if i % 30 == 0:
			t.request(-t.facing, 148.0)
		t.update(1.0 / 60.0, 148.0)
		g.advance(1.0 / 60.0, 148.0)
		_view.rig.update_hands(t, Vector2.ZERO, _view.secondary)
	return float(Time.get_ticks_usec() - start) / 600.0


func _cpu_cost() -> float:
	var m: AliaSecondaryMotion = AliaSecondaryMotion.new()
	m.wind = Vector2(0.5, 0)
	var start: int = Time.get_ticks_usec()
	for i in 600:
		m.update(1.0 / 60.0, Vector2(148, sin(i * 0.1) * 100.0), "run")
	return float(Time.get_ticks_usec() - start) / 600.0
