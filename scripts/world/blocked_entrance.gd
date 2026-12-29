class_name BlockedEntrance
extends StaticBody2D

## Entrada bloqueada provisional para futura progresión (V0.1.0).

@onready var label: Label = $HintLabel


func _ready() -> void:
	if label != null:
		label.text = LocalizationService.t("world.blocked_entrance")