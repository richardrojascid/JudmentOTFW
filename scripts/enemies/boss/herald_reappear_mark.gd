extends Node2D

## Aviso visible del punto de reaparición del Heraldo.


func _draw() -> void:
	draw_arc(Vector2(0, -4), 16.0, 0.0, TAU, 24, Color(1.0, 0.35, 0.22, 0.9), 2.0)
	draw_circle(Vector2(0, -4), 4.0, Color(1.0, 0.55, 0.25, 0.8))


func _process(_delta: float) -> void:
	queue_redraw()
