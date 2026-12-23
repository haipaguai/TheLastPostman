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
	# 埋点：交互成功统一入口（先取好 prompt/object_id/Telemetry，避免 _do_interact 后节点切换）
	var pr: String = ""
	if has_method("get_prompt"):
		pr = String(get_prompt())
	var oid: String = object_id
	var tel: Node = get_node_or_null("/root/Telemetry")
	_do_interact()
	if tel != null and is_instance_valid(tel):
		var data: Dictionary = {"object_id": oid}
		if not pr.is_empty():
			data["prompt"] = pr
		tel.call("log_event", "interact_ok", data)
	interacted.emit(oid)


func _do_interact() -> void:
	pass
