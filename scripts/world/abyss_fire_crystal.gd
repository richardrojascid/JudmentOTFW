class_name AbyssFireCrystal
extends Area2D

## Cristal de fuego único. Aparece tras la derrota real del Heraldo y se recoge con E.

const TEXTURE_PATH: String = "res://assets/herald_arena_v0161/derived/abyss_fire_crystal.png"

var _player_near: bool = false
var _collected: bool = false
var _sprite: Sprite2D
var _label: Label
var _prompt_layer: CanvasLayer
var _labels_hidden_for_prompt: bool = false


func _ready() -> void:
	add_to_group("abyss_crystal")
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	monitorable = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(36, 48)
	shape.shape = rect
	shape.position = Vector2(0, -20)
	add_child(shape)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_sprite = Sprite2D.new()
	_sprite.name = "CrystalSprite"
	if ResourceLoader.exists(TEXTURE_PATH):
		_sprite.texture = load(TEXTURE_PATH) as Texture2D
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.centered = true
	_sprite.position = Vector2(0, -22)
	var tex_h: float = 64.0
	if _sprite.texture != null:
		tex_h = maxf(_sprite.texture.get_height(), 1.0)
	_sprite.scale = Vector2.ONE * (56.0 / tex_h)
	_sprite.z_index = 4
	add_child(_sprite)
	if SettingsManager == null or SettingsManager.is_lights_enabled():
		var glow := PointLight2D.new()
		glow.name = "CrystalGlow"
		glow.texture = _glow_texture()
		glow.color = Color(1.0, 0.55, 0.22, 1)
		glow.energy = 0.7
		glow.texture_scale = 1.1
		glow.position = Vector2(0, -22)
		add_child(glow)
	# El aviso de recogida no vive en el mundo: ahí tapaba «Punto de respawn» y el sello.
	_label = Label.new()
	_label.name = "CrystalWorldPrompt"
	_label.visible = false
	add_child(_label)
	var save := SaveManager.read_save(0)
	if save.crystal_collected:
		queue_free()


func _process(delta: float) -> void:
	if _sprite != null:
		_sprite.position.y = -22.0 + sin(Time.get_ticks_msec() * 0.004) * 2.0
	if _player_near and not _collected and Input.is_action_just_pressed("interact"):
		_collect()
	# delta se usa para no dejar el parámetro sin leer en builds con avisos.
	if delta < 0.0:
		return


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("alia_marker"):
		_player_near = true
		_show_prompt()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("alia_marker"):
		_player_near = false
		if not _collected:
			_hide_prompt()


func _collect() -> void:
	if _collected:
		return
	var save := SaveManager.read_save(0)
	if save.crystal_collected:
		queue_free()
		return
	_collected = true
	save.crystal_collected = true
	save.crystal_pending = false
	save.ability_unlocked = true
	save.boss_defeated = true
	if not save.unlocked_abilities.has("abyss_flame"):
		save.unlocked_abilities.append("abyss_flame")
	SaveManager.write_save(save)
	AbilityUnlock.unlock("abyss_flame")
	if EventBus != null:
		EventBus.crystal_collected.emit()
	_hide_prompt_layer()
	_show_unlock_notice()
	queue_free()


func _exit_tree() -> void:
	if not _collected:
		_hide_prompt_layer()
		_restore_nearby_labels()


func _show_prompt() -> void:
	if _collected or _prompt_layer != null:
		return
	var host: Node = get_parent()
	if host == null:
		return
	_hide_nearby_labels()
	_prompt_layer = CanvasLayer.new()
	_prompt_layer.name = "CrystalPromptLayer"
	_prompt_layer.layer = 19
	var notice := Label.new()
	notice.name = "CrystalPromptNotice"
	notice.text = LocalizationService.t("crystal.prompt")
	notice.position = Vector2(70, 64)
	notice.size = Vector2(500, 28)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size", 8)
	notice.add_theme_color_override("font_color", Color(1.0, 0.78, 0.42))
	notice.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.04))
	notice.add_theme_constant_override("outline_size", 3)
	_prompt_layer.add_child(notice)
	host.add_child(_prompt_layer)


func _hide_prompt() -> void:
	_hide_prompt_layer()
	_restore_nearby_labels()


func _hide_prompt_layer() -> void:
	if _prompt_layer != null and is_instance_valid(_prompt_layer):
		_prompt_layer.queue_free()
	_prompt_layer = null


func _hide_nearby_labels() -> void:
	if not is_inside_tree():
		return
	_labels_hidden_for_prompt = true
	_hide_arena_labels()
	for node: Node in get_tree().get_nodes_in_group("respawn_point"):
		var marker := node.get_node_or_null("MarkerLabel") as CanvasItem
		if marker != null:
			marker.visible = false


func _restore_nearby_labels() -> void:
	if not _labels_hidden_for_prompt or not is_inside_tree():
		return
	_labels_hidden_for_prompt = false
	var arena := get_tree().get_first_node_in_group("herald_arena") as HeraldArena
	var combat_on := arena != null and arena.active
	for node: Node in get_tree().get_nodes_in_group("arena_world_labels"):
		(node as CanvasItem).visible = not combat_on
	for node: Node in get_tree().get_nodes_in_group("respawn_point"):
		var marker := node.get_node_or_null("MarkerLabel") as CanvasItem
		if marker != null:
			marker.visible = true


func _hide_arena_labels() -> void:
	if not is_inside_tree():
		return
	for node: Node in get_tree().get_nodes_in_group("arena_world_labels"):
		(node as CanvasItem).visible = false


func _glow_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	return texture


func _show_unlock_notice() -> void:
	var host: Node = get_parent()
	if host == null:
		return
	_hide_arena_labels()
	var layer := CanvasLayer.new()
	layer.name = "CrystalUnlockLayer"
	layer.layer = 20
	var notice := Label.new()
	notice.name = "CrystalUnlockNotice"
	notice.text = LocalizationService.t("crystal.unlocked")
	notice.position = Vector2(70, 64)
	notice.size = Vector2(500, 28)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size", 8)
	notice.add_theme_color_override("font_color", Color(1.0, 0.82, 0.48))
	notice.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.04))
	notice.add_theme_constant_override("outline_size", 3)
	layer.add_child(notice)
	host.add_child(layer)
	var tree := get_tree()
	var timer := tree.create_timer(2.8)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()
		if tree == null:
			return
		var arena := tree.get_first_node_in_group("herald_arena") as HeraldArena
		var combat_on := arena != null and arena.active
		for node: Node in tree.get_nodes_in_group("arena_world_labels"):
			(node as CanvasItem).visible = not combat_on
	)
