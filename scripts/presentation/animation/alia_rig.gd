class_name AliaRig
extends RefCounted

## Capas gráficas de ALIA. Cada capa es un Node2D bajo AliaPresentation.
## Ninguna capa contiene colisiones. Hoy el atlas aplana todo en `body`;
## las demás capas quedan preparadas hasta que exista arte separado.

## Orden de dibujo de atrás hacia delante.
const LAYERS: PackedStringArray = ["vfx_back", "wings", "hair_back", "cloth_back", "body", "cloth_front", "head", "hair_front", "weapon", "vfx_front"]

## capa: [z relativo, canal secundario, anclaje en reposo mirando a la derecha]
const LAYER_INFO: Dictionary = {
	"vfx_back": [-2, "", Vector2(0, -30)],
	"wings": [-1, "wings", Vector2(-2, -44)],
	"hair_back": [0, "hair", Vector2(4, -52)],
	"cloth_back": [1, "cloth", Vector2(2, -30)],
	"body": [2, "", Vector2.ZERO],
	"cloth_front": [3, "cloth", Vector2(4, -30)],
	"head": [4, "torso", Vector2(6, -48)],
	"hair_front": [5, "hair", Vector2(6, -54)],
	"weapon": [6, "", Vector2(2, -32)],
	"vfx_front": [7, "", Vector2(0, -30)],
}

const ART_ROOT: String = "res://assets/characters/alia/layers/"

var _nodes: Dictionary = {}
var _art: Dictionary = {}


func build(parent: Node2D) -> void:
	var root: Node2D = Node2D.new()
	root.name = "RigLayers"
	parent.add_child(root)
	for layer: String in LAYERS:
		var node: Node2D = Node2D.new()
		node.name = layer.to_pascal_case() + "Layer"
		var info: Array = LAYER_INFO[layer]
		node.z_index = int(info[0])
		node.position = info[2]
		root.add_child(node)
		_nodes[layer] = node
		var path: String = ART_ROOT + layer + "/idle.png"
		if layer != "body" and ResourceLoader.exists(path):
			attach_art(layer, load(path) as Texture2D)


func layer_node(layer: String) -> Node2D:
	return _nodes.get(layer) as Node2D


## Conecta arte separado a una capa. El arte debe mirar a la derecha y estar a escala 1:1.
func attach_art(layer: String, texture: Texture2D) -> Sprite2D:
	var node: Node2D = layer_node(layer)
	if node == null or texture == null:
		return null
	var sprite: Sprite2D = _art.get(layer) as Sprite2D
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = "Art"
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.add_child(sprite)
		_art[layer] = sprite
	sprite.texture = texture
	return sprite


func has_art(layer: String) -> bool:
	return layer == "body" or _art.has(layer)


func update(facing: float, body_offset: Vector2, motion: AliaSecondaryMotion) -> void:
	for layer: String in LAYERS:
		var node: Node2D = layer_node(layer)
		if node == null:
			continue
		var info: Array = LAYER_INFO[layer]
		var base: Vector2 = info[2]
		var channel: String = info[1]
		var extra: Vector2 = motion.pixel_offset(channel) if channel != "" and motion != null else Vector2.ZERO
		node.position = Vector2(base.x * facing, base.y) + body_offset + extra
		var sprite: Sprite2D = _art.get(layer) as Sprite2D
		if sprite != null:
			sprite.flip_h = facing < 0.0


func anchor_points() -> Dictionary:
	var points: Dictionary = {}
	for layer: String in LAYERS:
		var node: Node2D = layer_node(layer)
		if node != null:
			points[layer] = node.position
	return points
