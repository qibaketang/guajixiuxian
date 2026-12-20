extends Node
## 【设置管理】全游戏共用的设置项：窗口大小、是否全屏、三种音量。
##
## 一句话理解：它负责“记住玩家的偏好”，并在启动时把这些偏好真正应用上去。
##
## 保存在 user://settings.cfg（一个纯文本的小配置文件），关掉游戏也不会丢。
##
## 用法：
##   SettingsManager.set_fullscreen(true)
##   SettingsManager.set_resolution_index(2)
##   SettingsManager.set_volume("master", 0.5)     master / music / sfx
##   以上三个函数都会自动应用 + 保存，调用方不用管别的。

## 配置文件位置
const CONFIG_PATH: String = "user://settings.cfg"

## 可选的窗口尺寸。注意这是“窗口”大小，游戏画面内部始终是 1600×900 的设计尺寸，
## 窗口变大变小时，界面会整体等比缩放，不会错位
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]

## 是否全屏
var fullscreen: bool = false
var battle_text: bool = true
var combat_sounds := true
var quiet_background := true
var interface_motion := true
var scene_detail := true

## 当前窗口尺寸是 RESOLUTIONS 里的第几个
var resolution_index: int = 0

## 三种音量，范围 0.0 ~ 1.0
var master_volume: float = 0.8
var music_volume: float = 0.7
var sfx_volume: float = 0.8


func _ready() -> void:
	# 设置要在任何场景都能用，所以暂停游戏时也照常运行
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	# 等一帧再应用：此时主窗口已经建好，改大小才有效
	call_deferred("apply_all")


# ==================== 读 / 写 ====================

## 从配置文件读取设置。没有配置文件时保持默认值
func load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return

	fullscreen = bool(cfg.get_value("display", "fullscreen", fullscreen))
	scene_detail = bool(cfg.get_value("display","scene_detail",true))
	interface_motion = bool(cfg.get_value("display","interface_motion",true))
	quiet_background = bool(cfg.get_value("display","quiet_background",true))
	combat_sounds = bool(cfg.get_value("audio","combat_sounds",true))
	battle_text = bool(cfg.get_value("display", "battle_text", true))
	resolution_index = int(cfg.get_value("display", "resolution", resolution_index))
	master_volume = float(cfg.get_value("audio", "master", master_volume))
	music_volume = float(cfg.get_value("audio", "music", music_volume))
	sfx_volume = float(cfg.get_value("audio", "sfx", sfx_volume))

	# 防止配置文件被手改坏，越界时拉回合法范围
	resolution_index = clampi(resolution_index, 0, RESOLUTIONS.size() - 1)
	master_volume = clampf(master_volume, 0.0, 1.0)
	music_volume = clampf(music_volume, 0.0, 1.0)
	sfx_volume = clampf(sfx_volume, 0.0, 1.0)


## 把当前设置写进配置文件
func save_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "battle_text", battle_text)
	cfg.set_value("display","scene_detail",scene_detail)
	cfg.set_value("display","interface_motion",interface_motion)
	cfg.set_value("display","quiet_background",quiet_background)
	cfg.set_value("display", "resolution", resolution_index)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio","combat_sounds",combat_sounds)
	cfg.save(CONFIG_PATH)


# ==================== 应用 ====================

## 把显示和音量设置一次性全部应用
func apply_all() -> void:
	apply_display()
	apply_audio()


## 当前是不是在编辑器的“嵌入式游戏窗口”里运行。
##
## 这个模式只支持窗口模式：全屏、移动窗口都会被引擎直接拒绝，
## 输出面板里会不断刷 “Embedded window only supports Windowed mode”。
## 所以这种情况下我们干脆不去动窗口，只保留设置值，等玩家用独立窗口运行时再生效。
func is_embedded_in_editor() -> bool:
	return Engine.has_method("is_embedded_in_editor") and Engine.is_embedded_in_editor()


## 应用窗口设置：全屏，或按选定的尺寸开窗口并居中。
## 返回值：是否真的改变了窗口（嵌入式窗口里会返回 false）
func apply_display() -> bool:
	# 无窗口模式（跑自动测试时）下没有真实窗口，直接跳过
	if DisplayServer.get_name() == "headless":
		return false

	# 编辑器嵌入式窗口：什么都别做，免得刷一堆引擎警告
	if is_embedded_in_editor():
		return false

	var win: Window = get_window()

	if fullscreen:
		win.mode = Window.MODE_FULLSCREEN
		return true

	# 先切回窗口模式，再改尺寸。顺序反了的话，刚从全屏出来时改尺寸会被忽略
	win.mode = Window.MODE_WINDOWED
	var res: Vector2i = RESOLUTIONS[resolution_index]
	win.size = res

	# 把窗口摆到屏幕正中间
	var screen: Vector2i = DisplayServer.screen_get_size()
	win.position = (screen - res) / 2
	return true


## 应用三种音量
func apply_audio() -> void:
	AudioManager.set_master_volume(master_volume)
	AudioManager.set_music_volume(music_volume)
	AudioManager.set_sfx_volume(sfx_volume)


# ==================== 修改并保存 ====================

## 切换全屏。参数：是否全屏。
## 返回值：是否成功。在编辑器的嵌入式窗口里会返回 false（那里不支持全屏）
func set_fullscreen(value: bool) -> bool:
	if value and is_embedded_in_editor():
		return false
	fullscreen = value
	apply_display()
	save_settings()
	return true


## 换窗口尺寸。参数：RESOLUTIONS 里的序号。
## 嵌入式窗口里改不了实际大小，但设置会记住，等用独立窗口运行时自动生效
func set_resolution_index(index: int) -> void:
	resolution_index = clampi(index, 0, RESOLUTIONS.size() - 1)
	# 想换尺寸说明玩家想用窗口模式，自动切回来
	fullscreen = false
	apply_display()
	save_settings()


## 改音量。参数：通道名（master / music / sfx），音量 0.0~1.0
func set_volume(channel: String, value: float) -> void:
	value = clampf(value, 0.0, 1.0)
	match channel:
		"master":
			master_volume = value
		"music":
			music_volume = value
		"sfx":
			sfx_volume = value
	apply_audio()
	save_settings()


## 恢复默认设置
func reset_to_default() -> void:
	scene_detail = true
	combat_sounds = true
	interface_motion = true
	quiet_background = true
	battle_text = true
	fullscreen = false
	resolution_index = 0
	master_volume = 0.8
	music_volume = 0.7
	sfx_volume = 0.8
	apply_all()
	save_settings()


## 取得可选窗口尺寸列表（给设置界面画按钮用）
func get_resolutions() -> Array[Vector2i]:
	return RESOLUTIONS


## 取得某种音量的当前值。参数：通道名
func get_volume(channel: String) -> float:
	match channel:
		"master":
			return master_volume
		"music":
			return music_volume
		"sfx":
			return sfx_volume
	return 1.0
