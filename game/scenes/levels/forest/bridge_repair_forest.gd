extends Interactable
## device_bridge_repair_forest：断桥修理点（device）。
## 契约见 course/2_关卡与挑战设计/交互物件清单/00_基类与状态变量.md：
## object_id / interact_type / get_prompt() / can_interact() / interact() / interacted(object_id)。
## 节点不存状态，成败一律读写 GameState.has_wood / bridge_repaired；文案只走 StoryDB。


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_bridge_repair_forest"
	if interact_type.is_empty():
		interact_type = "device"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if GameState.bridge_repaired:
		return ""
	if GameState.has_wood:
		return StoryDB.get_prompt("device_bridge_repair_forest")
	return StoryDB.get_prompt("device_bridge_repair_forest_no_wood")


func can_interact() -> bool:
	# 无木板时也允许按交互键：给一句提示，让玩家知道「为什么不行」
	return not GameState.bridge_repaired


func _do_interact() -> void:
	if GameState.bridge_repaired:
		return
	if not GameState.has_wood:
		dialogue_requested.emit("forest_bridge_missing_plank")
		return
	GameState.repair_bridge()
	_sync_from_state()


func _sync_from_state() -> void:
	# 修好后不再提示、不可再交互；桥的碰撞与视觉由 forest.gd 按状态切换
	monitorable = not GameState.bridge_repaired