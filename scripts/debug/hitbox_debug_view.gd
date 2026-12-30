class_name HitboxDebugView
extends Node2D

## Contorno de depuración de las hitboxes de ALIA. Apagado por defecto.
## Solo se enciende de forma explícita: F4 en builds de desarrollo o set_enabled(true).

const GROUP: StringName = &"hitbox_debug_view"

static var enabled_globally: bool = false

var enabled: bool = false
var source: Node


static func set_global(value: bool, tree: SceneTree) -> void:
	enabled_globally = value
	for node: Node in tree.get_nodes_in_group(GROUP):
		var view: HitboxDebugView = node as HitboxDebugView
		if view != null:
			view.set_enabled(value)


func _ready() -> void:
	add_to_group(GROUP)
	z_index = 30
	set_enabled(enabled_globally)


func set_enabled(value: bool) -> void:
	enabled = value
	visible = value
	set_process(value)
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


## Cajas que se dibujan en este cuadro. Vacío con la depuración apagada.
func visible_boxes() -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	if not enabled or source == null:
		return boxes
	for child: Node in source.get_children():
		var box: HitboxComponent = child as HitboxComponent
		if box == null or not box.active:
			continue
		var shape_node: CollisionShape2D = box.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node == null or not shape_node.shape is RectangleShape2D:
			continue
		var size: Vector2 = (shape_node.shape as RectangleShape2D).size
		boxes.append(Rect2(to_local(shape_node.global_position) - size * 0.5, size))
	return boxes


func _draw() -> void:
	for rect: Rect2 in visible_boxes():
		draw_rect(rect, Color(1.0, 0.8, 0.25, 0.9), false, 1.0)
