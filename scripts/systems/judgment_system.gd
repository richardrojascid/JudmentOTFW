extends Node

## Juicio V0.1.5: medidor, estados, decisiones y efectos provisionales.
## La presentación vive aparte. Los valores definitivos quedan pendientes de balance.

signal judgment_changed(value: int, state: String)
signal decision_resolved(soul_id: String, choice: String, state: String)
signal judgment_message(text: String)

const STATE_NEUTRAL := "neutral"
const STATE_EXPIACION := "expiacion"
const STATE_CONDENA := "condena"

var config: JudgmentConfig
var meter: int = 0
var state: String = STATE_NEUTRAL
var used_souls: PackedStringArray = PackedStringArray()
var decisions: PackedStringArray = PackedStringArray()
var released_souls: PackedStringArray = PackedStringArray()
var condemned_souls: PackedStringArray = PackedStringArray()
var absorbed_souls: PackedStringArray = PackedStringArray()
var unlocked_judgment_abilities: PackedStringArray = PackedStringArray()
var infernal_energy: float = 0.0
var last_message: String = ""


func _ready() -> void:
	config = JudgmentConfig.load_default()
	load_from_save()
	if EventBus != null and not EventBus.save_loaded.is_connected(_on_save_loaded):
		EventBus.save_loaded.connect(_on_save_loaded)


func load_from_save() -> void:
	var save := SaveManager.read_save(0)
	meter = clampi(save.judgment_value, config.meter_min, config.meter_max)
	used_souls = save.judgment_used_souls.duplicate()
	decisions = save.judgment_decisions.duplicate()
	released_souls = save.judgment_released_souls.duplicate()
	condemned_souls = save.judgment_condemned_souls.duplicate()
	absorbed_souls = save.judgment_absorbed_souls.duplicate()
	unlocked_judgment_abilities = save.judgment_abilities.duplicate()
	state = _state_for(meter)
	_sync_appearance()
	judgment_changed.emit(meter, state)


func state_for_value(value: int) -> String:
	return _state_for(value)


func can_use_soul(soul_id: String) -> bool:
	return soul_id != "" and not used_souls.has(soul_id)


func resolve_decision(soul_id: String, choice: String) -> bool:
	if choice == "skip":
		last_message = LocalizationService.t("judgment.skip")
		judgment_message.emit(last_message)
		return true
	if not can_use_soul(soul_id):
		return false
	var previous := state
	match choice:
		"liberate":
			meter += config.liberate_delta
			released_souls.append(soul_id)
			_grant_souls(config.liberate_souls)
		"condemn":
			meter += config.condemn_delta
			condemned_souls.append(soul_id)
		"absorb":
			meter += config.absorb_delta
			absorbed_souls.append(soul_id)
			_grant_souls(config.absorb_souls)
			infernal_energy = minf(config.infernal_max, infernal_energy + 25.0)
		_:
			return false
	meter = clampi(meter, config.meter_min, config.meter_max)
	used_souls.append(soul_id)
	decisions.append("%s:%s" % [soul_id, choice])
	state = _state_for(meter)
	_unlock_route_abilities()
	_persist()
	_sync_appearance()
	judgment_changed.emit(meter, state)
	decision_resolved.emit(soul_id, choice, state)
	if state != previous:
		last_message = LocalizationService.t("judgment.state_changed") % _state_label(state)
	else:
		last_message = LocalizationService.t("judgment.decision_kept") % _state_label(state)
	judgment_message.emit(last_message)
	return true


func set_meter_for_lab(value: int) -> void:
	meter = clampi(value, config.meter_min, config.meter_max)
	state = _state_for(meter)
	_unlock_route_abilities()
	_sync_appearance()
	judgment_changed.emit(meter, state)
	last_message = LocalizationService.t("judgment.state_changed") % _state_label(state)
	judgment_message.emit(last_message)


func scale_incoming(amount: int) -> int:
	if state == STATE_EXPIACION:
		return maxi(1, int(round(float(amount) * config.expiacion_damage_taken)))
	if state == STATE_CONDENA:
		return maxi(1, int(round(float(amount) * config.condena_damage_taken)))
	return amount


func scale_outgoing(amount: int) -> int:
	if state == STATE_CONDENA:
		return maxi(1, int(round(float(amount) * config.condena_damage_dealt)))
	return amount


func try_route_ability(alia: Node) -> bool:
	if alia == null:
		return false
	if state == STATE_EXPIACION:
		return _use_expiacion(alia)
	if state == STATE_CONDENA:
		return _use_condena(alia)
	return false


func expiacion_abilities() -> PackedStringArray:
	return PackedStringArray(["judgment_protection", "judgment_heal", "judgment_celestial", "judgment_liberate"])


func condena_abilities() -> PackedStringArray:
	return PackedStringArray(["judgment_offense", "judgment_infernal", "judgment_absorb", "judgment_special"])


func _use_expiacion(alia: Node) -> bool:
	var health := alia.get_node_or_null("HealthComponent") as HealthComponent
	if health != null:
		health.heal(config.expiacion_heal)
	var energy := alia.get_node_or_null("CelestialEnergy") as CelestialEnergy
	if energy != null:
		energy.add_energy(config.expiacion_energy)
	last_message = LocalizationService.t("judgment.expiacion_ability")
	judgment_message.emit(last_message)
	return true


func _use_condena(alia: Node) -> bool:
	if infernal_energy + 0.001 < config.infernal_special_cost:
		infernal_energy = minf(config.infernal_max, infernal_energy + 8.0)
	if infernal_energy + 0.001 < config.infernal_special_cost:
		return false
	infernal_energy -= config.infernal_special_cost
	_strike_nearby(alia)
	last_message = LocalizationService.t("judgment.condena_ability")
	judgment_message.emit(last_message)
	return true


func _strike_nearby(alia: Node) -> void:
	if not (alia is Node2D):
		return
	var origin := (alia as Node2D).global_position
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Node2D
		if enemy == null or origin.distance_to(enemy.global_position) > 78.0:
			continue
		var health := enemy.get_node_or_null("HealthComponent") as HealthComponent
		if health != null:
			if enemy.has_method("note_hit_source"):
				enemy.call("note_hit_source", &"player")
			health.apply_damage(config.special_damage)


func _grant_souls(amount: int) -> void:
	if amount <= 0:
		return
	var save := SaveManager.read_save(0)
	save.collected_souls += amount
	SaveManager.write_save(save)
	EventBus.souls_changed.emit(save.collected_souls)


func _unlock_route_abilities() -> void:
	var route := PackedStringArray()
	if state == STATE_EXPIACION:
		route = expiacion_abilities()
	elif state == STATE_CONDENA:
		route = condena_abilities()
	for ability_id in route:
		if not unlocked_judgment_abilities.has(ability_id):
			unlocked_judgment_abilities.append(ability_id)
		if AbilityUnlock != null:
			AbilityUnlock.unlock(ability_id)


func _state_for(value: int) -> String:
	if value >= config.expiacion_threshold:
		return STATE_EXPIACION
	if value <= config.condena_threshold:
		return STATE_CONDENA
	return STATE_NEUTRAL


func _state_label(state_id: String) -> String:
	match state_id:
		STATE_EXPIACION:
			return LocalizationService.t("judgment.expiacion")
		STATE_CONDENA:
			return LocalizationService.t("judgment.condena")
		_:
			return LocalizationService.t("judgment.neutral")


func _sync_appearance() -> void:
	var alia := get_tree().get_first_node_in_group("alia_marker")
	if alia == null:
		return
	var transformation := alia.get_node_or_null("AliaTransformation") as AliaTransformation
	if transformation != null:
		transformation.set_form_by_name(state)


func _persist() -> void:
	var save := SaveManager.read_save(0)
	save.judgment_value = meter
	save.judgment_state = state
	save.judgment_used_souls = used_souls.duplicate()
	save.judgment_decisions = decisions.duplicate()
	save.judgment_released_souls = released_souls.duplicate()
	save.judgment_condemned_souls = condemned_souls.duplicate()
	save.judgment_absorbed_souls = absorbed_souls.duplicate()
	save.judgment_abilities = unlocked_judgment_abilities.duplicate()
	save.expiacion = maxi(meter, 0)
	save.condena = maxi(-meter, 0)
	SaveManager.write_save(save)


func _on_save_loaded(_slot: int, _version: int) -> void:
	pass
