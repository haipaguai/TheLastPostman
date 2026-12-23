extends Interactable
## container_closet_lighthouse：L1 正中值班小间木门（container，四位滚轮锁 → 开锁取灯油）。
## 读写 GameState.lighthouse_closet_open / has_lighthouse_oil；开锁与给油由控制器调 GameState.open_lighthouse_closet() 完成。
## 未开锁时 emit lock_requested（控制器弹滚轮锁面板）；开锁后再看给独白。无贴图（木门已画进背景），只保留碰撞热区。

signal lock_requested

@export var interact_size: Vector2 = Vector2(100, 100)
@export var shape_offset: Vector2 = Vector2(-13, 50)
## 备用贴图（空串 = 不画）
@export var visual_texture: String = ""

var _tex: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "container_closet_lighthouse"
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
	if not visual_texture.is_empty() and ResourceLoader.exists(visual_texture):
		_tex = load(visual_texture)
	if _tex != null:
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.lighthouse_closet_open:
		return StoryDB.get_prompt("container_closet_lighthouse_locked")
	return StoryDB.get_prompt("container_closet_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.lighthouse_closet_open:
		lock_requested.emit()
		return
	dialogue_requested.emit("lighthouse_closet_again_lines")


func _build_visual() -> void:
	var sp := Sprite2D.new()
	sp.texture = _tex
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = -_tex.get_size() * 0.5
	add_child(sp)


func _on_state_changed() -> void:
	monitorable = true


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null
