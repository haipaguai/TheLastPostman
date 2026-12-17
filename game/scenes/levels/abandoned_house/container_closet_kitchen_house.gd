extends Interactable
## container_closet_kitchen_house：B 厨房后墙右旧百叶壁橱（container，隐藏点 house_passage）。
## 状态只读写 GameState.house_passage_open；文案只走 StoryDB。
## 首次交互推开壁橱、触发隐藏点；再交互重听暗门对白。瞬移由 door_passage_house 执行。

@export var interact_size: Vector2 = Vector2(48, 64)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(48, 64)
@export var visual_color: Color = Color(0.55, 0.5, 0.42)
## 推开后露出黑洞洞的通道口
@export var visual_color_open: Color = Color(0.05, 0.05, 0.06)
@export var texture_path_closed: String = "res://assets/art/props/abandoned_house/closet_passage_closed.png"
@export var texture_path_open: String = "res://assets/art/props/abandoned_house/closet_passage_open.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_closet_kitchen_house"
	if interact_type.is_empty():
		interact_type = "container"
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
		_ensure_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.house_passage_open:
		return StoryDB.get_prompt("container_closet_kitchen_house")
	return StoryDB.get_prompt("container_closet_kitchen_house_open")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.house_passage_open:
		GameState.house_passage_open = true
		GameState.trigger_hidden("house_passage")
		GameState.notify_changed()
		dialogue_requested.emit("house_passage_lines")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_passage_open_again")


func _on_state_changed() -> void:
	var open := GameState.house_passage_open
	var tex: Texture2D = load(texture_path_open if open else texture_path_closed)
	for c in get_children():
		if c is Sprite2D or c is TextureRect:
			c.texture = tex
		elif c is ColorRect:
			c.color = visual_color_open if open else visual_color


func _ensure_visual() -> void:
	var tex: Texture2D = load(texture_path_closed) if texture_path_closed != "" else null
	if tex != null:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = true
		sp.texture_filter = 1
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false


func _find_child_of_type(node: Node, type_name: String):
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null
