class_name WeatherConfig
extends Resource

## Clima reutilizable para los nueve infiernos. Intensidades 0–1.

@export var preset_id: String = "costa_storm"
@export var rain: float = 0.0
@export var fog: float = 0.0
@export var ash: float = 0.0
@export var snow: float = 0.0
@export var wind: float = 0.0
@export var lightning: float = 0.0
@export var magic: float = 0.0
@export var souls: float = 0.0
@export var lighting_tint: Color = Color(0.68, 0.6, 0.72, 1.0)
@export var transition_sec: float = 1.2
