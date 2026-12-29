class_name BossZoneMarker
extends Node2D

## Marca la arena del Heraldo del Abismo. El minijefe se activa al entrar.

@onready var label: Label = $Label


func _ready() -> void:
	if label != null:
		label.text = LocalizationService.t("world.herald_arena")