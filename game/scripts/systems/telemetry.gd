extends Node
## Telemetry（自动加载）：本地优先、匿名的轻量埋点。
## - 事件以 JSONL 追加写入 user://telemetry.jsonl（可用 TELEMETRY_LOG_PATH 环境变量或 set_log_path_for_test 改路径）；
## - 只记录本地匿名会话 ID，不采集设备/账号等隐私信息；
## - 通过 GameState.state_changed 做「状态差分」，不侵入各谜题脚本即可覆盖 4 关谜题/收集进度；
## - 打开开发者面板（DevPanel）即标记 is_dev=true，本会话后续事件全部带 is_dev=true，便于试玩数据隔离；
## - 任何埋点失败都只 push_warning，不影响游戏流程；
## - export_json()/export_csv() 导出到 user:// 下并返回绝对路径。

const LOG_VERSION: int = 1
const DEFAULT_LOG_PATH: String = "user://telemetry.jsonl"
const DEFAULT_EXPORT_JSON: String = "user://telemetry_export.json"
const DEFAULT_EXPORT_CSV: String = "user://telemetry_export.csv"
const CSV_HEADER: Array = ["timestamp_iso", "session", "is_dev", "event", "level", "room", "object_id", "elapsed_ms", "data_json"]
## 卡点嫌疑检查：每 5s 看一次；在关卡内且距上次进度 > 60s，同一房间只记一次
const STUCK_CHECK_INTERVAL: float = 5.0
const STUCK_IDLE_THRESHOLD: float = 60.0
## 这些事件与「当前场景上下文」无关，顶层 level/room 只取 data 里的显式值，避免带出旧场景的上下文
const CONTEXT_EXEMPT: Array = [
	"session_start", "session_end", "menu_click", "settings_open", "settings_close",
	"level_enter", "level_exit", "level_skip", "level_rollback", "game_complete",
]
## 触发「进度更新」的事件（用于卡点嫌疑计时）
const PROGRESS_EVENTS: Array = ["room_enter", "interact_ok", "level_enter"]
## 灯塔关隐藏点（与 lighthouse 控制器 / 尾章结算口径一致）
const LIGHTHOUSE_HIDDEN_KEYS: Array = ["lighthouse_symbols", "lighthouse_window", "lighthouse_flag", "lighthouse_notice"]
const LIGHTHOUSE_T_A: float = 180.0
const LIGHTHOUSE_T_B: float = 360.0
## 状态差分里单独处理（不记 puzzle_flag）的 bool 字段
const DELIVERED_FIELD_MAP: Dictionary = {
	"letter_1_delivered": "letter_01",
	"letter_2_delivered": "letter_02",
	"letter_3_delivered": "letter_03",
}
const ARRAY_DIFF_FIELDS: Dictionary = {
	"hidden_found": "hidden",
	"clues_found": "clues",
	"letters_taken": "letters",
	"word_tokens": "words",
}

var _log_path: String = DEFAULT_LOG_PATH
var _session_id: String = ""
var _is_dev: bool = false
var _session_end_logged: bool = false
var _warned_write: bool = false

var _prev_state: Dictionary = {}
var _state_ready: bool = false
var _bulk_hint: String = ""

var _last_progress_sec: float = 0.0
var _stuck_check_acc: float = 0.0
var _stuck_reported_room: String = ""

var _lighthouse_level_complete_logged: bool = false
var _game_complete_logged: bool = false
var _pending_stuck: Dictionary = {}


func _ready() -> void:
	_session_id = _make_session_id()
	var env_path: String = OS.get_environment("TELEMETRY_LOG_PATH")
	if not env_path.is_empty():
		_log_path = env_path
	_last_progress_sec = _now_sec()

	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and gs.has_signal("state_changed"):
		if not gs.state_changed.is_connected(_on_state_changed):
			gs.state_changed.connect(_on_state_changed)
	_prev_state = _take_snapshot()
	_state_ready = true
	_log_session_start.call_deferred()


func _process(delta: float) -> void:
	_stuck_check_acc += delta
	if _stuck_check_acc < STUCK_CHECK_INTERVAL:
		return
	_stuck_check_acc = 0.0
	_check_stuck()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_log_session_end()


func _exit_tree() -> void:
	_log_session_end()


# ── 公共 API ──────────────────────────────────────────────────────

## 记录一条事件；自动补齐上下文（level / room / elapsed_ms / session / is_dev）。
func log_event(event: String, data: Dictionary = {}) -> void:
	if event.is_empty():
		return
	var rec: Dictionary = _build_record(event, data)
	_append_record(rec)
	if PROGRESS_EVENTS.has(event):
		_note_progress()


## 标记当前会话为开发者调试会话：本会话后续所有事件 is_dev=true。
func mark_dev_session() -> void:
	_is_dev = true


func is_dev_session() -> bool:
	return _is_dev


func get_log_path() -> String:
	return _log_path


## 测试用：切换到临时日志文件，避免污染真实 user://telemetry.jsonl（同时重置已读快照）。
func set_log_path_for_test(path: String) -> void:
	if path.is_empty():
		return
	_log_path = path
	_prev_state = _take_snapshot()


## 读取日志里的全部事件（跳过坏行）。
func read_events() -> Array:
	var out: Array = []
	if not FileAccess.file_exists(_log_path):
		return out
	var f: FileAccess = FileAccess.open(_log_path, FileAccess.READ)
	if f == null:
		push_warning("Telemetry: 无法读取日志 %s" % _log_path)
		return out
	while not f.eof_reached():
		var line: String = f.get_line().strip_edges()
		if line.is_empty():
			continue
		var parsed: Variant = JSON.parse_string(line)
		if typeof(parsed) == TYPE_DICTIONARY:
			out.append(parsed)
	f.close()
	return out


## 清空当前日志文件（保留会话 ID 与 is_dev 状态）。
func clear() -> void:
	if not FileAccess.file_exists(_log_path):
		return
	var abs_path: String = ProjectSettings.globalize_path(_log_path)
	var err: int = DirAccess.remove_absolute(abs_path)
	if err != OK:
		# 删不掉就截断为空文件
		var f: FileAccess = FileAccess.open(_log_path, FileAccess.WRITE)
		if f != null:
			f.store_string("")
			f.close()
		else:
			push_warning("Telemetry: 无法清空日志 %s" % _log_path)


## 导出 JSON：{generated_at, session, count, events:[...]}。返回生成的绝对路径（失败返回 ""）。
func export_json(path: String = DEFAULT_EXPORT_JSON) -> String:
	if path.is_empty():
		path = DEFAULT_EXPORT_JSON
	var events: Array = read_events()
	var payload: Dictionary = {
		"generated_at": _iso_now(),
		"session": _session_id,
		"is_dev": _is_dev,
		"count": events.size(),
		"events": events,
	}
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Telemetry: 无法写入导出文件 %s" % path)
		return ""
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	return ProjectSettings.globalize_path(path)


## 导出 CSV（UTF-8 BOM，Excel 可直接打开）。返回生成的绝对路径（失败返回 ""）。
func export_csv(path: String = DEFAULT_EXPORT_CSV) -> String:
	if path.is_empty():
		path = DEFAULT_EXPORT_CSV
	var events: Array = read_events()
	var lines: PackedStringArray = PackedStringArray()
	lines.append(_csv_join(CSV_HEADER))
	for ev in events:
		if typeof(ev) != TYPE_DICTIONARY:
			continue
		var e: Dictionary = ev
		var data_val: Variant = e.get("data", {})
		var data_json: String = JSON.stringify(data_val) if typeof(data_val) == TYPE_DICTIONARY else String(data_val)
		var row: Array = [
			String(e.get("ts_iso", "")),
			String(e.get("session", "")),
			"true" if bool(e.get("is_dev", false)) else "false",
			String(e.get("event", "")),
			String(e.get("level", "")),
			String(e.get("room", "")),
			String(e.get("object_id", "")),
			str(int(e.get("elapsed_ms", 0))),
			data_json,
		]
		lines.append(_csv_join(row))
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Telemetry: 无法写入导出文件 %s" % path)
		return ""
	f.store_string("\uFEFF" + "\n".join(lines) + "\n")
	f.close()
	return ProjectSettings.globalize_path(path)


## 关卡结算（统一入口，HUD 结算面板与灯塔终局都会调用；灯塔只记一次）。
func log_level_complete(level_key: String, rating: String, time_sec: float, hidden_hits: int, hidden_total: int, skipped: bool = false) -> void:
	if level_key == "lighthouse":
		if _lighthouse_level_complete_logged:
			return
		_lighthouse_level_complete_logged = true
	var remaining: int = _remaining_letters()
	log_event("level_complete", {
		"level": level_key,
		"rating": rating,
		"time_sec": int(round(time_sec)),
		"hidden_hits": hidden_hits,
		"hidden_total": hidden_total,
		"remaining_letters": remaining,
		"skipped": skipped,
	})


## 全篇完成（只记一次；跳关结束灯塔也会以 skipped=true 记一次便于区分）。
func log_game_complete(total_time_sec: float, rating: String = "", skipped: bool = false) -> void:
	if _game_complete_logged:
		return
	_game_complete_logged = true
	var data: Dictionary = {
		"total_time_sec": int(round(total_time_sec)),
		"skipped": skipped,
	}
	if not rating.is_empty():
		data["rating"] = rating
	log_event("game_complete", data)


## LevelManager 在 reset/skip/prev/new_game 等批量改状态前调用，用于给合并事件标 data.source。
func set_bulk_hint(source: String) -> void:
	_bulk_hint = source


# ── 内部：事件构建与写盘 ──────────────────────────────────────────

func _make_session_id() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "s_%d_%04d" % [int(Time.get_unix_time_from_system()), rng.randi_range(0, 9999)]


func _now_sec() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _iso_now() -> String:
	return Time.get_datetime_string_from_system(true) + "Z"


func _current_elapsed_ms() -> int:
	var lm: Node = get_node_or_null("/root/LevelManager")
	if lm == null:
		return 0
	var t: Variant = lm.get("elapsed_time")
	if t == null:
		return 0
	return int(float(t) * 1000.0)


func _remaining_letters() -> int:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("remaining_letter_count"):
		return int(gs.call("remaining_letter_count"))
	return 0


func _build_record(event: String, data: Dictionary) -> Dictionary:
	var data_copy: Dictionary = data.duplicate(true)
	var exempt: bool = CONTEXT_EXEMPT.has(event)
	var level_ctx: String = String(data_copy.get("level", "")) if (exempt or data_copy.has("level")) else _context_level()
	var room_ctx: String = String(data_copy.get("room", "")) if (exempt or data_copy.has("room")) else _context_room()
	var elapsed_ms: int = _current_elapsed_ms()
	if data_copy.has("elapsed_ms"):
		elapsed_ms = int(data_copy.get("elapsed_ms", elapsed_ms))
	var rec: Dictionary = {
		"v": LOG_VERSION,
		"ts": int(Time.get_unix_time_from_system() * 1000.0),
		"ts_iso": _iso_now(),
		"session": _session_id,
		"is_dev": _is_dev,
		"event": event,
		"level": level_ctx,
		"room": room_ctx,
		"object_id": String(data_copy.get("object_id", "")),
		"elapsed_ms": elapsed_ms,
		"data": data_copy,
	}
	return rec


func _append_record(rec: Dictionary) -> void:
	var line: String = JSON.stringify(rec)
	if line.is_empty():
		push_warning("Telemetry: 事件序列化失败 %s" % String(rec.get("event", "")))
		return
	var f: FileAccess = null
	if FileAccess.file_exists(_log_path):
		f = FileAccess.open(_log_path, FileAccess.READ_WRITE)
		if f != null:
			f.seek_end()
	else:
		f = FileAccess.open(_log_path, FileAccess.WRITE)
	if f == null:
		if not _warned_write:
			_warned_write = true
			push_warning("Telemetry: 无法写入日志 %s，后续埋点将被忽略" % _log_path)
		return
	f.store_string(line + "\n")
	f.close()


func _csv_field(v: String) -> String:
	if v.find(",") >= 0 or v.find("\"") >= 0 or v.find("\n") >= 0 or v.find("\r") >= 0:
		return "\"" + v.replace("\"", "\"\"") + "\""
	return v


func _csv_join(row: Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for cell in row:
		parts.append(_csv_field(String(cell)))
	return ",".join(parts)


# ── 内部：上下文 ──────────────────────────────────────────────────

func _level_scene() -> Node:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var cs: Node = tree.current_scene
	if cs == null or not is_instance_valid(cs):
		return null
	if cs.is_in_group("level_controller"):
		return cs
	return null


func _context_level() -> String:
	var cs: Node = _level_scene()
	if cs == null:
		return ""
	var lm: Node = get_node_or_null("/root/LevelManager")
	if lm != null:
		var k: Variant = lm.get("current_level_key")
		if k != null and not String(k).is_empty():
			return String(k)
	var p: String = cs.scene_file_path
	if not p.is_empty():
		return p.get_file().get_basename()
	return String(cs.name).to_lower()


func _context_room() -> String:
	var cs: Node = _level_scene()
	if cs == null:
		return ""
	# 森林没有房间，只有 A/B 两段：直接读控制器的 _seg（0=seg_a, 1=seg_b）
	if cs.get("_seg") != null:
		return "seg_a" if int(cs.get("_seg")) == 0 else "seg_b"
	if cs.has_method("get_current_room"):
		var r: Variant = cs.call("get_current_room")
		if r != null:
			return String(r)
	return ""


func _note_progress() -> void:
	_last_progress_sec = _now_sec()
	_stuck_reported_room = ""


func _check_stuck() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var lm: Node = get_node_or_null("/root/LevelManager")
	if lm == null:
		return
	if bool(lm.get("transitioning")) or bool(lm.get("timer_paused")):
		return
	var dp: Node = get_node_or_null("/root/DevPanel")
	if dp != null and dp.has_method("is_open") and bool(dp.call("is_open")):
		return
	var cs: Node = _level_scene()
	if cs == null:
		return
	var idle: float = _now_sec() - _last_progress_sec
	if idle < STUCK_IDLE_THRESHOLD:
		return
	var level_key: String = _context_level()
	var room_key: String = _context_room()
	var key: String = "%s|%s" % [level_key, room_key]
	if _stuck_reported_room == key:
		return
	_stuck_reported_room = key
	var px: float = 0.0
	var p: Node = cs.get_node_or_null("Player")
	if p == null:
		p = cs.find_child("Player", true, false)
	if p != null and is_instance_valid(p) and p is Node2D:
		px = (p as Node2D).position.x
	_pending_stuck = {"level": level_key, "room": room_key, "x": int(round(px)), "idle_sec": int(idle)}
	_stuck_emit.call_deferred()


func _stuck_emit() -> void:
	if _pending_stuck.is_empty():
		return
	var d: Dictionary = _pending_stuck
	_pending_stuck = {}
	log_event("stuck_suspect", d)


# ── 内部：会话起止 ────────────────────────────────────────────────

func _log_session_start() -> void:
	var scene: String = ""
	var tree: SceneTree = get_tree()
	if tree != null and tree.current_scene != null:
		scene = tree.current_scene.scene_file_path
	if scene.is_empty():
		scene = String(ProjectSettings.get_setting("application/run/main_scene"))
	log_event("session_start", {"scene": scene})


func _log_session_end() -> void:
	if _session_end_logged:
		return
	_session_end_logged = true
	log_event("session_end", {})


# ── 内部：状态差分 ────────────────────────────────────────────────

func _take_snapshot() -> Dictionary:
	var gs: Node = get_node_or_null("/root/GameState")
	if gs == null:
		return {}
	if gs.has_method("serialize"):
		var s: Variant = gs.call("serialize")
		if typeof(s) == TYPE_DICTIONARY:
			return s
	return {}


func _on_state_changed() -> void:
	if not _state_ready:
		return
	var cur: Dictionary = _take_snapshot()
	var prev: Dictionary = _prev_state
	_prev_state = cur
	var hint: String = _bulk_hint
	_bulk_hint = ""
	if prev.is_empty() or cur.is_empty():
		_prev_state = cur
		return
	var d: Dictionary = _diff_states(prev, cur)
	var names: Array = d["names"]
	if names.is_empty():
		return
	var bulk: bool = (not hint.is_empty()) or bool(d["reset"]) or names.size() >= 4
	if bulk:
		if hint == "new_game" or hint == "continue":
			_reset_session_flags()
		var src: String = hint
		if src.is_empty():
			src = "reset_or_restore" if bool(d["reset"]) else "bulk"
		log_event("state_bulk_change", {"source": src, "changed": names.size(), "fields": names})
		return
	# 个别变化：按新增/变化逐条记录
	for key in d["hidden"]:
		log_event("hidden_found", {"key": String(key)})
	for key in d["clues"]:
		log_event("clue_added", {"key": String(key)})
	var remaining: int = _remaining_letters()
	for lid in d["letters"]:
		log_event("letter_taken", {"letter_id": String(lid), "remaining": remaining})
	for lid in d["delivered"]:
		log_event("letter_delivered", {"letter_id": String(lid), "remaining": _remaining_letters()})
	for tok in d["words"]:
		log_event("word_token_added", {"token": String(tok)})
	for f in d["bools"]:
		log_event("puzzle_flag", {"field": String(f)})
	for it in d["ints"]:
		log_event("puzzle_flag", {"field": String(it["field"]), "value": int(it["value"])})
	_note_progress()
	if d["delivered"].has("letter_03"):
		var info: Dictionary = _lighthouse_result()
		var rating: String = String(info["rating"])
		log_level_complete("lighthouse", rating, _current_elapsed_sec(), int(info["hidden_hits"]), int(info["hidden_total"]), false)
		log_game_complete(_current_elapsed_sec(), rating, false)


func _diff_states(prev: Dictionary, cur: Dictionary) -> Dictionary:
	var d: Dictionary = {
		"hidden": [], "clues": [], "letters": [], "words": [],
		"delivered": [], "bools": [], "ints": [],
		"reset": false, "names": [],
	}
	for fname in ARRAY_DIFF_FIELDS.keys():
		var bucket: String = String(ARRAY_DIFF_FIELDS[fname])
		var a: Array = prev.get(fname, [])
		var b: Array = cur.get(fname, [])
		for item in b:
			if not a.has(item):
				d[bucket].append(item)
				d["names"].append("%s:%s" % [fname, String(item)])
		for item in a:
			if not b.has(item):
				d["reset"] = true
				d["names"].append("%s:-%s" % [fname, String(item)])
	for k in cur.keys():
		if ARRAY_DIFF_FIELDS.has(k):
			continue
		if not prev.has(k):
			continue
		var pv: Variant = prev[k]
		var cv: Variant = cur[k]
		if typeof(cv) == TYPE_BOOL:
			if bool(cv) and not bool(pv):
				if DELIVERED_FIELD_MAP.has(k):
					d["delivered"].append(String(DELIVERED_FIELD_MAP[k]))
				else:
					d["bools"].append(String(k))
				d["names"].append(String(k))
			elif bool(pv) and not bool(cv):
				d["reset"] = true
				d["names"].append(String(k))
		elif typeof(cv) == TYPE_INT:
			if int(cv) != int(pv):
				if int(cv) < int(pv):
					d["reset"] = true
				d["ints"].append({"field": String(k), "value": int(cv), "prev": int(pv)})
				d["names"].append(String(k))
	return d


func _reset_session_flags() -> void:
	_lighthouse_level_complete_logged = false
	_game_complete_logged = false


func _current_elapsed_sec() -> float:
	var lm: Node = get_node_or_null("/root/LevelManager")
	if lm == null:
		return 0.0
	var t: Variant = lm.get("elapsed_time")
	if t == null:
		return 0.0
	return float(t)


func _lighthouse_result() -> Dictionary:
	var hits: int = 0
	var gs: Node = get_node_or_null("/root/GameState")
	if gs != null:
		var hf: Variant = gs.get("hidden_found")
		if hf is Array:
			for key in LIGHTHOUSE_HIDDEN_KEYS:
				if (hf as Array).has(key):
					hits += 1
	var rating: String = ""
	var lm: Node = get_node_or_null("/root/LevelManager")
	if lm != null and lm.has_method("compute_rating"):
		rating = String(lm.call("compute_rating", LIGHTHOUSE_HIDDEN_KEYS, LIGHTHOUSE_HIDDEN_KEYS.size(), LIGHTHOUSE_T_A, LIGHTHOUSE_T_B))
	elif hits >= LIGHTHOUSE_HIDDEN_KEYS.size() and _current_elapsed_sec() <= LIGHTHOUSE_T_A:
		rating = "A"
	elif hits * 2 >= LIGHTHOUSE_HIDDEN_KEYS.size() and _current_elapsed_sec() <= LIGHTHOUSE_T_B:
		rating = "B"
	else:
		rating = "C"
	return {"rating": rating, "hidden_hits": hits, "hidden_total": LIGHTHOUSE_HIDDEN_KEYS.size()}