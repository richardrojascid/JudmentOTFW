extends Node

## Carga cada GDScript del proyecto para detectar errores de compilación.

func _ready() -> void:
	var failures: PackedStringArray = PackedStringArray()
	var checked: int = 0
	var scripts: PackedStringArray = _collect_scripts("res://scripts")
	scripts.append_array(_collect_scripts("res://tests"))
	for path in scripts:
		checked += 1
		var res: Resource = load(path)
		if res == null:
			failures.append(path)
			printerr("[validate] FAIL %s" % path)
		else:
			print("[validate] OK %s" % path)
	print("[validate] checked=%d failed=%d" % [checked, failures.size()])
	if failures.is_empty():
		print("[validate] RESULT=OK")
		get_tree().quit(0)
	else:
		print("[validate] RESULT=FAIL")
		get_tree().quit(1)


func _collect_scripts(root_path: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var dir := DirAccess.open(root_path)
	if dir == null:
		return found
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var child := "%s/%s" % [root_path, name]
		if dir.current_is_dir():
			found.append_array(_collect_scripts(child))
		elif name.ends_with(".gd"):
			found.append(child)
		name = dir.get_next()
	dir.list_dir_end()
	return found
