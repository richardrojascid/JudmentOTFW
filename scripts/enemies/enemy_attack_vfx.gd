class_name EnemyAttackVfx
extends Node2D

## Aviso y trazo provisional del ataque de un enemigo común. Solo dibuja.

var enemy: EnemyBase
var height: float = 50.0
var _clock: float = 0.0
var _strike_left: float = 0.0
var _strike_side: float = 1.0
var _strike_kind: String = ""
var strikes_shown: int = 0
const STRIKE_SEC: float = 0.22


func setup(owner_enemy: EnemyBase, visual_height: float) -> void:
	enemy = owner_enemy
	height = visual_height
	z_index = 2
	enemy.combat.attack_started.connect(_on_attack)


func _on_attack(pattern: String) -> void:
	_strike_left = STRIKE_SEC
	_strike_side = enemy.combat.facing
	_strike_kind = pattern
	strikes_shown += 1
	CombatFeedback.play_sfx("boss_slam" if pattern == "slam" else "swing")


func is_warning() -> bool:
	return enemy != null and enemy.telegraph != null and enemy.telegraph.visible


func _process(delta: float) -> void:
	_clock += delta
	var was: bool = _strike_left > 0.0
	_strike_left = maxf(_strike_left - delta, 0.0)
	if was or is_warning() or _drawn:
		queue_redraw()


var _drawn: bool = false


func _draw() -> void:
	_drawn = false
	if enemy == null:
		return
	var glow: float = SettingsManager.flash_scale()
	var side: float = enemy.get_facing_sign()
	if is_warning():
		_drawn = true
		var t: float = enemy.brain.progress()
		var color: Color = Color(1.0, 0.55 - 0.3 * t, 0.2, 0.55 + 0.4 * t)
		var top: Vector2 = Vector2(0, -height - 24.0)
		var r: float = 3.0 + 2.0 * t
		draw_colored_polygon(PackedVector2Array([top + Vector2(0, -r * 1.4), top + Vector2(r, 0), top + Vector2(0, r * 1.4), top + Vector2(-r, 0)]), color)
		var rect: Rect2 = enemy.stats.weapon_rect
		if enemy.stats.ranged:
			var at: Vector2 = Vector2(12.0 * side, -12.0)
			draw_circle(at, 3.0 + 5.0 * t, Color(0.5, 0.8, 1.0, 0.3 + 0.4 * t))
			draw_arc(at, 12.0 - 6.0 * t, 0.0, TAU, 16, Color(0.7, 0.9, 1.0, 0.8), 1.0)
		elif enemy.stats.flying and enemy.sensors.target != null:
			var aim: Vector2 = to_local(enemy.sensors.target.global_position + Vector2(0, -14))
			draw_dashed_line(Vector2(0, -6), aim, Color(color, 0.25 + 0.4 * t), 1.5, 5.0)
		elif rect.has_area():
			var from: float = rect.position.x * side
			var to: float = rect.end.x * side
			draw_line(Vector2(from, -1), Vector2(to, -1), Color(color, 0.35), 2.0)
			draw_line(Vector2(from, -1), Vector2(lerpf(from, to, t), -1), color, 2.5)
			if t > 0.6:
				var glint: Vector2 = Vector2(-6.0 * side, -height * 0.95)
				var g: float = 5.0 * glow + 2.0
				draw_line(glint - Vector2(g, 0), glint + Vector2(g, 0), Color(1, 0.9, 0.7, 0.9), 1.0)
				draw_line(glint - Vector2(0, g), glint + Vector2(0, g), Color(1, 0.9, 0.7, 0.9), 1.0)
	if _strike_left > 0.0:
		_drawn = true
		var a: float = _strike_left / STRIKE_SEC
		var rect2: Rect2 = enemy.stats.weapon_rect
		match _strike_kind:
			"melee":
				var c: Vector2 = Vector2(10.0 * _strike_side, -26.0)
				var radius: float = maxf(rect2.end.x - 10.0, 20.0)
				var pts: PackedVector2Array = PackedVector2Array()
				for i in 11:
					var ang: float = lerpf(-1.5, 0.55, float(i) / 10.0)
					pts.append(c + Vector2(cos(ang) * radius * _strike_side, sin(ang) * radius * 0.75))
				draw_polyline(pts, Color(0.95, 0.35, 0.3, 0.45 * a), 5.0)
				draw_polyline(pts, Color(1.0, 0.85, 0.75, 0.8 * a * maxf(glow, 0.5)), 1.5)
			"slam":
				var hit: Vector2 = Vector2((rect2.end.x - 12.0) * _strike_side, 0)
				var spread: float = (1.0 - a) * 22.0 + 6.0
				draw_line(hit - Vector2(spread, 1), hit + Vector2(spread, -1), Color(1.0, 0.6, 0.3, a), 3.0)
				for i in 6:
					var dir: Vector2 = Vector2((float(i) - 2.5) / 2.5, -1.0 - float(i % 2) * 0.6)
					draw_circle(hit + dir * spread * 0.8, 2.0, Color(0.75, 0.65, 0.55, a))
			"dive":
				var back: Vector2 = -enemy.velocity.normalized()
				for i in 3:
					var o: Vector2 = Vector2(0, -16.0 + float(i) * 9.0)
					draw_line(o, o + back * 22.0, Color(0.8, 0.6, 1.0, 0.6 * a), 1.5)
