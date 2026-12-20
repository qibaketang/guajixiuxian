class_name Enums
## 【全部枚举】用有名字的选项代替 0、1、2 这种魔法数字。
##
## 用法示例：if quality == Enums.Quality.GOLD:  比  if quality == 3:  可读得多。
## 枚举的真实值（等号后面的数字）会存进存档，定下后不要随意改动或插入新值，
## 只允许在末尾追加。


## 品质（品阶）。天赋、法宝、功法、洞府共用这一套等级
enum Quality {
	COMMON,  ## 凡品
	YELLOW,  ## 黄品
	MYSTIC,  ## 玄品
	EARTH,  ## 地品
	HEAVEN,  ## 天品
	IMMORTAL,  ## 仙品
}

## 境界（大境界）。从凡人到渡劫，顺序固定
enum Realm {
	MORTAL,  ## 凡人（尚未踏入修行）
	QI_REFINING,  ## 炼气
	FOUNDATION,  ## 筑基
	GOLDEN_CORE,  ## 金丹
	NASCENT_SOUL,  ## 元婴
	SPIRIT_TRANSFORM,  ## 化神
	VOID_REFINING,  ## 炼虚
	BODY_MERGE,  ## 合体
	GREAT_VEHICLE,  ## 大乘
	TRIBULATION,  ## 渡劫
}

## 战斗的阶段（状态机用）
enum BattlePhase {
	PLAYER_TURN,  ## 轮到玩家选择行动
	ENEMY_TURN,  ## 妖魔行动中
	VICTORY,  ## 战斗胜利
	DEFEAT,  ## 战斗失败
	FLED,  ## 玩家逃跑成功
}

## 玩家在战斗里可选的行动类型
enum BattleActionType {
	ATTACK,  ## 普通攻击
	SKILL,  ## 施放功法
	DEFEND,  ## 防御（本回合减伤）
	ITEM,  ## 使用丹药
	FLEE,  ## 逃跑
}

## 一条属性加成是“加上去”还是“乘上去”
## 例如 攻击力 100：ADD 20 变成 120，MUL 0.2 变成 120，两者并存时先加后乘
enum ModifierType {
	ADD,  ## 加算：直接加上一个数值
	MUL,  ## 乘算：按百分比放大
}


## 把品质枚举转成中文名，用于界面显示
static func quality_name(q: int) -> String:
	match q:
		Quality.COMMON: return "凡品"
		Quality.YELLOW: return "黄品"
		Quality.MYSTIC: return "玄品"
		Quality.EARTH: return "地品"
		Quality.HEAVEN: return "天品"
		Quality.IMMORTAL: return "仙品"
		_: return "未知"


## 把境界枚举转成中文名
static func realm_name(r: int) -> String:
	match r:
		Realm.MORTAL: return "凡人"
		Realm.QI_REFINING: return "炼气"
		Realm.FOUNDATION: return "筑基"
		Realm.GOLDEN_CORE: return "金丹"
		Realm.NASCENT_SOUL: return "元婴"
		Realm.SPIRIT_TRANSFORM: return "化神"
		Realm.VOID_REFINING: return "炼虚"
		Realm.BODY_MERGE: return "合体"
		Realm.GREAT_VEHICLE: return "大乘"
		Realm.TRIBULATION: return "渡劫"
		_: return "未知"


## 把品质转成对应的颜色，用于界面染色。由低到高：灰 → 黄 → 紫 → 蓝 → 金 → 青
static func quality_color(q: int) -> Color:
	match q:
		Quality.COMMON: return Color(0.60, 0.63, 0.62)
		Quality.YELLOW: return Color(0.85, 0.76, 0.42)
		Quality.MYSTIC: return Color(0.66, 0.50, 0.85)
		Quality.EARTH: return Color(0.45, 0.66, 0.88)
		Quality.HEAVEN: return Color(0.95, 0.78, 0.35)
		Quality.IMMORTAL: return Color(0.50, 0.90, 0.80)
		_: return Color.WHITE
