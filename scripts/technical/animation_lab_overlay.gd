class_name AnimationLabOverlay
extends Node2D

## Dibuja pivotes, anclajes y cajas de colisión en AnimationLab.

var show_pivots: bool = true
var show_hitboxes: bool = false
var pivots: Array[Vector2] = []
var anchors: Array[Vector2] = []
var boxes: Array[Rect2] = []
var box_colors: Array[Color] = []
## Depuración del giro: anclajes de ambas manos, hoja lógica y región del pecho.
var show_hands: bool = false
var hands: Array[Dictionary] = []


func _ready() -> void:
	z_index = 40


func clear() -> void:
	pivots.clear()
	anchors.clear()
	boxes.clear()
	box_colors.clear()
	hands.clear()


func add_box(rect: Rect2, color: Color) -> void:
	boxes.append(rect)
	box_colors.append(color)


func _draw() -> void:
	if show_hitboxes:
		for i in boxes.size():
			var color: Color = box_colors[i]
			draw_rect(boxes[i], Color(color.r, color.g, color.b, 0.18), true)
			draw_rect(boxes[i], color, false, 1.0)
	if show_hands:
		for h: Dictionary in hands:
			var c: Rect2 = h["chest"]
			var ring: PackedVector2Array = PackedVector2Array()
			for i in 25:
				ring.append(c.get_center() + Vector2.from_angle(TAU * i / 24.0) * c.size * 0.5)
			draw_polyline(ring, Color(1, 1, 1, 0.7), 0.5)
			var armed: Vector2 = h["armed"]
			var free: Vector2 = h["free"]
			draw_line(armed, armed + Vector2.from_angle(float(h["angle"])) * 24.0, Color(0.4, 0.85, 1.0), 0.8)
			draw_circle(armed, 1.8, Color(1.0, 0.6, 0.2))
			draw_circle(free, 1.8, Color(0.9, 0.4, 1.0))
	if show_pivots:
		for point: Vector2 in anchors:
			draw_rect(Rect2(point.round() - Vector2.ONE, Vector2(3, 3)), Color(0.4, 1.0, 0.7, 0.95))
		for point: Vector2 in pivots:
			var p: Vector2 = point.round()
			draw_line(p + Vector2(-6, 0), p + Vector2(6, 0), Color(1.0, 0.3, 0.6), 1.0)
			draw_line(p + Vector2(0, -6), p + Vector2(0, 6), Color(1.0, 0.3, 0.6), 1.0)
