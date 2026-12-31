extends Node

## Hitstop breve y sacudida de cámara configurable. V0.1.2 respeta reducción de sacudida.

@export var shake_enabled: bool = true
@export var shake_scale: float = 1.0

## Escala base fuera del hitstop. Solo los laboratorios la cambian.
var base_time_scale: float = 1.0
var _hitstop_remaining: float = 0.0
var _shake_remaining: float = 0.0
var _shake_duration: float = 0.12
var _shake_strength: float = 0.0
var _camera_base: Vector2 = Vector2.ZERO
var _shaking: bool = false
## Efectos sintetizados provisionales. V0.1.13 añade pasos, esfuerzo y voces de criatura.
const SFX_DIR: String = "res://assets/provisional/v019_sfx/"
const SFX_DIR_V0113: String = "res://assets/v0113/sfx/"
const SFX_PROVISIONAL: bool = true
@export var sfx_volume_db: float = -3.0
var play_log: PackedStringArray = PackedStringArray()
## Multiplicador global de la congelación de impacto.
@export var hitstop_scale: float = 1.0
var sfx_counts: Dictionary = {}
var last_sfx: String = ""
var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_next: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_sfx_players.append(player)


func sfx_stream(id: String) -> AudioStream:
	if not _sfx_cache.has(id):
		var path: String = SFX_DIR + id + ".wav"
		if not ResourceLoader.exists(path):
			path = SFX_DIR_V0113 + id + ".wav"
		_sfx_cache[id] = load(path) as AudioStream if ResourceLoader.exists(path) else null
	return _sfx_cache[id]


func play_sfx(id: String, pitch_jitter: float = 0.06) -> void:
	var stream: AudioStream = sfx_stream(id)
	if stream == null:
		return
	last_sfx = id
	sfx_counts[id] = int(sfx_counts.get(id, 0)) + 1
	play_log.append(id)
	if play_log.size() > 80:
		play_log.remove_at(0)
	print("[Audio] sfx ", id, " count=", sfx_counts[id], " playing=", true)
	var player: AudioStreamPlayer = _sfx_players[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_players.size()
	player.stream = stream
	player.volume_db = sfx_volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func sfx_count(id: String) -> int:
	return int(sfx_counts.get(id, 0))


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _sfx_players:
		if player != null:
			player.stop()
			player.stream = null
	_sfx_cache.clear()


func _process(delta: float) -> void:
	if _hitstop_remaining > 0.0:
		# El delta de _process ya viene escalado. El hitstop se mide en tiempo real para no alargar el ataque.
		var real_delta := delta / maxf(Engine.time_scale, 0.001)
		_hitstop_remaining = maxf(_hitstop_remaining - real_delta, 0.0)
		Engine.time_scale = 0.05 if _hitstop_remaining > 0.0 else base_time_scale
	elif Engine.time_scale != base_time_scale:
		Engine.time_scale = base_time_scale
	_apply_camera_shake(delta)


func request_hitstop(duration_sec: float) -> void:
	duration_sec *= hitstop_scale
	if duration_sec <= 0.0:
		return
	_hitstop_remaining = maxf(_hitstop_remaining, duration_sec)


func request_camera_shake(strength: float, duration_sec: float = 0.12) -> void:
	if not shake_enabled:
		return
	if SettingsManager != null and SettingsManager.reduce_camera_shake:
		return
	_shake_strength = maxf(_shake_strength, strength * shake_scale)
	_shake_remaining = maxf(_shake_remaining, duration_sec)
	_shake_duration = maxf(duration_sec, 0.04)
	var cam := _find_camera()
	if cam != null and not _shaking:
		_camera_base = cam.offset
	_shaking = true


func is_hitstop_active() -> bool:
	return _hitstop_remaining > 0.0


func _apply_camera_shake(delta: float) -> void:
	var cam := _find_camera()
	if cam == null:
		return
	if _shake_remaining > 0.0:
		_shake_remaining = maxf(_shake_remaining - delta, 0.0)
		var t := _shake_remaining
		var amp := _shake_strength * (t / _shake_duration)
		cam.offset = _camera_base + Vector2(randf_range(-amp, amp), randf_range(-amp * 0.45, amp * 0.45))
	else:
		_shaking = false
		cam.offset = _camera_base
		_shake_strength = 0.0


func _find_camera() -> Camera2D:
	return get_tree().get_first_node_in_group("follow_camera") as Camera2D
