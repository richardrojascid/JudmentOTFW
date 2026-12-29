extends Node

## VFX de combate reutilizables. Se conectan a eventos reales de hitbox, daño, bloqueo y muerte.

const SPARK_TEX := "res://assets/provisional/v011/particles/spark_provisional.png"
const SOUL_TEX := "res://assets/provisional/v011/sprites/soul_wisp_provisional.png"

var _host: Node2D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.combat_hit_landed.connect(_on_hit)
	EventBus.combat_blocked.connect(_on_block)
	EventBus.combat_countered.connect(_on_counter)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.enemy_vanished.connect(_on_enemy_vanished)
	EventBus.soul_collected.connect(_on_soul_collected)


func _ensure_host() -> Node2D:
	if _host != null and is_instance_valid(_host):
		return _host
	var scene := get_tree().current_scene
	if scene == null:
		return null
	var existing := scene.get_node_or_null("CombatVfxHost") as Node2D
	if existing != null:
		_host = existing
		return _host
	_host = Node2D.new()
	_host.name = "CombatVfxHost"
	_host.z_index = 18
	scene.add_child(_host)
	return _host


func spawn_impact(world_pos: Vector2, color: Color = Color(1.0, 0.82, 0.45, 1.0)) -> void:
	_burst(world_pos, color, 10, 0.28)


func spawn_block(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.7, 0.82, 0.95, 1.0), 8, 0.22)
	_shockwave(world_pos, Color(0.75, 0.85, 1.0, 0.7))


func spawn_counter(world_pos: Vector2) -> void:
	_burst(world_pos, Color(1.0, 0.92, 0.55, 1.0), 14, 0.32)
	_shockwave(world_pos, Color(1.0, 0.9, 0.4, 0.8))


func spawn_hurt(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.85, 0.2, 0.25, 1.0), 8, 0.24)


func spawn_vanish(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.55, 0.82, 0.95, 1.0), 16, 0.45, SOUL_TEX)
	_shockwave(world_pos, Color(0.5, 0.75, 0.9, 0.65))


func spawn_souls(world_pos: Vector2) -> void:
	_burst(world_pos, Color(0.6, 0.88, 1.0, 1.0), 8, 0.5, SOUL_TEX)


func _on_hit(world_pos: Vector2, _kind: StringName) -> void:
	spawn_impact(world_pos)


func _on_block(world_pos: Vector2) -> void:
	spawn_block(world_pos)


func _on_counter(world_pos: Vector2) -> void:
	spawn_counter(world_pos)


func _on_player_damaged(_amount: int, _health: int) -> void:
	var player := get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player != null:
		spawn_hurt(player.global_position + Vector2(0, -16))


func _on_enemy_vanished(world_pos: Vector2) -> void:
	spawn_vanish(world_pos)


func _on_soul_collected(_amount: int) -> void:
	var player := get_tree().get_first_node_in_group("alia_marker") as Node2D
	if player != null:
		spawn_souls(player.global_position + Vector2(0, -20))


func _burst(world_pos: Vector2, color: Color, amount: int, lifetime: float, texture_path: String = SPARK_TEX) -> void:
	var host := _ensure_host()
	if host == null:
		return
	var scale := SettingsManager.vfx_scale()
	if not SettingsManager.is_particles_enabled():
		scale *= 0.35
	var particles := GPUParticles2D.new()
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.amount = maxi(1, int(float(amount) * maxf(scale, 0.25)))
	particles.lifetime = lifetime
	particles.global_position = world_pos
	if ResourceLoader.exists(texture_path):
		particles.texture = load(texture_path)
	var mat := ParticleProcessMaterial.new()
	mat.particle_flag_disable_z = true
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 180.0
	mat.initial_velocity_min = 28.0
	mat.initial_velocity_max = 70.0
	mat.gravity = Vector3(0, 40, 0)
	mat.scale_min = 1.0
	mat.scale_max = 2.0
	mat.color = color
	particles.process_material = mat
	host.add_child(particles)
	particles.emitting = true
	get_tree().create_timer(lifetime + 0.15).timeout.connect(particles.queue_free)


func _shockwave(world_pos: Vector2, color: Color) -> void:
	var host := _ensure_host()
	if host == null:
		return
	var ring := ColorRect.new()
	ring.color = color
	ring.size = Vector2(8, 8)
	ring.global_position = world_pos - ring.size * 0.5
	host.add_child(ring)
	var tween := ring.create_tween()
	tween.tween_property(ring, "size", Vector2(28, 28), 0.18)
	tween.parallel().tween_property(ring, "global_position", world_pos - Vector2(14, 14), 0.18)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, 0.18)
	tween.tween_callback(ring.queue_free)
