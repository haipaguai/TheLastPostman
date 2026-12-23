extends Interactable
## item_oil_can_lighthouse：L2 值班日志旁的铁皮灯油罐（item，灯油相关美术标志物）。
## 只读 GameState：wick_lit / oil_poured；无状态写入，可重复看。文案只走 StoryDB。
## 贴图缺失时只保留碰撞热区，不建占位色块。

const TEX_OIL_CAN := "res://assets/art/props/lighthouse/oil_can.png"

@export var interact_size: Vector2 = Vector2(28, 44)
@export var shape_offset: Vector2 = Vector2(0, 0)
## 贴图偏移（居中于节点位 + 该偏移）
@export var visual_offset: Vector2 = Vector2.ZERO

var _tex: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_oil_can_lighthouse"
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
	if ResourceLoader.exists(TEX_OIL_CAN):
		_tex = load(TEX_OIL_CAN)
	if _tex != null:
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	return StoryDB.get_prompt("item_oil_can_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.wick_lit:
		dialogue_requested.emit("lighthouse_oil_can_lit_lines")
	elif GameState.oil_poured:
		dialogue_requested.emit("lighthouse_oil_can_poured_lines")
	else:
		dialogue_requested.emit("lighthouse_oil_can_empty_lines")


func _build_visual() -> void:
	var sp := Sprite2D.new()
	sp.texture = _tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = visual_offset - _tex.get_size() * 0.5
	add_child(sp)


func _on_state_changed() -> void:
	var dim := GameState.oil_poured
	for c in get_children():
		if c is Sprite2D:
			(c as Sprite2D).modulate = Color(0.86, 0.86, 0.86) if dim else Color.WHITE
	monitorable = true


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null
