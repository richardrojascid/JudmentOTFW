class_name BossTelegraphView
extends Node2D

## Anticipación provisional dibujada en el mundo. Cada patrón tiene una marca distinta.

var pattern: String = ""
var phase: int = 1
var facing: float = 1.0
var reach: float = 72.0
var radius: float = 86.0
var showing: bool = false
var vulnerability_open: bool = false


func _ready() -> void:
	z_index = 8
	visible = false


func show_pattern(next_pattern: String, next_phase: int, facing_sign: float, melee_reach: float, area_radius: float) -> void:
	pattern = next_pattern
	phase = next_phase
	facing = facing_sign if facing_sign != 0.0 else facing
	reach = melee_reach
	radius = area_radius
	showing = true
	vulnerability_open = false
	visible = true
	queue_redraw()


func show_vulnerability() -> void:
	showing = false
	vulnerability_open = true
	visible = true
	queue_redraw()


func hide_marks() -> void:
	showing = false
	vulnerability_open = false
	visible = false
	queue_redraw()


func _draw() -> void:
	if vulnerability_open:
		draw_arc(Vector2(0, -36), 42.0, 0.0, TAU, 32, Color(0.45, 0.95, 1.0, 0.95), 3.0)
		draw_string(ThemeDB.fallback_font, Vector2(-28, -92), "ABIERTA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.75, 0.98, 1.0, 1))
		return
	if not showing:
		return
	var color := BossPatternCatalog.telegraph_color(pattern, phase)
	var label := "CUERPO"
	match pattern:
		BossPatternCatalog.AREA:
			label = "ÁREA"
			draw_arc(Vector2(0, -20), radius, 0.0, TAU, 40, color, 4.0)
			draw_circle(Vector2(0, -20), radius, Color(color.r, color.g, color.b, 0.18))
		BossPatternCatalog.SHOCKWAVE:
			label = "ONDA"
			draw_line(Vector2(-radius * 1.6, 0), Vector2(radius * 1.6, 0), color, 5.0)
			draw_line(Vector2(-radius * 1.6, -16), Vector2(-radius * 1.6, 8), color, 3.0)
			draw_line(Vector2(radius * 1.6, -16), Vector2(radius * 1.6, 8), color, 3.0)
		_:
			var origin := Vector2(16.0 * facing, -18)
			var tip := Vector2(reach * facing, -18)
			draw_line(origin, tip, color, 6.0)
			draw_colored_polygon(
				PackedVector2Array([
					tip,
					tip + Vector2(-16.0 * facing, -12),
					tip + Vector2(-16.0 * facing, 12),
				]),
				color
			)
	draw_string(ThemeDB.fallback_font, Vector2(-22, -100), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
