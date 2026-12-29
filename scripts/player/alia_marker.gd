class_name AliaMarker
extends CharacterBody2D

## Controlador provisional de ALIA (V0.0.2): coyote time, jump buffer y colisiones revisadas.
## No implementa combate, habilidades ni el controlador definitivo.

@export var move_speed: float = 90.0
@export var jump_velocity: float = -220.0
@export var gravity: float = 640.0
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.1
@export var floor_snap_pixels: float = 4.0

@onready var marker_label: Label = $MarkerLabel
@onready var sprite: Sprite2D = $Sprite2D

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _facing: float = 1.0


func _ready() -> void:
	add_to_group("alia_marker")
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = floor_snap_pixels
	if marker_label != null:
		marker_label.text = LocalizationService.t("alia.marker")
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	var was_on_floor := is_on_floor()
	if was_on_floor:
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(_jump_buffer_timer - delta, 0.0)

	if not is_on_floor():
		velocity.y += gravity * delta
	else:
		if velocity.y > 0.0:
			velocity.y = 0.0

	var direction: float = Input.get_axis("move_left", "move_right")
	velocity.x = direction * move_speed
	if direction != 0.0:
		_facing = signf(direction)

	var can_jump := _coyote_timer > 0.0
	if _jump_buffer_timer > 0.0 and can_jump:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0

	move_and_slide()
	_resolve_one_way_platforms()

	if sprite != null and _facing != 0.0:
		sprite.flip_h = _facing < 0.0


func get_facing_sign() -> float:
	return _facing


func get_horizontal_speed() -> float:
	return velocity.x


## Evita que ALIA se quede enganchada en bordes superiores de plataformas al saltar desde abajo.
func _resolve_one_way_platforms() -> void:
	if velocity.y >= 0.0:
		return
	for i in range(get_slide_collision_count()):
		var collision := get_slide_collision(i)
		if collision == null:
			continue
		var normal := collision.get_normal()
		if normal.y < -0.5:
			position += collision.get_remainder()
			velocity.y = 0.0