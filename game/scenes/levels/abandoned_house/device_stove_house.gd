extends Interactable
## device_stove_house：一楼厨房灶台（device，复用背景贴图，无独立视觉节点）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 灶台已画在背景里，本节点只保留 CollisionShape2D 透明热区。

@export var interact_size: Vector2 = Vector2(90, 80)
## 热区相对节点位置上移
@export var shape_offset: Vector2 = Vector2(0, -16)
## 留空：不生成任何视觉节点，仅保留碰撞热区
@export var texture_path: String = ""


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_stove_house"
	if interact_type.is_empty():
		interact_type = "device"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	if _find_collision_shape() == null:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = interact_size
		cs.shape = rect
		cs.position = shape_offset
		add_child(cs)
	if texture_path != "":
		_ensure_visual()


func get_prompt() -> String:
	return StoryDB.get_prompt("device_stove_house")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	dialogue_requested.emit("house_stove_lines")


func _find_collision_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c
	return null


func _ensure_visual() -> void:
	if texture_path == "":
		return
	var tex: Texture2D = load(texture_path)
	if tex != null:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.centered = true
		sp.texture_filter = 1
		add_child(sp)
