extends Interactable
## device_weight_lift_lighthouse：L2 配重压板信息点（device，主线 #13 压板配重）。
## 契约：节点不存状态，状态只读写 GameState.weight_on；文案只走 StoryDB。
## 压板本身不可搬运，交互只给提示：空板 / 被压得吱呀响。

const TEX_PLATFORM := "res://assets/art/props/lighthouse/weight_platform.png"

@export var interact_size: Vector2 = Vector2(64, 56)
@export var shape_offset: Vector2 = Vector2(0, 0)
@export var visual_size: Vector2 = Vector2(48, 16)
@export var visual_color: Color = Color(0.36, 0.38, 0.42)

var _visual_color_on: Color = Color(0.27, 0.29, 0.33)
var _tex_platform: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_weight_lift_lighthouse"
	if interact_type.is_empty():
		interact_type = "device"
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
	_tex_platform = load(TEX_PLATFORM)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.weight_on:
		return StoryDB.get_prompt("device_weight_lift_lighthouse_on")
	return StoryDB.get_prompt("device_weight_lift_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.weight_on:
		dialogue_requested.emit("lighthouse_weight_on_lines")
	else:
		dialogue_requested.emit("lighthouse_weight_empty_lines")


func _build_visual() -> void:
	if _tex_platform != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_platform
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_platform.get_size() * 0.5
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _on_state_changed() -> void:
	var on := GameState.weight_on
	for c in get_children():
		if c is Sprite2D:
			c.modulate = Color(0.75, 0.75, 0.78) if on else Color.WHITE
			c.position = Vector2(0, 3) if on else -_tex_platform.get_size() * 0.5
		elif c is ColorRect:
			c.color = _visual_color_on if on else visual_color
			if on:
				c.size.y = visual_size.y * 0.7
			else:
				c.size = visual_size
			c.position = -c.size * 0.5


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
