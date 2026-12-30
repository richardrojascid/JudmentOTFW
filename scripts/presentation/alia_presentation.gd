class_name AliaPresentation
extends Node2D

## Presentación visual de ALIA, separada de la lógica de combate.
## V0.1.4 usa el atlas provisional de recuperación visual. No es animación final.

enum Appearance { BASE, EXPIACION, CONDENA }

const SHEET_PATH := "res://assets/provisional/v012/sprites/alia_sheet_provisional.png"
const FALLBACK_SHEET := "res://assets/provisional/v011/sprites/alia_sheet_provisional.png"
const FRAME_W := 16
const FRAME_H := 32
const FRAME_INDEX := {
	"idle": 0, "idle_alt": 1, "walk": 2, "run": 3, "jump": 4, "double_jump": 5,
	"fall": 6, "land": 7, "dash": 8, "glide": 9, "light_1": 10, "light_2": 11,
	"light_3": 12, "heavy": 13, "air": 14, "down": 15, "block": 16, "parry": 17,
	"counter": 18, "hurt": 19, "death": 20, "execute": 21, "transform": 22, "wings": 23,
}

@export var appearance: Appearance = Appearance.BASE
@export var owner_path: NodePath = NodePath("..")

@onready var body_sprite: Sprite2D = $BodySprite
@onready var wing_sprite: Sprite2D = $WingSprite
@onready var appearance_layer: Sprite2D = $AppearanceLayer
@onready var weapon_trail: Line2D = $WeaponTrail
@onready var feathers: GPUParticles2D = $FeatherParticles
@onready var hair_anchor: Node2D = $HairAnchor
@onready var cloth_anchor: Node2D = $ClothAnchor
@onready var wing_anchor: Node2D = $WingAnchor

var _owner: CharacterBody2D
var _visual_state: String = "idle"
var _land_timer: float = 0.0
var _was_on_floor: bool = true
var _trail_points: PackedVector2Array = PackedVector2Array()
var _sheet: Texture2D
var _hair_phase: float = 0.0
var _recovery: bool = false
var _recovery_atlas: Texture2D
var _frame_timer: float = 0.0
var _frame_index: int = 0
var _current_pose: String = "idle_0"


func _ready() -> void:
	add_to_group("alia_presentation")
	_owner = get_node_or_null(owner_path) as CharacterBody2D
	if _owner == null:
		_owner = get_parent() as CharacterBody2D
	_recovery = VisualRecoveryCatalog.is_ready()
	if _recovery:
		_recovery_atlas = VisualRecoveryCatalog.alia_atlas()
	if ResourceLoader.exists(SHEET_PATH):
		_sheet = load(SHEET_PATH)
	elif ResourceLoader.exists(FALLBACK_SHEET):
		_sheet = load(FALLBACK_SHEET)
	_setup_sprite(body_sprite)
	_setup_sprite(wing_sprite)
	_setup_sprite(appearance_layer)
	if _recovery:
		if wing_sprite != null:
			wing_sprite.visible = false
		if appearance_layer != null:
			appearance_layer.visible = false
		var marker := get_parent().get_node_or_null("MarkerLabel") as Label if get_parent() != null else null
		if marker != null:
			marker.offset_top = -78.0
			marker.offset_bottom = -62.0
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
		weapon_trail.z_index = 4
	_apply_appearance()
	var combat := _combat()
	if combat != null:
		if combat.has_signal("attack_started"):
			combat.attack_started.connect(_on_attack_started)
		if combat.has_signal("attack_finished"):
			combat.attack_finished.connect(_on_attack_finished)
	EventBus.alia_form_changed.connect(_on_form_changed)


func set_appearance(next: Appearance) -> void:
	appearance = next
	_apply_appearance()


func appearance_name() -> String:
	return Appearance.keys()[appearance]


func visual_state() -> String:
	return _visual_state


func current_pose() -> String:
	return _current_pose


func uses_visual_recovery() -> bool:
	return _recovery


func _process(delta: float) -> void:
	if _owner == null:
		return
	_land_timer = maxf(_land_timer - delta, 0.0)
	var on_floor := _owner.is_on_floor()
	if on_floor and not _was_on_floor:
		_land_timer = 0.12
		_burst_feathers(4)
	_was_on_floor = on_floor
	var next_state := _resolve_state()
	if next_state != _visual_state:
		_frame_index = 0
		_frame_timer = 0.0
	_visual_state = next_state
	if _visual_state in ["heavy", "light_1", "light_3"] and _combat() != null and _combat().has_method("get_attack_kind") and _combat().call("get_attack_kind") == &"heavy":
		_visual_state = _heavy_visual(_combat())
	_advance_recovery_frame(delta)
	_apply_frame(_visual_state)
	_update_facing()
	_update_trail()
	_update_wings(delta)
	_update_secondary_motion(delta)


func _resolve_state() -> String:
	if _owner.has_method("get_move_state_name"):
		var move := str(_owner.call("get_move_state_name"))
		if move == "DEAD":
			return "death"
		if move == "HURT":
			return "hurt"
		if move == "DASH":
			return "dash"
		if move == "GLIDE":
			return "glide"
		if move == "LAND" and _owner.is_on_floor():
			return "land"
	var combat := _combat()
	if combat != null:
		if combat.has_method("is_parrying") and bool(combat.call("is_parrying")):
			return "parry"
		if combat.has_method("is_blocking") and bool(combat.call("is_blocking")):
			return "block"
		if combat.has_method("is_attacking") and bool(combat.call("is_attacking")):
			return _combat_visual(combat)
	if _land_timer > 0.0 and _owner.is_on_floor():
		return "land"
	if not _owner.is_on_floor():
		if _owner.has_method("used_double_jump") and bool(_owner.call("used_double_jump")) and _owner.velocity.y < 0.0:
			return "double_jump"
		return "jump" if _owner.velocity.y < 0.0 else "fall"
	if _owner.has_method("is_running") and bool(_owner.call("is_running")):
		return "run"
	var speed := absf(_owner.velocity.x)
	if speed > 72.0:
		return "run"
	if speed > 10.0:
		return "walk"
	if _owner.has_method("idle_time") and float(_owner.call("idle_time")) > 2.4:
		return "idle_alt"
	return "idle"


func _heavy_visual(combat: Node) -> String:
	# No hay pose ascendente propia. Secuencia provisional sobre poses existentes.
	var progress := 0.0
	if combat.has_method("heavy_arc_progress"):
		progress = float(combat.call("heavy_arc_progress"))
	var phase := ""
	if combat.has_method("get_phase_name"):
		phase = str(combat.call("get_phase_name"))
	if phase == "WINDUP" or progress < 0.28:
		return "heavy"
	if progress < 0.62:
		return "light_1"
	return "light_3"


func _combat_visual(combat: Node) -> String:
	var kind := &""
	if combat.has_method("get_attack_kind"):
		kind = combat.call("get_attack_kind")
	match kind:
		&"light":
			var idx := 1
			if combat.has_method("get_combo_index"):
				idx = int(combat.call("get_combo_index"))
			return "light_%d" % clampi(idx, 1, 3)
		&"heavy":
			return _heavy_visual(combat)
		&"air":
			return "air"
		&"down":
			return "down"
		&"dash_attack":
			return "dash"
		&"counter":
			return "counter"
		&"execute":
			return "execute"
		_:
			return "light_1"


func _advance_recovery_frame(delta: float) -> void:
	if not _recovery:
		return
	var names := VisualRecoveryCatalog.alia_pose_names(_visual_state)
	if names.size() <= 1:
		_frame_index = 0
		return
	var step := 0.18 if _visual_state in ["idle", "idle_alt"] else 0.09
	_frame_timer += delta
	if _frame_timer >= step:
		_frame_timer = 0.0
		_frame_index = (_frame_index + 1) % names.size()


func _apply_frame(state: String) -> void:
	if body_sprite == null:
		return
	if _recovery and _recovery_atlas != null:
		var names := VisualRecoveryCatalog.alia_pose_names(state)
		_current_pose = names[_frame_index % names.size()]
		var pose := VisualRecoveryCatalog.alia_pose(_current_pose)
		VisualRecoveryCatalog.apply_pose_to_sprite(
			body_sprite,
			_recovery_atlas,
			pose,
			VisualRecoveryCatalog.alia_scale(),
			false,
			28.0
		)
		if wing_sprite != null:
			wing_sprite.visible = false
		return
	if _sheet == null:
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
	sprite.modulate = Color(1, 1, 1, 1) if _recovery else Color(1.15, 1.12, 1.08, 1)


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
	if _recovery:
		wing_sprite.visible = false
		return
	var flap := 0.0
	if _visual_state in ["jump", "double_jump", "fall", "dash", "glide", "wings", "transform"]:
		flap = sin(Time.get_ticks_msec() * 0.02) * 0.12
	wing_sprite.rotation = lerpf(wing_sprite.rotation, flap, clampf(delta * 8.0, 0.0, 1.0))
	wing_sprite.visible = true
	if wing_anchor != null:
		wing_anchor.rotation = wing_sprite.rotation


func _update_secondary_motion(delta: float) -> void:
	_hair_phase += delta * 6.0
	var sway := sin(_hair_phase) * 0.08
	if _owner != null:
		sway += clampf(-_owner.velocity.x * 0.0015, -0.12, 0.12)
	if hair_anchor != null:
		hair_anchor.rotation = lerpf(hair_anchor.rotation, sway, clampf(delta * 7.0, 0.0, 1.0))
	if cloth_anchor != null:
		cloth_anchor.rotation = lerpf(cloth_anchor.rotation, sway * 0.6, clampf(delta * 5.0, 0.0, 1.0))


func _update_trail() -> void:
	if weapon_trail == null:
		return
	var combat := _combat()
	var attacking := combat != null and combat.has_method("is_attacking") and bool(combat.call("is_attacking"))
	if not attacking:
		weapon_trail.clear_points()
		_trail_points.clear()
		weapon_trail.width = 2.0
		weapon_trail.default_color = Color(0.95, 0.86, 0.55, 0.7)
		return
	var facing := 1.0
	if _owner != null and _owner.has_method("get_facing_sign"):
		facing = float(_owner.call("get_facing_sign"))
	var heavy: bool = combat.has_method("get_attack_kind") and combat.call("get_attack_kind") == &"heavy"
	weapon_trail.clear_points()
	if heavy:
		# Estela provisional del tajo: el arco completo, de abajo hacia arriba, queda visible en cada cuadro.
		var progress := 0.0
		if combat.has_method("heavy_arc_progress"):
			progress = float(combat.call("heavy_arc_progress"))
		var reach := 34.0 if _recovery else 22.0
		var samples := 10
		for i in samples:
			var t := progress * float(i) / float(samples - 1)
			var arc := Vector2(lerpf(10.0, reach, t) * facing, lerpf(-2.0, -62.0, t))
			weapon_trail.add_point(arc)
		weapon_trail.width = 12.0
		weapon_trail.default_color = Color(0.55, 0.95, 1.0, 1.0)
		weapon_trail.z_index = 8
		_trail_points.clear()
		return
	var tip := Vector2((22.0 if _recovery else 14.0) * facing, -28.0 if _recovery else -16.0)
	_trail_points.append(tip)
	while _trail_points.size() > 6:
		_trail_points.remove_at(0)
	weapon_trail.width = 2.0
	weapon_trail.default_color = Color(0.95, 0.86, 0.55, 0.7)
	weapon_trail.z_index = 4
	for point in _trail_points:
		weapon_trail.add_point(point)


func _on_attack_started(kind: StringName) -> void:
	_burst_feathers(3)
	if CombatVfx != null:
		var tint := Color(0.95, 0.85, 0.55, 0.8)
		if appearance == Appearance.CONDENA:
			tint = Color(0.7, 0.2, 0.28, 0.85)
		elif appearance == Appearance.EXPIACION:
			tint = Color(1.0, 0.92, 0.7, 0.85)
		var origin := global_position + Vector2(18 if _recovery else 12, -28 if _recovery else -16)
		CombatVfx.spawn_impact(origin, tint)
		if kind == &"down":
			CombatVfx.spawn_down_wave(global_position)


func _on_attack_finished(_kind: StringName) -> void:
	if weapon_trail != null:
		weapon_trail.clear_points()


func _on_form_changed(_form_id: StringName) -> void:
	_visual_state = "transform"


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
	if _recovery:
		appearance_layer.visible = false
		if body_sprite != null:
			match appearance:
				Appearance.EXPIACION:
					body_sprite.modulate = Color(1.05, 0.98, 0.82, 1)
				Appearance.CONDENA:
					body_sprite.modulate = Color(1.05, 0.78, 0.82, 1)
				_:
					body_sprite.modulate = Color(1, 1, 1, 1)
		return
	match appearance:
		Appearance.EXPIACION:
			var exp_path := "res://assets/provisional/v012/sprites/alia_expiacion_tint_provisional.png"
			if not ResourceLoader.exists(exp_path):
				exp_path = "res://assets/provisional/v011/sprites/alia_expiacion_tint_provisional.png"
			appearance_layer.texture = load(exp_path)
			appearance_layer.modulate = Color(1, 1, 1, 0.85)
			appearance_layer.visible = true
		Appearance.CONDENA:
			var con_path := "res://assets/provisional/v012/sprites/alia_condena_tint_provisional.png"
			if not ResourceLoader.exists(con_path):
				con_path = "res://assets/provisional/v011/sprites/alia_condena_tint_provisional.png"
			appearance_layer.texture = load(con_path)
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
