extends Node

## Música original de la Costa y del combate con el Heraldo.

const COAST_PATH := "res://assets/v0113/music/coast_apocalypse.wav"
const HERALD_PATH := "res://assets/v0113/music/herald_danger.wav"

var current_track: String = ""
var coast_starts: int = 0
var herald_starts: int = 0
var herald_stops: int = 0
var _player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "MusicPlayer"
	_player.volume_db = -10.0
	add_child(_player)
	if EventBus != null:
		EventBus.herald_arena_changed.connect(_on_arena)
	call_deferred("play_coast")


func _exit_tree() -> void:
	_release_music()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE or what == NOTIFICATION_EXIT_TREE:
		_release_music()


func _release_music() -> void:
	if _player == null:
		current_track = ""
		return
	_player.stop()
	_player.stream = null
	if is_instance_valid(_player) and _player.get_parent() == self:
		remove_child(_player)
	if is_instance_valid(_player):
		_player.free()
	_player = null
	current_track = ""
	# El hilo de audio suelta el WAV un instante después de stop.
	OS.delay_msec(80)


func play_coast() -> void:
	_play("coast", COAST_PATH)
	coast_starts += 1
	print("[Music] coast")


func play_herald() -> void:
	_play("herald", HERALD_PATH)
	herald_starts += 1
	print("[Music] herald")


func stop_herald() -> void:
	if current_track != "herald":
		return
	herald_stops += 1
	print("[Music] herald_stop")
	play_coast()


func _on_arena(active: bool) -> void:
	if active:
		play_herald()
	else:
		stop_herald()


func _play(track: String, path: String) -> void:
	if current_track == track and _player.playing:
		return
	if not ResourceLoader.exists(path):
		print("[Music] missing ", path)
		return
	var stream := load(path) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		# Sin loop_end el bucle queda en la muestra 0 y la pieza no avanza ni se oye.
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = maxi(int(round(wav.get_length() * float(wav.mix_rate))), 1)
	_player.stream = stream
	_player.play()
	current_track = track
	print("[Audio] music_play ", track)
