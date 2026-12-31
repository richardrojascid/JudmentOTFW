class_name CoastAssetCatalog
extends RefCounted

## Regiones inspeccionadas del paquete V0.1.6, integrado en V0.1.10.
## Los PNG originales no se modifican. Cada textura y recorte se carga una sola vez.

const MANIFEST: String = "res://data/presentation/v0110_coast_assets.json"

static var _data: Dictionary = {}
static var _textures: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(MANIFEST):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed
	return _data


static func panorama() -> Texture2D:
	return _load(str((data().get("panorama", {}) as Dictionary).get("texture", "")))


static func atlas(key: String) -> Texture2D:
	return _load(str((data().get("atlases", {}) as Dictionary).get(key, "")))


static func _load(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[path]


static func piece(id: String) -> Dictionary:
	return (data().get("pieces", {}) as Dictionary).get(id, {})


static func region(id: String) -> Rect2:
	var r: Array = piece(id).get("region", [0, 0, 1, 1])
	return Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3]))


## Punto de la pieza en coordenadas locales del recorte.
static func local_point(id: String, key: String = "pivot") -> Vector2:
	var p: Array = piece(id).get(key, [0, 0])
	return Vector2(float(p[0]), float(p[1])) - region(id).position


static func surface_width(id: String) -> float:
	return float((piece(id).get("surface", [0, 0, 1]) as Array)[2])


static func texture(id: String) -> AtlasTexture:
	var key: String = "piece:" + id
	if not _textures.has(key):
		var tex: AtlasTexture = AtlasTexture.new()
		tex.atlas = atlas(str(piece(id).get("atlas", "")))
		tex.region = region(id)
		tex.filter_clip = true
		_textures[key] = tex
	return _textures[key]
