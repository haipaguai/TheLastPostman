extends Interactable
## item_map_lighthouse：L1 右墙旧海图（item，四位数字线索 1386）。
## 读写 GameState.clues_found（add_clue("lighthouse_map")）；可选叠 map_marks.png（不存在则纯热区）；文案只走 StoryDB，可重复读。

const TEX_MAP_MARKS := "res://assets/art/props/lighthouse/map_marks.png"

@export var interact_size: Vector2 = Vector2(72, 120)
@export var shape_offset: Vector2 = Vector2(0, 44)
## 海图记号贴图偏移（居中于节点位 + 该偏移）
@export var visual_offset: Vector2 = Vector2.ZERO
@export var visual_scale: Vector2 = Vector2.ONE

var _tex_marks: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_map_lighthouse"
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
	if ResourceLoader.exists(TEX_MAP_MARKS):
		_tex_marks = load(TEX_MAP_MARKS)
	if _tex_marks != null:
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	return StoryDB.get_prompt("item_map_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	GameState.add_clue("lighthouse_map")
	dialogue_requested.emit("lighthouse_map_lines")


func _build_visual() -> void:
	var sp := Sprite2D.new()
	sp.texture = _tex_marks
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = visual_offset - _tex_marks.get_size() * 0.5 * visual_scale
	sp.scale = visual_scale
	add_child(sp)


func _on_state_changed() -> void:
	monitorable = true


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null
