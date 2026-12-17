extends Interactable
## item_photo_2_portrait_house：二楼走廊小桌上的单人照（item，#4 Gorogoa 叠放）。
## 契约：节点不存状态，状态只读写 GameState.clues_found（house_photo_2 / house_overlay_scarf）
## 与 GameState.family_photo_found；文案只走 StoryDB。
## 看单人照 → 与合影叠放确认红围巾是同一条，二女儿即陈晚；可重听对白。

const CLUE_PHOTO_2 := "house_photo_2"
const CLUE_OVERLAY_SCARF := "house_overlay_scarf"

@export var interact_size: Vector2 = Vector2(56, 40)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(48, 32)
@export var visual_color: Color = Color(0.82, 0.74, 0.58)
@export var visual_color_done: Color = Color(0.68, 0.62, 0.52)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_photo_2_portrait_house"
	if interact_type.is_empty():
		interact_type = "item"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	if _find_child_of_type(self, "CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = interact_size
		cs.shape = rect
		cs.position = shape_offset
		add_child(cs)
	if not _has_visual():
		var cr := ColorRect.new()
		cr.color = visual_color
		cr.position = -visual_size * 0.5
		cr.size = visual_size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cr)
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.has_clue(CLUE_OVERLAY_SCARF):
		return StoryDB.get_prompt("item_photo_2_portrait_house_done")
	if GameState.has_clue(CLUE_PHOTO_2) and GameState.family_photo_found:
		return StoryDB.get_prompt("item_photo_2_portrait_house_overlay")
	return StoryDB.get_prompt("item_photo_2_portrait_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	# 已叠放确认：重听完成对白
	if GameState.has_clue(CLUE_OVERLAY_SCARF):
		dialogue_requested.emit("house_photo_2_done_lines")
		return
	# 首次看单人照
	if not GameState.has_clue(CLUE_PHOTO_2):
		GameState.add_clue(CLUE_PHOTO_2)
		if GameState.family_photo_found:
			GameState.add_clue(CLUE_OVERLAY_SCARF)
			dialogue_requested.emit("house_overlay_scarf_lines")
		else:
			dialogue_requested.emit("house_photo_2_first")
		_on_state_changed()
		return
	# 已看过单人照但尚未叠放
	if not GameState.family_photo_found:
		dialogue_requested.emit("house_photo_2_need_group")
		return
	GameState.add_clue(CLUE_OVERLAY_SCARF)
	dialogue_requested.emit("house_overlay_scarf_lines")
	_on_state_changed()


func _on_state_changed() -> void:
	var done := GameState.has_clue(CLUE_OVERLAY_SCARF)
	for c in get_children():
		if c is ColorRect:
			c.color = visual_color_done if done else visual_color


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null
