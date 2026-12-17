extends Interactable
## door_forest_exit：森林关出口（door），林间小路向前。
## 状态只读写 GameState.letter_1_delivered；文案只走 StoryDB。
## 交互流程：信未送到 → 对白提示先别走；信已送到 → LevelManager.goto("abandoned_house")。
## 评级/结算由 forest.gd 负责，本脚本不自建等级逻辑。

@export var interact_size: Vector2 = Vector2(64, 96)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(40, 72)
@export var visual_color: Color = Color(0.3, 0.45, 0.28)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "door_forest_exit"
	if interact_type.is_empty():
		interact_type = "door"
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
		var cr := ColorRect.new()
		cr.color = visual_color
		cr.position = -visual_size * 0.5
		cr.size = visual_size
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cr)
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	return StoryDB.get_prompt("door_forest_exit")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.letter_1_delivered:
		# change_scene_to_file 为 deferred 安全，场景树正在处理输入时亦可调用；走黑屏转场
		LevelManager.transit_to_level("abandoned_house")
	else:
		dialogue_requested.emit("forest_exit_locked")


func _sync_from_state() -> void:
	# 出口始终保持可交互；切场景由 _do_interact 触发，不在此隐藏/禁用
	if is_inside_tree():
		set_deferred("monitorable", true)
	else:
		monitorable = true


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
