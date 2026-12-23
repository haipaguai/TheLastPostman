extends Interactable
## item_notice_lighthouse：L1 软木板右上角《撤离通知》（item，隐藏点 lighthouse_notice）。
## 读写 GameState.hidden_found（trigger_hidden("lighthouse_notice")）；文案只走 StoryDB；已发现后贴图略亮。

const HIDDEN_KEY := "lighthouse_notice"
const TEX_NOTICE := "res://assets/art/props/lighthouse/notice_paper.png"

@export var interact_size: Vector2 = Vector2(52, 60)
@export var shape_offset: Vector2 = Vector2(2, 87)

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
	if _tex_notice != null:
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
	dialogue_requested.emit("lighthouse_notice_lines")
	_on_state_changed()


func _build_visual() -> void:
	var sp := Sprite2D.new()
	sp.texture = _tex_notice
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.position = -_tex_notice.get_size() * 0.5
	add_child(sp)


func _on_state_changed() -> void:
	var bright := GameState.hidden_found.has(HIDDEN_KEY)
	for c in get_children():
		if c is Sprite2D:
			(c as Sprite2D).modulate = Color.WHITE if bright else Color(0.85, 0.85, 0.85)
	monitorable = true


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null
