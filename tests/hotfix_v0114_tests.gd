class_name HotfixV0114Tests
extends HotfixV0113Tests

## V0.1.14: traje ritual, arma dibujada y Llama con silueta irregular.
## La carrera sigue con las cuatro poses aprobadas. La zona 2 sigue planificada.


func run(host: Node, assert_fn: Callable) -> void:
	runner = host
	check = assert_fn
	_test_outfit_and_drawn_weapons()
	_test_flame_silhouette()
	_test_run_and_zone2_unchanged()
	await _test_loadout_runtime()
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_BLADE, false)
	AliaLoadout.set_outfit(AliaLoadout.OUTFIT_DEFAULT, false)
	SaveManager.delete_save(0)


func _ok14(condition: bool, message: String) -> void:
	check.call(condition, "V0.1.14: " + message)


func _test_outfit_and_drawn_weapons() -> void:
	_ok14(AliaLoadout.OUTFITS.size() >= 2, "hay al menos un traje alternativo")
	_ok14(AliaLoadout.OUTFIT_RITUAL in AliaLoadout.OUTFITS, "el traje ritual se puede elegir")
	for weapon: String in ["dagger", "wing_slash", "chain_sword"]:
		for pose: String in ["idle_0", "run_0", "attack_2_clean", "jump"]:
			_ok14(FileAccess.file_exists("res://assets/v0114/alia/default/%s/%s.png" % [weapon, pose]), "dibujo de %s en %s" % [weapon, pose])
	for pose: String in ["idle_0", "run_0", "jump", "attack_1"]:
		_ok14(FileAccess.file_exists("res://assets/v0114/alia/ritual/blade/%s.png" % pose), "traje ritual en %s" % pose)
	var ritual := Image.new()
	var err := ritual.load("res://assets/v0114/alia/ritual/blade/idle_0.png")
	_ok14(err == OK and ritual.get_width() > 8 and ritual.get_height() > 8, "el traje ritual carga con el tamaño de la pose")
	var pause_src := FileAccess.get_file_as_string("res://scripts/ui/pause_menu.gd")
	_ok14(pause_src.contains("OutfitOption") and pause_src.contains("set_outfit"), "la pausa elige el traje")
	_ok14(not pause_src.contains("settings.outfit_default"), "la pausa ya no dice que los otros trajes no están integrados")


func _test_flame_silhouette() -> void:
	var flame := AbyssFlameBolt.flame_texture()
	_ok14(flame != null and flame.get_width() == 48 and flame.get_height() == 72, "la Llama sigue midiendo 48x72")
	_ok14(is_equal_approx(AbyssFlameBolt.new().life, 1.25), "el alcance temporal de la Llama no baja")
	var image := flame.get_image()
	_ok14(image != null, "la Llama tiene imagen")
	if image == null:
		return
	var widths: Array[int] = []
	var opaque := 0
	var transparent_corner := image.get_pixel(0, 0).a < 0.1 and image.get_pixel(47, 0).a < 0.1
	for y in range(image.get_height()):
		var left := -1
		var right := -1
		for x in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.2:
				opaque += 1
				if left < 0:
					left = x
				right = x
		if left >= 0:
			widths.append(right - left + 1)
	var varied := false
	for i in range(1, widths.size()):
		if widths[i] != widths[0]:
			varied = true
			break
	_ok14(transparent_corner, "las esquinas de la Llama son transparentes")
	_ok14(varied and opaque < 48 * 72 / 2, "la silueta de la Llama no es un rectángulo lleno")
	var bolt_src := FileAccess.get_file_as_string("res://scripts/player/abyss_flame_bolt.gd")
	_ok14(bolt_src.contains("sprite.rotation"), "la Llama se orienta según el avance")


func _test_run_and_zone2_unchanged() -> void:
	var poses: PackedStringArray = AliaAnimationLibrary.poses("run")
	_ok14(poses.size() == 4 and poses[0] == "run_0", "la carrera sigue con las poses aprobadas mientras falte la zancada opuesta")
	_ok14(not FileAccess.file_exists("res://scenes/world/ash_sanctuary.tscn"), "no se finge el Santuario")
	_ok14(not FileAccess.file_exists("res://assets/v0114/alia/run/run_opp_0.png"), "no se integran poses de carrera que fallaron la revisión")


func _test_loadout_runtime() -> void:
	SaveManager.isolate()
	await _open()
	AliaLoadout.set_outfit(AliaLoadout.OUTFIT_DEFAULT, true)
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_BLADE, true)
	await _tick(3)
	var view := _alia_ref.get_node_or_null("AliaPresentation") as AliaPresentation
	_ok14(view != null and view.body_sprite != null, "ALIA tiene sprite de cuerpo")
	var blade_tex: Texture2D = view.body_sprite.texture if view != null else null
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_DAGGER, true)
	await _tick(3)
	var dagger_tex: Texture2D = view.body_sprite.texture if view != null else null
	_ok14(blade_tex != null and dagger_tex != null and blade_tex != dagger_tex, "la daga cambia el dibujo de ALIA")
	_ok14(SaveManager.read_save(0).equipped_weapon == "dagger", "la daga queda guardada")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_CHAIN, true)
	await _tick(3)
	var chain_tex: Texture2D = view.body_sprite.texture if view != null else null
	_ok14(chain_tex != null and chain_tex != dagger_tex, "la espada cadena cambia el dibujo de ALIA")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_WING, true)
	await _tick(3)
	var wing_tex: Texture2D = view.body_sprite.texture if view != null else null
	_ok14(wing_tex != null and wing_tex != chain_tex, "el aletazo cambia el dibujo de ALIA")
	AliaLoadout.set_outfit(AliaLoadout.OUTFIT_RITUAL, true)
	await _tick(3)
	var ritual_tex: Texture2D = view.body_sprite.texture if view != null else null
	_ok14(ritual_tex != null and ritual_tex != wing_tex, "el traje ritual cambia el dibujo en partida")
	_ok14(SaveManager.read_save(0).equipped_outfit == "ritual", "el traje ritual queda guardado")
	var pause := _room.find_child("OutfitOption", true, false) as OptionButton
	_ok14(pause != null and pause.item_count >= 2, "la pausa muestra el traje ritual")
	AliaLoadout.set_weapon(AliaLoadout.WEAPON_BLADE, true)
	AliaLoadout.set_outfit(AliaLoadout.OUTFIT_DEFAULT, true)
	await _close()
	SaveManager.end_isolation()
