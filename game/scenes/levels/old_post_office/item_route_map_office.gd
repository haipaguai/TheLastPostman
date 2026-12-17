extends Interactable
## item_route_map_office：墙上旧邮路图（item，#8 目镜整合变更隐藏点）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 无 has_lens：纸面受潮看不清（不记线索、不隐藏节点）；
## 有 has_lens：叠镜片框 + 红线图层演出约 1.5 秒，恢复计时/输入后读独白，
## 触发隐藏点 office_route_map 并记线索 office_route_map。

const _LENS_SHOW_TIME: float = 1.5
const _HIDDEN_KEY: String = "office_route_map"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_route_map_office"
	if interact_type.is_empty():
		interact_type = "item"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.hidden_found.has(_HIDDEN_KEY):
		return StoryDB.get_prompt("item_route_map_office_done")
	if not GameState.has_lens:
		return StoryDB.get_prompt("item_route_map_office_no_lens")
	return StoryDB.get_prompt("item_route_map_office")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.has_lens:
		dialogue_requested.emit("office_map_damp")
		return
	if GameState.hidden_found.has(_HIDDEN_KEY):
		dialogue_requested.emit("office_map_read")
		return
	_reveal_with_lens()


func _on_state_changed() -> void:
	monitorable = true


# ── 放大镜下看地图：叠层演出 ──

func _reveal_with_lens() -> void:
	var controller := get_tree().get_first_node_in_group("level_controller")
	if controller != null and controller.has_method("set_modal_open"):
		controller.call("set_modal_open", true)

	var lens_overlay := get_node_or_null("LensOverlay") as Sprite2D
	var frame_overlay := get_tree().current_scene.get_node_or_null("LensFrameOverlay") as Sprite2D
	if lens_overlay != null:
		lens_overlay.visible = true
	if frame_overlay != null:
		frame_overlay.visible = true

	await get_tree().create_timer(_LENS_SHOW_TIME).timeout
	if not is_inside_tree():
		return

	if lens_overlay != null:
		lens_overlay.visible = false
	if frame_overlay != null:
		frame_overlay.visible = false

	# 恢复计时与输入，避免卡死
	if controller != null and controller.has_method("set_modal_open"):
		controller.call("set_modal_open", false)

	GameState.trigger_hidden(_HIDDEN_KEY)
	GameState.add_clue("office_route_map")
	GameState.notify_changed()
	dialogue_requested.emit("office_map_read")
