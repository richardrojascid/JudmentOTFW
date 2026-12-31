class_name EnemyAnimation
extends Node

## Presentación provisional: volteo, tinte de estado y lectura de vulnerabilidad.

var sprite: Sprite2D
var host: CharacterBody2D
const HERALD_TEXTURE := "res://assets/combat_hotfix_v0141/herald_of_the_abyss_idle.png"
const HERALD_TARGET_HEIGHT := 176.0
const HERALD_CONTENT_HEIGHT := 999.0
const HERALD_PIVOT := Vector2(680.0, 1006.0)
const HERALD_TEX_SIZE := Vector2(1536.0, 1024.0)

var _recovery: bool = false
var _herald_visual: bool = false
var _flying: bool = false
var _base_position: Vector2 = Vector2.ZERO
var _bob_phase: float = 0.0
var facing_controller: EnemyFacing
## Hoja de poses V0.1.9. Null en enemigos de una sola pose.
var frames: SpriteFrames
var clip: String = ""
var frame: int = 0
var visual_height: float = 0.0
var _stride: float = 32.0
var _walked: float = 0.0


func setup(owner_sprite: Sprite2D, owner_body: CharacterBody2D) -> void:
	sprite = owner_sprite
	host = owner_body
	if sprite != null:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_base_position = sprite.position


func apply_texture(path: String) -> void:
	if sprite == null or path.is_empty():
		return
	if ResourceLoader.exists(path):
		sprite.texture = load(path)


func apply_herald_visual() -> bool:
	if sprite == null or not ResourceLoader.exists(HERALD_TEXTURE):
		return false
	var texture := load(HERALD_TEXTURE) as Texture2D
	if texture == null:
		return false
	var scale_value := HERALD_TARGET_HEIGHT / HERALD_CONTENT_HEIGHT
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.centered = true
	sprite.scale = Vector2(scale_value, scale_value)
	sprite.offset = Vector2(HERALD_TEX_SIZE.x * 0.5 - HERALD_PIVOT.x, HERALD_TEX_SIZE.y * 0.5 - HERALD_PIVOT.y)
	sprite.position = Vector2.ZERO
	sprite.modulate = Color(1, 1, 1, 1)
	_herald_visual = true
	_recovery = true
	_flying = false
	_base_position = sprite.position
	return true


func uses_herald_visual() -> bool:
	return _herald_visual


func apply_visual_recovery(enemy_id: String, flying: bool, body_height: float) -> bool:
	if enemy_id == "abyss_herald":
		return apply_herald_visual()
	if sprite != null and _apply_sheet(enemy_id):
		return true
	if sprite == null or not VisualRecoveryCatalog.is_ready():
		return false
	var pose := VisualRecoveryCatalog.enemy_pose(enemy_id)
	var atlas := VisualRecoveryCatalog.enemy_atlas()
	if pose.is_empty() or atlas == null:
		return false
	VisualRecoveryCatalog.apply_pose_to_sprite(
		sprite,
		atlas,
		pose,
		VisualRecoveryCatalog.enemy_scale(pose),
		flying,
		body_height
	)
	_recovery = true
	_flying = flying
	_base_position = sprite.position
	visual_height = float(pose.get("target_height", body_height))
	return true


func _apply_sheet(enemy_id: String) -> bool:
	frames = CombatAssetCatalog.ground_frames(enemy_id)
	if frames == null:
		return false
	var info: Dictionary = CombatAssetCatalog.ground_enemy(enemy_id)
	var s: float = CombatAssetCatalog.ground_scale(enemy_id)
	visual_height = float(info["target_height"])
	_stride = float(info["stride"])
	sprite.centered = true
	sprite.scale = Vector2(s, s)
	sprite.offset = Vector2(0.0, -CombatAssetCatalog.ground_canvas(enemy_id).y * 0.5)
	sprite.position = Vector2.ZERO
	_recovery = true
	_flying = false
	_base_position = Vector2.ZERO
	show_clip("idle")
	return true


func has_sheet() -> bool:
	return frames != null


func show_clip(next: String, index: int = 0) -> void:
	clip = next
	frame = index
	sprite.texture = frames.get_frame_texture(next, index)


func _animate_sheet(facing: float, state_name: String, delta: float) -> void:
	var enemy: EnemyBase = host as EnemyBase
	var lean: float = 0.0
	match state_name:
		"TELEGRAPH":
			show_clip("windup")
		"ATTACK":
			show_clip("strike")
		"RECOVERY":
			show_clip("recover" if enemy.brain.progress() < 0.8 else "idle")
		"STAGGER":
			show_clip("recover")
			lean = -2.0
		_:
			var speed: float = host.velocity.x
			if absf(speed) > 4.0:
				# El ciclo avanza con la distancia recorrida; hacia atrás se invierte.
				_walked += speed * facing * delta
				var count: int = frames.get_frame_count("walk")
				show_clip("walk", posmod(floori(_walked / _stride * float(count)), count))
			else:
				show_clip("idle")
	sprite.position = _base_position + Vector2(lean * facing, 0.0)


func uses_visual_recovery() -> bool:
	return _recovery


func tick(facing: float, state_name: String, executable: bool, blocking: bool, vulnerable: bool, delta: float = 1.0 / 60.0) -> void:
	if sprite == null:
		return
	if facing_controller != null:
		facing_controller.apply_visual()
	elif facing != 0.0:
		sprite.flip_h = facing < 0.0
	if frames != null:
		_animate_sheet(facing, state_name, delta)
	elif _recovery:
		_bob_phase += 0.08
		var bob := sin(_bob_phase) * (2.0 if _flying else 0.6)
		var lean := 0.0
		if state_name == "TELEGRAPH":
			lean = -2.0
		elif state_name == "ATTACK":
			lean = 3.0
		elif state_name == "STAGGER":
			lean = -3.0
		sprite.position = _base_position + Vector2(lean * facing, bob)
		if _flying:
			# Inclinación provisional: se encabrita al avisar y baja el pico en la picada.
			var tilt: float = 0.0
			if state_name == "TELEGRAPH":
				tilt = -0.22
			elif state_name == "ATTACK" and host.velocity.length() > 20.0:
				tilt = clampf(atan2(host.velocity.y, absf(host.velocity.x)), -0.6, 0.6)
			sprite.rotation = lerpf(sprite.rotation, tilt * facing, 0.25)
	match state_name:
		"STAGGER":
			sprite.modulate = Color(1.2, 1.1, 0.55, 1)
		"TELEGRAPH":
			sprite.modulate = Color(1.15, 0.7, 0.45, 1)
		"RECOVERY":
			sprite.modulate = Color(0.75, 0.95, 1.15, 1) if vulnerable else Color(0.85, 0.85, 0.9, 1)
		"DEATH":
			sprite.modulate = Color(0.4, 0.4, 0.45, 0.7)
		_:
			sprite.modulate = Color(1, 1, 1, 1)
	if blocking:
		sprite.modulate = Color(0.75, 0.85, 1.05, 1)
	if frames != null and state_name in ["TELEGRAPH", "RECOVERY"]:
		# Con poses propias el tinte solo acompaña.
		sprite.modulate = sprite.modulate.lerp(Color.WHITE, 0.6)
	if executable and state_name != "TELEGRAPH":
		sprite.modulate = Color(1.15, 0.85, 0.55, 1)
