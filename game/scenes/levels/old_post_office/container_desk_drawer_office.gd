extends Interactable
## container_desk_drawer_office：柜台正面小抽屉（container）。
## 三封信收纳在抽屉里：首次拉开抽屉一次收齐三封信（随后由序章控制器依次展示），
## 同时取得抽屉角落的旧放大镜（保留 #8 邮路图隐藏谜题）；再交互提示抽屉已空。
## 契约：节点不存状态，状态读写 GameState；文案只走 StoryDB。

const LETTER_IDS: Array[String] = ["letter_01", "letter_02", "letter_03"]

@export var interact_size: Vector2 = Vector2(64, 48)
@export var shape_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_desk_drawer_office"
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
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func _drawer_empty() -> bool:
	return _all_letters_taken() and GameState.has_lens


func _all_letters_taken() -> bool:
	for id in LETTER_IDS:
		if not GameState.has_letter(id):
			return false
	return true


func get_prompt() -> String:
	if not _drawer_empty():
		return StoryDB.get_prompt("container_desk_drawer_office")
	return StoryDB.get_prompt("container_desk_drawer_office_empty")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if _drawer_empty():
		dialogue_requested.emit("office_drawer_empty")
		return
	for id in LETTER_IDS:
		GameState.take_letter(id)
	if not GameState.has_lens:
		GameState.has_lens = true
		GameState.add_clue("office_lens")
	GameState.notify_changed()
	_on_state_changed()
	# 序章控制器收到后：先对白，再依次展示三封信，最后收尾独白
	dialogue_requested.emit("office_drawer_open")


func _on_state_changed() -> void:
	monitorable = true
	# 拿到放大镜后，抽屉内露出一点金属灰光（放大镜图示）
	var lens_hint := get_node_or_null("LensHint") as Sprite2D
	if lens_hint != null:
		lens_hint.visible = GameState.has_lens


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null