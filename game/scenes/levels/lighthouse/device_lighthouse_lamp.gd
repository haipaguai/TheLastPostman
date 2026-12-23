extends Interactable
## device_lighthouse_lamp：L2 大透镜 / 灯座（device，主线点灯三步：添油 → 点芯 → 转透镜四格）。
## 读写 GameState：has_lighthouse_oil / oil_poured / wick_lit / lens_turns / has_match / mirror_aimed / lighthouse_powered。
## 无贴图（大透镜、光斑、光晕、光束由背景与控制器 FX 负责），只保留碰撞热区；文案只走 StoryDB。

const MAX_TURNS: int = 4

@export var interact_size: Vector2 = Vector2(200, 110)
@export var shape_offset: Vector2 = Vector2(101, 68)


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_lighthouse_lamp"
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
	GameState.state_changed.connect(_on_state_changed)
	_on_state_changed()


func get_prompt() -> String:
	if GameState.lens_turns >= MAX_TURNS:
		return StoryDB.get_prompt("device_lighthouse_lamp_aimed")
	if GameState.wick_lit:
		return StoryDB.get_prompt("device_lighthouse_lamp_turn")
	if GameState.oil_poured:
		return StoryDB.get_prompt("device_lighthouse_lamp_wick")
	if GameState.has_lighthouse_oil:
		return StoryDB.get_prompt("device_lighthouse_lamp_oil")
	return StoryDB.get_prompt("device_lighthouse_lamp_look")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	# 1. 光已经照到值班台：只回独白，不改状态
	if GameState.lens_turns >= MAX_TURNS:
		dialogue_requested.emit("lighthouse_lamp_aimed_again")
		return
	# 2. 灯芯已点：转动透镜一格（上限 4）
	if GameState.wick_lit:
		GameState.lens_turns = mini(GameState.lens_turns + 1, MAX_TURNS)
		if GameState.lens_turns >= MAX_TURNS:
			GameState.mirror_aimed = true
			GameState.lighthouse_powered = true
			GameState.notify_changed()
			dialogue_requested.emit("lighthouse_lens_turn_4")
		else:
			GameState.notify_changed()
			dialogue_requested.emit("lighthouse_lens_turn_%d" % GameState.lens_turns)
		return
	# 3. 已添油未点芯：有火柴才点燃，否则失败独白
	if GameState.oil_poured:
		if not GameState.has_match:
			dialogue_requested.emit("lighthouse_lamp_no_match")
			return
		GameState.wick_lit = true
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_lamp_lit")
		return
	# 4. 拿到灯油：添油并消耗灯油
	if GameState.has_lighthouse_oil:
		GameState.oil_poured = true
		GameState.has_lighthouse_oil = false
		GameState.notify_changed()
		dialogue_requested.emit("lighthouse_lamp_oil")
		return
	# 5. 灯座干着
	dialogue_requested.emit("lighthouse_lamp_dry")


func _on_state_changed() -> void:
	monitorable = true


func _find_child_of_type(node: Node, type_name: String) -> Node:
	for c in node.get_children():
		if c.get_class() == type_name:
			return c
	return null
