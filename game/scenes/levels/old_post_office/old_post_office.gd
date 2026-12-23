extends Node2D
## 序章控制器：片头黑白照片轮播 → 开场独白 → 公示板全家福可看 → 拉开抽屉拿三封信并依次展示（顺带旧放大镜）
## → 可选邮路图 / 告示牌彩蛋 → 后门切森林。
## 松耦合对接：Player 节点名 "Player"；HUD 节点名 "HUD"；契约方法 set_modal_open。

const HIDDEN_KEYS: Array = ["office_front_door", "office_route_map", "office_rule_sign"]
const PROLOGUE_T_A: float = 60.0
const PROLOGUE_T_B: float = 120.0
## 序章角色比例：与森林关一致（1.8×）
const PROLOGUE_PLAYER_SCALE: float = 1.8
const DRAWER_LETTER_SEQUENCE: Array[String] = ["letter_01", "letter_02", "letter_03"]

const INTRO_SLIDES: Array[String] = [
	"res://assets/art/intro/office_intro_01_return.png",
	"res://assets/art/intro/office_intro_02_town.png",
	"res://assets/art/intro/office_intro_03_post_office.png",
	"res://assets/art/intro/office_intro_04_push_door.png",
]
## 片头每张：淡入 0.7s → 停留 3.2s → 淡出到黑 0.6s，全程极轻微推近（Ken Burns，缓入缓出，幅度很小以免晃动感）
const INTRO_FADE_IN: float = 0.7
const INTRO_HOLD: float = 3.2
const INTRO_FADE_OUT: float = 0.6
const INTRO_ZOOM: float = 1.035
## 抽屉数字锁（密码 0910）与开锁音效
const DRAWER_UNLOCK_SFX: String = "res://assets/audio/sfx/drawer_lock_unlock.wav"
const DRAWER_TICK_SFX: String = "res://assets/audio/sfx/drawer_lock_tick.wav"

@onready var hud: CanvasLayer = $HUD
@onready var player: CharacterBody2D = $Player
@onready var photo_viewer: CanvasLayer = $PhotoViewer
@onready var intro_slides: CanvasLayer = $IntroSlides
@onready var intro_slide: TextureRect = $IntroSlides/Slide
@onready var intro_film: ColorRect = $IntroSlides/FilmOverlay
@onready var drawer_lock: CanvasLayer = $DrawerLock
@onready var drawer: Interactable = $Interactables/ContainerDeskDrawerOffice
@onready var sfx_unlock: AudioStreamPlayer = $SfxUnlock
@onready var sfx_tick: AudioStreamPlayer = $SfxTick

var _transitioning: bool = false
## 片头照片轮播
var _intro_playing: bool = false
var _intro_index: int = 0
var _intro_time: float = 0.0
## 抽屉数字锁界面是否打开
var _lock_open: bool = false
## 公示板全家福放大展示
var _photo_open: bool = false
## 抽屉取信展示流程：""（空闲）/ "intro"（抽屉对白）/ "letters"（依次展示三封信）/ "outro"（收尾独白）
var _drawer_stage: String = ""
var _drawer_letter_queue: Array[String] = []


func _ready() -> void:
	add_to_group("level_controller")
	if player != null:
		if player.has_method("set_body_scale"):
			player.call("set_body_scale", PROLOGUE_PLAYER_SCALE)
		var half_w: float = 16.0 * PROLOGUE_PLAYER_SCALE
		if "min_x" in player:
			player.set("min_x", half_w)
		if "max_x" in player:
			player.set("max_x", 640.0 - half_w)
	hud.set_letter_count(GameState.remaining_letter_count(), 3)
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
	_setup_sfx()
	drawer_lock.connect("unlocked", _on_drawer_unlocked)
	drawer_lock.connect("canceled", _on_drawer_lock_canceled)
	drawer_lock.connect("digit_changed", _on_lock_digit_changed)
	_start_intro_slides()
	_tel_room_enter()


func _tel_room_enter() -> void:
	var t: Node = get_node_or_null("/root/Telemetry")
	if t == null and not is_instance_valid(t):
		return
	var via: String = "init"
	var lm: Node = get_node_or_null("/root/LevelManager")
	if lm != null and lm.has_method("get_room_via_for_init"):
		via = String(lm.call("get_room_via_for_init"))
	if t != null and is_instance_valid(t):
		t.call("log_event", "room_enter", {"level": "old_post_office", "room": "old_post_office", "via": via})


func _setup_sfx() -> void:
	if ResourceLoader.exists(DRAWER_UNLOCK_SFX):
		sfx_unlock.stream = load(DRAWER_UNLOCK_SFX) as AudioStream
	if ResourceLoader.exists(DRAWER_TICK_SFX):
		sfx_tick.stream = load(DRAWER_TICK_SFX) as AudioStream


# ── 片头黑白照片轮播（黑底淡入淡出 + 缓慢推近，交互键/点击可跳过） ──────

func _start_intro_slides() -> void:
	_intro_playing = true
	_intro_index = 0
	_intro_time = 0.0
	intro_slides.visible = true
	set_modal_open(true)
	_load_intro_slide(0)


func _load_intro_slide(index: int) -> void:
	intro_slide.texture = load(INTRO_SLIDES[index]) as Texture2D
	intro_slide.modulate = Color(1, 1, 1, 0)
	intro_slide.scale = Vector2.ONE
	intro_slide.pivot_offset = Vector2(320, 180)
	# 老胶片叠加层（颗粒/雪花/扫描线/暗角）随照片一起淡入淡出，转场之间回到纯黑
	intro_film.modulate = Color(1, 1, 1, 0)


func _process(delta: float) -> void:
	if not _intro_playing:
		return
	_intro_time += delta
	var total: float = INTRO_FADE_IN + INTRO_HOLD + INTRO_FADE_OUT
	var alpha: float = 1.0
	if _intro_time <= INTRO_FADE_IN:
		alpha = _intro_time / INTRO_FADE_IN
	elif _intro_time > INTRO_FADE_IN + INTRO_HOLD:
		alpha = 1.0 - clampf((_intro_time - INTRO_FADE_IN - INTRO_HOLD) / INTRO_FADE_OUT, 0.0, 1.0)
	alpha = clampf(alpha, 0.0, 1.0)
	var eased_alpha: float = smoothstep(0.0, 1.0, alpha)
	intro_slide.modulate = Color(1, 1, 1, eased_alpha)
	intro_film.modulate = Color(1, 1, 1, eased_alpha)
	# 缓入缓出的极缓慢推近，避免画面边缘出现突兀位移/抖动
	var zoom_t: float = smoothstep(0.0, 1.0, clampf(_intro_time / total, 0.0, 1.0))
	var z: float = 1.0 + (INTRO_ZOOM - 1.0) * zoom_t
	intro_slide.scale = Vector2(z, z)
	if _intro_time >= total:
		_intro_index += 1
		_intro_time = 0.0
		if _intro_index >= INTRO_SLIDES.size():
			_finish_intro_slides()
		else:
			_load_intro_slide(_intro_index)


func _finish_intro_slides() -> void:
	if not _intro_playing:
		return
	_intro_playing = false
	intro_slides.visible = false
	set_modal_open(false)
	hud.show_dialogue("prologue_intro")


func _is_advance_event(event: InputEvent) -> bool:
	var hit: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel")
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		hit = true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hit = true
	if event is InputEventScreenTouch and event.pressed:
		hit = true
	return hit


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


# ── 输入拦截：片头跳过 / 全家福关闭 ──────────────────────────────

func _input(event: InputEvent) -> void:
	if _intro_playing:
		if _is_advance_event(event):
			get_viewport().set_input_as_handled()
			_finish_intro_slides()
		return
	# 数字锁打开时输入交给 DrawerLock 自己处理（Esc/方向键/数字键/按钮），这里不抢
	if _lock_open:
		return
	if not _photo_open:
		return
	if _is_advance_event(event):
		get_viewport().set_input_as_handled()
		_close_photo_view()


# ── 交互 / 对话回调 ───────────────────────────────────────────

func _on_dialogue_requested(dialogue_id: String) -> void:
	if dialogue_id == "photo:family_photo":
		_open_photo_view()
		return
	if dialogue_id == "drawer:locked":
		_open_drawer_lock()
		return
	if dialogue_id == "office_drawer_open":
		_begin_drawer_sequence()
		return
	if dialogue_id.begins_with("letter:"):
		hud.show_letter(dialogue_id.substr(7))
	else:
		hud.show_dialogue(dialogue_id)


func _on_interacted(_object_id: String) -> void:
	hud.set_letter_count(GameState.remaining_letter_count(), 3)
	if player != null and player.has_method("refresh_prompt"):
		player.call("refresh_prompt")


func _on_modal_changed(is_open: bool) -> void:
	player.set_input_enabled(not is_open)
	if not is_open:
		_advance_drawer_sequence()


# ── 公示板全家福：放大展示，交互键 / Esc / 点击 / 触屏关闭 ──────────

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


# ── 抽屉四位数字锁（0910）：对上即开并直接取信 ────────────────────

func _open_drawer_lock() -> void:
	if _lock_open:
		return
	_lock_open = true
	drawer_lock.visible = true
	drawer_lock.call("open_lock")
	set_modal_open(true)


func _on_drawer_lock_canceled() -> void:
	if not _lock_open:
		return
	_lock_open = false
	drawer_lock.call("close_lock")
	set_modal_open(false)


func _on_lock_digit_changed() -> void:
	if sfx_tick.stream != null:
		sfx_tick.play()


func _on_drawer_unlocked() -> void:
	if not _lock_open:
		return
	_lock_open = false
	drawer_lock.call("close_lock")
	# 记住抽屉已解锁（回到本关/读档都不再上锁），并播出开锁音效
	GameState.add_clue("office_drawer_unlocked")
	GameState.notify_changed()
	if sfx_unlock.stream != null:
		sfx_unlock.play()
	set_modal_open(false)
	# 数字对了直接打开抽屉并取信：由抽屉脚本发 office_drawer_open 进入取信展示流程
	drawer.call("unlock_and_open")
	hud.set_letter_count(GameState.remaining_letter_count(), 3)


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
