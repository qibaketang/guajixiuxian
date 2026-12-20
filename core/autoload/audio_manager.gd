extends Node
## 场景决定曲目。交叉淡化可以中途反向，副页面不重置播放位置。
const SCORES := {
	"title":"云开山门", "cave":"松风入定", "realm":"踏雾行", "trial":"破阵照夜"
}
const VARIANTS := {
	"click":["click","click_b","click_c"],
	"hit":["hit","hit_b","hit_c"]
}
const COOLDOWN_MS := {
	"click":58, "page":105, "tap":105, "clear":4500, "fail":8000,
	"breakthrough":1800, "loot":950, "chest":300, "star":375
}
const BATTLE := ["hit","hurt","evade","guard","win","lose","clear","fail"]
const POOL_SIZE := 10
const FADE_TIME := 1.35

var current_score := ""
var _requested_score := ""
var cue_serial := 0
var _voices := {}
var _positions := {}
var _transition: Tween
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cache := {}
var _next := 0
var _last := {}
var _variants := {}
var _focused := true
var _master := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for channel in ["Music","Sfx"]:
		var index = AudioServer.get_bus_index(channel)
		if index<0:
			AudioServer.add_bus()
			index = AudioServer.bus_count-1
			AudioServer.set_bus_name(index,channel)
		AudioServer.set_bus_send(index,"Master")
	for key in SCORES:
		var voice = _player("Music")
		voice.name = "Music_"+key
		voice.volume_linear = 0.0
		_voices[key] = voice
	for i in POOL_SIZE:
		_sfx_pool.append(_player("Sfx"))

func _player(channel: String) -> AudioStreamPlayer:
	var player = AudioStreamPlayer.new()
	player.bus = channel
	add_child(player)
	return player

func play_bgm(key: String) -> void:
	if not SCORES.has(key):
		push_warning("未配置曲目 "+key)
		return
	_requested_score = key
	if key==current_score or _muted(): return
	var target: AudioStreamPlayer = _voices[key]
	if target.stream==null:
		target.stream = load("res://assets/audio/bgm/bgm_"+key+".ogg")
		if target.stream==null: return
	var first = current_score.is_empty()
	current_score = key
	if _transition: _transition.kill()
	if not target.playing:
		target.volume_linear = 0.0
		target.play(_positions.get(key,0.0))
	_transition = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for id in _voices:
		var player: AudioStreamPlayer = _voices[id]
		if not player.playing: continue
		var incoming = id==key
		_transition.tween_property(player,"volume_linear",1.0 if incoming else 0.0,
				.65 if first else FADE_TIME).set_ease(Tween.EASE_OUT if incoming else Tween.EASE_IN)
	_transition.chain().tween_callback(_end_transition)

func _end_transition() -> void:
	for key in _voices:
		var player: AudioStreamPlayer = _voices[key]
		if key==current_score or not player.playing: continue
		if key in ["cave","realm"] or key==_requested_score:
			_positions[key] = fposmod(player.get_playback_position(),player.stream.get_length())
		player.stop()

func _suspend_score() -> void:
	if _transition: _transition.kill()
	current_score = ""
	_end_transition()

func stop_all() -> void:
	_requested_score = ""
	_suspend_score()
	for player in _sfx_pool: player.stop()

func drain() -> void:
	stop_all()
	# 音频线程还需消费已排队的停止指令，固定帧率测试也按实际时钟等候。
	var deadline = Time.get_ticks_msec()+160
	while Time.get_ticks_msec()<deadline:
		if DisplayServer.get_name()=="headless": OS.delay_msec(8)
		await get_tree().process_frame

func play_sfx(cue: String, gain_db := 0.0) -> void:
	# 专用反馈取代同一次操作的默认点击声。变体轮换独立于掉落和战斗随机数。
	cue_serial += 1
	if _muted() or SettingsManager.sfx_volume<=.001: return
	if cue in BATTLE and not SettingsManager.combat_sounds: return
	var now = Time.get_ticks_msec()
	if now-_last.get(cue,-10000)<COOLDOWN_MS.get(cue,45): return
	var file := cue
	if VARIANTS.has(cue):
		var choices = VARIANTS[cue]
		var i = _variants.get(cue,0)
		file = choices[i]
		_variants[cue] = (i+1)%choices.size()
	if not _sfx_cache.has(file):
		var path = "res://assets/audio/sfx/sfx_"+file+".wav"
		if not ResourceLoader.exists(path):
			push_warning("缺少音效 "+path)
			return
		_sfx_cache[file] = load(path)
	_last[cue] = now
	var player := _sfx_pool[_next]
	_next = (_next+1)%POOL_SIZE
	player.stream = _sfx_cache[file]
	player.volume_db = gain_db
	player.set_meta("battle",cue in BATTLE)
	player.play()

func silence_combat() -> void:
	for player in _sfx_pool:
		if player.get_meta("battle",false): player.stop()

func set_focused(active: bool) -> void:
	_focused = active
	_sync_master()

func _muted() -> bool:
	return _master<=.001 or (not _focused and SettingsManager.quiet_background)

func _sync_master() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),_muted())
	if _muted():
		_suspend_score()
		for player in _sfx_pool: player.stop()
	elif not _requested_score.is_empty():
		play_bgm(_requested_score)

func set_master_volume(value: float) -> void:
	_master = clampf(value,0,1)
	_set_bus("Master",_master)
	_sync_master()

func set_music_volume(value: float) -> void:
	_set_bus("Music",value)

func set_sfx_volume(value: float) -> void:
	_set_bus("Sfx",value)
	if value<=.001:
		for player in _sfx_pool: player.stop()

func _set_bus(channel: String, value: float) -> void:
	var index = AudioServer.get_bus_index(channel)
	AudioServer.set_bus_volume_db(index,linear_to_db(clampf(value,.0001,1.0)))
	if channel!="Master": AudioServer.set_bus_mute(index,value<=.001)
