class_name PlayerMovementConfig
extends Resource

## Parámetros exportables del movimiento de ALIA. V0.1.2 añade planeo, aterrizaje y dash aéreo.

@export_group("Horizontal")
@export var move_speed: float = 110.0
@export var run_speed: float = 148.0
@export var run_threshold: float = 0.92
@export var ground_accel: float = 1200.0
@export var ground_decel: float = 1400.0
@export var air_accel: float = 780.0
@export var air_decel: float = 520.0
@export var air_control_multiplier: float = 0.82

@export_group("Salto")
@export var jump_velocity: float = -248.0
@export var double_jump_velocity: float = -220.0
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
@export var air_dash_speed: float = 250.0
@export var air_dash_duration: float = 0.13
@export var air_dashes_per_airtime: int = 1

@export_group("Planeo")
@export var glide_gravity_scale: float = 0.28
@export var glide_max_fall_speed: float = 78.0
@export var glide_horizontal_control: float = 0.7
@export var glide_max_duration: float = 1.6

@export_group("Aterrizaje")
@export var land_recovery_sec: float = 0.1
@export var land_speed_scale: float = 0.45
@export var land_min_fall_speed: float = 180.0

@export_group("Física")
@export var max_fall_speed: float = 520.0
@export var hurt_lock_sec: float = 0.22
@export var hurt_i_frames_sec: float = 0.45

@export_group("Locomoción orgánica")
## Fracción de la velocidad objetivo que se aplica en el primer cuadro desde reposo.
@export_range(0.0, 1.0) var start_impulse_ratio: float = 0.25
## Multiplicador de aceleración en el último tramo hasta la velocidad máxima.
@export var top_speed_accel_scale: float = 0.8
## Multiplicador de aceleración al invertir la dirección en el suelo.
@export var turn_accel_scale: float = 1.35
## Multiplicador de frenado en el último tramo, para asentar el peso.
@export var settle_decel_scale: float = 0.75
## Velocidad vertical absoluta que delimita el punto máximo del salto.
@export var apex_threshold: float = 55.0
## Escala de gravedad en el punto máximo mientras se mantiene el salto.
@export var apex_gravity_scale: float = 0.75
## Escala de gravedad durante la caída.
@export var fall_gravity_scale: float = 1.12
## Fracción final del dash en la que la velocidad se suaviza.
@export_range(0.0, 1.0) var dash_ease_ratio: float = 0.3
## Fracción de velocidad del dash al terminar el suavizado.
@export_range(0.3, 1.0) var dash_exit_scale: float = 0.7
