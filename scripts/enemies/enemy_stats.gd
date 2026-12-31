class_name EnemyStats
extends Resource

## Configuración editable de un arquetipo. Un enemigo nuevo reutiliza código y cambia datos.

@export var enemy_id: String = "condemned_soldier"
@export var display_name_key: String = "bestiary.soldier.name"
@export var max_health: int = 28
@export var damage: int = 10
@export var move_speed: float = 50.0
@export var chase_speed: float = 82.0
@export var detect_radius: float = 140.0
@export var attack_range: float = 36.0
## Distancia a la que un enemigo terrestre se detiene e inicia el ataque. 0 usa attack_range.
## El tamaño del golpe sigue saliendo de attack_range.
@export var engage_range: float = 0.0
@export var resistance: float = 0.0
@export var recovery_sec: float = 0.42
@export var stun_sec: float = 0.55
@export var soul_drop: int = 2
@export var patrol_distance: float = 72.0
@export var chase_limit: float = 180.0
@export var telegraph_sec: float = 0.35
@export var attack_active_sec: float = 0.18
@export var attack_cooldown_sec: float = 1.1
@export var combo_hits: int = 1
@export var block_chance: float = 0.0
@export var frontal_guard: float = 0.0
@export var flying: bool = false
@export var ranged: bool = false
@export var uses_line_of_sight: bool = true
@export var air_vulnerable: bool = false
@export var is_miniboss: bool = false
@export var is_dummy: bool = false
@export var phase2_health_ratio: float = 0.5
@export var texture_path: String = "res://assets/provisional/v013/sprites/enemy_soldier_provisional.png"
@export var portrait_path: String = "res://assets/provisional/v013/portraits/soldier_portrait_provisional.png"
@export var zone_id: String = "costa"
@export var behavior_key: String = "bestiary.soldier.behavior"
@export var description_key: String = "bestiary.soldier.desc"
@export var patterns: PackedStringArray = PackedStringArray(["melee"])
@export var vfx_id: String = "dark_impact"
@export var sfx_id: String = "provisional_none"
@export var body_size: Vector2 = Vector2(14, 26)
@export var sprite_offset: Vector2 = Vector2(0, -14)

@export_group("Arma")
## Zona del arma en el fotograma activo, mirando a la derecha y con origen en los pies.
## Vacía usa la caja genérica de attack_range.
@export var weapon_rect: Rect2 = Rect2()
## Distancia mínima que el enemigo procura guardar con ALIA mientras espera.
@export var min_spacing: float = 0.0
## Velocidad y duración de la picada.
@export var dive_speed: float = 200.0

@export_group("Orientación")
## Lado al que mira el arte principal: -1 izquierda, +1 derecha, 0 simétrico.
@export var sprite_native_facing: float = 1.0
## Lado al que mira el marcador de `texture_path` cuando falta el arte principal.
@export var fallback_native_facing: float = 1.0
## Zona muerta horizontal, en píxeles, antes de girar.
@export var facing_tolerance: float = 6.0
## Patrones que no bloquean la dirección porque no dependen de un lado.
@export var facing_free_patterns: PackedStringArray = PackedStringArray(["area", "shockwave", "bolt", "tentacles"])


static func for_id(enemy_id: String) -> EnemyStats:
	var path := "res://data/enemies/%s.tres" % enemy_id
	if ResourceLoader.exists(path):
		var loaded := load(path) as EnemyStats
		if loaded != null:
			return loaded
	return _builtin(enemy_id)


static func _builtin(enemy_id: String) -> EnemyStats:
	var stats := EnemyStats.new()
	stats.enemy_id = enemy_id
	if enemy_id == "condemned_soldier":
		stats.engage_range = 35.0
		stats.min_spacing = 24.0
		stats.weapon_rect = Rect2(8, -38, 36, 28)
		stats.telegraph_sec = 0.5
		stats.recovery_sec = 0.5
	match enemy_id:
		"winged_devourer":
			stats.display_name_key = "bestiary.winged.name"
			stats.max_health = 22
			stats.damage = 13
			stats.move_speed = 70.0
			stats.chase_speed = 118.0
			stats.detect_radius = 160.0
			stats.attack_range = 58.0
			stats.soul_drop = 3
			stats.flying = true
			stats.air_vulnerable = true
			stats.telegraph_sec = 0.5
			stats.attack_active_sec = 0.32
			stats.dive_speed = 230.0
			stats.min_spacing = 40.0
			stats.weapon_rect = Rect2(-2, -22, 26, 38)
			stats.recovery_sec = 0.55
			stats.texture_path = "res://assets/provisional/v013/sprites/enemy_winged_provisional.png"
			stats.portrait_path = "res://assets/provisional/v013/portraits/winged_portrait_provisional.png"
			stats.behavior_key = "bestiary.winged.behavior"
			stats.description_key = "bestiary.winged.desc"
			stats.patterns = PackedStringArray(["dive"])
			stats.body_size = Vector2(18, 16)
			stats.sprite_offset = Vector2(0, -10)
		"ruin_guardian":
			stats.display_name_key = "bestiary.guardian.name"
			stats.max_health = 72
			stats.damage = 22
			stats.move_speed = 26.0
			stats.chase_speed = 38.0
			stats.detect_radius = 150.0
			stats.attack_range = 52.0
			stats.engage_range = 44.0
			stats.min_spacing = 30.0
			stats.weapon_rect = Rect2(12, -36, 46, 36)
			stats.resistance = 0.15
			stats.soul_drop = 6
			stats.telegraph_sec = 0.62
			stats.recovery_sec = 0.7
			stats.attack_cooldown_sec = 1.8
			stats.frontal_guard = 0.55
			stats.uses_line_of_sight = true
			stats.texture_path = "res://assets/provisional/v013/sprites/enemy_guardian_provisional.png"
			stats.portrait_path = "res://assets/provisional/v013/portraits/guardian_portrait_provisional.png"
			stats.behavior_key = "bestiary.guardian.behavior"
			stats.description_key = "bestiary.guardian.desc"
			stats.patterns = PackedStringArray(["slam"])
			stats.body_size = Vector2(20, 32)
			stats.sprite_offset = Vector2(0, -17)
		"wandering_soul":
			stats.display_name_key = "bestiary.soul.name"
			stats.max_health = 18
			stats.damage = 11
			stats.move_speed = 42.0
			stats.chase_speed = 64.0
			stats.detect_radius = 170.0
			stats.attack_range = 120.0
			stats.soul_drop = 4
			stats.flying = true
			stats.ranged = true
			stats.telegraph_sec = 0.48
			stats.recovery_sec = 0.8
			stats.attack_cooldown_sec = 1.6
			stats.texture_path = "res://assets/provisional/v013/sprites/enemy_soul_provisional.png"
			stats.portrait_path = "res://assets/provisional/v013/portraits/soul_portrait_provisional.png"
			stats.behavior_key = "bestiary.soul.behavior"
			stats.description_key = "bestiary.soul.desc"
			stats.patterns = PackedStringArray(["bolt"])
			stats.body_size = Vector2(14, 18)
			stats.sprite_offset = Vector2(0, -10)
		"abyss_herald":
			stats.display_name_key = "bestiary.herald.name"
			stats.max_health = 140
			stats.damage = 16
			stats.move_speed = 36.0
			stats.chase_speed = 70.0
			stats.detect_radius = 220.0
			stats.attack_range = 64.0
			stats.resistance = 0.08
			stats.soul_drop = 18
			stats.telegraph_sec = 0.5
			stats.recovery_sec = 0.62
			stats.attack_cooldown_sec = 1.35
			stats.is_miniboss = true
			stats.chase_limit = 260.0
			stats.texture_path = "res://assets/provisional/v013/sprites/enemy_herald_provisional.png"
			stats.portrait_path = "res://assets/provisional/v013/portraits/herald_portrait_provisional.png"
			stats.behavior_key = "bestiary.herald.behavior"
			stats.description_key = "bestiary.herald.desc"
			stats.patterns = PackedStringArray(["melee", "area", "shockwave"])
			stats.body_size = Vector2(20, 36)
			stats.sprite_offset = Vector2(0, -20)
			stats.zone_id = "costa_herald_arena"
		"training_dummy":
			stats.display_name_key = "bestiary.dummy.name"
			stats.max_health = 160
			stats.damage = 0
			stats.move_speed = 0.0
			stats.chase_speed = 0.0
			stats.detect_radius = 0.0
			stats.soul_drop = 0
			stats.is_dummy = true
			stats.uses_line_of_sight = false
			stats.texture_path = "res://assets/provisional/v012/sprites/training_dummy_provisional.png"
			stats.portrait_path = "res://assets/provisional/v012/sprites/training_dummy_provisional.png"
			stats.behavior_key = "bestiary.dummy.behavior"
			stats.description_key = "bestiary.dummy.desc"
			stats.patterns = PackedStringArray()
		_:
			pass
	if enemy_id in ["condemned_soldier", "winged_devourer", "ruin_guardian", "wandering_soul", "abyss_herald"]:
		stats.sprite_native_facing = -1.0
	elif enemy_id == "training_dummy":
		stats.sprite_native_facing = 0.0
		stats.fallback_native_facing = 0.0
	return stats
