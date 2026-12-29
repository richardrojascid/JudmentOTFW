class_name AliaMarker
extends CharacterBody2D

## Marcador provisional de ALIA para validar física, cámara y colisiones.
## No implementa combate, habilidades ni el controlador definitivo.

@export var move_speed: float = 90.0
@export var jump_velocity: float = -220.0
@export var gravity: float = 640.0

@onready var marker_label: Label = $MarkerLabel
@onready var sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("alia_marker")
	if marker_label != null:
		marker_label.text = LocalizationService.t("alia.marker")
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	var direction: float = Input.get_axis("move_left", "move_right")
	velocity.x = direction * move_speed
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	move_and_slide()
	if sprite != null and direction != 0.0:
		sprite.flip_h = direction < 0.0
