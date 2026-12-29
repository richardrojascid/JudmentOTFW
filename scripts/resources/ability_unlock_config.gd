class_name AbilityUnlockConfig
extends Resource

## Desbloqueo progresivo de habilidades. En desarrollo el flag de App abre todas.

@export var starting_abilities: PackedStringArray = PackedStringArray([
	"move", "jump", "light_attack", "heavy_attack", "block",
])
@export var unlockable_abilities: PackedStringArray = PackedStringArray([
	"double_jump", "dash", "air_dash", "glide", "air_attack", "down_attack",
	"dash_attack", "parry", "counter", "execute", "celestial_energy",
])
