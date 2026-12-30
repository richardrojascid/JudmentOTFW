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

## Arquitectura V0.1.8: nodo -> [capa equivalente, canal secundario, anclaje, z].
## El arte separado se conecta con `attach_visual` o dejándolo en ART_ROOT/<nodo>/idle.png.
const VISUALS: Dictionary = {
	"WingsVisual": ["wings", "wings", Vector2(-2, -44), -1],
	"HairBackVisual": ["hair_back", "hair_mid", Vector2(4, -52), 0],
	"LeftArmVisual": ["", "torso", Vector2(8, -45), 1],
	"BodyVisual": ["body", "", Vector2.ZERO, 2],
	"TorsoVisual": ["", "torso", Vector2(6, -38), 3],
	"ChestVisual": ["", "chest", Vector2(10, -43), 3],
	"ClothingVisual": ["cloth_front", "cloth", Vector2(4, -30), 3],
	"ArmorVisual": ["", "armor", Vector2(6, -36), 3],
	"HeadVisual": ["head", "torso", Vector2(6, -50), 4],
	"HairFrontVisual": ["hair_front", "hair_front", Vector2(6, -54), 5],
	"RightArmVisual": ["", "torso", Vector2(4, -44), 5],
	"RightHandWeaponSocket": ["", "", Vector2(1, -30), 6],
	"LeftHandWeaponSocket": ["", "", Vector2(12, -30), 6],
	"WeaponVisual": ["weapon", "", Vector2(2, -32), 6],
}
## Nombres de V0.1.7 que siguen siendo válidos.
const ALIASES: Dictionary = {"WingVisual": "WingsVisual", "HairVisual": "HairBackVisual"}
const SOCKETS: Dictionary = {"right": "RightHandWeaponSocket", "left": "LeftHandWeaponSocket"}
const ARMS: Dictionary = {"right": "RightArmVisual", "left": "LeftArmVisual"}
## Vistas del giro que acepta el arte futuro: ART_ROOT/turn/<vista>.png.
const TURN_VIEWS: PackedStringArray = ["three_quarter", "front"]

const ART_ROOT: String = "res://assets/characters/alia/layers/"

var _nodes: Dictionary = {}
var _art: Dictionary = {}
var _visuals: Dictionary = {}
var _visual_art: Dictionary = {}
var _turn_art: Dictionary = {}
var _turn_sprite: Sprite2D
var _chest_anchor: Vector2 = Vector2(10, -43)
var _shoulders: Dictionary = {"right": Vector2(4, -44), "left": Vector2(8, -45)}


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
	for visual: String in VISUALS.keys():
		var spec: Array = VISUALS[visual]
		var vnode: Node2D = Node2D.new()
		vnode.name = visual
		vnode.position = spec[2]
		vnode.z_index = int(spec[3])
		root.add_child(vnode)
		_visuals[visual] = vnode
		var vpath: String = ART_ROOT + visual + "/idle.png"
		if ResourceLoader.exists(vpath):
			attach_visual(visual, load(vpath) as Texture2D)
	for view: String in TURN_VIEWS:
		var tpath: String = ART_ROOT + "turn/" + view + ".png"
		if ResourceLoader.exists(tpath):
			attach_turn_view(view, load(tpath) as Texture2D)


func visual_node(visual: String) -> Node2D:
	return _visuals.get(ALIASES.get(visual, visual)) as Node2D


func socket(hand: String) -> Node2D:
	return visual_node(str(SOCKETS.get(hand, "")))


## Conecta una vista frontal o de tres cuartos dibujada para el giro.
func attach_turn_view(view: String, texture: Texture2D) -> void:
	if texture == null or not TURN_VIEWS.has(view):
		return
	_turn_art[view] = texture
	if _turn_sprite == null:
		_turn_sprite = Sprite2D.new()
		_turn_sprite.name = "TurnView"
		_turn_sprite.visible = false
		visual_node("BodyVisual").add_child(_turn_sprite)


func clear_turn_views() -> void:
	_turn_art.clear()
	if _turn_sprite != null:
		_turn_sprite.visible = false


## El giro por vistas solo se muestra si existen todas.
func has_turn_art() -> bool:
	return _turn_art.size() == TURN_VIEWS.size()


## Muestra la vista que pide el giro. Devuelve true si sustituye al sprite lateral.
func show_turn_view(turn: AliaTurnController) -> bool:
	if _turn_sprite == null:
		return false
	var view: String = turn.view()
	var on: bool = has_turn_art() and turn.is_turning() and _turn_art.has(view)
	_turn_sprite.visible = on
	if on:
		_turn_sprite.texture = _turn_art[view]
		_turn_sprite.flip_h = turn.side_of() < 0.0
		_turn_sprite.offset = Vector2(0, -_turn_sprite.texture.get_height() * 0.5 + 16.0)
	return on


## Anclajes de la pose actual en px lógicos, mirando a la derecha.
func set_pose_anchors(chest: Vector2, armed_hand: String, armed_shoulder: Vector2, free_shoulder: Vector2) -> void:
	_chest_anchor = chest
	_shoulders[armed_hand] = armed_shoulder
	_shoulders["left" if armed_hand == "right" else "right"] = free_shoulder


## Coloca brazos, anclajes de mano y el arma única según el controlador de giro.
func update_hands(turn: AliaTurnController, body_offset: Vector2, motion: AliaSecondaryMotion) -> void:
	var lift: Vector2 = motion.torso_offset() if motion != null else Vector2.ZERO
	for hand: String in SOCKETS.keys():
		var node: Node2D = socket(hand)
		if node == null:
			continue
		node.position = (turn.sockets[hand] as Vector2) + body_offset + lift
		node.rotation = turn.blade_angle if hand == turn.weapon_hand else 0.0
		var arm: Node2D = visual_node(ARMS[hand])
		var sh: Vector2 = _shoulders[hand]
		arm.position = Vector2(sh.x * turn.facing, sh.y) + body_offset + lift
		arm.rotation = (node.position - arm.position).angle()
	var weapon: Node2D = visual_node("WeaponVisual")
	var holder: Node2D = socket(turn.weapon_hand)
	if weapon == null or holder == null:
		return
	if weapon.get_parent() != holder:
		weapon.reparent(holder, false)
	weapon.position = Vector2.ZERO
	weapon.rotation = 0.0


func attach_visual(name_or_alias: String, texture: Texture2D) -> Sprite2D:
	var visual: String = ALIASES.get(name_or_alias, name_or_alias)
	var node: Node2D = visual_node(visual)
	if node == null or texture == null:
		return null
	var sprite: Sprite2D = _visual_art.get(visual) as Sprite2D
	if sprite == null:
		sprite = Sprite2D.new()
		sprite.name = "Art"
		node.add_child(sprite)
		_visual_art[visual] = sprite
	sprite.texture = texture
	return sprite


func has_visual_art(visual: String) -> bool:
	return _visual_art.has(ALIASES.get(visual, visual))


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
	for visual: String in _visuals.keys():
		var spec: Array = VISUALS[visual]
		var vnode: Node2D = _visuals[visual]
		var anchor: Vector2 = spec[2]
		var ch: String = spec[1]
		var shift: Vector2 = Vector2.ZERO
		var turn: float = 0.0
		if visual == "WeaponVisual" and SOCKETS.values().has(str(vnode.get_parent().name)):
			continue
		if visual == "ChestVisual":
			anchor = _chest_anchor
		if motion != null:
			if visual == "ChestVisual":
				shift = motion.torso_offset() + motion.chest_offset()
			elif ch == "torso" or visual == "ArmorVisual":
				shift = motion.torso_offset()
			elif ch != "":
				shift = motion.offset(ch)
				turn = -motion.rotation(ch)
		vnode.position = Vector2(anchor.x * facing, anchor.y) + body_offset + shift
		vnode.rotation = turn
		var art: Sprite2D = _visual_art.get(visual) as Sprite2D
		if art != null:
			art.flip_h = facing < 0.0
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
