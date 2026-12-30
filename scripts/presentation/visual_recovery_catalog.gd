class_name VisualRecoveryCatalog
extends RefCounted

## Catálogo V0.1.4 de atlas provisionales. No cambia colisiones ni gameplay.

const MANIFEST_PATH := "res://data/presentation/v014_sprite_regions.json"

static var _data: Dictionary = {}
static var _loaded: bool = false


static func data() -> Dictionary:
	if _loaded:
		return _data
	_loaded = true
	if not FileAccess.file_exists(MANIFEST_PATH):
		return _data
	var file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	if file == null:
		return _data
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_data = parsed
	return _data


static func is_ready() -> bool:
	var catalog := data()
	if catalog.is_empty():
		return false
	var alia: Dictionary = catalog.get("alia", {})
	var enemies: Dictionary = catalog.get("enemies", {})
	return ResourceLoader.exists(str(alia.get("atlas", ""))) and ResourceLoader.exists(str(enemies.get("atlas", "")))


static func alia_atlas() -> Texture2D:
	var alia: Dictionary = data().get("alia", {})
	var path := str(alia.get("atlas", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func enemy_atlas() -> Texture2D:
	var enemies: Dictionary = data().get("enemies", {})
	var path := str(enemies.get("atlas", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func alia_scale() -> float:
	var alia: Dictionary = data().get("alia", {})
	return float(alia.get("scale", 0.23))


static func alia_pose_names(state: String) -> PackedStringArray:
	var alia: Dictionary = data().get("alia", {})
	var states: Dictionary = alia.get("states", {})
	var listed: Variant = states.get(state, states.get("idle", []))
	var names := PackedStringArray()
	if typeof(listed) == TYPE_ARRAY:
		for item in listed:
			names.append(str(item))
	if names.is_empty():
		names.append("idle_0")
	return names


static func alia_pose(pose_name: String) -> Dictionary:
	var alia: Dictionary = data().get("alia", {})
	var poses: Dictionary = alia.get("poses", {})
	var pose: Variant = poses.get(pose_name, {})
	if typeof(pose) == TYPE_DICTIONARY:
		return pose
	return {}


static func enemy_pose(enemy_id: String) -> Dictionary:
	var enemies: Dictionary = data().get("enemies", {})
	var poses: Dictionary = enemies.get("poses", {})
	var pose: Variant = poses.get(enemy_id, {})
	if typeof(pose) == TYPE_DICTIONARY:
		return pose
	return {}


static func make_atlas_texture(atlas: Texture2D, region: Array) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = atlas
	texture.filter_clip = true
	if region.size() >= 4:
		texture.region = Rect2(float(region[0]), float(region[1]), float(region[2]), float(region[3]))
	return texture


static func apply_pose_to_sprite(sprite: Sprite2D, atlas: Texture2D, pose: Dictionary, scale_value: float, flying: bool, body_height: float) -> void:
	if sprite == null or atlas == null or pose.is_empty():
		return
	var region: Array = pose.get("region", [])
	if region.size() < 4:
		return
	sprite.texture = make_atlas_texture(atlas, region)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.scale = Vector2(scale_value, scale_value)
	var region_w := float(region[2])
	var region_h := float(region[3])
	var pivot: Array = pose.get("pivot", [float(region[0]) + region_w * 0.5, float(region[1]) + region_h])
	var local_x := float(pivot[0]) - float(region[0])
	var local_y := float(pivot[1]) - float(region[1])
	# El pivote de pies queda en el origen del nodo para que el giro no desplace el anclaje.
	sprite.offset = Vector2(region_w * 0.5 - local_x, region_h * 0.5 - local_y)
	if flying:
		var visual_h := float(pose.get("target_height", region_h * scale_value))
		sprite.position = Vector2(0.0, -body_height * 0.45 + visual_h * 0.5)
	else:
		sprite.position = Vector2.ZERO


static func enemy_scale(pose: Dictionary) -> float:
	var bbox: Array = pose.get("content_bbox", [])
	var target := float(pose.get("target_height", 50.0))
	if bbox.size() >= 4 and float(bbox[3]) > 0.0:
		return target / float(bbox[3])
	var region: Array = pose.get("region", [])
	if region.size() >= 4 and float(region[3]) > 0.0:
		return target / float(region[3])
	return 0.1


static func pose_region_size(pose: Dictionary) -> Vector2:
	var region: Array = pose.get("region", [])
	if region.size() >= 4:
		return Vector2(float(region[2]), float(region[3]))
	return Vector2.ZERO
