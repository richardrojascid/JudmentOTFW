extends Node

## Armas y traje de ALIA. El atlas aprobado sigue siendo el traje por defecto.

const WEAPON_BLADE := "blade"
const WEAPON_DAGGER := "dagger"
const WEAPON_WING := "wing_slash"
const WEAPON_CHAIN := "chain_sword"
const WEAPONS: Array[String] = [WEAPON_BLADE, WEAPON_DAGGER, WEAPON_WING, WEAPON_CHAIN]
const OUTFIT_DEFAULT := "default"
const OUTFIT_RITUAL := "ritual"
const OUTFITS: Array[String] = [OUTFIT_DEFAULT, OUTFIT_RITUAL]

signal weapon_changed(weapon_id: String)
signal outfit_changed(outfit_id: String)

var weapon_id: String = WEAPON_BLADE
var outfit_id: String = OUTFIT_DEFAULT


func _ready() -> void:
	reload_from_save()


func reload_from_save() -> void:
	if SaveManager == null:
		return
	var save := SaveManager.read_save(0)
	set_weapon(save.equipped_weapon, false)
	set_outfit(save.equipped_outfit, false)


func set_weapon(next_id: String, persist: bool = true) -> void:
	if next_id not in WEAPONS:
		next_id = WEAPON_BLADE
	weapon_id = next_id
	if persist and SaveManager != null:
		var save := SaveManager.read_save(0)
		save.equipped_weapon = weapon_id
		SaveManager.write_save(save)
	weapon_changed.emit(weapon_id)
	if CombatFeedback != null and persist:
		CombatFeedback.play_sfx("weapon_swap", 0.0)


func cycle_weapon() -> void:
	var index := WEAPONS.find(weapon_id)
	set_weapon(WEAPONS[(index + 1) % WEAPONS.size()])


func set_outfit(next_id: String, persist: bool = true) -> void:
	if next_id not in OUTFITS:
		next_id = OUTFIT_DEFAULT
	outfit_id = next_id
	if persist and SaveManager != null:
		var save := SaveManager.read_save(0)
		save.equipped_outfit = outfit_id
		SaveManager.write_save(save)
	outfit_changed.emit(outfit_id)


func outfit_name() -> String:
	return LocalizationService.t("outfit.%s" % outfit_id)


func damage_scale() -> float:
	match weapon_id:
		WEAPON_DAGGER:
			return 0.75
		WEAPON_WING:
			return 0.9
		WEAPON_CHAIN:
			return 1.15
		_:
			return 1.0


func reach_scale() -> float:
	match weapon_id:
		WEAPON_DAGGER:
			return 0.72
		WEAPON_WING:
			return 0.9
		WEAPON_CHAIN:
			return 1.35
		_:
			return 1.0


func recovery_scale() -> float:
	match weapon_id:
		WEAPON_DAGGER:
			return 0.72
		WEAPON_CHAIN:
			return 1.18
		_:
			return 1.0


func display_name() -> String:
	return LocalizationService.t("weapon.%s" % weapon_id)


func icon_path() -> String:
	return "res://assets/v0113/weapons/%s.png" % weapon_id
