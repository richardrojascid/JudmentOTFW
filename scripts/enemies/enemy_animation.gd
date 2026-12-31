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
var hit_flash: float = 0.0
var _hit_dir: float = 1.0
const HIT_FLASH_SEC: float = 0.14
## Pose actual del Heraldo: idle, fire_prep u offensive.
var herald_pose: String = "idle"
var _herald_time: float = 0.0
var _herald_fade: float = 0.0
var _herald_ghost: Sprite2D
var _herald_tilt: float = 0.0
var _herald_shift: float = 0.0
const HERALD_FADE_SEC: float = 0.12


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
	EnemyLighting.apply(sprite, "abyss_herald", true)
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
		EnemyLighting.apply(sprite, enemy_id)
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
	EnemyLighting.apply(sprite, enemy_id)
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
	if _recovery and is_inside_tree():
		EnemyLighting.sync(get_tree())
	if facing_controller != null:
		facing_controller.apply_visual()
	elif facing != 0.0:
		sprite.flip_h = facing < 0.0
	if frames != null:
		_animate_sheet(facing, state_name, delta)
	elif _herald_visual:
		_animate_herald(facing, state_name, delta)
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
	if _herald_visual:
		_tint_herald(state_name, delta)
	if hit_flash > 0.0:
		var k: float = hit_flash / HIT_FLASH_SEC
		hit_flash = maxf(hit_flash - delta, 0.0)
		# Tinte cálido moderado y sacudida breve; nunca un blanco opaco.
		var warm: Color = Color(1.6, 1.25, 1.1, sprite.modulate.a)
		sprite.modulate = sprite.modulate.lerp(warm, k * maxf(SettingsManager.flash_scale(), 0.3))
		sprite.position.x += (1.5 if _herald_visual else 2.5) * k * _hit_dir


func flash_hit(dir: float) -> void:
	hit_flash = HIT_FLASH_SEC
	_hit_dir = dir


func _herald_pose_for(state_name: String) -> String:
	var enemy: EnemyBase = host as EnemyBase
	if enemy == null or enemy.combat == null:
		return "idle"
	match state_name:
		"TELEGRAPH":
			var pattern: String = enemy.combat.announced_pattern
			if pattern == "melee":
				return "offensive" if enemy.brain.progress() > 0.6 else "idle"
			return "fire_prep"
		"ATTACK":
			return "offensive"
		"RECOVERY":
			return "offensive" if enemy.brain.progress() < 0.25 else "idle"
	return "idle"


func _herald_base_scale(pose: String) -> float:
	return HERALD_TARGET_HEIGHT / HERALD_CONTENT_HEIGHT if pose == "idle" else CombatAssetCatalog.herald_scale()


func show_herald_pose(pose: String) -> void:
	if pose == herald_pose:
		return
	var tex: Texture2D = load(HERALD_TEXTURE) as Texture2D if pose == "idle" else CombatAssetCatalog.herald_texture(pose)
	if tex == null:
		return
	if _herald_ghost == null:
		_herald_ghost = Sprite2D.new()
		_herald_ghost.name = "PoseFade"
		_herald_ghost.texture_filter = sprite.texture_filter
		host.add_child(_herald_ghost)
		host.move_child(_herald_ghost, sprite.get_index())
	_herald_ghost.texture = sprite.texture
	_herald_ghost.offset = sprite.offset
	_herald_ghost.flip_h = sprite.flip_h
	_herald_ghost.scale = sprite.scale
	_herald_ghost.position = sprite.position
	_herald_ghost.rotation = sprite.rotation
	_herald_ghost.material = sprite.material
	_herald_ghost.light_mask = sprite.light_mask
	_herald_ghost.visible = true
	_herald_fade = HERALD_FADE_SEC
	herald_pose = pose
	sprite.texture = tex
	sprite.offset = HERALD_TEX_SIZE * 0.5 - HERALD_PIVOT if pose == "idle" else CombatAssetCatalog.herald_offset(pose)
	if facing_controller != null:
		facing_controller.set_sprite_offset(sprite, sprite.offset.x)


func _intro_progress() -> float:
	var enemy: EnemyBase = host as EnemyBase
	if enemy == null or enemy.brain == null or enemy.boss_profile == null:
		return 1.0
	return clampf(1.0 - enemy.brain.timer / maxf(enemy.boss_profile.entrance_sec, 0.01), 0.0, 1.0)


## Respiración, paso y transiciones provisionales entre las tres poses disponibles.
func _animate_herald(facing: float, state_name: String, delta: float) -> void:
	show_herald_pose(_herald_pose_for(state_name))
	_herald_time += delta
	var speed: float = host.velocity.x
	var tilt: float = 0.0
	var shift: float = 0.0
	var lift: float = 0.0
	var grow: float = 1.0 + sin(_herald_time * 2.4) * 0.008
	match state_name:
		"INTRO":
			var t: float = ease(_intro_progress(), 0.4)
			grow = lerpf(0.94, 1.0, t)
			lift = lerpf(14.0, 0.0, t)
		"TELEGRAPH":
			tilt = -0.035
			shift = -5.0
			grow = 1.0
		"ATTACK":
			tilt = 0.04
			shift = 8.0
			grow = 1.0
		"STAGGER":
			tilt = -0.04
			shift = -4.0
		"RECOVERY":
			tilt = 0.02
			grow = 0.995 + sin(_herald_time * 6.0) * 0.008
		_:
			if absf(speed) > 4.0:
				_walked += absf(speed) * delta
				var step: float = _walked / 22.0
				lift = -absf(sin(step)) * 2.5
				tilt = 0.03 * signf(speed) * facing + sin(step) * 0.012
	var blend: float = clampf(delta * 14.0, 0.0, 1.0)
	_herald_tilt = lerpf(_herald_tilt, tilt * facing, blend)
	_herald_shift = lerpf(_herald_shift, shift * facing, blend)
	var s: float = _herald_base_scale(herald_pose) * grow
	sprite.scale = Vector2(s, s)
	sprite.rotation = _herald_tilt
	sprite.position = _base_position + Vector2(_herald_shift, lift)


func _tint_herald(state_name: String, delta: float) -> void:
	var color: Color = sprite.modulate.lerp(Color.WHITE, 0.55)
	if state_name == "INTRO":
		var t: float = _intro_progress()
		color = Color(0.35, 0.12, 0.18, 0.25).lerp(Color.WHITE, ease(t, 0.5))
	if _herald_ghost != null and _herald_ghost.visible:
		_herald_fade -= delta
		var k: float = clampf(_herald_fade / HERALD_FADE_SEC, 0.0, 1.0)
		_herald_ghost.modulate = Color(color.r, color.g, color.b, k)
		_herald_ghost.visible = k > 0.0
		color.a *= 1.0 - k * 0.7
	sprite.modulate = color


func finish_herald() -> void:
	if _herald_ghost != null:
		_herald_ghost.visible = false
