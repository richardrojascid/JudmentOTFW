class_name CombatConfig
extends Resource

## Parámetros de combate de ALIA. V0.1.2: combo, parry, descendente, ejecución y buffers.

@export_group("Daño")
@export var light_damage: int = 8
@export var light_damage_2: int = 9
@export var light_damage_3: int = 13
@export var heavy_damage: int = 18
@export var air_attack_damage: int = 12
@export var down_attack_damage: int = 16
@export var dash_attack_damage: int = 10
@export var execute_damage: int = 40
@export var counter_damage: int = 24
@export var mash_damage_scale: float = 0.7
@export var mash_interval_sec: float = 0.09

@export_group("Combo")
## Margen para continuar el combo una vez terminado el golpe anterior.
@export var combo_window_sec: float = 0.3
## Tiempo de recuperación que debe verse antes de encadenar el siguiente ligero.
@export var combo_chain_delay_sec: float = 0.08
@export var light_hit_count: int = 3
@export var input_buffer_sec: float = 0.14

@export_group("Tiempos ligeros")
@export var light_active_start: float = 0.06
@export var light_active_end: float = 0.14
@export var light2_active_start: float = 0.05
@export var light2_active_end: float = 0.13
@export var light3_active_start: float = 0.08
@export var light3_active_end: float = 0.18

@export_group("Tiempos pesado y aéreo")
@export var heavy_windup: float = 0.18
@export var heavy_active_end: float = 0.32
@export var air_active_start: float = 0.05
@export var air_active_end: float = 0.16
@export var down_active_start: float = 0.04
@export var down_active_end: float = 0.2
@export var dash_attack_start: float = 0.02
@export var dash_attack_end: float = 0.12
@export var execute_windup: float = 0.08
@export var execute_active_end: float = 0.22

@export_group("Cancelación y recuperación")
## Recuperación compartida por aéreo, dash ofensivo y contraataque.
@export var recovery_light: float = 0.12
## Recuperación de los golpes 1 y 2 del combo ligero.
@export var recovery_light_combo: float = 0.24
@export var recovery_light_3: float = 0.3
@export var recovery_heavy: float = 0.28
@export var recovery_down: float = 0.22
@export var recovery_execute: float = 0.3
@export var cancel_window_start: float = 0.04

@export_group("Defensa")
@export var dodge_duration: float = 0.22
@export var dodge_i_frames: float = 0.2
@export var block_damage_reduction: float = 0.55
@export var parry_window_sec: float = 0.12
@export var counter_window_sec: float = 0.28
@export var block_move_scale: float = 0.25

@export_group("Impacto")
@export var knockback_light: float = 120.0
## Empuje de los golpes 1 y 2: mantiene al enemigo al alcance del siguiente.
@export var knockback_light_chain: float = 16.0
@export var knockback_heavy: float = 200.0
@export var knockback_down: float = 40.0
@export var hitstop_sec: float = 0.045
## Congelación breve al conectar el ataque pesado, en segundos reales.
@export_range(0.0, 0.2, 0.005) var hitstop_heavy_sec: float = 0.07
## Fracción de camera_shake_strength aplicada al conectar el ataque pesado.
@export_range(0.0, 2.0, 0.05) var heavy_impact_shake_scale: float = 0.8
@export var stun_light_sec: float = 0.12
@export var stun_heavy_sec: float = 0.28
@export var camera_shake_strength: float = 2.5

@export_group("Alcance")
@export var light_reach: float = 14.0
@export var heavy_reach: float = 16.0
@export var air_reach: float = 12.0
@export var down_reach: float = 4.0
@export var execute_reach: float = 44.0
@export var execute_health_ratio: float = 0.32

@export_group("Energía")
@export var cost_heavy: float = 8.0
@export var cost_down: float = 6.0
@export var cost_dash_attack: float = 10.0
@export var cost_execute: float = 16.0
@export var cost_glide_per_sec: float = 4.0
