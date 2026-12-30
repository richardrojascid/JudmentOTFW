class_name JudgmentVisual
extends Node2D

## Efectos provisionales de Juicio. No sustituye los sprites de ALIA.

var state: String = "neutral"
var _pulse: float = 0.0
var _particles: CPUParticles2D


func _ready() -> void:
	z_index = 4
	_particles = CPUParticles2D.new()
	_particles.amount = 10
	_particles.lifetime = 0.7
	_particles.emitting = false
	_particles.direction = Vector2(0, -1)
	_particles.spread = 50.0
	_particles.initial_velocity_min = 8.0
	_particles.initial_velocity_max = 18.0
	_particles.gravity = Vector2(0, -6)
	add_child(_particles)
	if JudgmentSystem != null:
		apply_state(JudgmentSystem.state)
		if not JudgmentSystem.judgment_changed.is_connected(_on_judgment_changed):
			JudgmentSystem.judgment_changed.connect(_on_judgment_changed)


func _process(delta: float) -> void:
	_pulse += delta * 3.0
	queue_redraw()


func apply_state(next_state: String) -> void:
	state = next_state
	if _particles == null:
		return
	match state:
		"expiacion":
			_particles.color = Color(1.0, 0.92, 0.55, 0.85)
			_particles.emitting = true
		"condena":
			_particles.color = Color(0.85, 0.18, 0.22, 0.85)
			_particles.emitting = true
		_:
			_particles.emitting = false
	queue_redraw()


func _on_judgment_changed(_value: int, next_state: String) -> void:
	apply_state(next_state)


func _draw() -> void:
	if state == "neutral":
		return
	var aura := Color(1.0, 0.9, 0.55, 0.28) if state == "expiacion" else Color(0.75, 0.12, 0.18, 0.3)
	var wing := Color(1.0, 0.95, 0.7, 0.8) if state == "expiacion" else Color(0.55, 0.08, 0.12, 0.85)
	var blade := Color(1.0, 0.96, 0.75, 0.9) if state == "expiacion" else Color(0.95, 0.35, 0.28, 0.9)
	var radius := 16.0 + sin(_pulse) * 1.5
	draw_arc(Vector2(0, -16), radius, 0.0, TAU, 24, aura, 2.0)
	draw_line(Vector2(-4, -22), Vector2(-16, -30), wing, 2.0)
	draw_line(Vector2(4, -22), Vector2(16, -30), wing, 2.0)
	draw_line(Vector2(8, -10), Vector2(18, -4), blade, 2.0)
