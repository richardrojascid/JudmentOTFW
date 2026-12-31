class_name CombatAssetCatalog
extends RefCounted

## Regiones inspeccionadas del paquete V0.1.5.5, integrado en V0.1.9.
## Los PNG originales no se modifican: todo se recorta con AtlasTexture.

const MANIFEST: String = "res://data/presentation/v019_combat_assets.json"
const GROUND_CLIPS: Dictionary = {
	"idle": ["idle"],
	"walk": ["walk_0", "walk_1", "walk_2", "walk_3"],
	"windup": ["windup"],
	"strike": ["strike"],
	"recover": ["recover"],
}
const EXPRESSIONS: PackedStringArray = ["neutral", "surprised", "hurt_angry", "attack_rage", "victory_smile"]

static var _data: Dictionary = {}
static var _frames: Dictionary = {}
static var _textures: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(MANIFEST):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed
	return _data


static func section(key: String) -> Dictionary:
	return data().get(key, {})


static func atlas(key: String) -> Texture2D:
	var path: String = str(section(key).get("atlas", ""))
	return load(path) as Texture2D if path != "" and ResourceLoader.exists(path) else null


static func rect(values: Array) -> Rect2:
	return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))


static func point(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))


static func ground_enemy(enemy_id: String) -> Dictionary:
	var enemies: Dictionary = section("ground").get("enemies", {})
	return enemies.get(enemy_id, {})


static func ground_scale(enemy_id: String) -> float:
	var info: Dictionary = ground_enemy(enemy_id)
	return float(info.get("target_height", 50.0)) / float(info.get("reference_height", 250.0))


## Lienzo común de todas las poses, simétrico respecto al pivote. Así el offset del sprite
## no cambia entre fotogramas y el volteo no desplaza los pies.
static func ground_canvas(enemy_id: String) -> Vector2:
	var frames: Dictionary = ground_enemy(enemy_id).get("frames", {})
	var half: float = 0.0
	var height: float = 0.0
	for key: String in frames.keys():
		var r: Rect2 = rect(frames[key]["region"])
		var p: Vector2 = point(frames[key]["pivot"])
		half = maxf(half, maxf(p.x - r.position.x, r.end.x - p.x))
		height = maxf(height, p.y - r.position.y)
	return Vector2(ceilf(half) * 2.0, ceilf(height))


static func ground_frames(enemy_id: String) -> SpriteFrames:
	if _frames.has(enemy_id):
		return _frames[enemy_id]
	var info: Dictionary = ground_enemy(enemy_id)
	var sheet: Texture2D = atlas("ground")
	if info.is_empty() or sheet == null:
		return null
	var canvas: Vector2 = ground_canvas(enemy_id)
	var built: Dictionary = {}
	var frames: Dictionary = info["frames"]
	for key: String in frames.keys():
		var r: Rect2 = rect(frames[key]["region"])
		var p: Vector2 = point(frames[key]["pivot"])
		var tex: AtlasTexture = VisualRecoveryCatalog.make_atlas_texture(sheet, frames[key]["region"])
		var at: Vector2 = Vector2(canvas.x * 0.5 - (p.x - r.position.x), canvas.y - (p.y - r.position.y))
		tex.margin = Rect2(at, canvas - r.size)
		built[key] = tex
	var out: SpriteFrames = SpriteFrames.new()
	out.remove_animation(&"default")
	for clip: String in GROUND_CLIPS.keys():
		out.add_animation(clip)
		out.set_animation_loop(clip, clip == "walk")
		out.set_animation_speed(clip, 8.0)
		for key: String in GROUND_CLIPS[clip]:
			out.add_frame(clip, built[key])
	_frames[enemy_id] = out
	return out


## Punta del arma en el fotograma de golpe, en píxeles de mundo mirando a la derecha.
static func weapon_tip(enemy_id: String) -> Vector2:
	var info: Dictionary = ground_enemy(enemy_id)
	if info.is_empty():
		return Vector2.ZERO
	var local: Vector2 = (point(info["weapon_tip"]) - point(info["frames"]["strike"]["pivot"])) * ground_scale(enemy_id)
	return Vector2(-local.x, local.y)


static func herald_scale() -> float:
	var info: Dictionary = section("herald")
	return float(info.get("target_height", 176.0)) / float(info.get("reference_height", 480.0))


static func herald_entry(key: String) -> Dictionary:
	var info: Dictionary = section("herald")
	var poses: Dictionary = info.get("poses", {})
	return poses.get(key, info.get(key, {}))


static func herald_texture(key: String) -> AtlasTexture:
	var cache: String = "herald/" + key
	if _textures.has(cache):
		return _textures[cache]
	var entry: Dictionary = herald_entry(key)
	var sheet: Texture2D = atlas("herald")
	if entry.is_empty() or sheet == null:
		return null
	var tex: AtlasTexture = VisualRecoveryCatalog.make_atlas_texture(sheet, entry["region"])
	_textures[cache] = tex
	return tex


## Offset de un Sprite2D centrado para que el pivote quede en el origen.
static func herald_offset(key: String) -> Vector2:
	var entry: Dictionary = herald_entry(key)
	var r: Rect2 = rect(entry["region"])
	return r.get_center() - point(entry["pivot"])


## Boca del Heraldo en píxeles de mundo mirando a la derecha.
static func herald_mouth(key: String) -> Vector2:
	var entry: Dictionary = herald_entry(key)
	if not entry.has("mouth"):
		return Vector2(60.0, -110.0)
	var local: Vector2 = (point(entry["mouth"]) - point(entry["pivot"])) * herald_scale()
	return Vector2(-local.x, local.y)


static func portrait(expression: String) -> AtlasTexture:
	var cache: String = "portrait/" + expression
	if _textures.has(cache):
		return _textures[cache]
	var regions: Dictionary = section("portraits").get("regions", {})
	var sheet: Texture2D = atlas("portraits")
	if not regions.has(expression) or sheet == null:
		return null
	var tex: AtlasTexture = VisualRecoveryCatalog.make_atlas_texture(sheet, regions[expression])
	_textures[cache] = tex
	return tex
