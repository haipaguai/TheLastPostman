extends Interactable
## item_notice_lighthouse：L1 一层墙上撤离通知（item，可重复交互的隐藏点 lighthouse_notice）。
## 契约见 CONTRACT.md：object_id / interact_type / get_prompt() / can_interact() / _do_interact()。
## 节点不存状态，状态只读写 GameState；文案只走 StoryDB。

const HIDDEN_KEY := "lighthouse_notice"
const TEX_NOTICE := "res://assets/art/props/lighthouse/notice_paper.png"

@export var shape_offset: Vector2 = Vector2(0, 80)
@export var interact_size: Vector2 = Vector2(56, 80)
@export var visual_size: Vector2 = Vector2(32, 40)
@export var visual_color: Color = Color(0.82, 0.78, 0.66)
## 已发现隐藏点后占位视觉略亮（可选）
@export var discovered_color: Color = Color(0.92, 0.89, 0.78)

var _tex_notice: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_notice_lighthouse"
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
	_tex_notice = load(TEX_NOTICE)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	return StoryDB.get_prompt("item_notice_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.hidden_found.has(HIDDEN_KEY):
		GameState.trigger_hidden(HIDDEN_KEY)
	if GameState.lamp_lit:
		dialogue_requested.emit("lighthouse_notice_lines_lit")
	else:
		dialogue_requested.emit("lighthouse_notice_lines")
	_on_state_changed()


func _build_visual() -> void:
	if _tex_notice != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_notice
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_notice.get_size() * 0.5
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _on_state_changed() -> void:
	var bright := GameState.hidden_found.has(HIDDEN_KEY)
	for c in get_children():
		if c is Sprite2D:
			(c as Sprite2D).modulate = Color.WHITE if bright else Color(0.85, 0.85, 0.85)
		elif c is ColorRect:
			c.color = discovered_color if bright else visual_color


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
