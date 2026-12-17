extends Interactable
## npc_xiulan_forest：老太太秀兰（npc），守在桥那头的屋前。
## 契约见 course/2_关卡与挑战设计/交互物件清单/00_基类与状态变量.md：
## object_id / interact_type / get_prompt() / can_interact() / interact() / interacted(object_id)。
## 节点不存状态，流程全部读 GameState.xiulan_talked / letter_1_delivered；文案只走 StoryDB。
## 「把信交给她」的时序：
##   1) _do_interact 置 letter_1_delivered，并通过 dialogue_requested("letter:letter_01") 请求 HUD 打开信件面板
##   2) forest.gd 监听 HUD 的 modal_changed(false) 后调用 notify_letter_panel_closed()
##   3) 本脚本发出 delivery_completed，forest.gd 收到后结算评级

signal delivery_completed


func _ready() -> void:
	if object_id.is_empty():
		object_id = "npc_xiulan_forest"
	if interact_type.is_empty():
		interact_type = "npc"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if GameState.letter_1_delivered:
		return ""
	if not GameState.xiulan_talked:
		return StoryDB.get_prompt("npc_xiulan_forest_talk")
	return StoryDB.get_prompt("npc_xiulan_forest_deliver")


func can_interact() -> bool:
	return not GameState.letter_1_delivered


func _do_interact() -> void:
	if GameState.letter_1_delivered:
		return
	if not GameState.xiulan_talked:
		GameState.mark_xiulan_talked()
		dialogue_requested.emit("xiulan_first")
		return
	GameState.deliver_letter_1()
	dialogue_requested.emit("letter:letter_01")


func notify_letter_panel_closed() -> void:
	if GameState.letter_1_delivered:
		delivery_completed.emit()


func _sync_from_state() -> void:
	if GameState.letter_1_delivered:
		set_deferred("monitorable", false)
	for c in get_children():
		if c is Sprite2D:
			(c as Sprite2D).frame = 1 if GameState.letter_1_delivered else 0