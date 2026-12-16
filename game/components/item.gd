class_name ItemInteractable
extends Interactable

@export var prompt_id: String = ""
@export var letter_id: String = ""
@export var lines_id: String = ""
@export var hidden_key: String = ""


func get_prompt() -> String:
	return StoryDB.get_prompt(prompt_id)


func _ready() -> void:
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitorable = true
	interacted.connect(_sync_from_state)
	_sync_from_state()


func _do_interact() -> void:
	if letter_id != "":
		GameState.take_letter(letter_id)
		dialogue_requested.emit("letter:" + letter_id)

	if hidden_key != "":
		GameState.trigger_hidden(hidden_key)
		if lines_id != "":
			dialogue_requested.emit(lines_id)
	elif lines_id != "":
		dialogue_requested.emit(lines_id)


func _sync_from_state(_object_id: String = "") -> void:
	if letter_id != "" and GameState.has_letter(letter_id):
		_hide_and_disable()
	elif hidden_key != "" and GameState.hidden_found.has(hidden_key):
		_hide_and_disable()


func _hide_and_disable() -> void:
	visible = false
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
