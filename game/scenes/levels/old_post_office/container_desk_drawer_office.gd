extends Interactable
## container_desk_drawer_office：柜台正面小抽屉（container）。
## 谜题：抽屉上了四位数字滚轮锁（密码 0910，来自公示板全家福空白处的白色散乱数字）；
## 未解锁时交互只请求打开数字锁界面（由序章控制器弹出 DrawerLock），不解锁不取信。
## 解锁后（GameState 线索 office_drawer_unlocked）再交互一次拿齐三封信（控制器依次展示）
## 与抽屉角落的旧放大镜（保留 #8 邮路图隐藏谜题）；之后提示抽屉已空。
## 契约：节点不存状态，状态读写 GameState；文案只走 StoryDB。

const LETTER_IDS: Array[String] = ["letter_01", "letter_02", "letter_03"]
const UNLOCK_CLUE: String = "office_drawer_unlocked"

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
	if _drawer_empty():
		return StoryDB.get_prompt("container_desk_drawer_office_empty")
	if is_locked():
		return StoryDB.get_prompt("container_desk_drawer_office_locked")
	return StoryDB.get_prompt("container_desk_drawer_office")


func is_locked() -> bool:
	return not GameState.has_clue(UNLOCK_CLUE)


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if _drawer_empty():
		dialogue_requested.emit("office_drawer_empty")
		return
	if is_locked():
		# 抽屉上了锁：请求序章控制器弹出四位数字滚轮锁界面
		dialogue_requested.emit("drawer:locked")
		return
	_take_letters_and_report()


## 数字锁对出 0910 后由序章控制器调用：直接取信并进入展示流程
func unlock_and_open() -> void:
	if _drawer_empty():
		return
	_take_letters_and_report()


func _take_letters_and_report() -> void:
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
