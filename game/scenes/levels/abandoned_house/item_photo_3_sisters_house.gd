extends Interactable
## item_photo_3_sisters_house：三层走廊墙上的屋里照（item，#4 Gorogoa 叠放）。
## 契约：节点不存状态，状态只读写 GameState.clues_found（house_photo_3 / house_overlay_room），
## 依赖 house_photo_2（已看单人照）；文案只走 StoryDB。
## 看屋里照 → 与单人照叠放确认房内挂着贝壳风铃；可重听对白。

const CLUE_PHOTO_3 := "house_photo_3"
const CLUE_OVERLAY_ROOM := "house_overlay_room"
const CLUE_PHOTO_2 := "house_photo_2"

@export var interact_size: Vector2 = Vector2(56, 80)
@export var shape_offset: Vector2 = Vector2(0, 90)
@export var visual_size: Vector2 = Vector2(48, 32)
@export var visual_color: Color = Color(0.82, 0.74, 0.58)
@export var visual_color_done: Color = Color(0.68, 0.62, 0.52)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_photo_3_sisters_house"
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
	if GameState.has_clue(CLUE_OVERLAY_ROOM):
		return StoryDB.get_prompt("item_photo_3_sisters_house_done")
	if GameState.has_clue(CLUE_PHOTO_3) and GameState.has_clue(CLUE_PHOTO_2):
		return StoryDB.get_prompt("item_photo_3_sisters_house_overlay")
	return StoryDB.get_prompt("item_photo_3_sisters_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	# 已叠放确认：重听完成对白
	if GameState.has_clue(CLUE_OVERLAY_ROOM):
		dialogue_requested.emit("house_photo_3_done_lines")
		return
	# 首次看屋里照
	if not GameState.has_clue(CLUE_PHOTO_3):
		GameState.add_clue(CLUE_PHOTO_3)
		if GameState.has_clue(CLUE_PHOTO_2):
			GameState.add_clue(CLUE_OVERLAY_ROOM)
			dialogue_requested.emit("house_overlay_room_lines")
		else:
			dialogue_requested.emit("house_photo_3_first")
		_on_state_changed()
		return
	# 已看过屋里照但还缺单人照
	if not GameState.has_clue(CLUE_PHOTO_2):
		dialogue_requested.emit("house_photo_3_need_portrait")
		return
	GameState.add_clue(CLUE_OVERLAY_ROOM)
	dialogue_requested.emit("house_overlay_room_lines")
	_on_state_changed()


func _on_state_changed() -> void:
	var done := GameState.has_clue(CLUE_OVERLAY_ROOM)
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
