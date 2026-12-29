extends Node

## Indicador visible de versión, rama y commit durante el desarrollo.
## Prioridad: metadatos de .git, luego el ejecutable git, luego data/build_stamp.txt.

const STAMP_PATH: String = "res://data/build_stamp.txt"

var version: String = ""
var branch: String = "desconocida"
var commit: String = "desconocido"
var source: String = "desconocido"

var _label: Label


func _ready() -> void:
	version = App.GAME_VERSION
	_resolve_identity()
	_spawn_overlay()
	_apply_window_title()
	print("[Build] V%s | rama=%s | commit=%s | origen=%s" % [version, branch, commit, source])


func display_text() -> String:
	return "V%s  |  %s  |  %s" % [version, branch, commit]


func _resolve_identity() -> void:
	if _read_git_metadata():
		source = "git-metadata"
		return
	var root := ProjectSettings.globalize_path("res://")
	var git_branch := _git_output(root, PackedStringArray(["rev-parse", "--abbrev-ref", "HEAD"]))
	var git_commit := _git_output(root, PackedStringArray(["rev-parse", "--short=7", "HEAD"]))
	if git_branch != "" and git_commit != "":
		branch = git_branch
		commit = git_commit
		source = "git"
		return
	if _read_stamp():
		source = "stamp"
		return
	source = "sin-git"


func _read_git_metadata() -> bool:
	var git_dir := _resolve_git_dir()
	if git_dir == "":
		return false
	var head := _read_text(git_dir.path_join("HEAD")).strip_edges()
	if head == "":
		return false
	if head.begins_with("ref:"):
		var ref := head.substr(4).strip_edges()
		branch = ref.get_file()
		var ref_hash := _read_text(git_dir.path_join(ref)).strip_edges()
		if ref_hash == "":
			ref_hash = _packed_ref_hash(git_dir, ref)
		if ref_hash == "":
			return false
		commit = ref_hash.substr(0, 7)
		return true
	branch = "detached"
	commit = head.substr(0, 7)
	return commit.length() == 7


func _resolve_git_dir() -> String:
	var root := ProjectSettings.globalize_path("res://")
	var dot_git := root.path_join(".git")
	if DirAccess.dir_exists_absolute(dot_git):
		return dot_git
	if not FileAccess.file_exists(dot_git):
		return ""
	var pointer := _read_text(dot_git).strip_edges()
	if not pointer.begins_with("gitdir:"):
		return ""
	var git_dir := pointer.substr("gitdir:".length()).strip_edges()
	if git_dir.is_absolute_path():
		return git_dir
	return root.path_join(git_dir).simplify_path()


func _packed_ref_hash(git_dir: String, ref: String) -> String:
	var packed := _read_text(git_dir.path_join("packed-refs"))
	for raw_line in packed.split("\n"):
		var line := raw_line.strip_edges()
		if line == "" or line.begins_with("#") or line.begins_with("^"):
			continue
		var parts := line.split(" ", false)
		if parts.size() >= 2 and parts[1] == ref:
			return parts[0]
	return ""


func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return ""
	return file.get_as_text()


func _git_output(root: String, args: PackedStringArray) -> String:
	var output: Array = []
	var command_args := PackedStringArray(["-C", root])
	command_args.append_array(args)
	var exit_code := OS.execute("git", command_args, output, false, false)
	if exit_code != 0 or output.is_empty():
		return ""
	return str(output[0]).strip_edges()


func _read_stamp() -> bool:
	if not FileAccess.file_exists(STAMP_PATH):
		return false
	var text := _read_text(STAMP_PATH)
	var found_branch := ""
	var found_commit := ""
	for raw_line in text.split("\n"):
		var line := raw_line.strip_edges()
		if line.begins_with("branch="):
			found_branch = line.substr("branch=".length()).strip_edges()
		elif line.begins_with("commit="):
			found_commit = line.substr("commit=".length()).strip_edges()
	if found_branch == "" or found_commit == "":
		return false
	branch = found_branch
	commit = found_commit
	return true


func _spawn_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "BuildStampLayer"
	layer.layer = 120
	add_child(layer)

	var margin := MarginContainer.new()
	margin.name = "BuildStampMargin"
	margin.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	margin.anchor_left = 0.0
	margin.anchor_top = 1.0
	margin.anchor_right = 0.0
	margin.anchor_bottom = 1.0
	margin.offset_left = 8.0
	margin.offset_top = -28.0
	margin.offset_right = 460.0
	margin.offset_bottom = -6.0
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(margin)

	_label = Label.new()
	_label.name = "BuildStampLabel"
	_label.text = display_text()
	_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55, 1.0))
	_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.05, 1.0))
	_label.add_theme_constant_override("outline_size", 4)
	_label.add_theme_font_size_override("font_size", 11)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_label)


func _apply_window_title() -> void:
	DisplayServer.window_set_title("%s — %s" % [App.GAME_TITLE, display_text()])
