class_name AliaAnimationLibrary
extends RefCounted

## Catálogo de clips de ALIA. Cada clip declara de dónde sale su imagen.
## FRAMES: secuencia o pose propia del atlas. PROCEDURAL: pose prestada más desplazamiento
## de píxeles enteros. PREPARED: solo existe el hueco en el sistema.

enum Source { FRAMES, PROCEDURAL, PREPARED }

const SOURCE_LABELS: Dictionary = {
	Source.FRAMES: "fotogramas",
	Source.PROCEDURAL: "procedural",
	Source.PREPARED: "preparado",
}

## id: [etiqueta, poses del atlas, fps, bucle, fuente, pose heredada de respaldo]
const CLIPS: Dictionary = {
	"idle": ["Reposo", ["idle_0", "idle_1", "idle_2", "idle_3"], 5.5, true, Source.FRAMES, "idle"],
	"idle_alt": ["Reposo alterno", ["idle_1", "idle_2", "idle_3", "idle_0"], 5.5, true, Source.PROCEDURAL, "idle_alt"],
	"start": ["Inicio de movimiento", ["run_0"], 10.0, false, Source.PROCEDURAL, "walk"],
	"walk": ["Caminar", ["run_0", "run_1", "run_2", "run_3"], 7.0, true, Source.PROCEDURAL, "walk"],
	"run": ["Correr", ["run_cycle_0", "run_cycle_1", "run_cycle_2", "run_cycle_3", "run_cycle_4", "run_cycle_5", "run_cycle_6", "run_cycle_7", "run_cycle_8", "run_cycle_9", "run_cycle_10", "run_cycle_11"], 20.0, true, Source.FRAMES, "run"],
	"brake": ["Frenado", ["run_3"], 10.0, false, Source.PROCEDURAL, "walk"],
	"turn": ["Cambio de dirección", ["land"], 10.0, false, Source.PROCEDURAL, "walk"],
	"jump_anticipation": ["Anticipación del salto", ["land"], 12.0, false, Source.PROCEDURAL, "jump"],
	"jump_impulse": ["Impulso", ["jump"], 12.0, false, Source.PROCEDURAL, "jump"],
	"jump_rise": ["Ascenso", ["jump"], 10.0, true, Source.FRAMES, "jump"],
	"jump_apex": ["Punto máximo", ["double_jump"], 8.0, false, Source.PROCEDURAL, "fall"],
	"fall": ["Descenso", ["fall"], 10.0, true, Source.FRAMES, "fall"],
	"land": ["Aterrizaje", ["land"], 12.0, false, Source.FRAMES, "land"],
	"land_recover": ["Recuperación", ["idle_0"], 10.0, false, Source.PROCEDURAL, "idle"],
	"double_jump": ["Doble salto", ["double_jump"], 10.0, false, Source.FRAMES, "double_jump"],
	"dash": ["Dash", ["run_1", "run_2"], 14.0, true, Source.PROCEDURAL, "dash"],
	"glide": ["Planeo", ["fall"], 6.0, true, Source.PROCEDURAL, "glide"],
	"light_1": ["Ligero 1", ["run_1", "attack_2_clean", "attack_2_clean", "attack_2_clean", "idle_0"], 11.0, false, Source.PROCEDURAL, "light_1"],
	"light_2": ["Ligero 2", ["attack_diag_low", "attack_diag_mid", "attack_diag_high", "attack_diag_high", "idle_0"], 11.0, false, Source.PROCEDURAL, "light_2"],
	"light_3": ["Ligero 3", ["attack_1", "attack_heavy_clean", "attack_slam", "attack_slam", "idle_0"], 9.0, false, Source.PROCEDURAL, "light_3"],
	"heavy": ["Pesado", ["land", "attack_rise_low", "attack_2_clean", "attack_rise_top", "attack_rise_top", "attack_lower_high", "attack_lower_mid", "attack_lower_low", "idle_0"], 10.0, false, Source.PROCEDURAL, "heavy"],
	"air": ["Ataque aéreo", ["attack_2"], 12.0, false, Source.PROCEDURAL, "air"],
	"down": ["Ataque descendente", ["attack_heavy"], 12.0, false, Source.PROCEDURAL, "down"],
	"block": ["Bloqueo", ["idle_0"], 8.0, true, Source.PROCEDURAL, "block"],
	"parry": ["Parry", ["idle_1"], 12.0, false, Source.PROCEDURAL, "parry"],
	"counter": ["Contraataque", ["attack_3"], 12.0, false, Source.PROCEDURAL, "counter"],
	"hurt": ["Daño", ["hit_0", "hit_1", "hit_2", "hit_3"], 12.0, false, Source.FRAMES, "hurt"],
	"knockback": ["Retroceso pesado", ["hit_4", "hit_5"], 8.0, false, Source.FRAMES, "hurt"],
	"knockdown_fall": ["Caída por derribo", ["hit_5", "hit_6"], 8.0, false, Source.FRAMES, "hurt"],
	"knockdown": ["Derribada", ["hit_7", "hit_8"], 8.0, false, Source.FRAMES, "hurt"],
	"getup": ["Levantarse", ["hit_9", "hit_10", "hit_11"], 8.0, false, Source.FRAMES, "hurt"],
	"death": ["Muerte", ["land"], 8.0, false, Source.PROCEDURAL, "death"],
	"execute": ["Ejecución", ["attack_heavy"], 10.0, false, Source.PROCEDURAL, "execute"],
	"transform": ["Transformación", ["idle_2"], 8.0, false, Source.PROCEDURAL, "transform"],
	"idle_variation_1": ["Inactividad A: relajarse", ["idle_0", "idle_0", "idle_0", "idle_0"], 1.0, false, Source.PROCEDURAL, "idle"],
	"idle_variation_2": ["Inactividad B: cabello y entorno", ["idle_0", "idle_0", "idle_0", "idle_0"], 1.0, false, Source.PROCEDURAL, "idle"],
	"idle_variation_3": ["Inactividad C: estirar alas", ["idle_0", "idle_0", "idle_0", "idle_0"], 1.1111, false, Source.PROCEDURAL, "idle"],
	"wing_flap": ["Aleteo", ["idle_0"], 12.0, true, Source.PREPARED, "wings"],
	"air_power": ["Poder aéreo", ["double_jump"], 12.0, false, Source.PREPARED, "double_jump"],
}

## Duración de los clips de una sola pose cuando se reproducen en el laboratorio.
const SINGLE_POSE_SEC: float = 0.5

## Variantes provisionales sin la estela pintada: id -> [pose base, textura].
const CLEAN_POSES: Dictionary = {
	"attack_2_clean": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_2_clean.png"],
	"attack_heavy_clean": ["attack_heavy", "res://assets/characters/alia/derived_v017/poses/attack_heavy_clean.png"],
	"attack_diag_low": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_diag_low.png"],
	"attack_diag_mid": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_diag_mid.png"],
	"attack_diag_high": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_diag_high.png"],
	"attack_rise_low": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_rise_low.png"],
	"attack_rise_top": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_rise_top.png"],
	"attack_lower_high": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_lower_high.png"],
	"attack_lower_mid": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_lower_mid.png"],
	"attack_lower_low": ["attack_2", "res://assets/characters/alia/derived_v017/poses/attack_lower_low.png"],
	"attack_slam": ["attack_heavy", "res://assets/characters/alia/derived_v017/poses/attack_slam.png"],
}

## Atlas de carrera: 4 columnas × 3 filas, 12 fotogramas de 362×362, orden por filas.
const RUN_CYCLE_ATLAS: String = "res://assets/characters/alia/run_v018/alia_run_cycle_12.png"
const RUN_CYCLE_CELL: int = 362
const RUN_CYCLE_COLS: int = 4
const RUN_CYCLE_COUNT: int = 12
## Misma altura lógica que la carrera anterior (~61 px) sobre el contenido de 327 px.
const RUN_CYCLE_SCALE: float = 61.0 / 327.0
## Pivote local de cada celda: centro del contenido y el pie más bajo.
const RUN_CYCLE_PIVOTS: Array = [
	[190.5, 338.0], [179.5, 337.0], [177.5, 337.0], [184.5, 338.0],
	[182.0, 319.0], [194.5, 328.0], [185.5, 331.0], [181.5, 336.0],
	[176.5, 339.0], [177.5, 338.0], [194.0, 325.0], [191.0, 338.0],
]

## Atlas de reacciones: 4 columnas × 3 filas, 12 fotogramas de 362×362, orden por filas.
const HIT_ATLAS: String = "res://assets/characters/alia/combat_v019/alia_hit_knockdown_12.png"
const HIT_CELL: int = 362
const HIT_COLS: int = 4
const HIT_COUNT: int = 12
## Misma altura lógica de reposo (~64 px) sobre el contenido de pie de 339 px.
const HIT_SCALE: float = 64.0 / 339.0
## Pivote estable de la celda: apoyo de las botas de pie. No se recentra por fotograma.
const HIT_PIVOT: Vector2 = Vector2(211.0, 344.0)
const HIT_CLIPS: PackedStringArray = ["hurt", "knockback", "knockdown_fall", "knockdown", "getup"]

static var _texture_cache: Dictionary = {}
static var _run_atlas_image: Image = null
static var _hit_atlas_image: Image = null
## Pose impuesta por la física de la reacción. Vacía cuando manda el reloj del clip.
static var forced_hit_pose: String = ""


static func loadout_stamp() -> String:
	var outfit := "default"
	var weapon := "blade"
	if AliaLoadout != null:
		outfit = AliaLoadout.outfit_id
		weapon = AliaLoadout.weapon_id
	return "%s/%s" % [outfit, weapon]


## Textura de la pose con el traje y el arma equipados. Null si se usa el atlas o la copia limpia.
static func variant_texture(pose_name: String) -> Texture2D:
	var outfit := "default"
	var weapon := "blade"
	if AliaLoadout != null:
		outfit = AliaLoadout.outfit_id
		weapon = AliaLoadout.weapon_id
	if outfit == "default" and weapon == "blade":
		return null
	var path := "res://assets/v0114/alia/%s/%s/%s.png" % [outfit, weapon, pose_name]
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func clear_texture_cache() -> void:
	_texture_cache.clear()
	_hit_atlas_image = null


static func pose_data(pose_name: String) -> Dictionary:
	if is_run_cycle_pose(pose_name):
		return run_cycle_pose(pose_name)
	if is_hit_pose(pose_name):
		return hit_pose(pose_name)
	if CLEAN_POSES.has(pose_name):
		return VisualRecoveryCatalog.alia_pose(str(CLEAN_POSES[pose_name][0]))
	return VisualRecoveryCatalog.alia_pose(pose_name)


static func is_run_cycle_pose(pose_name: String) -> bool:
	return pose_name.begins_with("run_cycle_")


static func is_hit_pose(pose_name: String) -> bool:
	return pose_name.begins_with("hit_")


static func is_hit_clip(id: String) -> bool:
	return HIT_CLIPS.has(id)


static func hit_atlas_ready() -> bool:
	return ResourceLoader.exists(HIT_ATLAS) or FileAccess.file_exists(HIT_ATLAS)


static func hit_index(pose_name: String) -> int:
	if not is_hit_pose(pose_name):
		return -1
	return clampi(int(pose_name.trim_prefix("hit_")), 0, HIT_COUNT - 1)


static func hit_pose(pose_name: String) -> Dictionary:
	var index: int = hit_index(pose_name)
	if index < 0:
		return {}
	var col: int = index % HIT_COLS
	var row: int = int(index / HIT_COLS)
	var origin_x: float = float(col * HIT_CELL)
	var origin_y: float = float(row * HIT_CELL)
	return {
		"region": [origin_x, origin_y, float(HIT_CELL), float(HIT_CELL)],
		"pivot": [origin_x + HIT_PIVOT.x, origin_y + HIT_PIVOT.y],
		"feet_x": origin_x + HIT_PIVOT.x,
		"scale": HIT_SCALE,
	}


static func pose_scale(pose_name: String) -> float:
	if is_run_cycle_pose(pose_name):
		return RUN_CYCLE_SCALE
	if is_hit_pose(pose_name):
		return HIT_SCALE
	return VisualRecoveryCatalog.alia_scale()


static func _load_hit_atlas_image() -> Image:
	if _hit_atlas_image != null:
		return _hit_atlas_image
	if ResourceLoader.exists(HIT_ATLAS):
		var loaded: Texture2D = load(HIT_ATLAS) as Texture2D
		if loaded != null:
			_hit_atlas_image = loaded.get_image()
	if _hit_atlas_image == null:
		var fallback := Image.new()
		if fallback.load(HIT_ATLAS) == OK:
			_hit_atlas_image = fallback
	if _hit_atlas_image != null and _hit_atlas_image.is_compressed():
		_hit_atlas_image.decompress()
	return _hit_atlas_image


static func hit_frame_image(pose_name: String) -> Image:
	var index: int = hit_index(pose_name)
	var atlas_image: Image = _load_hit_atlas_image()
	if index < 0 or atlas_image == null:
		return null
	var col: int = index % HIT_COLS
	var row: int = int(index / HIT_COLS)
	var frame: Image = atlas_image.get_region(Rect2i(col * HIT_CELL, row * HIT_CELL, HIT_CELL, HIT_CELL))
	if frame == null:
		return null
	frame.convert(Image.FORMAT_RGBA8)
	return frame


static func hit_texture(pose_name: String) -> Texture2D:
	var frame: Image = hit_frame_image(pose_name)
	if frame == null:
		return null
	frame.generate_mipmaps()
	return ImageTexture.create_from_image(frame)


static func run_cycle_index(pose_name: String) -> int:
	if not is_run_cycle_pose(pose_name):
		return -1
	return clampi(int(pose_name.trim_prefix("run_cycle_")), 0, RUN_CYCLE_COUNT - 1)


static func run_cycle_pose(pose_name: String) -> Dictionary:
	var index: int = run_cycle_index(pose_name)
	if index < 0:
		return {}
	var col: int = index % RUN_CYCLE_COLS
	var row: int = int(index / RUN_CYCLE_COLS)
	var origin_x: float = float(col * RUN_CYCLE_CELL)
	var origin_y: float = float(row * RUN_CYCLE_CELL)
	var pivot_local: Array = RUN_CYCLE_PIVOTS[index]
	return {
		"region": [origin_x, origin_y, float(RUN_CYCLE_CELL), float(RUN_CYCLE_CELL)],
		"pivot": [origin_x + float(pivot_local[0]), origin_y + float(pivot_local[1])],
		"feet_x": origin_x + float(pivot_local[0]),
		"scale": RUN_CYCLE_SCALE,
	}


static func _load_run_atlas_image() -> Image:
	if _run_atlas_image != null:
		return _run_atlas_image
	if ResourceLoader.exists(RUN_CYCLE_ATLAS):
		var loaded: Texture2D = load(RUN_CYCLE_ATLAS) as Texture2D
		if loaded != null:
			_run_atlas_image = loaded.get_image()
	if _run_atlas_image == null:
		var fallback := Image.new()
		if fallback.load(RUN_CYCLE_ATLAS) == OK:
			_run_atlas_image = fallback
	if _run_atlas_image != null and _run_atlas_image.is_compressed():
		_run_atlas_image.decompress()
	return _run_atlas_image


static func run_cycle_texture(pose_name: String) -> Texture2D:
	var index: int = run_cycle_index(pose_name)
	var atlas_image: Image = _load_run_atlas_image()
	if index < 0 or atlas_image == null:
		return null
	var col: int = index % RUN_CYCLE_COLS
	var row: int = int(index / RUN_CYCLE_COLS)
	var frame: Image = atlas_image.get_region(Rect2i(col * RUN_CYCLE_CELL, row * RUN_CYCLE_CELL, RUN_CYCLE_CELL, RUN_CYCLE_CELL))
	if frame == null:
		return null
	frame.convert(Image.FORMAT_RGBA8)
	frame.generate_mipmaps()
	return ImageTexture.create_from_image(frame)


static func _set_run_cycle_visible(sprite: Sprite2D, run_cycle: bool) -> void:
	var renderer: CanvasItem = sprite.get_node_or_null("BodyRenderer") as CanvasItem
	if run_cycle:
		# La presentación vuelve a encender el renderer después de aplicar la pose.
		# El atlas nuevo se ve en el sprite; el dibujo anterior queda transparente.
		sprite.self_modulate.a = 1.0
		if renderer != null:
			renderer.visible = false
			renderer.self_modulate.a = 0.0
			renderer.set_deferred("visible", false)
		return
	if renderer != null:
		renderer.self_modulate.a = 1.0
		if bool(renderer.get("active")):
			renderer.visible = true
			sprite.self_modulate.a = 0.0


## Textura propia de una variante limpia, o null si se usa el atlas.
static func clean_texture(pose_name: String) -> Texture2D:
	if not CLEAN_POSES.has(pose_name):
		return null
	var path: String = str(CLEAN_POSES[pose_name][1])
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## Cadena hombro, puño, guarda y punta de la espada en píxeles del recorte.
static func grip_chain(pose_name: String) -> PackedVector2Array:
	var chain: PackedVector2Array = PackedVector2Array()
	var poses_rig: Dictionary = AliaBodyRenderer.rig_data().get("poses", {})
	var entry: Dictionary = poses_rig.get(pose_name, {})
	for p: Array in entry.get("grip", []):
		chain.append(Vector2(float(p[0]), float(p[1])))
	return chain


## Punto de esa cadena en píxeles de mundo, con el origen en los pies.
static func grip_point(pose_name: String, index: int, facing: float = 1.0) -> Vector2:
	var chain: PackedVector2Array = grip_chain(pose_name)
	if chain.size() <= index:
		return Vector2.ZERO
	var pose: Dictionary = pose_data(pose_name)
	var region: Array = pose["region"]
	var pivot: Array = pose["pivot"]
	var local: Vector2 = (chain[index] - Vector2(float(pivot[0]) - float(region[0]), float(pivot[1]) - float(region[1]))) * VisualRecoveryCatalog.alia_scale()
	return Vector2(local.x * (-1.0 if facing < 0.0 else 1.0), local.y)


static func clip_ids() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for key: String in CLIPS.keys():
		ids.append(key)
	return ids


static func has_clip(id: String) -> bool:
	return CLIPS.has(id)


static func _entry(id: String) -> Array:
	var entry: Array = CLIPS.get(id, CLIPS["idle"])
	return entry


static func label(id: String) -> String:
	return str(_entry(id)[0])


static func poses(id: String) -> PackedStringArray:
	var listed: Array = _entry(id)[1]
	return PackedStringArray(listed)


static func fps(id: String) -> float:
	return float(_entry(id)[2])


static func loops(id: String) -> bool:
	return bool(_entry(id)[3])


static func source(id: String) -> Source:
	return int(_entry(id)[4]) as Source


static func source_label(id: String) -> String:
	return str(SOURCE_LABELS[source(id)])


static func legacy_state(id: String) -> String:
	return str(_entry(id)[5])


static func frame_count(id: String) -> int:
	return poses(id).size()


static func duration(id: String) -> float:
	var count: int = frame_count(id)
	if count <= 1:
		return SINGLE_POSE_SEC
	return float(count) / fps(id)


static func frame_at(id: String, time: float, loop_override: bool = false) -> int:
	var count: int = frame_count(id)
	if count <= 1:
		return 0
	var index: int = int(floor(maxf(time, 0.0) * fps(id)))
	if loops(id) or loop_override:
		return index % count
	return mini(index, count - 1)


static func pose_at(id: String, frame: int) -> String:
	if forced_hit_pose != "" and is_hit_clip(id) and hit_atlas_ready():
		return forced_hit_pose
	var list: PackedStringArray = poses(id)
	return list[posmod(frame, list.size())]


## Aplica una pose con textura en caché y pivote reflejado al mirar a la izquierda.
static func apply_pose(sprite: Sprite2D, atlas: Texture2D, pose_name: String, facing: float) -> void:
	var pose: Dictionary = pose_data(pose_name)
	var region: Array = pose.get("region", [])
	if sprite == null or atlas == null or region.size() < 4:
		return
	var run_cycle: bool = is_run_cycle_pose(pose_name)
	var hit_pose_on: bool = is_hit_pose(pose_name)
	var cache_key := "%s:%s" % ["run_cycle" if run_cycle else ("hit_atlas" if hit_pose_on else loadout_stamp()), pose_name]
	var texture: Texture2D = _texture_cache.get(cache_key) as Texture2D
	if texture == null:
		if run_cycle:
			texture = run_cycle_texture(pose_name)
		elif hit_pose_on:
			texture = hit_texture(pose_name)
		else:
			texture = variant_texture(pose_name)
			if texture == null:
				texture = clean_texture(pose_name)
			if texture == null:
				texture = VisualRecoveryCatalog.make_atlas_texture(atlas, region)
		if texture == null:
			return
		_texture_cache[cache_key] = texture
	_set_run_cycle_visible(sprite, run_cycle)
	var scale_value: float = pose_scale(pose_name)
	var pivot: Array = pose.get("pivot", [float(region[0]) + float(region[2]) * 0.5, float(region[1]) + float(region[3])])
	var offset_x: float = float(region[2]) * 0.5 - (float(pivot[0]) - float(region[0]))
	var offset_y: float = float(region[3]) * 0.5 - (float(pivot[1]) - float(region[1]))
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.scale = Vector2(scale_value, scale_value)
	sprite.flip_h = facing < 0.0
	sprite.offset = Vector2(-offset_x if facing < 0.0 else offset_x, offset_y)
