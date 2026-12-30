class_name TurnPhysicsV018Tests
extends ConsolidationV017Tests

## Aceptación de V0.1.8: giro, transferencia de espada, gesto, pecho independiente,
## cabello por segmentos, pisadas y controles.

const RIG_NODES: PackedStringArray = ["BodyVisual", "TorsoVisual", "ChestVisual", "HeadVisual", "HairFrontVisual", "HairBackVisual", "RightArmVisual", "LeftArmVisual", "RightHandWeaponSocket", "LeftHandWeaponSocket", "WingsVisual", "ClothingVisual"]


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	SaveManager.isolate()
	JudgmentSystem.load_from_save()
	SettingsManager.apply_profile("medium")
	_test_keys()
	_test_turn_unit()
	_test_transfer_unit()
	_test_gesture_unit()
	_test_chest_unit()
	_test_chest_regions()
	_test_hair_unit()
	_test_gait_unit()
	_test_cost()
	await _test_runtime_turn()
	await _test_runtime_interruptions()
	await _test_runtime_chest()
	await _test_runtime_gait()
	await _test_runtime_combat()
	await _test_lab_controls()
	# En headless la caché no conserva mipmaps: se libera para las demás pruebas.
	AliaBodyRenderer._textures.clear()
	SaveManager.end_isolation()
	JudgmentSystem.load_from_save()


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "V0.1.8: " + message)


func _bound(action: String, code: Key) -> bool:
	for e: InputEvent in InputMap.action_get_events(action):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == code:
			return true
	return false


func _test_keys() -> void:
	_ok(_bound("attack_light", KEY_J) and _bound("attack_heavy", KEY_K) and _bound("dash", KEY_L) and not _bound("attack_light", KEY_L), "el combo sigue en J, K es el fuerte y L el dash")


func _adv(t: AliaTurnController, frames: int, speed: float = 0.0) -> void:
	for _i in frames:
		t.update(DT, speed)


func _test_turn_unit() -> void:
	for side: float in SIDES:
		var label: String = "derecha" if side > 0.0 else "izquierda"
		var t: AliaTurnController = AliaTurnController.new()
		t.gesture_enabled = false
		t.reset(-side)
		_ok(t.request(side) and t.facing == side and t.is_turning(), "giro a la %s: la dirección cambia en el acto" % label)
		var states: Array[String] = [t.state]
		var views: Array[String] = [t.view()]
		var head_leads: bool = false
		var monotonic: bool = true
		var last: float = t.yaw()
		for _i in 40:
			t.update(DT)
			if not states.has(t.state):
				states.append(t.state)
			if not views.has(t.view()):
				views.append(t.view())
			head_leads = head_leads or (t.yaw("head") - t.yaw("shoulders")) * side > 5.0 and (t.yaw("shoulders") - t.yaw("legs")) * side > 5.0
			monotonic = monotonic and (t.yaw() - last) * side >= -0.001
			last = t.yaw()
		_ok(",".join(states) == "lead,transfer,release,settle,idle", "giro a la %s: fases en orden (%s)" % [label, ",".join(states)])
		_ok(views.has("side") and views.has("three_quarter") and views.has("front"), "giro a la %s: pasa por tres cuartos y frente" % label)
		_ok(head_leads and monotonic, "giro a la %s: la cabeza guía y las piernas cierran" % label)
		var settled: bool = true
		for part: String in AliaTurnController.PARTS.keys():
			settled = settled and is_equal_approx(t.yaw(part), 90.0 * side)
		_ok(settled and t.view() == "side", "giro a la %s: termina en la dirección pedida" % label)
	var slow: AliaTurnController = AliaTurnController.new()
	var fast: AliaTurnController = AliaTurnController.new()
	slow.request(-1.0, 0.0)
	fast.request(-1.0, 148.0)
	_ok(fast.duration < slow.duration and not fast.request(-1.0), "en carrera el giro es más corto y repetir la dirección no lo reinicia")


func _test_transfer_unit() -> void:
	var t: AliaTurnController = AliaTurnController.new()
	t.gesture_enabled = false
	t.set_rest(Vector2(1, -30), Vector2(12, -31), 1.1)
	var swaps: Array[String] = []
	t.transferred.connect(func(a: String, b: String) -> void: swaps.append(a + ">" + b))
	t.request(-1.0)
	var gap: float = 99.0
	var jump: float = 0.0
	var prev: Vector2 = t.weapon_position()
	var single: bool = true
	for _i in 30:
		var before: String = t.weapon_hand
		t.update(DT)
		if before != t.weapon_hand:
			gap = (t.sockets["right"] as Vector2).distance_to(t.sockets["left"])
		single = single and t.weapon_hand in ["right", "left"] and t.weapon_position() == t.sockets[t.weapon_hand]
		jump = maxf(jump, prev.distance_to(t.weapon_position()))
		prev = t.weapon_position()
	_ok(",".join(swaps) == "right>left" and t.free_hand() == "right", "la espada pasa de la mano derecha a la izquierda")
	_ok(gap < 3.0 and single, "el cambio ocurre con ambas manos juntas y una sola espada")
	_ok(jump < 4.0, "la espada se mueve sin saltos durante el giro (%.1f px)" % jump)
	_ok(t.weapon_position().is_equal_approx(Vector2(-1, -30)) and is_equal_approx(wrapf(t.blade_angle, -PI, PI), PI - 1.1), "la espada queda recolocada en el nuevo lado")
	for reason: String in ["attack", "jump", "damage", "dash"]:
		for at: int in [3, 12]:
			var c: AliaTurnController = AliaTurnController.new()
			c.request(-1.0)
			_adv(c, at)
			_ok(c.interrupt(reason) and not c.is_active() and c.weapon_hand == "left" and c.interrupt_reason == reason and c.yaw() == -90.0, "%s interrumpe el giro en el cuadro %d" % [reason, at])
	var r: AliaTurnController = AliaTurnController.new()
	r.request(-1.0, 148.0)
	_adv(r, 6, 148.0)
	var mid: float = r.yaw()
	r.request(1.0, 148.0)
	_ok(r.rapid and r.interrupt_reason == "turn" and is_equal_approx(r.yaw(), mid), "un giro nuevo continúa desde el ángulo en curso")
	for i in 12:
		r.request(-r.facing, 148.0)
		_adv(r, 2 + i % 5, 148.0)
	_adv(r, 40, 148.0)
	_ok(not r.is_active() and r.weapon_hand == AliaTurnController.hand_for(r.facing) and r.yaw() == 90.0 * r.facing, "los giros rápidos encadenados terminan coherentes")


func _test_gesture_unit() -> void:
	var t: AliaTurnController = AliaTurnController.new()
	t.set_rest(Vector2(1, -30), Vector2(12, -31), 1.1)
	t.request(-1.0)
	_adv(t, 22)
	_ok(t.is_gesturing() and t.gesture_hand == "right" and t.weapon_hand == "left", "tras un giro en calma la mano libre va al cabello")
	_adv(t, 20)
	_ok((t.sockets["right"] as Vector2).y < -48.0 and t.hair_push().x > 0.5 and t.weapon_position().is_equal_approx(Vector2(-1, -30)), "la mano aparta los mechones mientras la otra sostiene la espada")
	_adv(t, 30)
	_ok(not t.is_active() and t.hair_push() == Vector2.ZERO, "el gesto termina solo")
	t.request(1.0)
	_adv(t, 25)
	_ok(not t.is_active(), "el gesto respeta un tiempo de espera")
	var run_t: AliaTurnController = AliaTurnController.new()
	run_t.request(-1.0, 148.0)
	_adv(run_t, 20, 148.0)
	_ok(not run_t.is_active(), "en carrera no hay gesto")
	var cut: AliaTurnController = AliaTurnController.new()
	cut.play_gesture()
	_adv(cut, 10)
	_ok(cut.interrupt("attack") and cut.hair_push() == Vector2.ZERO and not cut.is_active(), "el gesto se puede interrumpir")


func _calm() -> AliaSecondaryMotion:
	var m: AliaSecondaryMotion = AliaSecondaryMotion.new()
	m.breathing.intensity = 0.0
	return m


func _peak(m: AliaSecondaryMotion, frames: int, vel: Vector2 = Vector2.ZERO, state: String = "idle") -> float:
	var p: float = 0.0
	for _i in frames:
		m.update(DT, vel, state)
		p = maxf(p, m.chest_offset().length())
	return p


func _test_chest_unit() -> void:
	for event: String in ["start", "brake", "turn", "jump_impulse", "double_jump", "land", "dash", "attack", "attack_heavy", "hurt"]:
		var m: AliaSecondaryMotion = _calm()
		m.notify(event)
		var p: float = _peak(m, 40)
		_ok(p > 0.5 and p <= AliaSecondaryMotion.CHEST_LIMIT + 0.001, "el pecho responde a %s (%.2f px)" % [event, p])
	_ok(_peak(_calm(), 120, Vector2(148, 0), "run") > 0.6, "el pecho responde a la carrera")
	_ok(_peak(_calm(), 120, Vector2(77, 0), "walk") > 0.3, "el pecho responde a la caminata")
	var f: AliaSecondaryMotion = _calm()
	_sim(f, 40, Vector2(0, 250), "fall")
	_ok(f.chest_offset().y < -0.4, "al caer el pecho sube")
	var b: float = _peak(AliaSecondaryMotion.new(), 240)
	_ok(b > 0.15 and b < 0.6, "la respiración mueve el pecho con suavidad (%.2f px)" % b)
	var m2: AliaSecondaryMotion = _calm()
	m2.notify("land")
	_sim(m2, 60)
	_ok(_peak(m2, 60) < 0.02, "la oscilación se extingue en un segundo")
	m2.chest_damping = 0.0
	m2.notify("land", 5.0)
	_sim(m2, 120)
	_ok(_peak(m2, 30) < 0.02, "ni con amortiguación cero queda oscilación permanente")
	var rebound: Array[float] = []
	for d: float in [0.6, 2.5]:
		var c: AliaSecondaryMotion = _calm()
		c.chest_damping = d
		c.notify("jump_impulse")
		var low: float = 0.0
		for _i in 60:
			c.update(DT, Vector2.ZERO, "idle")
			low = minf(low, c.chest_offset().y)
		rebound.append(low)
	_ok(rebound[0] < rebound[1] - 0.05, "la amortiguación propia reduce el rebote")
	var half: AliaSecondaryMotion = _calm()
	half.group_gain["chest"] = 0.5
	half.notify("land")
	_ok(_peak(half, 40) <= AliaSecondaryMotion.CHEST_LIMIT * 0.5 + 0.001, "la intensidad propia limita el recorrido")
	var top: AliaSecondaryMotion = _calm()
	top.intensity = 1.5
	top.group_gain["chest"] = 1.5
	top.notify("land", 5.0)
	_ok(_peak(top, 40, Vector2(0, 500), "land") <= AliaSecondaryMotion.CHEST_HARD_LIMIT + 0.001, "la armadura impone un tope absoluto")
	var custom: AliaSecondaryMotion = _calm()
	custom.spring("chest").configure({"mass": 2.0, "stiffness": 120.0, "inertia": 0.5, "max_offset": 0.8})
	custom.notify("land")
	_ok(_peak(custom, 40) <= 0.801 and custom.spring("torso").stiffness == 260.0, "masa, elasticidad, inercia y límite del pecho son configurables")
	var only: AliaSecondaryMotion = _calm()
	only.group_gain["torso"] = 0.0
	only.notify("land")
	_ok(_peak(only, 10) > 0.5 and only.torso_offset() == Vector2.ZERO, "el pecho se mueve con el torso quieto")
	var none: AliaSecondaryMotion = _calm()
	none.group_gain["chest"] = 0.0
	none.notify("land")
	_sim(none, 6)
	_ok(none.chest_offset() == Vector2.ZERO and none.torso_offset().length() > 0.1, "el torso se mueve con el pecho apagado")


func _test_chest_regions() -> void:
	var poses: Dictionary = AliaBodyRenderer.rig_data().get("poses", {})
	var ok: bool = bool(AliaBodyRenderer.extra_data().get("provisional", false))
	var bad: PackedStringArray = PackedStringArray()
	for pose: String in poses.keys():
		var info: Dictionary = AliaBodyRenderer.extra(pose)
		if info.is_empty():
			bad.append(pose)
			continue
		var r: Vector4 = AliaBodyRenderer.chest_region(pose)
		var c: Vector2 = Vector2(r.x, r.y)
		var head: Array = poses[pose]["head"]
		var hip: Array = poses[pose]["hip"]
		var image: Image = _pose_image(pose)
		var good: bool = image.get_pixelv(Vector2i(c)).a > 0.5 and c.y > float(head[1]) and c.y < float(hip[1])
		good = good and AliaBodyRenderer.chest_weight(pose, c) == 1.0
		good = good and AliaBodyRenderer.chest_weight(pose, Vector2(head[0], head[1])) == 0.0
		good = good and AliaBodyRenderer.chest_weight(pose, Vector2(hip[0], hip[1])) == 0.0
		for p: Array in (info["grip"] as Array).slice(1):
			good = good and AliaBodyRenderer.chest_weight(pose, Vector2(p[0], p[1])) == 0.0
		good = good and (info["free"] as Array).size() == 2
		if not good:
			bad.append(pose)
	_ok(ok and bad.is_empty() and poses.size() == 27, "cada pose tiene región de pecho y anclajes de ambas manos %s" % ",".join(bad))
	var code: String = FileAccess.get_file_as_string(AliaBodyRenderer.SHADER_PATH)
	_ok(code.contains("uniform vec4 chest_region") and code.contains("smoothstep(chest_core, 1.0, cr)"), "el shader usa la misma región que mide la prueba")


func _test_hair_unit() -> void:
	var m: AliaSecondaryMotion = AliaSecondaryMotion.new()
	_sim(m, 90, Vector2(148, 0), "run")
	var before: float = m.offset("hair_tip").x
	m.set_facing(-1.0)
	var v: float = 148.0
	var root_mid: float = 0.0
	var tip_mid: float = 0.0
	for i in 60:
		v = move_toward(v, -148.0, 27.0 if v > 0.0 else 20.0)
		m.update(DT, Vector2(v, 0), "run")
		if i == 12:
			root_mid = m.offset("hair").x
			tip_mid = m.offset("hair_tip").x
	_ok(before < -1.5 and tip_mid < before * 0.5, "en un giro rápido las puntas conservan la inercia anterior")
	_ok(root_mid > tip_mid + 0.8, "la raíz sigue antes que las puntas")
	_ok(m.offset("hair_tip").x > 1.0 and m.hair_hold("hair_tip") == 0.0, "después el cabello se acomoda a la nueva dirección")
	var w: AliaSecondaryMotion = AliaSecondaryMotion.new()
	w.wind = Vector2(1.5, 0)
	_sim(w, 60)
	_ok(w.offset("hair_front").x > 0.3 and w.offset("hair_tip").x > w.offset("hair_front").x, "el viento mueve el flequillo menos que las puntas")
	var g: AliaSecondaryMotion = _calm()
	_sim(g, 200)
	_ok(g.spring("hair_tip").gravity > 0.0 and g.offset("hair_tip").y > 0.0, "la gravedad actúa sobre el cabello")
	var a: AliaSecondaryMotion = _calm()
	_sim(a, 1, Vector2(40, 0))
	_ok(a.spring("hair_mid").velocity.x < 0.0, "la aceleración arrastra el tramo medio")


func _test_gait_unit() -> void:
	var counts: Array[int] = []
	for speed: float in [60.0, 120.0]:
		var g: AliaGait = AliaGait.new()
		for _i in 540:
			g.advance(DT, speed)
		counts.append(g.steps)
		_ok(absf(g.steps - g.distance / (AliaGait.STRIDE * 0.5)) <= 1.0, "a %d px/s hay una pisada cada %.0f px (%d)" % [speed, AliaGait.STRIDE * 0.5, g.steps])
	_ok(absi(counts[1] - counts[0] * 2) <= 1, "doblar la velocidad dobla la cadencia")
	_ok(absf(AliaGait.rate(148.0) - AliaAnimationLibrary.fps("run")) < 0.2, "a velocidad de carrera se mantiene la cadencia del clip")
	var g2: AliaGait = AliaGait.new()
	var synced: bool = true
	for _i in 200:
		var seen: int = g2.steps
		g2.advance(DT, 148.0)
		if g2.steps > seen:
			synced = synced and g2.frame() == AliaGait.CONTACTS[g2.foot]
	_ok(synced and g2.steps > 10, "cada pisada cae en su fotograma de apoyo")


func _test_cost() -> void:
	var m: AliaSecondaryMotion = AliaSecondaryMotion.new()
	var t: AliaTurnController = AliaTurnController.new()
	var g: AliaGait = AliaGait.new()
	var start: int = Time.get_ticks_usec()
	for i in 600:
		if i % 30 == 0:
			t.request(-t.facing, 148.0)
			m.set_facing(t.facing)
		t.update(DT, 148.0)
		g.advance(DT, 148.0)
		m.gait_phase = g.phase()
		m.update(DT, Vector2(148.0 * t.facing, 0), "run")
	var us: float = float(Time.get_ticks_usec() - start) / 600.0
	_ok(us < 1000.0, "física, giro y paso cuestan menos de 1 ms por fotograma (%.0f us)" % us)
	_ok(FileAccess.get_file_as_string("res://tools/benchmark_v017.gd").contains("--turns"), "el modo de medición incluye giros")


func _rest_at(side: float) -> void:
	_alia_ref.scripted_input_enabled = true
	_alia_ref.scripted_axis = 0.0
	_alia_ref.global_position = Vector2(1000, FLOOR_Y - 1.0)
	_alia_ref.velocity = Vector2.ZERO
	_alia_ref.set("_facing", side)
	_alia_ref.energy.current_energy = 100.0
	await _tick(20)
	_view.reset_locomotion()
	await _tick(3)


func _begin_turn() -> void:
	_alia_ref.scripted_axis = -_alia_ref.get_facing_sign()
	await _tick(3)
	_alia_ref.scripted_axis = 0.0


func _test_runtime_turn() -> void:
	var world: Node2D = await _setup()
	var present: bool = _view.get_node_or_null("SecondaryMotionController") != null
	for n: String in RIG_NODES:
		present = present and _view.rig.visual_node(n) != null
	_ok(present and _view.animation_node.turn == _view.turn, "la arquitectura pedida está en el árbol")
	_ok(_view.find_children("*", "CollisionObject2D", true, false).is_empty(), "lo visual no contiene colisiones")
	var t: AliaTurnController = _view.turn
	for side: float in SIDES:
		var label: String = "derecha" if side > 0.0 else "izquierda"
		await _rest_at(-side)
		_alia_ref.scripted_axis = side
		await _tick(2)
		_ok(_alia_ref.get_facing_sign() == side and _alia_ref.velocity.x * side > 0.0 and t.is_turning() and _view.body_sprite.flip_h == (side < 0.0), "giro real a la %s con respuesta inmediata" % label)
		_ok(_view.body_renderer.turn_torso.length() > 0.3, "giro real a la %s: el torso se asienta" % label)
		_alia_ref.scripted_axis = 0.0
		var front: bool = false
		var single: bool = true
		for _i in 24:
			await _tick()
			front = front or t.view() == "front"
			var weapon: Node2D = _view.rig.visual_node("WeaponVisual")
			single = single and weapon.get_parent() == _view.rig.socket(t.weapon_hand)
			single = single and _view.body_renderer.visible and _view.body_renderer.scale == Vector2(side, 1.0)
		_ok(front and single, "giro real a la %s: una sola espada y sprite sin deformar" % label)
		var hand: String = AliaTurnController.hand_for(side)
		_ok(not t.is_turning() and t.weapon_hand == hand and _view.rig.socket(hand).get_node_or_null("WeaponVisual") != null, "giro real a la %s: la espada queda en la mano %s" % [label, hand])
		_ok(t.is_gesturing() and t.gesture_hand == AliaTurnController.other(hand), "giro real a la %s: gesto de la mano libre" % label)
		await _tick(50)
		_ok(not t.is_active() and _view.body_renderer.turn_torso == Vector2.ZERO, "giro real a la %s: vuelve al reposo" % label)
	_ok(not _view.rig.has_turn_art(), "sin arte de giro se conserva la vista lateral")
	var img: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	for v: String in AliaRig.TURN_VIEWS:
		_view.rig.attach_turn_view(v, tex)
	await _rest_at(1.0)
	await _begin_turn()
	await _tick(6)
	var shown: bool = not _view.body_renderer.visible
	await _tick(20)
	_ok(shown and _view.body_renderer.visible, "con arte de giro conectado se muestran sus vistas y se vuelve al lateral")
	_view.rig.clear_turn_views()
	await _done(world)


func _test_runtime_interruptions() -> void:
	var world: Node2D = await _setup()
	var t: AliaTurnController = _view.turn
	for code: Key in [KEY_J, KEY_K]:
		await _rest_at(1.0)
		await _begin_turn()
		var was: bool = t.is_turning()
		await _tap(code)
		_ok(was and not t.is_active() and t.interrupt_reason == "attack" and _alia_ref.combat.is_attacking() and t.weapon_hand == "left", "%s interrumpe el giro" % OS.get_keycode_string(code))
		await _until_idle()
	await _rest_at(1.0)
	await _begin_turn()
	await _tap(KEY_SPACE, 4)
	_ok(not t.is_active() and t.interrupt_reason == "jump" and not _alia_ref.is_on_floor(), "saltar interrumpe el giro")
	await _tick(60)
	await _rest_at(1.0)
	await _begin_turn()
	_alia_ref.damageable.damaged.emit(1, &"enemy")
	_ok(not t.is_active() and t.interrupt_reason == "damage" and t.weapon_hand == "left", "recibir daño interrumpe el giro")
	await _tick(60)
	await _rest_at(1.0)
	await _begin_turn()
	_alia_ref.combat.try_dodge()
	await _tick(2)
	_ok(not t.is_active() and t.interrupt_reason == "dash", "el dash interrumpe el giro")
	await _tick(60)
	await _rest_at(1.0)
	for i in 6:
		_alia_ref.scripted_axis = -1.0 if i % 2 == 0 else 1.0
		await _tick(5)
	_alia_ref.scripted_axis = 0.0
	await _tick(40)
	_ok(t.turns >= 6 and not t.is_active() and t.weapon_hand == AliaTurnController.hand_for(_alia_ref.get_facing_sign()), "giros rápidos reales terminan coherentes")
	await _done(world)


func _test_runtime_chest() -> void:
	var world: Node2D = await _setup()
	await _rest_at(1.0)
	var m: AliaSecondaryMotion = _view.secondary
	var r: AliaBodyRenderer = _view.body_renderer
	m.group_gain["torso"] = 0.0
	m.breathing.intensity = 0.0
	_view.wind_override = true
	m.wind = Vector2.ZERO
	await _tick(30)
	var region: Vector4 = AliaBodyRenderer.chest_region("idle_0")
	var center: Vector2 = Vector2(region.x, region.y)
	var others: Array[Vector2] = [Vector2(132, 135), Vector2(130, 118), Vector2(116, 92), Vector2(118, 160), Vector2(124, 50)]
	var base: Vector2 = _view.rig.visual_node("ChestVisual").position
	var torso_base: Vector2 = _view.rig.visual_node("TorsoVisual").position
	m.notify("land")
	var inside: float = 0.0
	var outside: float = 0.0
	var node_moved: float = 0.0
	var still: bool = true
	for _i in 20:
		await _tick()
		inside = maxf(inside, r.displacement_at(center).length() * VisualRecoveryCatalog.alia_scale())
		for p: Vector2 in others:
			outside = maxf(outside, r.displacement_at(p).length())
		node_moved = maxf(node_moved, _view.rig.visual_node("ChestVisual").position.distance_to(base))
		still = still and _view.rig.visual_node("TorsoVisual").position == torso_base and _view.body_sprite.position == Vector2.ZERO and r.scale == Vector2.ONE
	_ok(inside > 0.8 and outside == 0.0, "la región del pecho se mueve %.2f px y el resto del torso %.2f" % [inside, outside])
	_ok(node_moved > 0.8 and still, "ChestVisual se mueve sin arrastrar TorsoVisual ni el cuerpo")
	m.group_gain["torso"] = 1.0
	m.breathing.intensity = 1.0
	await _tap(KEY_SPACE, 14)
	var air: float = 0.0
	var land: float = 0.0
	for _i in 80:
		await _tick()
		var y: float = (r.last_params["chest"] as Vector2).length() * VisualRecoveryCatalog.alia_scale()
		if _view.current_clip() in ["land", "land_recover"]:
			land = maxf(land, y)
		elif not _alia_ref.is_on_floor():
			air = maxf(air, y)
	_ok(air > 0.4 and land > 0.5, "salto y aterrizaje reales mueven el pecho (%.2f, %.2f)" % [air, land])
	SettingsManager.set_secondary_motion_level("off")
	await _tick(2)
	_ok(r.last_params["chest"] == Vector2.ZERO, "apagar la física secundaria detiene el pecho")
	SettingsManager.set_secondary_motion_level("full")
	await _done(world)


func _test_runtime_gait() -> void:
	var world: Node2D = await _setup()
	var rates: Array[float] = []
	for axis: float in [0.7, 1.0]:
		await _rest_at(1.0)
		_alia_ref.scripted_axis = axis
		await _tick(25)
		var clip: String = _view.current_clip()
		var f0: float = _view.gait.frames
		var x0: float = _alia_ref.global_position.x
		var s0: int = _view.gait.steps
		var aligned: bool = true
		var peak: float = 0.0
		for _i in 120:
			await _tick()
			aligned = aligned and _view.current_pose() == AliaAnimationLibrary.pose_at("run", _view.gait.frame())
			peak = maxf(peak, _view.secondary.chest_offset().length())
		var dist: float = _alia_ref.global_position.x - x0
		var frames: float = _view.gait.frames - f0
		rates.append(frames)
		var expected: float = dist / AliaGait.STRIDE * 4.0
		_ok(clip == ("walk" if axis < 1.0 else "run") and absf(frames - expected) < 1.0, "%s: el ciclo avanza con la distancia real (%.1f de %.1f)" % [clip, frames, expected])
		_ok(aligned and absi((_view.gait.steps - s0) - int(frames / 2.0)) <= 1 and peak > 0.3, "%s: pisadas, pose y pecho sincronizados" % clip)
	_ok(rates[1] > rates[0] * 1.5, "correr tiene más cadencia que caminar")
	_alia_ref.scripted_axis = 0.0
	await _done(world)


func _test_runtime_combat() -> void:
	var world: Node2D = await _setup()
	await _rest_at(1.0)
	_alia_ref.scripted_input_enabled = false
	_starts.clear()
	await _chain(3)
	_ok(await _watch(&"light", 1.0) and _seq() == "J1,J2,J3", "el combo de J sigue completo (%s)" % _seq())
	await _tick(20)
	await _tap(KEY_K)
	var peak: float = 0.0
	for _i in 30:
		await _tick()
		peak = maxf(peak, (_view.body_renderer.last_params["chest"] as Vector2).length())
	_ok(_seq().ends_with("heavy") and peak > 1.0, "K funciona y el pecho responde en combate")
	await _until_idle()
	await _tick(20)
	await _tap(KEY_K)
	_ok(await _watch(&"heavy", 1.0), "K conserva fases, hitbox y estela")
	await _done(world)


func _test_lab_controls() -> void:
	var lab: AnimationLab = (load(AnimationLab.SCENE_PATH) as PackedScene).instantiate() as AnimationLab
	runner.add_child(lab)
	await _tick(2)
	lab.handle_key(KEY_Y)
	var m: AliaSecondaryMotion = lab.presentation.secondary
	lab.panel.set_value("chest", 0.6)
	lab.panel.set_value("chest_damping", 1.8)
	_ok(is_equal_approx(m.group_gain["chest"], 0.6) and is_equal_approx(m.chest_damping, 1.8) and m.damping == 1.0 and m.group_gain["torso"] == 1.0, "controles propios de intensidad y amortiguación del pecho")
	lab.panel.reset_values()
	_ok(m.group_gain["chest"] == 1.0 and m.chest_damping == 1.0, "restablecer recupera los valores del pecho")
	lab.handle_key(KEY_T)
	await _tick(3)
	_ok(lab.presentation.turn.is_turning(), "T reproduce el giro en el laboratorio")
	lab.handle_key(KEY_F2)
	await _tick(2)
	_ok(lab.overlay.show_hands and lab.overlay.hands.size() == 2 and lab.detail_label.text.contains("pecho"), "F2 muestra los anclajes de las manos")
	await _tick(80)
	lab.handle_key(KEY_F5)
	_ok(lab.presentation.turn.is_gesturing(), "F5 lanza el gesto")
	await _free(lab)
