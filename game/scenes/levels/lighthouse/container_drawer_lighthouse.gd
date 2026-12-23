extends Interactable
## container_drawer_lighthouse：L1 工作台桌沿抽屉（container，主线 #3 取火柴）。
## 读写 GameState.lighthouse_match_taken / has_match；文案只走 StoryDB。
## 只给一盒受潮火柴：未取 → 取走并独白；已取 → 抽屉空了独白。

const TEX_DRAWER := "res://assets/art/props/abandoned_house/counter_drawer_small.png"

@export var interact_size: Vector2 = Vector2(34, 44)
@export var shape_offset: Vector2 = Vector2(33, 0)

var _tex_drawer: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_drawer_lighthouse"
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
	_tex_drawer = load(TEX_DRAWER)
	if _tex_drawer != null:
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.lighthouse_match_taken:
		return StoryDB.get_prompt("container_drawer_lighthouse")
	return StoryDB.get_prompt("container_drawer_lighthouse_empty")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.lighthouse_match_taken:
		GameState.lighthouse_match_taken = true
		GameState.has_match = true
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_drawer_match")
		_on_state_changed()
		return
	dialogue_requested.emit("lighthouse_drawer_empty")


func _build_visual() -> void:
	var sp := Sprite2D.new()
	sp.texture = _tex_drawer
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = -_tex_drawer.get_size() * 0.5
	add_child(sp)


func _on_state_changed() -> void:
	monitorable = true


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null
