class_name JudgmentConfig
extends Resource

## Valores provisionales del Juicio. El balance definitivo queda pendiente.

@export var meter_min: int = -100
@export var meter_max: int = 100
@export var expiacion_threshold: int = 25
@export var condena_threshold: int = -25
@export var liberate_delta: int = 30
@export var condemn_delta: int = -30
@export var absorb_delta: int = -20
@export var expiacion_damage_taken: float = 0.82
@export var expiacion_heal: int = 18
@export var expiacion_energy: float = 16.0
@export var condena_damage_dealt: float = 1.18
@export var condena_damage_taken: float = 1.08
@export var infernal_max: float = 100.0
@export var infernal_special_cost: float = 20.0
@export var special_damage: int = 22
@export var absorb_souls: int = 4
@export var liberate_souls: int = 2


static func load_default() -> JudgmentConfig:
	var path := "res://data/judgment/judgment_default.tres"
	if ResourceLoader.exists(path):
		var loaded := load(path) as JudgmentConfig
		if loaded != null:
			return loaded
	return JudgmentConfig.new()
