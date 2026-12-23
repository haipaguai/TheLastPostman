extends Interactable
## item_duty_log_lighthouse：L2 木箱顶值班日志（item，#8 纸境折角夹层，416,262）。
## 读写 GameState：mirror_aimed（门控）、log_page_folded、letter_3_found、clues_found（add_clue("lighthouse_log_signs")）。
## 三态贴图：合上 → 翻开 → 夹层信已取出；未照到值班台时贴图压暗。
## 掀开折角只 emit lighthouse_log_fold_lines，由控制器在对话关闭后弹 letter_03 信纸；本脚本不直接发 letter:letter_03。

const TEX_CLOSED := "res://assets/art/props/lighthouse/duty_log.png"
const TEX_OPEN := "res://assets/art/props/lighthouse/duty_log_open.png"
const TEX_ENVELOPE := "res://assets/art/props/lighthouse/letter_03_envelope.png"

@export var interact_size: Vector2 = Vector2(44, 46)
@export var shape_offset: Vector2 = Vector2(-4, -4)

var _tex_closed: Texture2D = null
var _tex_open: Texture2D = null
var _tex_envelope: Texture2D = null


func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_duty_log_lighthouse"
	if interact_type.is_empty():
		interact_type = "item"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	if _find_collision_shape() == null:
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = interact_size
		cs.shape = rect
		cs.position = shape_offset
		add_child(cs)
	_tex_closed = load(TEX_CLOSED)
	_tex_open = load(TEX_OPEN)
	_tex_envelope = load(TEX_ENVELOPE)
	_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if not GameState.mirror_aimed:
		return StoryDB.get_prompt("item_duty_log_lighthouse_dark")
	if not GameState.log_page_folded:
		return StoryDB.get_prompt("item_duty_log_lighthouse")
	if not GameState.letter_3_found:
		return StoryDB.get_prompt("item_duty_log_lighthouse_fold")
	return StoryDB.get_prompt("item_duty_log_lighthouse_read")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	# 未照到值班台：太暗
	if not GameState.mirror_aimed:
		dialogue_requested.emit("lighthouse_log_dark")
		return
	# 第一次翻开：记下文号记号
	if not GameState.log_page_folded:
		GameState.log_page_folded = true
		GameState.add_clue("lighthouse_log_signs")
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_log_open_lines")
		_on_state_changed()
		return
	# 掀开折角：取信（信纸由控制器在对话关闭后弹出）
	if not GameState.letter_3_found:
		GameState.letter_3_found = true
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_log_fold_lines")
		_on_state_changed()
		return
	# 已取信：只回一句
	dialogue_requested.emit("lighthouse_log_read_again")


func _build_visual() -> void:
	var sp := Sprite2D.new()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sp)


func _state_texture() -> Texture2D:
	if GameState.letter_3_found:
		return _tex_envelope
	if GameState.log_page_folded:
		return _tex_open
	return _tex_closed


func _on_state_changed() -> void:
	var dark := not GameState.mirror_aimed and not GameState.letter_3_found
	for c in get_children():
		if c is Sprite2D:
			var tex := _state_texture()
			c.texture = tex
			if tex != null:
				c.position = -tex.get_size() * 0.5
			c.modulate = Color(0.7, 0.7, 0.7) if dark else Color.WHITE
	monitorable = true


func _find_collision_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c
	return null
