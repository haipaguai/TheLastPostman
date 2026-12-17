extends Interactable
## item_toolbox_lighthouse：L2 灯室角落的旧铁皮工具箱（item，主线 #13 压板配重）。
## 契约：节点不存状态，状态只读写 GameState.weight_on；文案只走 StoryDB。
## 首次交互把工具箱搬上压板（移到 target_position），之后由压板信息点接管同位置交互。

const TEX_TOOLBOX := "res://assets/art/props/lighthouse/toolbox.png"

@export var interact_size: Vector2 = Vector2(56, 56)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 24)
@export var visual_color: Color = Color(0.42, 0.45, 0.48)
@export var target_position: Vector2 = Vector2(546, 292)

var _initial_position: Vector2
var _visual_color_on: Color = Color(0.32, 0.35, 0.38)
var _tex_toolbox: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_toolbox_lighthouse"
	if interact_type.is_empty():
		interact_type = "item"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	_initial_position = position
	if _find_child_of_type(self, "CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = interact_size
		cs.shape = rect
		cs.position = shape_offset
		add_child(cs)
	_tex_toolbox = load(TEX_TOOLBOX)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.weight_on:
		return ""
	return StoryDB.get_prompt("item_toolbox_lighthouse")


func can_interact() -> bool:
	return not GameState.weight_on


func _do_interact() -> void:
	if GameState.weight_on:
		return
	GameState.weight_on = true
	GameState.notify_changed()
	dialogue_requested.emit("lighthouse_toolbox_moved")
	_on_state_changed()


func _build_visual() -> void:
	if _tex_toolbox != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_toolbox
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_toolbox.get_size() * 0.5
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
	if on:
		position = target_position
		for c in get_children():
			if c is Sprite2D:
				(c as Sprite2D).modulate = Color(0.75, 0.75, 0.78)
			elif c is ColorRect:
				c.color = _visual_color_on
		if is_inside_tree():
			set_deferred("monitorable", false)
		else:
			monitorable = false
	else:
		position = _initial_position
		for c in get_children():
			if c is Sprite2D:
				(c as Sprite2D).modulate = Color.WHITE
			elif c is ColorRect:
				c.color = visual_color
		monitorable = true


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
