extends Node

## Bus de señales globales. Los sistemas se comunican por eventos, no por rutas rígidas.

signal scene_change_requested(scene_path: String)
signal graphics_profile_changed(profile_id: String)
signal secondary_motion_changed(level: String)
signal locale_changed(locale: String)
signal save_written(slot: int, version: int)
signal save_loaded(slot: int, version: int)
signal debug_overlay_toggled(visible: bool)
signal relic_collected(relic_id: String)
signal room_position_saved(slot: int, scene_path: String)
signal player_damaged(amount: int, current_health: int)
signal player_died
signal player_respawned
signal player_respawn_requested(position: Vector2)
signal souls_changed(total: int)
signal soul_collected(amount: int)
signal combat_hit_landed(world_pos: Vector2, kind: StringName)
signal combat_blocked(world_pos: Vector2)
signal combat_parried(world_pos: Vector2)
signal combat_countered(world_pos: Vector2)
signal combat_executed(world_pos: Vector2)
signal combat_down_slam(world_pos: Vector2)
signal enemy_vanished(world_pos: Vector2)
signal enemy_stunned(world_pos: Vector2)
signal weather_preset_changed(preset_id: String)
signal camera_shake_requested(strength: float, duration_sec: float)
signal celestial_energy_changed(current: float, maximum: float)
signal alia_form_changed(form_id: StringName)
signal juicio_hook(kind: StringName, amount: int)
signal combo_changed(combo_count: int)
signal herald_phase_changed(phase: int)
signal herald_defeated(world_pos: Vector2)
signal herald_arena_changed(active: bool)
signal bestiary_opened
## Resultado real de un contacto. outcome: "hit", "blocked", "parried" o "evaded".
signal combat_impact(target: Node2D, hitbox: HitboxComponent, outcome: StringName, amount: int, at: Vector2)
## Enemigo eliminado por una acción de ALIA.
signal enemy_killed_by_player(world_pos: Vector2, enemy_id: String)
## Un enemigo empieza a anunciar un ataque.
signal enemy_telegraphed(world_pos: Vector2, boss: bool)
signal crystal_collected
signal seal_opened
