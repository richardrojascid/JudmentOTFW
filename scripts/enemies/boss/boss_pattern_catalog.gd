class_name BossPatternCatalog
extends RefCounted

## Catálogo de patrones de jefe. Un jefe nuevo reutiliza estos identificadores o añade otro aquí.

const MELEE := "melee"
const AREA := "area"
const SHOCKWAVE := "shockwave"

const FIRE := "fire"
const TENTACLES := "tentacles"

const KNOWN := [MELEE, AREA, SHOCKWAVE, FIRE, TENTACLES]


static func is_boss_pattern(pattern: String) -> bool:
	return pattern in KNOWN


static func telegraph_color(pattern: String, phase: int) -> Color:
	var base := Color(1.0, 0.55, 0.18, 0.85)
	match pattern:
		AREA:
			base = Color(0.78, 0.32, 0.95, 0.8)
		SHOCKWAVE:
			base = Color(0.25, 0.85, 0.95, 0.85)
		FIRE:
			base = Color(1.0, 0.62, 0.12, 0.9)
		TENTACLES:
			base = Color(0.95, 0.18, 0.3, 0.9)
		_:
			base = Color(1.0, 0.42, 0.16, 0.88)
	if phase >= 2:
		base = base.lerp(Color(1.0, 0.2, 0.25, base.a), 0.35)
	return base
