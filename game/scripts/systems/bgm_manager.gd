extends Node
## 全局背景音乐管理器（autoload）
## 状态机：IDLE（未播）/ PLAYING（正常循环）/ FADING（结局收尾淡出中）/ ENDED（已淡出 stop，等主菜单或新开局接管）。
## 优先使用 res://assets/audio/bgm_city_of_tears.ogg（玩家自行提供的合法音频），
## 否则使用内置原创曲 res://assets/audio/bgm_rain_city.ogg。

const BGM_CANDIDATES: Array[String] = [
	"res://assets/audio/bgm_city_of_tears.ogg",
	"res://assets/audio/bgm_rain_city.ogg",
]
const VOLUME_DB: float = -8.0

const MODE_IDLE := 0       # 未播
const MODE_PLAYING := 1    # 正常循环播放
const MODE_FADING := 2     # 结局收尾：正在淡出
const MODE_ENDED := 3      # 结局收尾：已淡出并 stop，等主菜单/新开局接管
const SILENCE_DB := -60.0

var _player: AudioStreamPlayer = null
var _stream_path: String = ""
var _mode: int = MODE_IDLE
var _fade_tween: Tween = null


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
	# 结局收尾中 / 已收尾：等 restart_for_menu 或新开局显式接管，不再因 game_completed 停播
	if _mode == MODE_FADING or _mode == MODE_ENDED:
		return
	if not _player.playing:
		_start_fresh(0.0)
	else:
		_mode = MODE_PLAYING


func _on_state_changed() -> void:
	_sync_playback()


func _on_finished() -> void:
	# 双保险：即使音频资源未开启 loop 标记，PLAYING 状态下结束也自动从头循环；FADING/ENDED 不重播
	if _player != null and _player.stream != null and _mode == MODE_PLAYING:
		_player.play(0.0)


func play_bgm() -> void:
	if _player != null and _player.stream != null and not _player.playing \
			and _mode != MODE_FADING and _mode != MODE_ENDED:
		_start_fresh(0.0)


func stop_bgm() -> void:
	_kill_fade()
	if _player != null:
		_player.stop()
		_player.volume_db = VOLUME_DB
	_mode = MODE_IDLE


func get_stream_path() -> String:
	return _stream_path


func get_mode() -> int:
	return _mode


## 从曲首新开一段：打断淡出 / 接管 ENDED，音量复位到 VOLUME_DB；fade_in > 0 时先压 24dB 再淡入
func _start_fresh(fade_in: float) -> void:
	_kill_fade()
	_player.stop()
	_player.volume_db = VOLUME_DB
	_player.play(0.0)
	_mode = MODE_PLAYING
	if fade_in > 0.0:
		_player.volume_db = VOLUME_DB - 24.0
		_fade_tween = create_tween()
		_fade_tween.set_ease(Tween.EASE_OUT)
		_fade_tween.set_trans(Tween.TRANS_SINE)
		_fade_tween.tween_property(_player, "volume_db", VOLUME_DB, fade_in)


## 结局收尾淡出（幂等）：淡出结束后 stop、音量复位、MODE_ENDED
func fade_out_and_stop(duration: float = 2.0) -> void:
	if _player == null or _player.stream == null:
		return
	if _mode == MODE_FADING or _mode == MODE_ENDED:
		return
	_kill_fade()
	if not _player.playing:
		_player.stop()
		_player.volume_db = VOLUME_DB
		_mode = MODE_ENDED
		return
	_mode = MODE_FADING
	_fade_tween = create_tween()
	_fade_tween.set_ease(Tween.EASE_IN)
	_fade_tween.set_trans(Tween.TRANS_SINE)
	_fade_tween.tween_property(_player, "volume_db", SILENCE_DB, maxf(duration, 0.05))
	_fade_tween.finished.connect(_on_fade_finished)


## 进入主菜单：无论当前 FADING / ENDED / PLAYING 都打断接管，从曲首 0.0 重新起播
func restart_for_menu(fade_in: float = 0.5) -> void:
	if _player == null or _player.stream == null:
		return
	_kill_fade()
	_player.stop()
	_player.volume_db = VOLUME_DB
	_player.stream_paused = false
	_player.play(0.0)
	_mode = MODE_PLAYING
	if fade_in > 0.0:
		_player.volume_db = VOLUME_DB - 24.0
		_fade_tween = create_tween()
		_fade_tween.set_ease(Tween.EASE_OUT)
		_fade_tween.set_trans(Tween.TRANS_SINE)
		_fade_tween.tween_property(_player, "volume_db", VOLUME_DB, fade_in)


func _on_fade_finished() -> void:
	if _player != null:
		_player.stop()
		_player.volume_db = VOLUME_DB
	_mode = MODE_ENDED
	_fade_tween = null


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
