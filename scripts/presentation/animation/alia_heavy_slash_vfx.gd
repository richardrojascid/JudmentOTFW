class_name AliaHeavySlashVfx
extends Node2D

## Estela provisional del ataque pesado de ALIA. Se rasteriza píxel a píxel sobre una
## elipse que sigue la punta de la espada de abajo hacia arriba. Se dibuja sobre los
## enemigos recortando la silueta de la pose actual; sin máscara, va detrás del cuerpo.
## No interviene en el daño.

## Geometría en píxeles de mundo mirando a la derecha, con el origen en los pies.
## Pasa por las puntas de espada de attack_rise_low, attack_2_clean y attack_rise_top.
const CENTER: Vector2 = Vector2(10.0, -36.0)
const RADII: Vector2 = Vector2(26.0, 31.0)
const START_DEG: float = 90.0
const END_DEG: float = -62.5
const MAX_THICKNESS: float = 9.0
const TAIL_LENGTH: float = 0.78
## Avance inicial: la hitbox puede golpear en el primer cuadro activo.
const LEAD: float = 0.2
## Avance de la estela en la punta de attack_rise_low y de attack_2_clean.
const LOW_U: float = 0.22
const MID_U: float = 0.5
## La estela se apaga durante el sostén, mientras sigue unida a la hoja.
const FADE_PORTION: float = 0.45
const FILAMENT_GAP: float = 12.0

const CANVAS_ORIGIN: Vector2i = Vector2i(-12, -76)
const CANVAS_SIZE: Vector2i = Vector2i(64, 80)

const WHITE: Color = Color(0.93, 0.98, 1.0)
const CYAN: Color = Color(0.42, 0.86, 1.0)
const CELESTIAL: Color = Color(0.27, 0.58, 0.98)
const DEEP: Color = Color(0.16, 0.33, 0.78)

const IMPACT_SEC: float = 0.14
const MAX_SPARKS: int = 24
## Distancia mínima del destello respecto al torso de ALIA.
const FRONT_SAFE_X: float = 22.0
const Z_BEHIND: int = 1
const Z_MASKED: int = 10
## Punta baja de la espada en la pose de anticipación.
const GLINT_POINT: Vector2 = Vector2(-27.0, -2.0)

static var _masks: Dictionary = {}
static var _atlas_image: Image

static var _band_index: PackedInt32Array = PackedInt32Array()
static var _band_u: PackedFloat32Array = PackedFloat32Array()
static var _band_depth: PackedFloat32Array = PackedFloat32Array()

var facing: float = 1.0
var art_scale: float = 1.0
var head: float = 0.0
var tail: float = 0.0
var opacity: float = 0.0
var phase: String = ""
var impact_count: int = 0

var _image: Image
var _texture: ImageTexture
var _bytes: PackedByteArray = PackedByteArray()
var _drawn_key: Vector3 = Vector3(-1, -1, -1)
var _glint: float = 0.0
var _shed: int = 0
var _motes: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _impact_pos: Vector2 = Vector2.ZERO
var _impact_life: float = 0.0
var _front: Node2D
var _idx: PackedInt32Array = PackedInt32Array()
var _us: PackedFloat32Array = PackedFloat32Array()
var _ds: PackedFloat32Array = PackedFloat32Array()
var _thickness: float = MAX_THICKNESS
var _tail_length: float = TAIL_LENGTH
var _gap: float = FILAMENT_GAP
var _profile_power: float = 1.1
var _mask: PackedByteArray = PackedByteArray()
var _mask_key: String = ""
var _mask_shift: Vector2i = Vector2i.ZERO
var _drawn_mask: String = ""
var _drawn_shift: Vector2i = Vector2i.ZERO


func _ready() -> void:
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_band()
	_idx = _band_index
	_us = _band_u
	_ds = _band_depth
	_bytes.resize(CANVAS_SIZE.x * CANVAS_SIZE.y * 4)
	_bytes.fill(0)
	_image = Image.create_from_data(CANVAS_SIZE.x, CANVAS_SIZE.y, false, Image.FORMAT_RGBA8, _bytes)
	_texture = ImageTexture.create_from_image(_image)
	_front = Node2D.new()
	_front.name = "ImpactLayer"
	_front.z_index = 0
	add_child(_front)
	_front.draw.connect(_draw_front)


## Punto del filo exterior para un avance de 0 (abajo) a 1 (arriba).
static func arc_point(u: float, side: float = 1.0) -> Vector2:
	var angle: float = deg_to_rad(lerpf(START_DEG, END_DEG, clampf(u, 0.0, 1.0)))
	var p: Vector2 = CENTER + Vector2(cos(angle) * RADII.x, sin(angle) * RADII.y)
	return Vector2(p.x * side, p.y)


static func _arc_tangent(u: float) -> Vector2:
	var angle: float = deg_to_rad(lerpf(START_DEG, END_DEG, clampf(u, 0.0, 1.0)))
	return Vector2(sin(angle) * RADII.x, -cos(angle) * RADII.y).normalized()


static func _build_band() -> void:
	if not _band_index.is_empty():
		return
	var mean_radius: float = (RADII.x + RADII.y) * 0.5
	for y in CANVAS_SIZE.y:
		for x in CANVAS_SIZE.x:
			var p: Vector2 = Vector2(CANVAS_ORIGIN.x + x + 0.5, CANVAS_ORIGIN.y + y + 0.5) - CENTER
			var n: Vector2 = p / RADII
			var depth: float = (1.0 - n.length()) * mean_radius
			if depth < -1.2 or depth > FILAMENT_GAP + 1.5:
				continue
			var deg: float = rad_to_deg(atan2(n.y, n.x))
			var u: float = (START_DEG - deg) / (START_DEG - END_DEG)
			if u < 0.0 or u > 1.0:
				continue
			_band_index.append((y * CANVAS_SIZE.x + x) * 4)
			_band_u.append(u)
			_band_depth.append(depth)


## Silueta de una pose en el lienzo de la estela, dilatada un píxel.
static func silhouette(pose_name: String, atlas: Texture2D) -> PackedByteArray:
	if _masks.has(pose_name):
		var cached: PackedByteArray = _masks[pose_name]
		return cached
	var mask: PackedByteArray = PackedByteArray()
	var pose: Dictionary = AliaAnimationLibrary.pose_data(pose_name)
	var region: Array = pose.get("region", [])
	var pivot: Array = pose.get("pivot", [])
	if atlas == null or region.size() < 4 or pivot.size() < 2:
		return mask
	if _atlas_image == null:
		_atlas_image = atlas.get_image()
		if _atlas_image == null:
			return mask
		if _atlas_image.is_compressed():
			_atlas_image.decompress()
	var source: Image = _atlas_image
	var shift: Vector2i = Vector2i.ZERO
	var clean: Texture2D = AliaAnimationLibrary.clean_texture(pose_name)
	if clean != null:
		source = clean.get_image()
		if source.is_compressed():
			source.decompress()
		shift = Vector2i(int(region[0]), int(region[1]))
	var scale_value: float = VisualRecoveryCatalog.alia_scale()
	var w: int = CANVAS_SIZE.x
	var h: int = CANVAS_SIZE.y
	var raw: PackedByteArray = PackedByteArray()
	raw.resize(w * h)
	raw.fill(0)
	var left: int = int(region[0])
	var top: int = int(region[1])
	var rw: int = int(region[2])
	var rh: int = int(region[3])
	var small: Image = source.get_region(Rect2i(left - shift.x, top - shift.y, rw, rh))
	small.convert(Image.FORMAT_RGBA8)
	var sw: int = maxi(1, roundi(float(rw) * scale_value))
	var sh: int = maxi(1, roundi(float(rh) * scale_value))
	small.resize(sw, sh, Image.INTERPOLATE_BILINEAR)
	var data: PackedByteArray = small.get_data()
	var ox: int = roundi((float(left) - float(pivot[0])) * scale_value) - CANVAS_ORIGIN.x
	var oy: int = roundi((float(top) - float(pivot[1])) * scale_value) - CANVAS_ORIGIN.y
	for y in range(maxi(0, -oy), mini(sh, h - oy)):
		for x in range(maxi(0, -ox), mini(sw, w - ox)):
			if data[(y * sw + x) * 4 + 3] > 50:
				raw[(y + oy) * w + x + ox] = 1
	mask = raw.duplicate()
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i: int = y * w + x
			if raw[i - 1] == 1 or raw[i + 1] == 1 or raw[i - w] == 1 or raw[i + w] == 1:
				mask[i] = 1
	_masks[pose_name] = mask
	return mask


## Prepara las máscaras del clip para evitar tirones en el primer ataque.
static func warm_up(atlas: Texture2D, poses: PackedStringArray) -> void:
	for pose_name: String in poses:
		silhouette(pose_name, atlas)
	_atlas_image = null


func set_occluder(pose_name: String, atlas: Texture2D, offset: Vector2, side: float) -> void:
	if pose_name != _mask_key:
		_mask_key = pose_name
		_mask = silhouette(pose_name, atlas) if atlas != null else PackedByteArray()
	_mask_shift = Vector2i(roundi(offset.x * side), roundi(offset.y))
	z_index = Z_MASKED if not _mask.is_empty() else Z_BEHIND


func is_masked() -> bool:
	return not _mask.is_empty()


func _occluded(x: int, y: int) -> bool:
	if _mask.is_empty():
		return false
	var mx: int = x - _mask_shift.x
	var my: int = y - _mask_shift.y
	if mx < 0 or my < 0 or mx >= CANVAS_SIZE.x or my >= CANVAS_SIZE.y:
		return false
	return _mask[my * CANVAS_SIZE.x + mx] == 1


func _occluded_at(p: Vector2) -> bool:
	var c: Vector2i = Vector2i(p.round()) - CANVAS_ORIGIN
	return _occluded(c.x, c.y)


func begin(side: float) -> void:
	clear()
	facing = -1.0 if side < 0.0 else 1.0


func clear() -> void:
	phase = ""
	head = 0.0
	tail = 0.0
	opacity = 0.0
	_glint = 0.0
	_shed = 0
	_motes.clear()
	_sparks.clear()
	_impact_life = 0.0
	queue_redraw()
	if _front != null:
		_front.queue_redraw()


## `progress` es el avance de 0 a 1 dentro de la fase indicada.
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
			_glint = clampf((t - 0.55) / 0.45, 0.0, 1.0)
		"ACTIVE":
			head = sweep_at(t)
			tail = maxf(head - TAIL_LENGTH, 0.0)
			opacity = 1.0
			_shed_motes()
		"RECOVERY":
			var fade: float = clampf(t / FADE_PORTION, 0.0, 1.0)
			head = 1.0
			tail = lerpf(1.0 - TAIL_LENGTH, 0.92, fade)
			opacity = 1.0 - fade
		_:
			opacity = 0.0
	if opacity > 0.0:
		_rasterize()
	queue_redraw()


## Avance del filo en la fase activa. Se demora en la punta de cada pose y salta entre ellas.
static func sweep_at(t: float) -> float:
	if t < 0.3:
		return lerpf(LEAD, LOW_U + 0.07, t / 0.3)
	if t < 0.6:
		return lerpf(MID_U - 0.06, MID_U + 0.08, (t - 0.3) / 0.3)
	return lerpf(0.9, 1.0, clampf((t - 0.6) / 0.25, 0.0, 1.0))


func is_trail_visible() -> bool:
	return opacity > 0.0 and head > tail


func is_impact_visible() -> bool:
	return _impact_life > 0.0


func particle_count() -> int:
	return _motes.size() + _sparks.size()


func trail_image() -> Image:
	return _image


## Destello y chispas solo cuando la hitbox conecta.
func impact(world_target: Vector2) -> void:
	impact_count += 1
	var local_x: float = to_local(world_target).x * facing / art_scale
	var contact: Vector2 = arc_point(maxf(head, 0.3))
	_impact_pos = Vector2(clampf(local_x + 4.0, FRONT_SAFE_X + 10.0, RADII.x + CENTER.x + 6.0), minf(contact.y, -26.0))
	_impact_life = IMPACT_SEC
	if _particles_allowed():
		var count: int = maxi(3, int(round(10.0 * SettingsManager.vfx_scale())))
		for i in count:
			var spread: float = float(i) / float(maxi(count - 1, 1))
			var angle: float = lerpf(-1.45, 0.45, spread)
			var speed: float = 90.0 + float((i * 37) % 5) * 22.0
			var life: float = 0.14 + float(i % 3) * 0.05
			var color: Color = WHITE if i % 4 == 0 else (CYAN if i % 2 == 0 else CELESTIAL)
			_spawn(_sparks, _impact_pos, Vector2.from_angle(angle) * speed, life, color)
	if _front != null:
		_front.queue_redraw()


func _particles_allowed() -> bool:
	return SettingsManager.is_particles_enabled()


func _shed_motes() -> void:
	var wanted: int = int(head * 6.0)
	while _shed < wanted:
		_shed += 1
		if not _particles_allowed():
			continue
		var u: float = float(_shed) / 6.0
		var origin: Vector2 = _point(u)
		var outward: Vector2 = _outward(u)
		var vel: Vector2 = outward * (14.0 + float(_shed % 3) * 8.0) + _tangent(u) * 30.0
		_spawn(_motes, origin, vel, 0.22 + float(_shed % 2) * 0.08, CYAN if _shed % 2 == 0 else CELESTIAL)


func _point(u: float) -> Vector2:
	return arc_point(u)


func _tangent(u: float) -> Vector2:
	return _arc_tangent(u)


func _outward(u: float) -> Vector2:
	return (arc_point(u) - CENTER).normalized()


func _spawn(list: Array[Dictionary], pos: Vector2, vel: Vector2, life: float, color: Color) -> void:
	if list.size() >= MAX_SPARKS:
		list.pop_front()
	list.append({"p": pos, "v": vel, "life": life, "max": life, "c": color})


func advance(delta: float) -> void:
	if _motes.is_empty() and _sparks.is_empty() and _impact_life <= 0.0:
		return
	_impact_life = maxf(_impact_life - delta, 0.0)
	_step(_motes, delta)
	_step(_sparks, delta)
	queue_redraw()
	_front.queue_redraw()


func _step(list: Array[Dictionary], delta: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var part: Dictionary = list[i]
		var life: float = float(part["life"]) - delta
		if life <= 0.0:
			list.remove_at(i)
			continue
		var vel: Vector2 = part["v"]
		var pos: Vector2 = part["p"]
		part["life"] = life
		part["p"] = pos + vel * delta
		part["v"] = vel * maxf(1.0 - delta * 5.0, 0.0)


func _rasterize() -> void:
	var key: Vector3 = Vector3(snappedf(head, 0.01), snappedf(tail, 0.01), snappedf(opacity, 0.02))
	if key == _drawn_key and _drawn_mask == _mask_key and _drawn_shift == _mask_shift:
		return
	_drawn_key = key
	_drawn_mask = _mask_key
	_drawn_shift = _mask_shift
	_bytes.fill(0)
	var span: float = maxf(head - tail, 0.001)
	var thin: float = lerpf(0.35, 1.0, opacity)
	for i in _idx.size():
		var u: float = _us[i]
		if u < tail or u > head:
			continue
		var s: float = (u - tail) / span
		var depth: float = _ds[i]
		# Media luna: cola fina, cuerpo ancho cerca del filo y punta afilada.
		var profile: float = pow(s, _profile_power) * clampf((1.0 - s) / 0.16, 0.0, 1.0)
		var envelope: float = sin(PI * clampf(u * 0.9 + 0.05, 0.0, 1.0))
		var thick: float = maxf(_thickness * profile * lerpf(0.7, 1.0, envelope) * thin, 1.0 if s > 0.12 else 0.0)
		var color: Color = CELESTIAL
		var alpha: float = 0.0
		if depth < 0.0:
			# Halo exterior de un píxel.
			if s > 0.4 and profile > 0.2:
				color = CELESTIAL
				alpha = 0.4 * s
		elif depth < thick:
			var r: float = depth / thick
			if depth < 1.0:
				color = WHITE if s > 0.62 and opacity > 0.5 else CYAN
				alpha = 0.4 + 0.55 * s
			elif r < 0.45:
				color = CYAN
				alpha = 0.3 + 0.55 * s
			elif r < 0.75:
				color = CELESTIAL
				alpha = 0.22 + 0.45 * s
			else:
				color = DEEP
				alpha = 0.15 + 0.32 * s
		elif depth >= _gap and depth < _gap + 1.0 and s > 0.2 and s < 0.7:
			color = CELESTIAL
			alpha = 0.45 * sin(PI * (s - 0.2) / 0.5)
		alpha = snappedf(alpha * opacity, 0.08)
		if alpha <= 0.0:
			continue
		var at: int = _idx[i]
		var cell: int = at >> 2
		if _occluded(cell % CANVAS_SIZE.x, floori(float(cell) / float(CANVAS_SIZE.x))):
			continue
		_bytes[at] = color.r8
		_bytes[at + 1] = color.g8
		_bytes[at + 2] = color.b8
		_bytes[at + 3] = int(clampf(alpha, 0.0, 1.0) * 255.0)
	_image.set_data(CANVAS_SIZE.x, CANVAS_SIZE.y, false, Image.FORMAT_RGBA8, _bytes)
	_texture.update(_image)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0) * art_scale)
	if is_trail_visible():
		draw_texture(_texture, Vector2(CANVAS_ORIGIN))
	if _glint > 0.0 and not SettingsManager.reduce_flashes:
		# Destello breve en la punta baja justo antes del tajo.
		_draw_star(self, GLINT_POINT + Vector2(_mask_shift), 1.0 + roundf(_glint * 2.0), 0.8 * _glint)
	for part: Dictionary in _motes:
		_draw_part(self, part, false)


func _draw_front() -> void:
	_front.draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0) * art_scale)
	if _impact_life > 0.0:
		var k: float = _impact_life / IMPACT_SEC
		var strength: float = SettingsManager.flash_scale()
		_draw_star(_front, _impact_pos, roundf(4.0 + 4.0 * k), minf(1.0, 1.3 * k) * strength)
		# Corte diagonal corto en la dirección del tajo.
		var cut: Color = Color(CYAN, 0.85 * k * strength)
		var length: int = int(5.0 + 7.0 * k)
		for i in range(-length, length + 1):
			_front_pixel(_impact_pos + Vector2(i * 0.6, -i), cut)
	for part: Dictionary in _sparks:
		_draw_part(_front, part, true)


func _front_pixel(p: Vector2, color: Color) -> void:
	if p.x >= FRONT_SAFE_X and not _occluded_at(p):
		_front.draw_rect(Rect2(p.round(), Vector2.ONE), color)


func _draw_star(canvas: CanvasItem, at: Vector2, size: float, alpha: float) -> void:
	var c: Vector2 = at.round()
	var arm: int = int(minf(size, 8.0))
	for i in range(-arm, arm + 1):
		var tint: Color = Color(WHITE if absi(i) <= 1 else CYAN, alpha * (1.0 - 0.5 * float(absi(i)) / float(arm + 1)))
		for p: Vector2 in [c + Vector2(i, 0), c + Vector2(0, i)]:
			if canvas == _front:
				_front_pixel(p, tint)
			else:
				canvas.draw_rect(Rect2(p, Vector2.ONE), tint)
	if canvas == _front:
		for p: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_front_pixel(c + p, Color(WHITE, alpha))
			_front_pixel(c + p * 2.0, Color(CYAN, alpha * 0.7))


func _draw_part(canvas: CanvasItem, part: Dictionary, front: bool) -> void:
	var p: Vector2 = part["p"]
	var k: float = float(part["life"]) / float(part["max"])
	var color: Color = part["c"]
	if front:
		var dir: Vector2 = (part["v"] as Vector2).normalized()
		_front_pixel(p, Color(color, minf(k * 1.4, 1.0)))
		_front_pixel(p - dir * 1.2, Color(color, k))
		_front_pixel(p - dir * 2.4, Color(color, k * 0.5))
	elif not _occluded_at(p):
		canvas.draw_rect(Rect2(p.round(), Vector2.ONE), Color(color, k))


## Fase equivalente para cada fotograma del clip manual del laboratorio.
static func timeline_for_frames(frames: float) -> Array:
	var f: float = clampf(frames, 0.0, 8.999)
	var local: float = f - floorf(f)
	match int(f):
		0:
			return ["WINDUP", lerpf(0.6, 1.0, local)]
		1:
			return ["ACTIVE", lerpf(0.1, 0.29, local)]
		2:
			return ["ACTIVE", lerpf(0.4, 0.59, local)]
		3:
			return ["ACTIVE", lerpf(0.85, 1.0, local)]
		4:
			return ["RECOVERY", lerpf(0.1, 0.44, local)]
		5:
			return ["RECOVERY", lerpf(0.45, 0.59, local)]
		6:
			return ["RECOVERY", lerpf(0.6, 0.73, local)]
		7:
			return ["RECOVERY", lerpf(0.74, 0.87, local)]
	return ["RECOVERY", 1.0]


## Índice en el clip "heavy": anticipación, filo bajo, medio, alto, sostén,
## tres pasos de bajada de la espada y reposo.
static func pose_index(at_phase: String, t: float) -> int:
	match at_phase:
		"WINDUP":
			return 0
		"ACTIVE":
			if t < 0.3:
				return 1
			return 2 if t < 0.6 else 3
		"RECOVERY":
			if t < 0.45:
				return 4
			if t < 0.6:
				return 5
			if t < 0.74:
				return 6
			return 7 if t < 0.88 else 8
	return 8


## Desplazamiento corporal en píxeles enteros: carga atrás, empuje arriba y asentamiento.
static func body_offset(at_phase: String, t: float) -> Vector2:
	match at_phase:
		"WINDUP":
			return Vector2(-roundf(3.0 * t), roundf(t))
		"ACTIVE":
			return Vector2(roundf(lerpf(1.0, 3.0, t)), -roundf(3.0 * t))
		"RECOVERY":
			var k: float = 1.0 - smoothstep(0.0, 0.95, t)
			return Vector2(roundf(3.0 * k), -roundf(3.0 * (1.0 - smoothstep(0.0, 0.6, t))))
	return Vector2.ZERO
