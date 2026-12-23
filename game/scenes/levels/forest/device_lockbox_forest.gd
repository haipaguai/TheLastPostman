extends Interactable
## device_lockbox_forest：屋前上锁的旧木箱（四位数字转盘锁，密码 9173 来自 A 段公示板告示）。
## 开锁界面由 forest.gd 弹出 ForestLock（forest_digit_lock.tscn）；本脚本只按 GameState 切换贴图/提示。
## 状态只读写 GameState.forest_box_opened；文案只走 StoryDB。

signal lock_requested

@export var sprite_locked: Texture2D
@export var sprite_open: Texture2D

@onready var _visual: Sprite2D = get_node_or_null("Visual")
@onready var _lock_icon: Sprite2D = get_node_or_null("LockIcon")


func _ready() -> void:
	if object_id.is_empty():
		object_id = "device_lockbox_forest"
	if interact_type.is_empty():
		interact_type = "device"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	GameState.state_changed.connect(_sync_from_state)
	_sync_from_state()


func get_prompt() -> String:
	if GameState.forest_box_opened:
		return StoryDB.get_prompt("device_lockbox_forest_open")
	return StoryDB.get_prompt("device_lockbox_forest_locked")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	if GameState.forest_box_opened:
		dialogue_requested.emit("forest_box_empty")
		return
	lock_requested.emit()


func _sync_from_state() -> void:
	if _visual != null:
		_visual.texture = sprite_open if GameState.forest_box_opened else sprite_locked
	if _lock_icon != null:
		_lock_icon.visible = not GameState.forest_box_opened