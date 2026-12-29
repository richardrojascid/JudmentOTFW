class_name StateMachine
extends Node

## Máquina de estados reutilizable. El sandbox usa un estado de marcador provisional.

@export var initial_state: State

var current_state: State


func _ready() -> void:
	for child in get_children():
		if child is State:
			(child as State).state_machine = self
	if initial_state == null:
		for child in get_children():
			if child is State:
				initial_state = child
				break
	if initial_state != null:
		current_state = initial_state
		current_state.enter()


func _process(delta: float) -> void:
	if current_state != null:
		current_state.update(delta)


func _physics_process(delta: float) -> void:
	if current_state != null:
		current_state.physics_update(delta)


func transition_to(next_state: State) -> void:
	if next_state == null or next_state == current_state:
		return
	if current_state != null:
		current_state.exit()
	current_state = next_state
	current_state.enter()
