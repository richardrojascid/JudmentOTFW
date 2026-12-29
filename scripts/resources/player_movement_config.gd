class_name PlayerMovementConfig
extends Resource

## Parámetros exportables del movimiento de ALIA (V0.1.0).

@export_group("Horizontal")
@export var move_speed: float = 110.0
@export var ground_accel: float = 1200.0
@export var ground_decel: float = 1400.0
@export var air_accel: float = 780.0
@export var air_decel: float = 520.0
@export var air_control_multiplier: float = 0.82

@export_group("Salto")
@export var jump_velocity: float = -248.0
@export var gravity: float = 680.0
@export var jump_cut_multiplier: float = 0.42
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.11
@export var floor_snap_pixels: float = 4.0
@export var max_air_jumps: int = 1

@export_group("Dash")
@export var dash_speed: float = 280.0
@export var dash_duration: float = 0.14
@export var dash_cooldown: float = 0.55

@export_group("Física")
@export var max_fall_speed: float = 520.0