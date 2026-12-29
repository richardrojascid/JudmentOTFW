class_name BossZoneMarker
extends Node2D

## Zona reservada para un jefe futuro. Sin encuentro en V0.1.0.

@onready var label: Label = $Label


func _ready() -> void:
	if label != null:
		label.text = LocalizationService.t("world.boss_zone_reserved")