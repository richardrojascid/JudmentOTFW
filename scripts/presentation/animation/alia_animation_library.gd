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
	"run": ["Correr", ["run_0", "run_1", "run_2", "run_3"], 11.0, true, Source.FRAMES, "run"],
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
	"light_1": ["Ligero 1", ["attack_1"], 12.0, false, Source.FRAMES, "light_1"],
	"light_2": ["Ligero 2", ["attack_2"], 12.0, false, Source.FRAMES, "light_2"],
	"light_3": ["Ligero 3", ["attack_3"], 12.0, false, Source.FRAMES, "light_3"],
	"heavy": ["Pesado", ["land", "attack_heavy", "attack_2", "attack_1", "attack_1", "idle_0"], 8.5, false, Source.PROCEDURAL, "heavy"],
	"air": ["Ataque aéreo", ["attack_2"], 12.0, false, Source.PROCEDURAL, "air"],
	"down": ["Ataque descendente", ["attack_heavy"], 12.0, false, Source.PROCEDURAL, "down"],
	"block": ["Bloqueo", ["idle_0"], 8.0, true, Source.PROCEDURAL, "block"],
	"parry": ["Parry", ["idle_1"], 12.0, false, Source.PROCEDURAL, "parry"],
	"counter": ["Contraataque", ["attack_3"], 12.0, false, Source.PROCEDURAL, "counter"],
	"hurt": ["Daño", ["idle_3"], 10.0, false, Source.PROCEDURAL, "hurt"],
	"death": ["Muerte", ["land"], 8.0, false, Source.PROCEDURAL, "death"],
	"execute": ["Ejecución", ["attack_heavy"], 10.0, false, Source.PROCEDURAL, "execute"],
	"transform": ["Transformación", ["idle_2"], 8.0, false, Source.PROCEDURAL, "transform"],
	"idle_variation_1": ["Inactividad 1", ["idle_0"], 8.0, false, Source.PREPARED, "idle"],
	"idle_variation_2": ["Inactividad 2", ["idle_0"], 8.0, false, Source.PREPARED, "idle"],
	"idle_variation_3": ["Inactividad 3", ["idle_0"], 8.0, false, Source.PREPARED, "idle"],
	"wing_flap": ["Aleteo", ["idle_0"], 12.0, true, Source.PREPARED, "wings"],
	"air_power": ["Poder aéreo", ["double_jump"], 12.0, false, Source.PREPARED, "double_jump"],
}

## Duración de los clips de una sola pose cuando se reproducen en el laboratorio.
const SINGLE_POSE_SEC: float = 0.5

static var _texture_cache: Dictionary = {}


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
	var list: PackedStringArray = poses(id)
	return list[posmod(frame, list.size())]


## Aplica una pose con textura en caché y pivote reflejado al mirar a la izquierda.
static func apply_pose(sprite: Sprite2D, atlas: Texture2D, pose_name: String, facing: float) -> void:
	var pose: Dictionary = VisualRecoveryCatalog.alia_pose(pose_name)
	var region: Array = pose.get("region", [])
	if sprite == null or atlas == null or region.size() < 4:
		return
	var texture: AtlasTexture = _texture_cache.get(pose_name) as AtlasTexture
	if texture == null:
		texture = VisualRecoveryCatalog.make_atlas_texture(atlas, region)
		_texture_cache[pose_name] = texture
	var scale_value: float = VisualRecoveryCatalog.alia_scale()
	var pivot: Array = pose.get("pivot", [float(region[0]) + float(region[2]) * 0.5, float(region[1]) + float(region[3])])
	var offset_x: float = float(region[2]) * 0.5 - (float(pivot[0]) - float(region[0]))
	var offset_y: float = float(region[3]) * 0.5 - (float(pivot[1]) - float(region[1]))
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.scale = Vector2(scale_value, scale_value)
	sprite.flip_h = facing < 0.0
	sprite.offset = Vector2(-offset_x if facing < 0.0 else offset_x, offset_y)
