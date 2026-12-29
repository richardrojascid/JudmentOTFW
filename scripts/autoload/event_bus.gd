extends Node

## Bus de señales globales. Los sistemas se comunican por eventos, no por rutas rígidas.

signal scene_change_requested(scene_path: String)
signal graphics_profile_changed(profile_id: String)
signal locale_changed(locale: String)
signal save_written(slot: int, version: int)
signal save_loaded(slot: int, version: int)
signal debug_overlay_toggled(visible: bool)
signal relic_collected(relic_id: String)
signal room_position_saved(slot: int, scene_path: String)
