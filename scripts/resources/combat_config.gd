class_name CombatConfig
extends Resource

## Parámetros de combate v1 de ALIA (V0.1.0).

@export_group("Daño")
@export var light_damage: int = 8
@export var heavy_damage: int = 18
@export var air_attack_damage: int = 12

@export_group("Combo")
@export var combo_window_sec: float = 0.38
@export var light_hit_count: int = 3

@export_group("Tiempos")
@export var light_active_start: float = 0.06
@export var light_active_end: float = 0.14
@export var heavy_windup: float = 0.18
@export var heavy_active_end: float = 0.32
@export var air_active_start: float = 0.05
@export var air_active_end: float = 0.16

@export_group("Defensa")
@export var dodge_duration: float = 0.22
@export var dodge_i_frames: float = 0.2
@export var block_damage_reduction: float = 0.55
@export var counter_window_sec: float = 0.14
@export var counter_damage: int = 24

@export_group("Impacto")
@export var knockback_light: float = 120.0
@export var knockback_heavy: float = 200.0
@export var hitstop_sec: float = 0.045
@export var recovery_light: float = 0.12
@export var recovery_heavy: float = 0.28
@export var camera_shake_strength: float = 2.5