class_name DoorInteractable
extends Interactable

@export var prompt_id: String = ""
@export var locked_dialogue_id: String = ""
@export var gate_mode: String = "never_open"
@export var required_count: int = 3
@export var hidden_key: String = ""
@export var next_level: String = ""

signal opened(object_id: String)


func get_prompt() -> String:
	return StoryDB.get_prompt(prompt_id)


func _ready() -> void:
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitorable = true


func _do_interact() -> void:
	if gate_mode == "never_open":
		if hidden_key != "":
			GameState.trigger_hidden(hidden_key)
		if locked_dialogue_id != "":
			dialogue_requested.emit(locked_dialogue_id)
	elif gate_mode == "letters_gate":
		if GameState.letters_taken.size() < required_count:
			if locked_dialogue_id != "":
				dialogue_requested.emit(locked_dialogue_id)
		else:
			opened.emit(object_id)
	else:
		push_warning("DoorInteractable: 未知 gate_mode '%s'" % gate_mode)
