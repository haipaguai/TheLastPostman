extends Interactable
## item_painting_boat_lighthouse：L2 后墙小画·小船（item，隐藏点 #20 巴别塔圣歌）。
## 契约：节点不存状态，状态读写 GameState.log_page_folded / symbols_solved / clues_found；文案只走 StoryDB。
## 日志翻开后三幅小画依次对照符号，三幅全对触发隐藏点 lighthouse_symbols。

const clue_key := "symbol_boat"
const TEX_PAINTING := "res://assets/art/props/lighthouse/wall_painting_boat.png"

@export var interact_size: Vector2 = Vector2(56, 80)
@export var shape_offset: Vector2 = Vector2(0, 90)
@export var visual_size: Vector2 = Vector2(32, 32)
@export var visual_color: Color = Color(0.65, 0.5, 0.35)
@export var visual_color_done: Color = Color(1.0, 0.9, 0.6)

var _tex_painting: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_painting_boat_lighthouse"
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
	_tex_painting = load(TEX_PAINTING)
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.log_page_folded:
		return StoryDB.get_prompt(object_id)
	return StoryDB.get_prompt("item_painting_lighthouse")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if not GameState.log_page_folded:
		dialogue_requested.emit("lighthouse_painting_look_boat")
		return
	if GameState.has_clue(clue_key):
		dialogue_requested.emit("lighthouse_painting_again")
		return
	GameState.add_clue(clue_key)
	GameState.symbols_solved += 1
	GameState.notify_changed()
	if GameState.symbols_solved >= 3:
		GameState.trigger_hidden("lighthouse_symbols")
		GameState.add_clue("lighthouse_log_back")
		dialogue_requested.emit("lighthouse_symbols_complete_lines")
	else:
		dialogue_requested.emit("lighthouse_painting_match_boat")
	_on_state_changed()


func _build_visual() -> void:
	if _tex_painting != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_painting
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_painting.get_size() * 0.5
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _on_state_changed() -> void:
	var matched := GameState.has_clue(clue_key)
	for c in get_children():
		if c is Sprite2D:
			(c as Sprite2D).modulate = Color(1.1, 1.05, 0.9) if matched else Color(0.75, 0.75, 0.75)
		elif c is ColorRect:
			c.color = visual_color_done if matched else visual_color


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
