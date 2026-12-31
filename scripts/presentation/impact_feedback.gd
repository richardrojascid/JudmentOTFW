class_name ImpactFeedback
extends Node2D

## Efecto puntual de un contacto real: chispas, destello localizado, anillo o número de daño.

var kind: String = "hit"
var color: Color = Color.WHITE
var direction: float = 1.0
var strength: float = 1.0
var life: float = 0.22
var text: String = ""
var _age: float = 0.0
var _angles: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	add_to_group("impact_feedback")
	var count: int = maxi(3, int(7.0 * strength * maxf(SettingsManager.vfx_scale(), 0.4)))
	for i in count:
		_angles.append(randf_range(-1.1, 1.1))


func _process(delta: float) -> void:
	# Avanza en tiempo real para verse durante la congelación del impacto.
	_age += delta / maxf(Engine.time_scale, 0.05) * CombatFeedback.base_time_scale
	if _age >= life:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / life, 0.0, 1.0)
	var a: float = 1.0 - t
	var glow: float = SettingsManager.flash_scale()
	match kind:
		"hit", "hurt":
			draw_circle(Vector2.ZERO, (5.0 + 4.0 * t) * strength, Color(color, 0.35 * a * glow))
			var slash: Vector2 = Vector2(0.6 * direction, -0.8) * (9.0 + 6.0 * t) * strength
			draw_line(-slash, slash, Color(color, 0.85 * a), 2.0 * a + 0.5)
			for i in _angles.size():
				var d: Vector2 = Vector2(direction, 0).rotated(_angles[i])
				var r: float = (6.0 + 16.0 * t + float(i % 3) * 3.0) * strength
				draw_line(d * r * 0.55, d * r, Color(color, a), 1.5)
		"block":
			var base: float = 0.0 if direction > 0.0 else PI
			draw_arc(Vector2(-6.0 * direction, 0), 12.0 + 4.0 * t, base - 1.1, base + 1.1, 12, Color(color, a), 2.5)
			for i in 3:
				var d2: Vector2 = Vector2(direction, 0).rotated((float(i) - 1.0) * 0.7)
				draw_line(d2 * (8.0 + 6.0 * t), d2 * (12.0 + 8.0 * t), Color(color, a), 1.0)
		"evade":
			for i in 3:
				var y: float = (float(i) - 1.0) * 8.0
				draw_line(Vector2(-10 - 8 * t, y), Vector2(6 - 8 * t, y), Color(color, 0.6 * a), 1.5)
		"ring":
			draw_arc(Vector2.ZERO, lerpf(4.0, 16.0, t) * strength, 0.0, TAU, 24, Color(color, color.a * a), 1.5)
		"flash":
			draw_circle(Vector2.ZERO, 9.0 * strength, Color(color, color.a * a * 0.6))
		"number":
			var font: Font = ThemeDB.fallback_font
			var size: int = 10 if strength > 1.2 else 8
			var at: Vector2 = Vector2(-20 + direction * 6.0 * t, -14.0 * ease(t, 0.4))
			var alpha: float = clampf(a * 2.5, 0.0, 1.0)
			draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 40, size, 3, Color(0.05, 0.03, 0.06, alpha))
			draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, 40, size, Color(color, alpha))
