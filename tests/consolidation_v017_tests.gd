class_name ConsolidationV017Tests
extends LightComboV0162Tests

## Aceptación de V0.1.7: combate en todos los estados de Juicio, física secundaria,
## respiración, inactividad, nitidez, panel y medición aislada.

const DT: float = 1.0 / 60.0


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	SaveManager.isolate()
	JudgmentSystem.load_from_save()
	SettingsManager.apply_profile("medium")
	_test_combat_poses()
	_test_grips()
	_test_springs()
	_test_breathing()
	_test_idle_unit()
	_test_assets()
	_test_settings()
	await _test_soldier_patrol()
	await _test_main_scene()
	await _test_runtime_motion()
	await _test_runtime_idle()
	await _test_panel()
	_test_isolation()
	SaveManager.end_isolation()
	JudgmentSystem.load_from_save()


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "V0.1.7: " + message)


func _sim(m: AliaSecondaryMotion, frames: int, vel: Vector2 = Vector2.ZERO, state: String = "idle", dt: float = DT) -> void:
	for _i in frames:
		m.update(dt, vel, state)


func _test_combat_poses() -> void:
	var shared: bool = false
	for pose: String in AliaAnimationLibrary.poses("light_2"):
		if pose != "idle_0" and (AliaAnimationLibrary.poses("light_3").has(pose) or AliaAnimationLibrary.poses("light_1").has(pose)):
			shared = true
	_ok(not shared, "el golpe 2 no comparte poses de ataque con los golpes 1 y 3")
	_ok(AliaLightSlashVfx.light_offset(3, "WINDUP", 1.0).y < -4.0 and AliaLightSlashVfx.light_offset(3, "ACTIVE", 1.0).y > 0.0, "el remate salta y cae")
	var heavy: PackedStringArray = AliaAnimationLibrary.poses("heavy")
	_ok(not heavy.has("attack_2") and not heavy.has("attack_heavy"), "K no usa poses con estela pintada")
	var steps: Array[int] = []
	for i in 101:
		var idx: int = AliaHeavySlashVfx.pose_index("RECOVERY", i / 100.0)
		if not steps.has(idx):
			steps.append(idx)
	_ok(steps.size() >= 5 and heavy[steps[-1]] == "idle_0", "K baja la espada en varios pasos hasta el reposo")
	var aligned: bool = true
	for i in heavy.size():
		var st: Array = AliaHeavySlashVfx.timeline_for_frames(i + 0.5)
		aligned = aligned and AliaHeavySlashVfx.pose_index(str(st[0]), float(st[1])) == i
	_ok(aligned, "la vista previa de K coincide con el juego")
	var all_loaded: bool = true
	for pose: String in AliaAnimationLibrary.CLEAN_POSES.keys():
		var tex: Texture2D = AliaAnimationLibrary.clean_texture(pose)
		all_loaded = all_loaded and tex != null and tex.get_size() == VisualRecoveryCatalog.pose_region_size(AliaAnimationLibrary.pose_data(pose))
	_ok(all_loaded, "las poses derivadas cargan con el tamaño de su pose base")


func _pose_image(pose: String) -> Image:
	var tex: Texture2D = AliaAnimationLibrary.clean_texture(pose)
	var image: Image
	if tex != null:
		image = tex.get_image()
	else:
		var r: Array = AliaAnimationLibrary.pose_data(pose)["region"]
		image = VisualRecoveryCatalog.alia_atlas().get_image().get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
	if image.is_compressed():
		image.decompress()
	return image


func _test_grips() -> void:
	var seen: Dictionary = {}
	var broken: PackedStringArray = PackedStringArray()
	for clip: String in ["light_1", "light_2", "light_3", "heavy"]:
		for pose: String in AliaAnimationLibrary.poses(clip):
			if seen.has(pose):
				continue
			seen[pose] = true
			var chain: PackedVector2Array = AliaAnimationLibrary.grip_chain(pose)
			if chain.size() != 4:
				broken.append(pose)
				continue
			var image: Image = _pose_image(pose)
			var joined: bool = true
			for i in 3:
				var steps: int = maxi(1, ceili(chain[i].distance_to(chain[i + 1]) / 2.0))
				for k in steps + 1:
					var t: float = float(k) / float(steps)
					if i == 2 and t > 0.9:
						break
					var p: Vector2i = Vector2i(chain[i].lerp(chain[i + 1], t).round())
					joined = joined and image.get_pixelv(p).a > 0.5
			var blue: float = 0.0
			for k in 10:
				var blade: Color = image.get_pixelv(Vector2i(chain[2].lerp(chain[3], 0.3 + k * 0.05).round()))
				blue += blade.b - blade.r
			if not joined or blue <= 0.0:
				broken.append(pose)
	_ok(broken.is_empty() and seen.size() >= 14, "la hoja sigue unida a la mano en todas las poses de J y K %s" % ",".join(broken))
	_ok(AliaAnimationLibrary.grip_point("attack_diag_high", 3).distance_to(AliaLightSlashVfx.DIAGONAL_TIP) < 1.5, "la punta del diagonal coincide con su pose")

	var heavy: PackedStringArray = AliaAnimationLibrary.poses("heavy")
	var top: String = heavy[3]
	var hand: Vector2 = AliaAnimationLibrary.grip_point(top, 1)
	var tip: Vector2 = AliaAnimationLibrary.grip_point(top, 3)
	_ok(heavy[4] == top and hand.x > 5.0 and tip.x > hand.x and tip.y < -55.0 and tip.y < hand.y - 10.0, "K culmina y sostiene la hoja arriba y al frente")
	for side: float in SIDES:
		var end: Vector2 = AliaAnimationLibrary.grip_point(top, 3, side) + AliaHeavySlashVfx.body_offset("ACTIVE", 1.0) * Vector2(side, 1.0)
		_ok(end.distance_to(AliaHeavySlashVfx.arc_point(1.0, side)) < 2.5, "la estela de K termina en la punta de la hoja (%s)" % ("derecha" if side > 0.0 else "izquierda"))
	var worst: float = 0.0
	for i in 101:
		var t: float = i / 100.0
		var at: Vector2 = AliaAnimationLibrary.grip_point(heavy[AliaHeavySlashVfx.pose_index("ACTIVE", t)], 3) + AliaHeavySlashVfx.body_offset("ACTIVE", t)
		worst = maxf(worst, at.distance_to(AliaHeavySlashVfx.arc_point(AliaHeavySlashVfx.sweep_at(t))))
	_ok(worst < 10.0, "la estela de K acompaña la hoja durante el barrido (%.1f px)" % worst)
	var smooth: bool = true
	for i in range(4, heavy.size() - 1):
		var a: Vector2 = AliaAnimationLibrary.grip_point(heavy[i], 3)
		var b: Vector2 = AliaAnimationLibrary.grip_point(heavy[i + 1], 3)
		smooth = smooth and b.y > a.y and b.x > 0.0 and a.distance_to(b) < 30.0
	_ok(smooth, "K baja la hoja por delante y sin saltos")
	var fx: AliaHeavySlashVfx = AliaHeavySlashVfx.new()
	runner.add_child(fx)
	fx.sync("RECOVERY", 0.45, 1.0)
	_ok(not fx.is_trail_visible() and AliaHeavySlashVfx.pose_index("RECOVERY", 0.45) == 5, "la estela de K se apaga antes de bajar la hoja")
	fx.free()


func _test_soldier_patrol() -> void:
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, 1.0)
	alia.global_position.x = 1300.0
	# Origen por encima del suelo, como en la Costa.
	var enemy: EnemyBase = EnemyFactory.spawn("condemned_soldier", world, Vector2(1000, FLOOR_Y - 16.0))
	enemy.combat.cooldown = 99.0
	await _tick(30)
	var start: float = enemy.global_position.x
	var turns: int = 0
	var last: float = enemy.get_facing_sign()
	for _i in 200:
		await _tick()
		if enemy.get_facing_sign() != last:
			turns += 1
			last = enemy.get_facing_sign()
	_ok(not enemy.sensors.at_ledge and enemy.get_ai_state_name() == "PATROL" and turns >= 1 and turns <= 3 and absf(enemy.global_position.x - start) > 5.0, "el soldado patrulla en suelo llano sin dar vueltas en el sitio (%d giros)" % turns)
	for side: float in SIDES:
		enemy.global_position.x = 1000.0
		enemy.brain._change_state(EnemyBrain.BrainState.PATROL)
		enemy.movement.facing = -side
		alia.global_position = Vector2(1000.0 + side * 110.0, FLOOR_Y)
		await _tick(4)
		var turned: bool = enemy.get_ai_state_name() == "ALERT" and enemy.facing_controller.visual_direction() == side
		await _tick(40)
		_ok(turned and enemy.get_ai_state_name() == "CHASE" and (enemy.global_position.x - 1000.0) * side > 20.0, "el soldado gira hacia ALIA al detectarla y la persigue (%s)" % ("derecha" if side > 0.0 else "izquierda"))
	alia.global_position.x = 1400.0
	await _tick(120)
	_ok(enemy.get_ai_state_name() == "PATROL", "el soldado vuelve a patrullar tras regresar a su origen")
	await _free(world)


func _test_springs() -> void:
	var m: AliaSecondaryMotion = AliaSecondaryMotion.new()
	var complete: bool = true
	for ch: String in AliaSecondaryMotion.CHANNELS:
		complete = complete and (ch == "breath" or m.spring(ch) != null)
	_ok(complete, "cada canal tiene su resorte")
	m.spring("cape").stiffness = 10.0
	_ok(m.spring("cloth").stiffness == 50.0 and AliaSecondaryMotion.new().spring("cape").stiffness == 45.0, "parámetros independientes por componente")

	# Masa, elasticidad, amortiguación y gravedad.
	var light: SecondarySpring = SecondarySpring.new()
	var heavy: SecondarySpring = SecondarySpring.new().configure({"mass": 3.0})
	light.kick(Vector2(30, 0))
	heavy.kick(Vector2(30, 0))
	_ok(heavy.velocity.x < light.velocity.x, "más masa responde menos al mismo impulso")
	var soft: SecondarySpring = SecondarySpring.new().configure({"stiffness": 20.0, "max_offset": 50.0})
	var hard: SecondarySpring = SecondarySpring.new().configure({"stiffness": 200.0, "max_offset": 50.0})
	soft.offset = Vector2(5, 0)
	hard.offset = Vector2(5, 0)
	var calm: SecondarySpring = SecondarySpring.new().configure({"damping": 20.0, "max_offset": 50.0})
	var loose: SecondarySpring = SecondarySpring.new().configure({"damping": 0.0, "max_offset": 50.0})
	calm.offset = Vector2(5, 0)
	loose.offset = Vector2(5, 0)
	var calm_min: float = 0.0
	var loose_min: float = 0.0
	var fall: SecondarySpring = SecondarySpring.new().configure({"gravity": 1.0})
	for i in 240:
		for s: SecondarySpring in [soft, hard, calm, loose, fall]:
			s.step(SecondarySpring.STEP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 1.0, 1.0)
		if i == 10:
			_ok(hard.offset.x < soft.offset.x, "más elasticidad devuelve antes al reposo")
		calm_min = minf(calm_min, calm.offset.x)
		loose_min = minf(loose_min, loose.offset.x)
	_ok(loose_min < calm_min - 0.5, "menos amortiguación deja más rebote")
	for _i in 1200:
		loose.step(SecondarySpring.STEP, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, 1.0, 0.0)
	_ok(loose.offset.length() < 0.01, "incluso sin amortiguación configurada la oscilación se extingue")
	_ok(fall.offset.y > 0.9, "la gravedad tira hacia abajo")
	var inertial: SecondarySpring = SecondarySpring.new()
	inertial.step(SecondarySpring.STEP, Vector2.ZERO, Vector2(2000, 0), Vector2.ZERO, Vector2.ZERO, 1.0, 1.0)
	_ok(inertial.velocity.x < 0.0, "la inercia se opone a la aceleración")

	# Límites y estabilidad.
	m = AliaSecondaryMotion.new()
	m.intensity = 1.5
	m.elasticity = 2.0
	m.damping = 0.4
	m.wind = Vector2(5, 5)
	var bounded: bool = true
	for i in 600:
		var v: Vector2 = Vector2(3000.0 if i % 7 < 3 else -3000.0, 2000.0 if i % 5 < 2 else -2000.0)
		if i % 11 == 0:
			m.notify("attack_heavy", 5.0)
			m.set_facing(-m.facing)
		m.update(0.5 if i % 50 == 0 else DT, v, "dash")
		for ch: String in AliaSecondaryMotion.COMPONENTS.keys():
			var s: SecondarySpring = m.spring(ch)
			bounded = bounded and s.offset.is_finite() and s.offset.length() <= s.max_offset * 1.5 + 0.01 and absf(s.rotation) <= s.max_rotation + 0.001
	_ok(bounded, "límites de desplazamiento y giro respetados con entradas extremas")
	_ok(m.offset("armor") == Vector2.ZERO, "la armadura rígida no oscila")

	# Independencia de FPS.
	var results: Array[Vector2] = []
	for fps: int in [30, 60, 144]:
		var f: AliaSecondaryMotion = AliaSecondaryMotion.new()
		_sim(f, fps / 2, Vector2(100, 0), "idle", 1.0 / fps)
		results.append(f.offset("hair"))
	_ok(results[0].distance_to(results[1]) < 0.3 and results[2].distance_to(results[1]) < 0.3, "resultado equivalente a 30, 60 y 144 FPS")

	# Respuestas.
	m = AliaSecondaryMotion.new()
	_sim(m, 90, Vector2(148, 0), "run")
	var running: float = m.offset("hair").x
	_ok(running < -1.5 and m.offset("cloth").x < -1.0 and m.wing_open < 0.0, "al correr cabello y ropa van atrás y las alas se recogen")
	m.notify("brake")
	_sim(m, 15)
	_ok(m.offset("hair").x > running + 1.5, "al frenar el cabello sigue por inercia")
	_sim(m, 300)
	_ok(m.offset("hair").length() < 1.3, "el cabello se recupera tras detenerse")
	_ok(m.offset("hair").distance_to(m.offset("hair_tip")) > 0.01, "los tramos del cabello se mueven desfasados")
	_sim(m, 40, Vector2(0, 250), "fall")
	_ok(m.offset("hair").y < -1.0 and m.wing_open > 0.2, "al caer el cabello sube y las alas se abren")
	_sim(m, 200)
	m.set_facing(-1.0)
	_sim(m, 6)
	_ok(m.offset("hair").x > 0.5 and absf(m.rotation("hair")) > 0.0, "girar sacude y rota el cabello")

	var responsive: bool = true
	for event: String in ["brake", "jump_impulse", "double_jump", "land", "dash", "attack", "hurt"]:
		var a: AliaSecondaryMotion = AliaSecondaryMotion.new()
		var b: AliaSecondaryMotion = AliaSecondaryMotion.new()
		a.notify(event)
		_sim(a, 5)
		_sim(b, 5)
		responsive = responsive and a.torso_offset().distance_to(b.torso_offset()) > 0.1 and a.offset("wings").distance_to(b.offset("wings")) > 0.1
	for state: String in ["walk", "run", "fall"]:
		var a: AliaSecondaryMotion = AliaSecondaryMotion.new()
		var b: AliaSecondaryMotion = AliaSecondaryMotion.new()
		_sim(a, 20, Vector2.ZERO, state)
		_sim(b, 20)
		responsive = responsive and a.offset("torso").distance_to(b.offset("torso")) > 0.05
	_ok(responsive, "torso y alas responden a locomoción, combate y daño")
	m = AliaSecondaryMotion.new()
	m.notify("land", 5.0)
	var peak: float = 0.0
	for _i in 60:
		m.update(DT, Vector2.ZERO, "land")
		peak = maxf(peak, m.torso_offset().length())
	_ok(peak <= AliaSecondaryMotion.TORSO_LIMIT + 0.001 and m.offset("chest").length() <= AliaSecondaryMotion.CHEST_LIMIT + 0.001, "el torso y el pecho tienen recorrido sutil")

	var events: Array[String] = []
	m.wing_event.connect(func(kind: String, _s: float) -> void: events.append(kind))
	m.flap()
	_sim(m, 30, Vector2.ZERO, "glide")
	m.air_power()
	_ok(events.has("flap") and events.has("glide") and events.has("air_power") and m.glide_amount == 1.0, "ganchos de aleteo, planeo y poder aéreo")
	m.enabled = false
	_sim(m, 2, Vector2(100, 0), "run")
	_ok(m.offset("hair") == Vector2.ZERO and m.torso_offset() == Vector2.ZERO, "desactivar anula el movimiento secundario")


func _test_breathing() -> void:
	var b: AliaBreathing = AliaBreathing.new()
	var lo: float = 9.0
	var hi: float = -9.0
	for _i in 300:
		b.update(DT, false)
		lo = minf(lo, b.value)
		hi = maxf(hi, b.value)
	_ok(b.variant == "normal" and hi > 0.3 and lo < -0.3 and hi < 0.8, "respiración normal y sutil")
	b.notify_combat()
	for _i in 180:
		b.update(DT, false)
	_ok(b.variant == "combat" and b.rate > 0.6, "respiración acelerada tras combatir")
	for _i in 300:
		b.update(DT, false)
	_ok(b.variant == "normal", "la respiración se calma con el tiempo")
	b.health_ratio = 0.2
	for _i in 240:
		b.update(DT, false)
	_ok(b.variant == "tired" and b.amplitude > 0.9, "respiración de cansancio con poca vida")


func _test_idle_unit() -> void:
	var c: AliaIdleController = AliaIdleController.new()
	c.rng.seed = 7
	var range_ok: bool = true
	var no_repeat: bool = true
	var seen: Dictionary = {}
	var prev: String = ""
	for _i in 40:
		range_ok = range_ok and c.next_wait >= 10.0 and c.next_wait <= 18.0
		c.update(c.next_wait - 0.05, "")
		range_ok = range_ok and not c.is_playing()
		c.update(0.1, "")
		no_repeat = no_repeat and c.is_playing() and c.current != prev
		prev = c.current
		seen[prev] = true
		c.update(10.0, "")
	_ok(range_ok, "la inactividad empieza entre 10 y 18 s")
	_ok(no_repeat and seen.size() == 3, "alterna las tres sin repetir seguidas")
	for id: String in AliaIdleController.VARIATIONS:
		var s: Dictionary = AliaIdleController.sample(id, AliaIdleController.duration(id))
		_ok((s["posture"] as Vector2).length() < 0.01 and absf(float(s["wings"])) < 0.01 and is_equal_approx(snappedf(AliaAnimationLibrary.duration(id), 0.01), AliaIdleController.duration(id)), "%s termina en reposo" % id)


func _test_assets() -> void:
	var poses: Dictionary = AliaBodyRenderer.rig_data().get("poses", {})
	_ok(bool(AliaBodyRenderer.rig_data().get("provisional", false)) and poses.size() >= 22, "máscaras derivadas marcadas como provisionales")
	var ok: bool = true
	for clip: String in AliaAnimationLibrary.clip_ids():
		for pose: String in AliaAnimationLibrary.poses(clip):
			ok = ok and poses.has(pose) and ResourceLoader.exists(str(poses[pose]["mask"]))
	_ok(ok, "todas las poses tienen máscara")
	var pair: Array = AliaBodyRenderer.pose_textures("idle_0")
	_ok((pair[0] as Texture2D).get_image().has_mipmaps(), "la textura de ALIA tiene mipmaps")
	var mask: Image = (pair[1] as Texture2D).get_image()
	var sums: Vector3 = Vector3.ZERO
	for y in range(0, mask.get_height(), 6):
		for x in range(0, mask.get_width(), 6):
			var px: Color = mask.get_pixel(x, y)
			sums += Vector3(px.r, px.g, px.b)
	_ok(sums.x > 5.0 and sums.y > 5.0 and sums.z > 5.0, "cabello, alas y faldones tienen región propia")
	var face: Color = mask.get_pixel(32 + 132, 32 + 55)
	var leg: Color = mask.get_pixel(32 + 130, 32 + 230)
	_ok(face.r + face.g + face.b < 0.05 and leg.r + leg.g + leg.b < 0.05, "rostro y piernas quedan fuera de las regiones móviles")


func _test_settings() -> void:
	var w: Window = runner.get_tree().root
	_ok(w.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS and w.content_scale_stretch == Window.CONTENT_SCALE_STRETCH_FRACTIONAL and w.content_scale_size == Vector2i(640, 360), "escalado nítido fraccionario sobre 640x360 lógicos")
	SettingsManager.apply_profile("low")
	_ok(w.content_scale_mode == Window.CONTENT_SCALE_MODE_VIEWPORT and is_equal_approx(SettingsManager.secondary_motion_scale(), 0.5), "el perfil bajo reduce física secundaria y coste de render")
	SettingsManager.apply_profile("medium")
	SettingsManager.set_secondary_motion_level("off")
	_ok(SettingsManager.secondary_motion_scale() == 0.0, "la preferencia apaga la física secundaria")
	SettingsManager.set_secondary_motion_level("full")


func _pad(button: JoyButton, pressed: bool) -> void:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _press(pad: bool, heavy: bool) -> void:
	if pad:
		var b: JoyButton = JOY_BUTTON_Y if heavy else JOY_BUTTON_X
		_pad(b, true)
		await _tick()
		_pad(b, false)
		await _tick()
	else:
		await _tap(KEY_K if heavy else KEY_J)


## Observa un ataque completo y devuelve si fue coherente.
func _watch(kind: StringName, side: float) -> bool:
	var c: AliaCombat = _alia_ref.combat
	var fx: AliaHeavySlashVfx = _view.heavy_slash if kind == &"heavy" else _view.light_slash
	var box: HitboxComponent = c.heavy_hitbox if kind == &"heavy" else c.light_hitbox
	var good: bool = c.is_attacking() and c.get_attack_kind() == kind
	var hit: bool = false
	var trail: bool = false
	for _i in 150:
		if not c.is_attacking():
			break
		await _tick()
		hit = hit or (box.active and signf(box.position.x) == side)
		trail = trail or (fx.is_trail_visible() and fx.facing == side)
		good = good and _view.weapon_trail.get_point_count() == 0 and not _view.hitbox_debug.visible
		good = good and _view.body_sprite.flip_h == (side < 0.0) and not _view.current_pose() in ["attack_2", "attack_heavy"]
	await _tick(3)
	return good and hit and trail and not c.is_attacking() and not fx.is_trail_visible()


func _test_main_scene() -> void:
	var path: String = str(ProjectSettings.get_setting("application/run/main_scene"))
	var room: CostaApocalipsisSala01 = (load(path) as PackedScene).instantiate() as CostaApocalipsisSala01
	runner.add_child(room)
	_alia_ref = room.get_node("World/AliaMarker") as AliaMarker
	_view = _alia_ref.get_node("AliaPresentation") as AliaPresentation
	await _tick(30)
	_ok(_alia_ref.is_on_floor(), "la escena principal arranca con ALIA en el suelo")
	await _press(false, false)
	_ok(await _watch(&"light", 1.0), "J funciona desde el punto de arranque")
	await _tick(25)
	await _press(true, true)
	_ok(await _watch(&"heavy", 1.0), "K con mando funciona desde el punto de arranque")
	room.director.process_mode = Node.PROCESS_MODE_DISABLED
	for e: Node in runner.get_tree().get_nodes_in_group("enemies"):
		e.free()
	var combat: AliaCombat = _alia_ref.combat
	combat.attack_started.connect(func(kind: StringName) -> void:
		_starts.append("J%d" % combat.get_combo_index() if kind == &"light" else str(kind)))
	for meter: int in [0, 100, -100]:
		JudgmentSystem.set_meter_for_lab(meter)
		var state: String = JudgmentSystem.state
		var visual: JudgmentVisual = _alia_ref.get_node("JudgmentVisual") as JudgmentVisual
		_ok(visual.state == state and visual.z_index < _view.body_sprite.z_index, "%s: el aura de Juicio va detrás de ALIA" % state)
		for pad: bool in [false, true]:
			for side: float in SIDES:
				_alia_ref.global_position = Vector2(1000, 318)
				_alia_ref.velocity = Vector2.ZERO
				_alia_ref.set("_facing", side)
				_alia_ref.energy.current_energy = 100.0
				await _tick(25)
				_starts.clear()
				var good: bool = true
				for i in 3:
					await _press(pad, false)
					for _k in 60:
						if combat.get_combo_index() == i + 1 and combat.is_attacking():
							break
						await _tick()
					if i < 2:
						await _until_phase("RECOVERY")
						good = good and _view.light_slash.hit == i + 1 and _view.light_slash.facing == side
						await _tick()
					else:
						good = good and await _watch(&"light", side)
				await _tick(5)
				await _press(pad, true)
				good = good and await _watch(&"heavy", side)
				_ok(good and _seq() == "J1,J2,J3,heavy", "%s, %s, %s: combo y K completos (%s)" % [state, "mando" if pad else "teclado", "derecha" if side > 0.0 else "izquierda", _seq()])
	JudgmentSystem.set_meter_for_lab(0)
	var menu: PauseMenu = room.find_child("PauseMenu", true, false) as PauseMenu
	if menu != null and menu.secondary_option != null:
		_ok(not menu.secondary_option.get_item_text(0).begins_with("settings."), "la opción de física secundaria tiene texto traducido")
		menu.secondary_option.item_selected.emit(1)
		_ok(is_equal_approx(_view.secondary.quality_scale, 0.5), "el menú de pausa reduce la física secundaria")
		menu.secondary_option.item_selected.emit(0)
	else:
		_ok(false, "el menú de pausa ofrece la opción de física secundaria")
	await _done(room)


func _test_runtime_motion() -> void:
	var world: Node2D = await _setup()
	var tree_ok: bool = true
	for n: String in ["SecondaryMotionController", "CombatEffects", "AnimationController"]:
		tree_ok = tree_ok and _view.get_node_or_null(n) != null
	for n: String in AliaRig.VISUALS.keys():
		tree_ok = tree_ok and _view.rig.visual_node(n) != null
	_ok(tree_ok and AliaRig.VISUALS.size() >= 8, "arquitectura por capas presente en el árbol")
	var art: Sprite2D = _view.rig.attach_visual("HairVisual", _view.body_sprite.texture)
	var origin: Vector2 = _alia_ref.global_position
	var lo: float = 99.0
	var hi: float = -99.0
	for _i in 120:
		_view._process(DT)
		var t: Vector2 = _view.body_renderer.last_params["torso"]
		lo = minf(lo, t.y)
		hi = maxf(hi, t.y)
	_ok(_view.body_renderer.active and hi - lo > 1.0, "la respiración llega al render")
	_ok(_alia_ref.global_position == origin and _view.body_sprite.position == Vector2.ZERO, "respirar no mueve el cuerpo físico")
	_key(KEY_D, true)
	await _tick(50)
	_ok(_view.secondary.offset("hair").x < -1.0 and (_view.body_renderer.last_params["hair_tip"] as Vector2).x < -4.0, "correr arrastra el cabello visible")
	_ok(_view.rig.visual_node("HairVisual").rotation != 0.0 and not art.flip_h, "una capa separada conectada recibe el movimiento")
	_key(KEY_D, false)
	_key(KEY_A, true)
	await _tick(50)
	_ok(_view.body_renderer.scale.x < 0.0 and (_view.body_renderer.last_params["hair_tip"] as Vector2).x < -4.0 and art.flip_h, "al mirar a la izquierda el cabello también va hacia atrás")
	_key(KEY_A, false)
	await _tick(40)
	await _tap()
	await _until_idle()
	_ok(_view.secondary.breathing.variant == "combat", "atacar acelera la respiración")
	SettingsManager.set_secondary_motion_level("off")
	await _tick(2)
	_ok(_view.body_renderer.last_params["hair_tip"] == Vector2.ZERO, "apagar la preferencia detiene el render secundario")
	SettingsManager.set_secondary_motion_level("full")
	await _done(world)


func _start_idle(id: String = "idle_variation_3") -> void:
	_view.play_idle_variation(id)
	await _tick(3)


func _test_runtime_idle() -> void:
	var world: Node2D = await _setup()
	await _tick(20)
	var c: AliaIdleController = _view.idle_controller
	c.waited = c.next_wait - 0.05
	await _tick(8)
	_ok(c.is_playing() and _view.current_clip() == c.current, "la inactividad arranca sola en el juego")
	await _tap(KEY_Z)
	_ok(not c.is_playing() and c.interrupt_reason == "input" and _view.current_clip().begins_with("idle") and not _view.current_clip().contains("variation"), "cualquier tecla la interrumpe")
	await _start_idle()
	_pad(JOY_BUTTON_DPAD_UP, true)
	_pad(JOY_BUTTON_DPAD_UP, false)
	await _tick(2)
	_ok(not c.is_playing(), "el mando la interrumpe")
	await _start_idle()
	c.elapsed = 1.0
	await _tick(12)
	_ok(_view.motion_vfx.feather_count() > 0 and _view.secondary.wing_open > 0.5, "la variación C abre las alas y suelta plumas")
	await _tap()
	_ok(not c.is_playing() and _view.current_clip() == "light_1" and _view.motion_vfx.feather_count() == 0 and _view.body_renderer.posture == Vector2.ZERO, "atacar la corta de inmediato y limpia efectos")
	await _until_idle()
	await _tick(20)
	await _start_idle("idle_variation_2")
	c.elapsed = 2.2
	await _tick(3)
	_ok(_view.body_sprite.flip_h and _alia_ref.get_facing_sign() > 0.0, "la variación B mira atrás sin cambiar la orientación real")
	_alia_ref.damageable.damaged.emit(1, &"enemy")
	_ok(not c.is_playing() and c.interrupt_reason == "damage", "recibir daño la interrumpe")
	await _tick(2)
	_ok(_view.current_clip() == "hurt" and not _view.body_sprite.flip_h, "tras el daño pasa al estado correspondiente")
	await _tick(120)
	await _start_idle("idle_variation_1")
	_ok(c.is_playing(), "la variación A se reproduce")
	var enemy: EnemyBase = _enemy(world, 1.0)
	enemy.global_position = _alia_ref.global_position + Vector2(60, -1)
	await _tick(10)
	_ok(not c.is_playing() and c.interrupt_reason == "threat", "una amenaza cercana la interrumpe")
	enemy.free()
	await _done(world)


func _test_panel() -> void:
	var lab: AnimationLab = (load(AnimationLab.SCENE_PATH) as PackedScene).instantiate() as AnimationLab
	runner.add_child(lab)
	await _tick(2)
	lab.handle_key(KEY_Y)
	_ok(lab.panel.visible and lab.before_after and lab.compare_presentation.legacy_mode and not lab.presentation.legacy_mode, "Y abre el panel con comparación antes/después")
	var p: AnimationLabPanel = lab.panel
	var m: AliaSecondaryMotion = lab.presentation.secondary
	p.set_value("intensity", 1.2)
	p.set_value("elasticity", 1.5)
	p.set_value("damping", 0.8)
	p.set_value("wind", -1.0)
	p.set_value("breath", 1.5)
	p.set_value("speed", 0.5)
	for g: String in AliaSecondaryMotion.GROUPS:
		p.set_value(g, 0.5)
	_ok(is_equal_approx(m.intensity, 1.2) and is_equal_approx(m.elasticity, 1.5) and is_equal_approx(m.damping, 0.8) and m.wind.x == -1.0 and is_equal_approx(m.breathing.intensity, 1.5) and is_equal_approx(lab.presentation.playback_speed, 0.5), "los deslizadores ajustan el sistema")
	_ok(m.group_gain.values().all(func(v: float) -> bool: return is_equal_approx(v, 0.5)), "ajuste por cabello, torso, alas y vestimenta")
	p.enabled_toggle.button_pressed = false
	_ok(not m.enabled, "el interruptor apaga los efectos")
	p.reset_values()
	_ok(m.enabled and m.intensity == 1.0, "restablecer recupera los valores")
	for i in 3:
		lab.handle_key((KEY_7 + i) as Key)
		_ok(lab.presentation.current_clip() == AliaIdleController.VARIATIONS[i] and lab.compare_presentation.current_clip() == AliaIdleController.VARIATIONS[i], "tecla %d reproduce la inactividad" % (7 + i))
	lab.handle_key(KEY_Y)
	_ok(not lab.panel.visible and not lab.comparing and lab.world.scale == Vector2.ONE, "cerrar el panel restaura la vista")
	lab.set_mode(AnimationLab.Mode.LIVE)
	await _tick(20)
	await _tap(KEY_9)
	await _tick(2)
	_ok(lab.presentation.idle_controller.current == "idle_variation_3", "en vivo la inactividad se lanza sin esperar")
	await _tap(KEY_J)
	_ok(not lab.presentation.idle_controller.is_playing(), "en vivo se puede interrumpir")
	await _free(lab)


func _test_isolation() -> void:
	var path: String = SaveManager.slot_path(0)
	var before: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	var data: SaveGameData = SaveManager.read_save(0)
	data.collected_souls = 4321
	SaveManager.write_save(data)
	var after: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	_ok(before == after and SaveManager.read_save(0).collected_souls == 4321, "el guardado aislado no toca el disco")
	var src: String = FileAccess.get_file_as_string("res://tools/benchmark_v017.gd")
	_ok(src != "" and not src.contains("Input.") and not src.contains("parse_input_event") and ResourceLoader.exists("res://tools/benchmark_v017.tscn"), "la medición no envía entradas")
