class_name EnemyFacing
extends Node

## Orientación horizontal reutilizable para enemigos y jefes.
## Separa la dirección lógica (-1 izquierda, +1 derecha) de la dirección nativa del arte.
## Solo voltea sprites y anclajes registrados: nunca el cuerpo físico, los textos ni la interfaz.

signal facing_changed(direction: float)
signal lock_changed(is_locked: bool)

## Diferencia horizontal mínima, en píxeles, para girar hacia un objetivo.
@export var tolerance: float = 6.0
## Tolerancia usada justo antes de comprometer un ataque.
@export var commit_tolerance: float = 1.0
## Lado hacia el que mira el arte sin voltear: -1 izquierda, +1 derecha, 0 simétrico.
@export var native_facing: float = 1.0

var direction: float = 1.0
var locked: bool = false

var _sprites: Array[Sprite2D] = []
var _sprite_offsets: Array[float] = []
var _anchors: Array[Node2D] = []
var _anchor_offsets: Array[float] = []


func configure(native: float, turn_tolerance: float, initial: float = 1.0) -> void:
	native_facing = signf(native)
	tolerance = maxf(turn_tolerance, 0.0)
	direction = -1.0 if initial < 0.0 else 1.0
	locked = false
	apply_visual()


## Registra un sprite. `base_offset_x` es el offset del arte sin voltear.
func bind_sprite(sprite: Sprite2D) -> void:
	if sprite == null or _sprites.has(sprite):
		return
	_sprites.append(sprite)
	_sprite_offsets.append(sprite.offset.x)
	apply_visual()


## Cambia el offset de un sprite ya registrado, por ejemplo al cambiar de pose.
func set_sprite_offset(sprite: Sprite2D, base_offset_x: float) -> void:
	var i: int = _sprites.find(sprite)
	if i >= 0:
		_sprite_offsets[i] = base_offset_x
		apply_visual()


## Registra un anclaje de arma o efecto. `forward_x` es la distancia hacia delante.
func bind_anchor(anchor: Node2D, forward_x: float) -> void:
	if anchor == null or _anchors.has(anchor):
		return
	_anchors.append(anchor)
	_anchor_offsets.append(absf(forward_x))
	apply_visual()


## Gira hacia `dx` (objetivo.x - propio.x). Devuelve true si cambió la dirección.
func face_delta(dx: float, min_delta: float = -1.0) -> bool:
	var limit: float = tolerance if min_delta < 0.0 else min_delta
	if locked or absf(dx) <= limit or is_zero_approx(dx):
		return false
	return set_direction(signf(dx))


func face_target(origin_x: float, target_x: float) -> bool:
	return face_delta(target_x - origin_x)


func commit_towards(dx: float) -> bool:
	return face_delta(dx, minf(commit_tolerance, tolerance))


func set_direction(next: float) -> bool:
	if locked or is_zero_approx(next):
		return false
	var resolved: float = signf(next)
	if resolved == direction:
		return false
	direction = resolved
	apply_visual()
	facing_changed.emit(direction)
	return true


func lock() -> void:
	if locked:
		return
	locked = true
	lock_changed.emit(true)


func unlock() -> void:
	if not locked:
		return
	locked = false
	lock_changed.emit(false)


func reset(initial: float = 1.0) -> void:
	unlock()
	set_direction(initial)
	apply_visual()


func should_flip() -> bool:
	return native_facing != 0.0 and direction != native_facing


## Lado hacia el que mira realmente el sprite dibujado.
func visual_direction() -> float:
	if native_facing == 0.0:
		return direction
	if _sprites.is_empty() or not is_instance_valid(_sprites[0]):
		return direction
	return -native_facing if _sprites[0].flip_h else native_facing


func forward_offset(distance: float) -> float:
	return absf(distance) * direction


func apply_visual() -> void:
	var flip: bool = should_flip()
	for i in _sprites.size():
		var sprite: Sprite2D = _sprites[i]
		if not is_instance_valid(sprite):
			continue
		sprite.flip_h = flip
		# flip_h refleja la textura dentro de su rectángulo: hay que reflejar el offset del pivote.
		sprite.offset.x = -_sprite_offsets[i] if flip else _sprite_offsets[i]
	for i in _anchors.size():
		var anchor: Node2D = _anchors[i]
		if is_instance_valid(anchor):
			anchor.position.x = forward_offset(_anchor_offsets[i])
