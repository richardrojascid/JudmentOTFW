class_name BossTelegraphView
extends Node2D

## Anticipación provisional dibujada en el mundo. Cada marca coincide con la zona de daño.

var pattern: String = ""
var phase: int = 1
var facing: float = 1.0
var reach: float = 72.0
var radius: float = 86.0
var showing: bool = false
var vulnerability_open: bool = false
var progress: float = 0.0
var melee_height: float = 44.0
var area_height: float = 40.0
var wave_range: float = 130.0
var fire_reach: float = 100.0
var fire_spread: float = 22.0
var strike_pattern: String = ""
var _strike_left: float = 0.0
var _strike_facing: float = 1.0
const STRIKE_SEC: float = 0.3


func _ready() -> void:
	z_index = 8
	visible = false


func configure(profile: BossFightProfile, aim: float) -> void:
	melee_height = profile.melee_height
	area_height = profile.area_height
	wave_range = profile.shockwave_range
	fire_spread = profile.fire_spread
	fire_reach = aim


func show_pattern(next_pattern: String, next_phase: int, facing_sign: float, melee_reach: float, area_radius: float) -> void:
	if not showing or next_pattern != pattern:
		progress = 0.0
	pattern = next_pattern
	phase = next_phase
	facing = facing_sign if facing_sign != 0.0 else facing
	reach = melee_reach
	radius = area_radius
	showing = true
	vulnerability_open = false
	visible = true
	queue_redraw()


func show_strike(next_pattern: String, facing_sign: float, melee_reach: float, area_radius: float) -> void:
	strike_pattern = next_pattern
	_strike_facing = facing_sign
	reach = melee_reach
	radius = area_radius
	_strike_left = STRIKE_SEC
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
	visible = _strike_left > 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _strike_left > 0.0:
		_strike_left = maxf(_strike_left - delta, 0.0)
		visible = _strike_left > 0.0 or showing or vulnerability_open
		queue_redraw()


func _zone(x0: float, x1: float, h: float, color: Color) -> void:
	var r: Rect2 = Rect2(minf(x0, x1), -h, absf(x1 - x0), h)
	draw_rect(r, Color(color, 0.12 + 0.12 * progress))
	draw_rect(r, Color(color, 0.55), false, 1.0)
	draw_line(Vector2(x0, -1.5), Vector2(x1, -1.5), Color(color, 0.4), 3.0)
	draw_line(Vector2(x0, -1.5), Vector2(lerpf(x0, x1, maxf(progress, 0.05)), -1.5), color, 3.0)


func _draw() -> void:
	var glow: float = maxf(SettingsManager.flash_scale(), 0.4)
	if _strike_left > 0.0:
		_draw_strike(_strike_left / STRIKE_SEC, glow)
	if vulnerability_open:
		_draw_open_guard(glow)
		_label_at("ABIERTA", Color(0.75, 0.98, 1.0, 1), -196.0)
		return
	if not showing:
		return
	var color := BossPatternCatalog.telegraph_color(pattern, phase)
	var label := "ZARPAZO"
	match pattern:
		BossPatternCatalog.AREA:
			label = "ÁREA"
			_zone(-radius, radius, area_height, color)
			draw_line(Vector2.ZERO + Vector2(0, -1.5), Vector2(-radius * progress, -1.5), color, 3.0)
		BossPatternCatalog.SHOCKWAVE:
			label = "ONDA"
			for side: float in [-1.0, 1.0]:
				_zone(0.0, wave_range * side, 21.0, color)
				for i in 4:
					var x: float = side * (24.0 + float(i) * 30.0)
					draw_polyline(PackedVector2Array([Vector2(x - 4 * side, -15), Vector2(x + 2 * side, -10), Vector2(x - 4 * side, -5)]), color, 1.5)
		BossPatternCatalog.FIRE:
			label = "FUEGO"
			var prep: Vector2 = CombatAssetCatalog.herald_mouth("fire_prep")
			prep.x *= facing
			var r: float = 4.0 + 12.0 * progress
			draw_circle(prep, r * 1.6, Color(1.0, 0.4, 0.1, 0.25 * glow))
			draw_circle(prep, r, Color(1.0, 0.6, 0.15, 0.55 * glow))
			draw_circle(prep, r * 0.45, Color(1.0, 0.9, 0.6, 0.8 * glow))
			var pts: PackedVector2Array = BossFireBreath.shape_points(CombatAssetCatalog.herald_mouth("offensive"), fire_reach, fire_spread)
			for i in pts.size():
				pts[i].x *= facing
			draw_colored_polygon(pts, Color(color, 0.1 + 0.15 * progress))
			pts.append(pts[0])
			draw_polyline(pts, Color(color, 0.6), 1.0)
			draw_line(Vector2((fire_reach - fire_spread * 0.7) * facing, -1.5), Vector2((fire_reach + fire_spread) * facing, -1.5), color, 3.0)
		BossPatternCatalog.TENTACLES:
			label = "TENTÁCULOS"
			draw_arc(Vector2(0, -60), 20.0 + 20.0 * progress, 0.0, TAU, 28, Color(color, 0.6), 2.0)
		_:
			_zone(0.0, reach * facing, melee_height, color)
			var tip := Vector2((reach - 2.0) * facing, -melee_height * 0.5)
			draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10.0 * facing, -7), tip + Vector2(-10.0 * facing, 7)]), color)
	_label(label, color)


## Fisuras y brasas sobre la armadura. No dibuja un aro ni un trazo de editor.
func _draw_open_guard(glow: float) -> void:
	var crack := Color(1.0, 0.58, 0.14, 0.98 * glow)
	var core := Color(1.0, 0.94, 0.62, 0.98 * glow)
	var shade := Color(0.06, 0.02, 0.02, 0.9 * glow)
	var cracks: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(-22, -108), Vector2(-16, -100), Vector2(-19, -92), Vector2(-13, -86)]),
		PackedVector2Array([Vector2(20, -106), Vector2(14, -98), Vector2(18, -90), Vector2(12, -84)]),
		PackedVector2Array([Vector2(-6, -118), Vector2(-1, -110), Vector2(4, -116), Vector2(2, -108)]),
		PackedVector2Array([Vector2(-14, -78), Vector2(-8, -70), Vector2(-11, -62), Vector2(-5, -56)]),
		PackedVector2Array([Vector2(12, -76), Vector2(7, -68), Vector2(11, -60), Vector2(5, -54)]),
		PackedVector2Array([Vector2(-2, -92), Vector2(3, -84), Vector2(-1, -76)]),
	]
	for path: PackedVector2Array in cracks:
		_draw_pixel_crack(path, shade, crack, core)
	var sparks: Array[Vector2] = [
		Vector2(-20, -102), Vector2(16, -100), Vector2(0, -114), Vector2(-10, -72), Vector2(9, -70), Vector2(1, -86),
	]
	for at: Vector2 in sparks:
		draw_rect(Rect2((at + Vector2(1, 1)).round(), Vector2(2, 2)), shade)
		draw_rect(Rect2(at.round(), Vector2(2, 2)), core)


func _draw_pixel_crack(path: PackedVector2Array, shade: Color, crack: Color, core: Color) -> void:
	for i in range(path.size() - 1):
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var steps: int = maxi(1, int(a.distance_to(b)))
		for s in steps + 1:
			var p: Vector2 = a.lerp(b, float(s) / float(steps))
			draw_rect(Rect2((p + Vector2(1, 1)).round(), Vector2(2, 2)), shade)
			draw_rect(Rect2(p.round(), Vector2(2, 2)), crack)
			if s == steps / 2:
				draw_rect(Rect2(p.round(), Vector2(2, 2)), core)


func _label(text: String, color: Color) -> void:
	_label_at(text, color, -150.0)


func _label_at(text: String, color: Color, y: float) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_string_outline(font, Vector2(-50, y), text, HORIZONTAL_ALIGNMENT_CENTER, 100, 10, 4, Color(0.05, 0.02, 0.05, 0.9))
	draw_string(font, Vector2(-50, y), text, HORIZONTAL_ALIGNMENT_CENTER, 100, 10, color)


func _draw_strike(a: float, glow: float) -> void:
	match strike_pattern:
		BossPatternCatalog.AREA:
			var w: float = radius * (1.0 - a * 0.6)
			draw_rect(Rect2(-w, -area_height, w * 2.0, area_height), Color(0.78, 0.32, 0.95, 0.3 * a * glow))
			draw_line(Vector2(-w, -2), Vector2(w, -2), Color(0.9, 0.6, 1.0, a), 4.0)
			for i in 9:
				var x: float = lerpf(-w, w, float(i) / 8.0)
				draw_line(Vector2(x, 0), Vector2(x, -area_height * (0.6 + 0.4 * float(i % 2))), Color(0.85, 0.5, 1.0, 0.7 * a), 2.0)
		BossPatternCatalog.SHOCKWAVE:
			draw_arc(Vector2.ZERO, 10.0 + 30.0 * (1.0 - a), PI, TAU, 16, Color(0.4, 0.95, 1.0, a), 3.0)
		_:
			for k in 3:
				var pts: PackedVector2Array = PackedVector2Array()
				var rr: float = reach - 14.0 - float(k) * 8.0
				for i in 11:
					var ang: float = lerpf(-1.3, 0.4, float(i) / 10.0)
					pts.append(Vector2((14.0 + cos(ang) * rr) * _strike_facing, -16.0 + sin(ang) * rr * 0.8))
				draw_polyline(pts, Color(1.0, 0.35, 0.25, 0.5 * a * glow), 5.0)
				draw_polyline(pts, Color(1.0, 0.8, 0.7, 0.8 * a), 1.5)
