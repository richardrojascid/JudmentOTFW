class_name AliaLightSlashVfx
extends AliaHeavySlashVfx

## Estelas provisionales del combo ligero. Comparten rasterizado, paleta y recorte
## de silueta con el ataque pesado. Cada golpe tiene su propia curva de Bézier.
## No interviene en el daño.

## golpe: [inicio, control 1, control 2, fin, lado interior, grosor, cola, filamento]
const CURVES: Dictionary = {
	# Tajo horizontal: arco aplanado que barre hacia delante a la altura del pecho.
	1: [Vector2(2, -24), Vector2(20, -19), Vector2(44, -20), Vector2(51, -32), -1.0, 8.0, 1.0, 0.0],
	# Tajo diagonal ascendente: sale bajo, cruza por delante y termina en la punta de la hoja
	# de attack_diag_high, (30.5, -50.3) en la pose más el avance corporal de (5, 0).
	2: [Vector2(14, -8), Vector2(34, -12), Vector2(46, -32), Vector2(36, -51), -1.0, 8.0, 0.95, 10.5],
	# Golpe final: arco amplio y pesado que cae desde arriba contra el suelo.
	3: [Vector2(-4, -73), Vector2(56, -76), Vector2(56, -16), Vector2(40, -3), 1.0, 12.0, 1.0, 15.0],
}
## golpe: [retroceso en anticipación, avance al golpear, desplazamiento vertical al golpear]
const BODY: Dictionary = {
	1: [2.0, 3.0, 0.0],
	2: [2.0, 5.0, 0.0],
	3: [3.0, 7.0, 2.0],
}
## Punta de la hoja en attack_diag_high, en píxeles de mundo.
const DIAGONAL_TIP: Vector2 = Vector2(30.5, -50.3)
const LIGHT_LEAD: float = 0.3
## Fracción de la recuperación en la que termina el barrido visual.
const FOLLOW: float = 0.25
const LIGHT_FADE: float = 0.65
const SAMPLES: int = 64

static var _bands: Dictionary = {}

var hit: int = 1


static func clip_for(index: int) -> String:
	return "light_%d" % clampi(index, 1, 3)


static func hit_for(clip: String) -> int:
	match clip:
		"light_1":
			return 1
		"light_2":
			return 2
		"light_3":
			return 3
	return 0


static func curve_point(index: int, u: float, side: float = 1.0) -> Vector2:
	var c: Array = CURVES[clampi(index, 1, 3)]
	var a: Vector2 = c[0]
	var p: Vector2 = a.bezier_interpolate(c[1], c[2], c[3], clampf(u, 0.0, 1.0))
	return Vector2(p.x * side, p.y)


static func curve_tangent(index: int, u: float) -> Vector2:
	return (curve_point(index, minf(u + 0.02, 1.0)) - curve_point(index, maxf(u - 0.02, 0.0))).normalized()


static func _band_for(index: int) -> Array:
	if _bands.has(index):
		return _bands[index]
	var c: Array = CURVES[index]
	var inner: float = c[4]
	var gap: float = maxf(float(c[7]), float(c[5]))
	var best: Dictionary = {}
	var steps: int = SAMPLES * 2
	for i in steps + 1:
		var u: float = float(i) / float(steps)
		var p: Vector2 = curve_point(index, u)
		var tan: Vector2 = curve_tangent(index, u)
		var normal: Vector2 = Vector2(-tan.y, tan.x) * inner
		var depth_s: float = -1.0
		while depth_s <= gap + 1.5:
			var w: Vector2 = p + normal * depth_s
			var x: int = floori(w.x) - CANVAS_ORIGIN.x
			var y: int = floori(w.y) - CANVAS_ORIGIN.y
			depth_s += 0.5
			if x < 0 or y < 0 or x >= CANVAS_SIZE.x or y >= CANVAS_SIZE.y:
				continue
			var key: int = (y * CANVAS_SIZE.x + x) * 4
			var q: Vector2 = Vector2(CANVAS_ORIGIN.x + x + 0.5, CANVAS_ORIGIN.y + y + 0.5) - p
			var along: float = absf(q.dot(tan))
			if best.has(key) and float(best[key][0]) <= along:
				continue
			best[key] = [along, u, q.dot(normal)]
	var idx: PackedInt32Array = PackedInt32Array()
	var us: PackedFloat32Array = PackedFloat32Array()
	var ds: PackedFloat32Array = PackedFloat32Array()
	for key: int in best.keys():
		idx.append(key)
		us.append(float(best[key][1]))
		ds.append(float(best[key][2]))
	_bands[index] = [idx, us, ds]
	return _bands[index]


static func warm_up_light(atlas: Texture2D) -> void:
	var poses: PackedStringArray = PackedStringArray()
	for index: int in [1, 2, 3]:
		_band_for(index)
		poses.append_array(AliaAnimationLibrary.poses(clip_for(index)))
	warm_up(atlas, poses)


func set_hit(index: int) -> void:
	hit = clampi(index, 1, 3)
	var c: Array = CURVES[hit]
	var band: Array = _band_for(hit)
	_idx = band[0]
	_us = band[1]
	_ds = band[2]
	_thickness = c[5]
	_tail_length = c[6]
	_gap = c[7] if float(c[7]) > 0.0 else 99.0
	_profile_power = 1.2 if hit == 2 else 0.8
	_drawn_key = Vector3(-1, -1, -1)


func _ready() -> void:
	super._ready()
	set_hit(hit)


func begin_hit(index: int, side: float) -> void:
	var keep: Array[Dictionary] = _sparks.duplicate()
	begin(side)
	_sparks = keep
	set_hit(index)


func _point(u: float) -> Vector2:
	return curve_point(hit, u)


func _tangent(u: float) -> Vector2:
	return curve_tangent(hit, u)


func _outward(u: float) -> Vector2:
	var tan: Vector2 = curve_tangent(hit, u)
	return Vector2(tan.y, -tan.x) * float(CURVES[hit][4])


func sync(next_phase: String, progress: float, side: float) -> void:
	facing = -1.0 if side < 0.0 else 1.0
	phase = next_phase
	var t: float = clampf(progress, 0.0, 1.0)
	_glint = 0.0
	match next_phase:
		"WINDUP":
			head = 0.0
			tail = 0.0
			opacity = 0.0
		"ACTIVE":
			_sweep(t * _active_share())
		"RECOVERY":
			if t < FOLLOW:
				_sweep(lerpf(_active_share(), 1.0, t / FOLLOW))
			else:
				var fade: float = clampf((t - FOLLOW) / (LIGHT_FADE - FOLLOW), 0.0, 1.0)
				head = 1.0
				tail = lerpf(1.0 - _tail_length, 0.9, fade)
				opacity = 1.0 - fade
		_:
			opacity = 0.0
	if opacity > 0.0:
		_rasterize()
	queue_redraw()


## El golpe diagonal llega a la punta de la hoja dentro de la fase activa.
func _active_share() -> float:
	return 1.0 if hit == 2 else 0.8


func _sweep(t: float) -> void:
	var eased: float = 1.0 - pow(1.0 - t, 3.0 if hit == 2 else 1.5)
	head = lerpf(LIGHT_LEAD, 1.0, eased)
	tail = maxf(head - _tail_length, 0.0)
	opacity = 1.0
	_shed_motes()


func _shed_motes() -> void:
	var total: int = 6 if hit == 3 else 3
	var wanted: int = int(head * float(total))
	while _shed < wanted:
		_shed += 1
		if not _particles_allowed():
			continue
		var u: float = float(_shed) / float(total)
		var vel: Vector2 = _outward(u) * (12.0 + float(_shed % 3) * 8.0) + _tangent(u) * 28.0
		_spawn(_motes, _point(u), vel, 0.18 + float(_shed % 2) * 0.06, CYAN if _shed % 2 == 0 else CELESTIAL)


func impact(world_target: Vector2) -> void:
	impact_count += 1
	var local_x: float = to_local(world_target).x * facing / art_scale
	var contact_y: float = -28.0 if hit == 1 else -26.0
	_impact_pos = Vector2(clampf(local_x + 6.0, FRONT_SAFE_X + 10.0, 42.0), contact_y)
	_impact_life = IMPACT_SEC
	if _particles_allowed():
		var base: float = 11.0 if hit == 3 else 6.0
		var count: int = maxi(3, int(round(base * SettingsManager.vfx_scale())))
		var aim: float = 0.0 if hit == 1 else (-0.6 if hit == 2 else 0.3)
		for i in count:
			var spread: float = float(i) / float(maxi(count - 1, 1))
			var angle: float = clampf(aim + lerpf(-0.9, 0.9, spread), -1.4, 1.2)
			var speed: float = (110.0 if hit == 3 else 80.0) + float((i * 37) % 5) * 18.0
			var color: Color = WHITE if i % 4 == 0 else (CYAN if i % 2 == 0 else CELESTIAL)
			_spawn(_sparks, _impact_pos, Vector2.from_angle(angle) * speed, 0.12 + float(i % 3) * 0.04, color)
	if _front != null:
		_front.queue_redraw()


func _draw() -> void:
	super._draw()
	if hit != 3 or not is_trail_visible() or head < 0.85:
		return
	# Onda corta a ras de suelo al cerrar el golpe final.
	var reach: int = int(6.0 + 16.0 * opacity)
	var base: Vector2 = curve_point(3, 1.0)
	for i in range(-reach, reach + 1):
		var k: float = 1.0 - absf(float(i)) / float(reach + 1)
		var p: Vector2 = Vector2(base.x + i, -1.0)
		if not _occluded_at(p):
			draw_rect(Rect2(p.round(), Vector2.ONE), Color(CYAN if k > 0.5 else CELESTIAL, k * opacity))
			if k > 0.35:
				draw_rect(Rect2(p.round() + Vector2(0, -1), Vector2.ONE), Color(CELESTIAL, k * 0.6 * opacity))
		# Esquirlas cortas que saltan del punto de impacto.
		if i % 7 == 0 and absi(i) > 0:
			var lift: float = roundf((1.0 - k) * 14.0 + 3.0 * opacity)
			var shard: Vector2 = Vector2(base.x + i * 1.2, -2.0 - lift)
			if not _occluded_at(shard):
				draw_rect(Rect2(shard.round(), Vector2(1, 2)), Color(CYAN, 0.8 * opacity))


func _draw_front() -> void:
	_front.draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0) * art_scale)
	if _impact_life > 0.0:
		var k: float = _impact_life / IMPACT_SEC
		var strength: float = SettingsManager.flash_scale()
		var big: bool = hit == 3
		_draw_star(_front, _impact_pos, roundf((4.0 if big else 2.0) + 3.0 * k), minf(1.0, 1.3 * k) * strength)
		var dir: Vector2 = Vector2(1, 0) if hit == 1 else (Vector2(0.6, -1).normalized() if hit == 2 else Vector2(0.2, 1).normalized())
		var length: int = int((6.0 if big else 4.0) + 6.0 * k)
		for i in range(-length, length + 1):
			_front_pixel(_impact_pos + dir * float(i), Color(CYAN, 0.85 * k * strength))
	for part: Dictionary in _sparks:
		_draw_part(_front, part, true)


## Clip manual de 5 fotogramas: anticipación, dos de tajo, sostén y reposo.
static func light_timeline(frames: float) -> Array:
	var f: float = clampf(frames, 0.0, 4.999)
	var local: float = f - floorf(f)
	match int(f):
		0:
			return ["WINDUP", lerpf(0.6, 1.0, local)]
		1:
			return ["ACTIVE", lerpf(0.2, 0.5, local)]
		2:
			return ["ACTIVE", lerpf(0.7, 1.0, local)]
		3:
			return ["RECOVERY", lerpf(0.25, 0.5, local)]
	return ["RECOVERY", lerpf(0.7, 1.0, local)]


static func light_pose(at_phase: String, t: float, index: int = 1) -> int:
	match at_phase:
		"WINDUP":
			return 0
		"ACTIVE":
			return 1 if t < (0.5 if index == 1 else 0.3) else 2
		"RECOVERY":
			return 3 if t < (0.75 if index == 3 else 0.6) else 4
	return 4


static func light_offset(index: int, at_phase: String, t: float) -> Vector2:
	var b: Array = BODY[clampi(index, 1, 3)]
	var back: float = b[0]
	var fwd: float = b[1]
	var drop: float = b[2]
	match at_phase:
		"WINDUP":
			if index == 3:
				# El remate toma impulso con un salto corto antes de caer.
				return Vector2(-roundf(lerpf(1.0, back, t)), -roundf(lerpf(2.0, 7.0, t)))
			return Vector2(-roundf(lerpf(1.0, back, t)), 1.0 if index == 2 else 0.0)
		"ACTIVE":
			var e: float = 1.0 - (1.0 - t) * (1.0 - t)
			if index == 3:
				return Vector2(roundf(lerpf(0.0, fwd, e)), roundf(lerpf(-5.0, drop, minf(t * 2.5, 1.0))))
			return Vector2(roundf(lerpf(0.0, fwd, e)), roundf(drop * e))
		"RECOVERY":
			var k: float = 1.0 - smoothstep(0.2, 0.95, t)
			return Vector2(roundf(fwd * k), roundf(drop * k))
	return Vector2.ZERO
