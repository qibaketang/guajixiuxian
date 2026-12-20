extends Node
## 【事件总线】模块之间互相通知的唯一通道。
##
## 一句话理解：这像一个小区公告栏。
##   - 修炼系统改了修为，不直接去喊界面“你来刷新”，而是往公告栏贴一张条；
##   - 关心这件事的界面自己来看公告栏，看到了就刷新。
## 这样修炼系统根本不知道有哪些界面存在，删掉界面、新增界面都不用改它。
##
## 用法（只有两步）：
##   订阅（通常在界面的 _ready 里写一次）：
##       EventBus.cultivation_changed.connect(_on_cultivation_changed)
##   发送（在改变数据的地方写）：
##       EventBus.cultivation_changed.emit(当前值, 上限值)


# ==================== 修炼与境界 ====================

## 修为发生了变化。参数：当前修为，突破所需修为
signal cultivation_changed(current: float, required: float)

## 境界发生了变化（突破小境界或大境界）。参数：新的大境界，新的小境界层数
signal realm_changed(realm: int, sub_level: int)

## 一次打坐结算。参数：这一次增加了多少修为
signal cultivation_ticked(gain: float)


# ==================== 战斗 ====================

## 战斗结束了。参数：胜负结果（Enums.BattlePhase 的值）
signal battle_finished(result: int)


# ==================== 装备与宝箱 ====================

## 装备发生了变化（穿上、脱下、精炼、熔炼、新获得）
signal gear_changed

## 宝箱数量发生了变化（打完秘境多了箱子、开箱少了箱子）
signal chest_changed


# ==================== 资源 ====================

## 晶石数量变化。参数：新的数量
signal crystal_changed(new_amount: int)

## 精力数量变化。参数：新的数量
signal energy_changed(new_amount: float)

## 令牌数量变化。参数：新的数量
signal token_changed(new_amount: int)


# ==================== 界面与流程 ====================

## 场景切换完成了。参数：新场景的路径
signal scene_changed(scene_path: String)

## 请求弹一条提示文字。参数：要显示的文字
signal toast_requested(text: String)

## 请求暂停 / 恢复游戏。参数：true 表示暂停
signal pause_requested(paused: bool)

## 玩家按下了“返回”或 ESC，由最上层界面响应
signal back_requested


# ==================== 存档 ====================

## 存档已写入磁盘
signal game_saved

## 存档已从磁盘读取完成
signal game_loaded
