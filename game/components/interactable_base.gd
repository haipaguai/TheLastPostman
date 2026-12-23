class_name Interactable
extends Area2D

@export var object_id: String = ""
@export var interact_type: String = ""
## 同位置多个可交互物重叠时的优先级（大的优先），默认 0
@export var interact_priority: int = 0

signal interacted(object_id: String)
signal dialogue_requested(dialogue_id: String)


func get_prompt() -> String:
	return ""


func can_interact() -> bool:
	return true


func get_interact_priority() -> int:
	return interact_priority


func interact() -> void:
	if not can_interact():
		return
	_do_interact()
	interacted.emit(object_id)


func _do_interact() -> void:
	pass
