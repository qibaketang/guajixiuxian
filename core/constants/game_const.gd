class_name GameConst
## 【全局数值常量】整个游戏共用的固定数值，全部集中在这里。
##
## 为什么要集中：同一个数字散落在十个脚本里，改一处漏九处。
## 写在这里之后，所有脚本引用的是“名字”，调整时只改这一个文件。


# ---------- 存档 ----------

## 最多允许几个存档位
const MAX_SAVE_SLOTS: int = 3

## 存档文件夹（user:// 是 Godot 给每个游戏单独划的系统目录， Windows 下在
## %APPDATA%\Godot\app_userdata\长生问道\ ，不会丢，也不怕游戏文件被移动）
const SAVE_DIR: String = "user://saves/"

## 单个存档的文件名格式，%d 会被替换成存档编号
const SAVE_FILE_FORMAT: String = "save_%d.json"

## 存档格式的版本号。以后存档内容有变化时加 1，并写对应的升级函数
const SAVE_VERSION: int = 1


# ---------- 时间与挂机 ----------

## 打坐修为的结算间隔（秒）。每 0.1 秒结算一次，显示既流畅又不浪费性能
const CULTIVATION_TICK: float = 0.1

## 打坐基础速度：炼气一层时，每秒获得多少修为
const CULTIVATION_BASE_RATE: float = 5.0

## 每提升一个小境界，打坐速度乘以多少。
## 这个数要略小于突破需求 1.5 倍的增长，这样每一层花的时间是缓慢变长的：
## 炼气一层约 12 秒，炼气九层约 22 秒，金丹一层约 1 分半，渡劫后期约 半小时。
## 想整体调快就加大这个数（例如 1.45），想更慢就调小（例如 1.32）
const CULTIVATION_RATE_GROWTH: float = 1.4

## 点一下人物立绘，相当于多少秒的打坐收益。
## 定 30 秒是想让“点”这件事真的有手感：开局每秒 0.03 出头，点一下能涨 1 点左右，
## 攒够一层只要几十下，玩家愿意主动点；嫌多嫌少改这一个数就行。
const TAP_GAIN_SECONDS: float = 30.0

## 人物周围同时漂浮几个灵气光点（纯装饰，不产修为）
const ORB_COUNT: int = 6

## 离线收益最多结算多长时间（小时）。超过这个时长的部分不再给修为，
## 防止“挂一年上线直接满级”破坏节奏
const OFFLINE_CAP_HOURS: float = 8.0

## 正常修炼时长按 progression.json 中的境界与层数查表。
const MEDITATE_SECONDS_PER_LEVEL: float = 60.0

## 挂机秘境：每打通一轮，给“当前层突破需求”的百分之多少修为
## 0.09 就是 9%，配合一轮 1.5~2 分钟，大约 5 分钟升一层
const IDLE_ROUND_WIN_RATIO: float = 0.09

## 挂机秘境：打输了给多少（3%）。输了也给，避免玩家觉得白挂
const IDLE_ROUND_LOSE_RATIO: float = 0.03

## 挂机战斗的播放倍速。2.0 表示战斗动画快放一倍，一轮大约省一半时间
const IDLE_SPEED: float = 2.0

## 自动存档间隔（秒）。每 30 秒静默存一次，防止崩溃丢进度
const AUTOSAVE_INTERVAL: float = 30.0


# ---------- 界面 ----------

## 全屏界面切换动画的时长（秒）
const SCREEN_FADE_TIME: float = 0.25

## 弹窗打开 / 关闭动画的时长（秒）
const PANEL_FADE_TIME: float = 0.15

## 提示文字（toast）停留多久后自动消失（秒）
const TOAST_DURATION: float = 2.0

## 数字滚动动画时长（秒），修为变化时数字平滑增加而不是瞬间跳变
const NUMBER_TWEEN_TIME: float = 0.3
