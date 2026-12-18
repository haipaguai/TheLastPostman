extends Node2D
## 序章控制器：开场独白 → 拉开抽屉拿三封信并依次展示（顺带旧放大镜）→ 可选邮路图 / 告示牌彩蛋 → 后门切森林。
## 松耦合对接：Player 节点名 "Player"；HUD 节点名 "HUD"；契约方法 set_modal_open。

const HIDDEN_KEYS: Array = ["office_front_door", "office_route_map", "office_rule_sign"]
const PROLOGUE_T_A: float = 60.0
const PROLOGUE_T_B: float = 120.0
const DRAWER_LETTER_SEQUENCE: Array[String] = ["letter_01", "letter_02", "letter_03"]

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody2D = $Player
@onready var photo_viewer: CanvasLayer = $PhotoViewer

var _transitioning: bool = false
## 公示板全家福放大展示是否打开
var _photo_open: bool = false
## 抽屉取信展示流程：""（空闲）/ "intro"（抽屉对白）/ "letters"（依次展示三封信）/ "outro"（收尾独白）
var _drawer_stage: String = ""
var _drawer_letter_queue: Array[String] = []


func _ready() -> void:
	add_to_group("level_controller")
	hud.set_letter_count(GameState.letters_taken.size(), 3)
	for node in get_tree().get_nodes_in_group("interactables"):
		if not is_ancestor_of(node):
			continue
		if node.has_signal("dialogue_requested"):
			node.dialogue_requested.connect(_on_dialogue_requested)
		if node.has_signal("interacted"):
			node.interacted.connect(_on_interacted)
		if node.has_signal("opened"):
			node.opened.connect(_on_door_opened)
	player.prompt_changed.connect(hud.set_prompt)
	hud.modal_changed.connect(_on_modal_changed)
	hud.show_dialogue("prologue_intro")


# ── 统一契约方法 ──────────────────────────────────────────────

func set_modal_open(open: bool) -> void:
	if open:
		LevelManager.set_timer_paused(true)
		if player != null and player.has_method("set_input_enabled"):
			player.call("set_input_enabled", false)
		hud.set_prompt("")
	else:
		LevelManager.set_timer_paused(false)
		if player != null and player.has_method("set_input_enabled"):
			player.call("set_input_enabled", true)
		_refresh_prompt()


func get_current_room() -> String:
	return "old_post_office"


# ── 交互 / 对话回调 ───────────────────────────────────────────

func _on_dialogue_requested(dialogue_id: String) -> void:
	if dialogue_id == "photo:family_photo":
		_open_photo_view()
		return
	if dialogue_id == "office_drawer_open":
		_begin_drawer_sequence()
		return
	if dialogue_id.begins_with("letter:"):
		hud.show_letter(dialogue_id.substr(7))
	else:
		hud.show_dialogue(dialogue_id)


# ── 公示板全家福：放大展示，交互键 / Esc / 点击 / 触屏关闭 ──────────

func _input(event: InputEvent) -> void:
	if not _photo_open:
		return
	var close_requested: bool = false
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
		close_requested = true
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_requested = true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_requested = true
	if event is InputEventScreenTouch and event.pressed:
		close_requested = true
	if close_requested:
		get_viewport().set_input_as_handled()
		_close_photo_view()


func _open_photo_view() -> void:
	if _photo_open:
		return
	_photo_open = true
	photo_viewer.visible = true
	set_modal_open(true)


func _close_photo_view() -> void:
	if not _photo_open:
		return
	_photo_open = false
	photo_viewer.visible = false
	set_modal_open(false)


func _on_interacted(_object_id: String) -> void:
	hud.set_letter_count(GameState.letters_taken.size(), 3)
	if player != null and player.has_method("refresh_prompt"):
		player.call("refresh_prompt")


func _on_modal_changed(is_open: bool) -> void:
	player.set_input_enabled(not is_open)
	if not is_open:
		_advance_drawer_sequence()


# ── 抽屉取三封信：对白 → 依次展示 letter_01/02/03 → 收尾独白 ─────

func _begin_drawer_sequence() -> void:
	_drawer_stage = "intro"
	_drawer_letter_queue = DRAWER_LETTER_SEQUENCE.duplicate()
	hud.show_dialogue("office_drawer_open")


func _advance_drawer_sequence() -> void:
	if _drawer_stage.is_empty():
		return
	if _drawer_stage == "intro":
		_drawer_stage = "letters"
		_show_next_drawer_letter()
	elif _drawer_stage == "letters":
		if _drawer_letter_queue.is_empty():
			_drawer_stage = "outro"
			hud.show_dialogue("office_lens_found")
		else:
			_show_next_drawer_letter()
	elif _drawer_stage == "outro":
		_drawer_stage = ""


func _show_next_drawer_letter() -> void:
	if _drawer_letter_queue.is_empty():
		return
	var letter_id: String = _drawer_letter_queue.pop_front()
	hud.show_letter(letter_id)


func _on_door_opened(object_id: String) -> void:
	if object_id != "door_back_office":
		return
	if _transitioning:
		return
	_transitioning = true
	GameState.prologue_done = true
	var rating: String = LevelManager.compute_rating(HIDDEN_KEYS, HIDDEN_KEYS.size(), PROLOGUE_T_A, PROLOGUE_T_B)
	var hits: int = 0
	for key in HIDDEN_KEYS:
		if GameState.hidden_found.has(key):
			hits += 1
	hud.show_result(rating, LevelManager.elapsed_time, hits, HIDDEN_KEYS.size())
	await get_tree().create_timer(1.5).timeout
	if is_inside_tree():
		LevelManager.transit_to_level("forest")


# ── 提示刷新 ──────────────────────────────────────────────────

func _refresh_prompt() -> void:
	if player == null:
		return
	var target = player.get("_current_target")
	if target != null and is_instance_valid(target) and target.has_method("get_prompt"):
		hud.set_prompt(String(target.call("get_prompt")))