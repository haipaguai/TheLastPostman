extends Node
## 全局背景音乐管理器（autoload）
## 从主菜单开始无限循环播放 BGM，直到整局游戏通关（GameState.game_completed = true）才停止。
## 优先使用 res://assets/audio/bgm_city_of_tears.ogg（玩家自行提供的合法音频），
## 否则使用内置原创曲 res://assets/audio/bgm_rain_city.ogg。

const BGM_CANDIDATES: Array[String] = [
	"res://assets/audio/bgm_city_of_tears.ogg",
	"res://assets/audio/bgm_rain_city.ogg",
]
const VOLUME_DB: float = -8.0

var _player: AudioStreamPlayer = null
var _stream_path: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.name = "BgmPlayer"
	add_child(_player)
	_load_stream()
	_player.finished.connect(_on_finished)
	if GameState.has_signal("state_changed"):
		GameState.state_changed.connect(_on_state_changed)
	_sync_playback()


func _load_stream() -> void:
	for path in BGM_CANDIDATES:
		if ResourceLoader.exists(path):
			_stream_path = path
			break
	if _stream_path == "":
		push_warning("BgmManager: 未找到背景音乐资源")
		return
	var res = load(_stream_path)
	if res is AudioStreamOggVorbis:
		(res as AudioStreamOggVorbis).loop = true
	elif res is AudioStreamMP3:
		(res as AudioStreamMP3).loop = true
	elif res is AudioStreamWAV:
		(res as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	_player.stream = res
	_player.volume_db = VOLUME_DB


func _sync_playback() -> void:
	if _player == null or _player.stream == null:
		return
	var completed: bool = bool(GameState.get("game_completed"))
	if completed:
		if _player.playing:
			_player.stop()
	elif not _player.playing:
		_player.play()


func _on_state_changed() -> void:
	_sync_playback()


func _on_finished() -> void:
	# 双保险：即使音频资源未开启 loop 标记，结束时也自动从头循环
	if _player != null and _player.stream != null and not bool(GameState.get("game_completed")):
		_player.play()


func play_bgm() -> void:
	if _player != null and _player.stream != null and not _player.playing:
		_player.play()


func stop_bgm() -> void:
	if _player != null and _player.playing:
		_player.stop()


func get_stream_path() -> String:
	return _stream_path