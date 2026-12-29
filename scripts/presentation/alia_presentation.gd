class_name AliaPresentation
extends Node2D

## Presentación visual de ALIA, separada de la lógica de combate.
## Estados: idle, walk, run, jump, fall, land, dash, attack, block, hurt, death, wings.

enum Appearance { BASE, EXPIACION, CONDENA }

const SHEET_PATH := "res://assets/provisional/v011/sprites/alia_sheet_provisional.png"
const FRAME_W := 16
const FRAME_H := 32
const FRAME_INDEX := {
	"idle": 0, "walk": 1, "run": 2, "jump": 3, "fall": 4, "land": 5,
	"dash": 6, "attack": 7, "block": 8, "hurt": 9, "dead": 10, "wings": 11,
}

@export var appearance: Appearance = Appearance.BASE
@export var owner_path: NodePath = NodePath("..")

@onready var body_sprite: Sprite2D = $BodySprite
@onready var wing_sprite: Sprite2D = $WingSprite
@onready var appearance_layer: Sprite2D = $AppearanceLayer
@onready var weapon_trail: Line2D = $WeaponTrail
@onready var feathers: GPUParticles2D = $FeatherParticles

var _owner: CharacterBody2D
var _visual_state: String = "idle"
var _land_timer: float = 0.0
var _was_on_floor: bool = true
var _trail_points: PackedVector2Array = PackedVector2Array()
var _sheet: Texture2D


func _ready() -> void:
	add_to_group("alia_presentation")
	_owner = get_node_or_null(owner_path) as CharacterBody2D
	if _owner == null:
		_owner = get_parent() as CharacterBody2D
	if ResourceLoader.exists(SHEET_PATH):
		_sheet = load(SHEET_PATH)
	_setup_sprite(body_sprite)
	_setup_sprite(wing_sprite)
	_setup_sprite(appearance_layer)
	if feathers != null:
		feathers.emitting = false
		if feathers.process_material == null:
			var mat := ParticleProcessMaterial.new()
			mat.particle_flag_disable_z = true
			mat.direction = Vector3(0, -1, 0)
			mat.spread = 70.0
			mat.initial_velocity_min = 12.0
			mat.initial_velocity_max = 28.0
			mat.gravity = Vector3(0, 30, 0)
			feathers.process_material = mat
	if weapon_trail != null:
		weapon_trail.clear_points()
	_apply_appearance()
	var combat := _combat()
	if combat != null:
		if combat.has_signal("attack_started"):
			combat.attack_started.connect(_on_attack_started)
		if combat.has_signal("attack_finished"):
			combat.attack_finished.connect(_on_attack_finished)


func set_appearance(next: Appearance) -> void:
	appearance = next
	_apply_appearance()


func appearance_name() -> String:
	return Appearance.keys()[appearance]


func visual_state() -> String:
	return _visual_state


func _process(delta: float) -> void:
	if _owner == null:
		return
	_land_timer = maxf(_land_timer - delta, 0.0)
	var on_floor := _owner.is_on_floor()
	if on_floor and not _was_on_floor:
		_land_timer = 0.12
		_burst_feathers(4)
	_was_on_floor = on_floor
	_visual_state = _resolve_state()
	_apply_frame(_visual_state)
	_update_facing()
	_update_trail()
	_update_wings(delta)


func _resolve_state() -> String:
	if _owner.has_method("get_move_state_name"):
		var move := str(_owner.call("get_move_state_name"))
		if move == "DEAD":
			return "dead"
		if move == "HURT":
			return "hurt"
		if move == "DASH":
			return "dash"
	var combat := _combat()
	if combat != null:
		if combat.has_method("is_blocking") and bool(combat.call("is_blocking")):
			return "block"
		if combat.has_method("is_attacking") and bool(combat.call("is_attacking")):
			return "attack"
	if _land_timer > 0.0:
		return "land"
	if not _owner.is_on_floor():
		return "jump" if _owner.velocity.y < 0.0 else "fall"
	var speed := absf(_owner.velocity.x)
	if speed > 72.0:
		return "run"
	if speed > 10.0:
		return "walk"
	return "idle"


func _apply_frame(state: String) -> void:
	if body_sprite == null or _sheet == null:
		return
	var idx: int = int(FRAME_INDEX.get(state, 0))
	var atlas := body_sprite.texture as AtlasTexture
	if atlas == null:
		atlas = AtlasTexture.new()
		atlas.atlas = _sheet
		body_sprite.texture = atlas
	atlas.region = Rect2(idx * FRAME_W, 0, FRAME_W, FRAME_H)
	if wing_sprite != null:
		var wing_atlas := wing_sprite.texture as AtlasTexture
		if wing_atlas == null:
			wing_atlas = AtlasTexture.new()
			wing_atlas.atlas = _sheet
			wing_sprite.texture = wing_atlas
		wing_atlas.region = Rect2(int(FRAME_INDEX["wings"]) * FRAME_W, 0, FRAME_W, FRAME_H)


func _setup_sprite(sprite: Sprite2D) -> void:
	if sprite == null:
		return
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.z_index = 2
	sprite.modulate = Color(1.15, 1.12, 1.08, 1)


func _update_facing() -> void:
	var facing := 1.0
	if _owner != null and _owner.has_method("get_facing_sign"):
		facing = float(_owner.call("get_facing_sign"))
	for sprite in [body_sprite, wing_sprite, appearance_layer]:
		if sprite != null:
			sprite.flip_h = facing < 0.0


func _update_wings(delta: float) -> void:
	if wing_sprite == null:
		return
	var flap := 0.0
	if _visual_state in ["jump", "fall", "dash", "wings"]:
		flap = sin(Time.get_ticks_msec() * 0.02) * 0.12
	wing_sprite.rotation = lerpf(wing_sprite.rotation, flap, clampf(delta * 8.0, 0.0, 1.0))
	wing_sprite.visible = true


func _update_trail() -> void:
	if weapon_trail == null:
		return
	var combat := _combat()
	var attacking := combat != null and combat.has_method("is_attacking") and bool(combat.call("is_attacking"))
	if not attacking:
		weapon_trail.clear_points()
		_trail_points.clear()
		return
	var facing := 1.0
	if _owner != null and _owner.has_method("get_facing_sign"):
		facing = float(_owner.call("get_facing_sign"))
	var tip := Vector2(14.0 * facing, -16.0)
	_trail_points.append(tip)
	while _trail_points.size() > 6:
		_trail_points.remove_at(0)
	weapon_trail.clear_points()
	for point in _trail_points:
		weapon_trail.add_point(point)


func _on_attack_started(_kind: StringName) -> void:
	_burst_feathers(3)
	if CombatVfx != null:
		CombatVfx.spawn_impact(global_position + Vector2(12, -16), Color(0.95, 0.85, 0.55, 0.8))


func _on_attack_finished(_kind: StringName) -> void:
	if weapon_trail != null:
		weapon_trail.clear_points()


func _burst_feathers(amount: int) -> void:
	if feathers == null:
		return
	if not SettingsManager.is_particles_enabled():
		return
	feathers.amount = maxi(1, int(float(amount) * SettingsManager.vfx_scale()))
	feathers.restart()
	feathers.emitting = true


func _apply_appearance() -> void:
	if appearance_layer == null:
		return
	match appearance:
		Appearance.EXPIACION:
			appearance_layer.texture = load("res://assets/provisional/v011/sprites/alia_expiacion_tint_provisional.png")
			appearance_layer.modulate = Color(1, 1, 1, 0.85)
			appearance_layer.visible = true
		Appearance.CONDENA:
			appearance_layer.texture = load("res://assets/provisional/v011/sprites/alia_condena_tint_provisional.png")
			appearance_layer.modulate = Color(1, 1, 1, 0.9)
			appearance_layer.visible = true
		_:
			appearance_layer.visible = false
	if body_sprite != null:
		match appearance:
			Appearance.EXPIACION:
				body_sprite.modulate = Color(1.05, 0.98, 0.82, 1)
			Appearance.CONDENA:
				body_sprite.modulate = Color(1.05, 0.78, 0.82, 1)
			_:
				body_sprite.modulate = Color(1.15, 1.12, 1.08, 1)


func _combat() -> Node:
	if _owner == null:
		return null
	return _owner.get_node_or_null("AliaCombat")
