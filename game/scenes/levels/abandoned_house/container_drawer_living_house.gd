extends Interactable
## container_drawer_living_house：客厅右侧写字台抽屉（container，H2 主线：拉开抽屉拿火柴）。
## 契约：节点不存状态，状态读写 GameState.has_match；文案只走 StoryDB。
## 视觉用抽屉贴图 counter_drawer_small.png（不再画成火柴盒），压在写字台右半边、与背景自带的抽屉位置重合；
## 热区覆盖写字台右半并向右延展，站到桌前即可交互。首次交互拿到火柴；再交互提示抽屉已空，可重复重听。

@export var interact_size: Vector2 = Vector2(32, 24)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 24)
@export var visual_offset: Vector2 = Vector2.ZERO
@export var visual_scale: Vector2 = Vector2.ONE
@export var visual_color: Color = Color(0.5, 0.38, 0.26)
## 抽屉贴图色调：桌面下处于阴影，默认压暗一档贴合背景自带抽屉的明度；取走火柴后再压一档表示抽屉已空
@export var visual_tint: Color = Color(0.80, 0.76, 0.70)
@export var visual_tint_taken: Color = Color(0.56, 0.53, 0.49)
@export var texture_path: String = "res://assets/art/props/abandoned_house/counter_drawer_small.png"


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_drawer_living_house"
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
	if not GameState.has_match:
		return StoryDB.get_prompt("container_drawer_living_house")
	return StoryDB.get_prompt("container_drawer_living_house_empty")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.has_match:
		GameState.has_match = true
		GameState.notify_changed()
		dialogue_requested.emit("house_match_found")
		_on_state_changed()
	else:
		dialogue_requested.emit("house_drawer_empty")


func _on_state_changed() -> void:
	# 取走火柴后贴图再压暗一档，表示抽屉已空
	var taken := GameState.has_match
	var tint := visual_tint_taken if taken else visual_tint
	for c in get_children():
		if c is Sprite2D or c is TextureRect:
			c.modulate = tint
		elif c is ColorRect:
			c.color = visual_color
	monitorable = true


func _ensure_visual() -> void:
	if texture_path != "":
		var tex: Texture2D = load(texture_path)
		if tex != null:
			var sp := Sprite2D.new()
			sp.texture = tex
			sp.centered = true
			sp.texture_filter = 1
			sp.position = visual_offset
			sp.scale = visual_scale
			add_child(sp)
			return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5 + visual_offset
	cr.size = visual_size * visual_scale
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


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
