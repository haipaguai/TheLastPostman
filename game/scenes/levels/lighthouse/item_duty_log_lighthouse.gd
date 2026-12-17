extends Interactable
## item_duty_log_lighthouse：灯室 L2 值班台值班日志（item，#5 纸境折角夹层，420,262）。
## 契约：节点不存状态，成败一律读写 GameState；文案只走 StoryDB。
## 三态占位视觉：暗灰（没照到光）→ 纸黄（已翻开）→ 信封白（夹层信已取出）。
## letter_3_found 后不再可交互，get_prompt() 返回 ""。

const TEX_CLOSED := "res://assets/art/props/lighthouse/duty_log.png"
const TEX_OPEN := "res://assets/art/props/lighthouse/duty_log_open.png"
const TEX_ENVELOPE := "res://assets/art/props/lighthouse/letter_03_envelope.png"

@export var interact_size: Vector2 = Vector2(32, 32)
@export var shape_offset: Vector2 = Vector2.ZERO
@export var visual_size: Vector2 = Vector2(32, 32)
## 未照到光：暗灰
@export var visual_color_dark: Color = Color(0.35, 0.35, 0.35)
## 已翻开日志：旧纸黄
@export var visual_color_open: Color = Color(0.72, 0.66, 0.5)
## 夹层信已露出：信封白
@export var visual_color_envelope: Color = Color(0.95, 0.93, 0.88)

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
	if not _has_visual():
		_build_visual()
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.letter_3_found:
		return ""
	if not GameState.mirror_aimed:
		return StoryDB.get_prompt("item_duty_log_lighthouse_dark")
	if not GameState.log_page_folded:
		return StoryDB.get_prompt("item_duty_log_lighthouse")
	return StoryDB.get_prompt("item_duty_log_lighthouse_fold")


func can_interact() -> bool:
	return not GameState.letter_3_found


func _do_interact() -> void:
	if GameState.letter_3_found:
		return
	if not GameState.mirror_aimed:
		dialogue_requested.emit("lighthouse_log_dark")
		return
	if not GameState.log_page_folded:
		GameState.log_page_folded = true
		GameState.add_clue("lighthouse_log_signs")
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_log_open_lines")
		_on_state_changed()
		return
	GameState.letter_3_found = true
	GameState.notify_changed()
	dialogue_requested.emit("letter:letter_03")
	_on_state_changed()


func _build_visual() -> void:
	if _tex_closed != null:
		var sp := Sprite2D.new()
		sp.texture = _tex_closed
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.position = -_tex_closed.get_size() * 0.5
		add_child(sp)
		return
	var cr := ColorRect.new()
	cr.color = visual_color_open
	cr.position = -visual_size * 0.5
	cr.size = visual_size
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)


func _state_texture() -> Texture2D:
	if GameState.letter_3_found:
		return _tex_envelope
	if GameState.log_page_folded:
		return _tex_open
	return _tex_closed


func _on_state_changed() -> void:
	var col := visual_color_dark
	if GameState.letter_3_found:
		col = visual_color_envelope
	elif GameState.log_page_folded:
		col = visual_color_open
	if GameState.letter_3_found:
		if is_node_ready():
			set_deferred("monitorable", false)
		else:
			monitorable = false
	else:
		monitorable = true
	var dark := not GameState.mirror_aimed and not GameState.letter_3_found
	for c in get_children():
		if c is Sprite2D:
			var tex := _state_texture()
			c.texture = tex
			if tex != null:
				c.position = -tex.get_size() * 0.5
			c.modulate = Color(0.7, 0.7, 0.7) if dark else Color.WHITE
		elif c is ColorRect:
			c.color = col


func _find_collision_shape() -> CollisionShape2D:
	for c in get_children():
		if c is CollisionShape2D:
			return c
	return null


func _has_visual() -> bool:
	for c in get_children():
		if c is ColorRect or c is Label or c is Sprite2D or c is TextureRect:
			return true
	return false
