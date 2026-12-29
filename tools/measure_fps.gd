extends Node

## Mide FPS en la sala Costa durante ~3 s (adjuntar como hijo del runner).

const SAMPLE_FRAMES := 180

var _frames: int = 0


func _ready() -> void:
	set_process(true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fps-profile="):
			SettingsManager.apply_profile(arg.substr("--fps-profile=".length()))


func _process(_delta: float) -> void:
	_frames += 1
	if _frames < SAMPLE_FRAMES:
		return
	var fps := Engine.get_frames_per_second()
	print("[fps_sample] frames=%d fps=%d renderer=%s profile=%s" % [
		SAMPLE_FRAMES,
		fps,
		ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		SettingsManager.current_profile_id,
	])
	get_tree().quit(0)