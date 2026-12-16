class_name Interactable
extends Area2D

@export var object_id: String = ""
@export var interact_type: String = ""

signal interacted(object_id: String)
signal dialogue_requested(dialogue_id: String)


func get_prompt() -> String:
	return ""


func can_interact() -> bool:
	return true


func interact() -> void:
	if not can_interact():
		return
	_do_interact()
	interacted.emit(object_id)


func _do_interact() -> void:
	pass
