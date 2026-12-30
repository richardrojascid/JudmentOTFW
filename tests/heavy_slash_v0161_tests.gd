class_name HeavySlashV0161Tests
extends RefCounted

## Regresión de V0.1.6.1: estela curva del ataque pesado, hitboxes ocultas y mecánicas intactas.

const SIDES: Array[float] = [1.0, -1.0]
const FLOOR_Y: float = 320.0

var runner: Node
var check: Callable


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	var previous_state: String = JudgmentSystem.state
	JudgmentSystem.state = JudgmentSystem.STATE_NEUTRAL
	_test_arc()
	_test_raster()
	_test_config()
	for side: float in SIDES:
		await _test_swing(side)
		await _test_hit(side)
	await _test_interrupt_and_debug()
	JudgmentSystem.state = previous_state


func _ok(condition: bool, message: String) -> void:
	check.call(condition, "K: " + message)


func _frames(count: int) -> void:
	for _i in count:
		await runner.get_tree().physics_frame
		await runner.get_tree().process_frame


func _world() -> Node2D:
	var world: Node2D = Node2D.new()
	runner.add_child(world)
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = 1
	body.position = Vector2(1000, FLOOR_Y + 20)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	rect.size = Vector2(2000, 40)
	shape.shape = rect
	body.add_child(shape)
	world.add_child(body)
	world.add_child(EnemyProjectilePool.new())
	return world


func _alia(world: Node2D, side: float) -> AliaMarker:
	var alia: AliaMarker = (load("res://scenes/player/alia_marker.tscn") as PackedScene).instantiate() as AliaMarker
	alia.position = Vector2(1000, FLOOR_Y)
	world.add_child(alia)
	alia.set("_facing", side)
	alia.energy.current_energy = 100.0
	return alia


func _free(world: Node) -> void:
	world.queue_free()
	await _frames(2)


func _test_arc() -> void:
	var low: Vector2 = AliaHeavySlashVfx.arc_point(0.0)
	var mid: Vector2 = AliaHeavySlashVfx.arc_point(0.5)
	var high: Vector2 = AliaHeavySlashVfx.arc_point(1.0)
	_ok(high.y < low.y - 50.0, "la estela sube de abajo hacia arriba")
	var rising: bool = true
	for i in 10:
		if AliaHeavySlashVfx.arc_point((i + 1) / 10.0).y >= AliaHeavySlashVfx.arc_point(i / 10.0).y:
			rising = false
	_ok(rising, "el recorrido asciende en todo el tramo")
	var chord: Vector2 = Geometry2D.get_closest_point_to_segment(mid, low, high)
	_ok(mid.distance_to(chord) > 12.0 and mid.x > chord.x, "la trayectoria es curva hacia delante")
	var left: Vector2 = AliaHeavySlashVfx.arc_point(0.5, -1.0)
	_ok(is_equal_approx(left.x, -mid.x) and is_equal_approx(left.y, mid.y), "el arco se refleja a la izquierda")
	_ok(AliaHeavySlashVfx.body_offset("WINDUP", 1.0).x < 0.0 and AliaHeavySlashVfx.body_offset("ACTIVE", 1.0).y < 0.0
		and AliaHeavySlashVfx.body_offset("RECOVERY", 1.0) == Vector2.ZERO, "anticipación, impulso y asentamiento corporal")
	_ok(AliaAnimationLibrary.source("heavy") == AliaAnimationLibrary.Source.PROCEDURAL, "el clip pesado sigue marcado como provisional")


func _stats(image: Image) -> Dictionary:
	var count: int = 0
	var white: int = 0
	var solid: int = 0
	var total: float = 0.0
	var levels: Dictionary = {}
	var bluish: bool = true
	for y in image.get_height():
		for x in image.get_width():
			var c: Color = image.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			count += 1
			total += c.a
			levels[c.a8] = true
			if c.r > 0.85:
				white += 1
			if c.a > 0.9:
				solid += 1
			if c.b < c.r:
				bluish = false
	return {"count": count, "white": white, "solid": solid, "total": total, "levels": levels.size(), "bluish": bluish}


func _test_raster() -> void:
	var fx: AliaHeavySlashVfx = AliaHeavySlashVfx.new()
	runner.add_child(fx)
	_ok(fx.z_index < 2, "sin máscara la estela va detrás del cuerpo")
	fx.begin(1.0)
	fx.sync("WINDUP", 0.5, 1.0)
	_ok(not fx.is_trail_visible(), "no hay estela durante la anticipación")
	fx.sync("ACTIVE", 0.1, 1.0)
	var early: float = fx.head
	fx.sync("ACTIVE", 0.6, 1.0)
	_ok(fx.is_trail_visible() and fx.head > early, "la estela avanza con la fase activa")
	var st: Dictionary = _stats(fx.trail_image())
	var count: int = int(st["count"])
	_ok(count > 60 and count < 600, "la estela es una media luna fina (%d px)" % count)
	_ok(float(st["white"]) / float(maxi(count, 1)) < 0.3, "el blanco se usa con moderación")
	_ok(float(st["solid"]) / float(maxi(count, 1)) < 0.2, "la estela no es un bloque opaco")
	_ok(int(st["levels"]) >= 5 and bool(st["bluish"]), "transparencia gradual en tonos azules y cian")
	fx.sync("RECOVERY", 0.3, 1.0)
	var faded: Dictionary = _stats(fx.trail_image())
	_ok(fx.is_trail_visible() and float(faded["total"]) < float(st["total"]), "la estela se desvanece en la recuperación")
	fx.sync("RECOVERY", 0.8, 1.0)
	_ok(not fx.is_trail_visible(), "la estela desaparece antes de terminar la recuperación")
	var atlas: Texture2D = VisualRecoveryCatalog.alia_atlas()
	var overlap: int = 0
	for pose: String in ["attack_rise_low", "attack_2_clean", "attack_rise_top"]:
		fx.set_occluder(pose, atlas, Vector2.ZERO, 1.0)
		fx.sync("ACTIVE", 0.7, 1.0)
		var mask: PackedByteArray = AliaHeavySlashVfx.silhouette(pose, atlas)
		var image: Image = fx.trail_image()
		for i in mask.size():
			if mask[i] == 1 and image.get_pixel(i % image.get_width(), floori(float(i) / image.get_width())).a > 0.0:
				overlap += 1
	_ok(fx.is_masked() and overlap == 0, "ningún píxel de la estela cubre la silueta de ALIA")
	fx.free()


func _test_config() -> void:
	var cfg: CombatConfig = load("res://data/player/alia_combat_default.tres") as CombatConfig
	_ok(cfg.heavy_damage == 18 and is_equal_approx(cfg.cost_heavy, 8.0), "conserva daño 18 y coste 8")
	_ok(is_equal_approx(cfg.heavy_windup, 0.18) and is_equal_approx(cfg.heavy_active_end, 0.24) and is_equal_approx(cfg.recovery_heavy, 0.28), "conserva los tiempos de fase")
	_ok(is_equal_approx(cfg.knockback_heavy, 200.0) and is_equal_approx(cfg.stun_heavy_sec, 0.28) and is_equal_approx(cfg.heavy_reach, 16.0), "conserva empuje, aturdimiento y alcance")
	_ok(cfg.hitstop_heavy_sec > 0.0 and cfg.hitstop_heavy_sec <= 0.12, "hitstop breve y configurable")


func _test_swing(side: float) -> void:
	var label: String = "derecha" if side > 0.0 else "izquierda"
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, side)
	var view: AliaPresentation = alia.get_node("AliaPresentation") as AliaPresentation
	await _frames(5)
	alia.energy.current_energy = 100.0
	_ok(alia.combat.try_heavy_attack() and is_equal_approx(alia.energy.current_energy, 92.0), "%s: gasta 8 de energía" % label)
	var line_clean: bool = true
	var debug_clean: bool = true
	var windup_clean: bool = true
	var seen: bool = false
	var side_ok: bool = true
	var faded: bool = false
	var poses: PackedStringArray = PackedStringArray()
	var max_reach: float = 0.0
	for _i in 120:
		await _frames(1)
		if not alia.combat.is_attacking():
			break
		var fx: AliaHeavySlashVfx = view.heavy_slash
		if view.weapon_trail.get_point_count() > 0:
			line_clean = false
		if view.hitbox_debug.visible or not view.hitbox_debug.visible_boxes().is_empty():
			debug_clean = false
		if fx.phase == "WINDUP" and fx.is_trail_visible():
			windup_clean = false
		if fx.is_trail_visible():
			seen = true
			side_ok = side_ok and fx.facing == side
			if fx.phase == "RECOVERY" and fx.opacity < 1.0:
				faded = true
		if not poses.has(view.current_pose()):
			poses.append(view.current_pose())
		if alia.combat.heavy_hitbox.active:
			max_reach = maxf(max_reach, alia.combat.heavy_hitbox.position.x * side)
	_ok(line_clean, "%s: WeaponTrail ya no dibuja el rectángulo" % label)
	_ok(debug_clean, "%s: hitboxes invisibles en juego normal" % label)
	_ok(windup_clean and seen and side_ok and faded, "%s: estela sincronizada y orientada" % label)
	_ok(poses.find("land") >= 0 and poses.find("attack_2_clean") > poses.find("land") and poses.find("attack_rise_top") > poses.find("attack_2_clean"), "%s: poses en orden ascendente" % label)
	_ok(max_reach > 22.0 and max_reach <= 24.01, "%s: la hitbox conserva su alcance" % label)
	_ok(view.heavy_slash.impact_count == 0 and not view.heavy_slash.is_impact_visible(), "%s: sin destello de impacto al aire" % label)
	await _frames(2)
	_ok(not view.heavy_slash.is_trail_visible() and view.heavy_slash.particle_count() == 0, "%s: no quedan restos al terminar" % label)
	await _free(world)


func _test_hit(side: float) -> void:
	var label: String = "derecha" if side > 0.0 else "izquierda"
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, side)
	var view: AliaPresentation = alia.get_node("AliaPresentation") as AliaPresentation
	alia.combat.combat_config = alia.combat.combat_config.duplicate() as CombatConfig
	alia.combat.combat_config.hitstop_heavy_sec = 0.09
	var enemy: EnemyBase = EnemyFactory.spawn("condemned_soldier", world, Vector2(1000 + side * 28.0, FLOOR_Y - 1.0))
	enemy.stats.block_chance = 0.0
	enemy.stats.chase_speed = 0.0
	enemy.stats.move_speed = 0.0
	enemy.combat.cooldown = 99.0
	enemy.health.max_health = 200
	enemy.health.current_health = 200
	await _frames(5)
	alia.combat.try_heavy_attack()
	_ok(is_equal_approx(alia.combat.heavy_hitbox.hitstop_sec, 0.09), "%s: respeta el hitstop configurado" % label)
	var flash: bool = false
	var stopped: bool = false
	for _i in 120:
		await _frames(1)
		flash = flash or view.heavy_slash.is_impact_visible()
		stopped = stopped or CombatFeedback.is_hitstop_active()
		if not alia.combat.is_attacking():
			break
	_ok(enemy.health.current_health == 182, "%s: aplica 18 de daño una sola vez" % label)
	_ok(view.heavy_slash.impact_count == 1 and flash and stopped, "%s: destello y hitstop al conectar" % label)
	await _free(world)


func _test_interrupt_and_debug() -> void:
	var world: Node2D = _world()
	var alia: AliaMarker = _alia(world, 1.0)
	var view: AliaPresentation = alia.get_node("AliaPresentation") as AliaPresentation
	await _frames(5)
	_ok(not HitboxDebugView.enabled_globally and not view.hitbox_debug.enabled, "la depuración de hitboxes empieza apagada")
	HitboxDebugView.set_global(true, runner.get_tree())
	alia.combat.try_heavy_attack()
	var shown: bool = false
	for _i in 40:
		await _frames(1)
		if alia.combat.get_phase_name() == "ACTIVE" and view.heavy_slash.is_trail_visible():
			shown = view.hitbox_debug.visible and view.hitbox_debug.visible_boxes().size() == 1
			break
	_ok(shown, "la hitbox activa se ve solo con la depuración encendida")
	HitboxDebugView.set_global(false, runner.get_tree())
	_ok(not view.hitbox_debug.visible and view.hitbox_debug.visible_boxes().is_empty(), "apagar la depuración oculta la hitbox")
	alia.combat.reset_combat()
	await _frames(2)
	_ok(not view.heavy_slash.is_trail_visible(), "interrumpir el ataque limpia la estela")
	view.play_manual("heavy", -1.0)
	view.step_frame(2)
	_ok(view.heavy_slash.is_trail_visible() and view.heavy_slash.facing < 0.0 and view.current_pose() == "attack_2_clean", "AnimationLab previsualiza la estela")
	view.play_manual("idle")
	_ok(not view.heavy_slash.is_trail_visible(), "cambiar de clip limpia la estela")
	await _free(world)
