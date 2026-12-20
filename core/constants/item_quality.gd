class_name ItemQuality
## 【道具品质：五品 × 三阶 = 15 档】
##
## 参考《凡人修仙传》的分法：凡、黄、玄、地、天 五个品阶，每个品阶再分 下、中、上 三阶。
## 内部用一个 0~14 的整数表示，好处是能直接比大小、能排序、能算下标：
##
##   0 凡品·下   1 凡品·中   2 凡品·上
##   3 黄品·下   4 黄品·中   5 黄品·上
##   6 玄品·下   7 玄品·中   8 玄品·上
##   9 地品·下  10 地品·中  11 地品·上
##  12 天品·下  13 天品·中  14 天品·上
##
## 强度公式（全系统统一用这一个函数算，绝不各写一套）：
##   倍率 = 2 的(品阶)次方 × 1.2 的(阶次)次方
## 也就是：跨一个品阶翻一倍，同一个品阶内每升一阶 +20%。
## 这样“黄品·上”(2.88) 永远打不过“玄品·下”(4.0)，但只差 1.39 倍，
## 玩家换到高一品时能感觉到明显的跃迁，又不会因为差一点就完全没用。

const MIN: int = 0
const MAX: int = 14

## 五个品阶的中文名，下标 = 品阶
const TIER_NAMES: Array[String] = ["凡品", "黄品", "玄品", "地品", "天品"]

## 三个阶次的中文名，下标 = 阶次
const GRADE_NAMES: Array[String] = ["下阶", "中阶", "上阶"]

## 每个品阶的颜色：凡灰白、黄土黄、玄青碧、地赤金、天紫气
const TIER_COLORS: Array[Color] = [
	Color(0.78, 0.76, 0.72),  # 凡品：灰白
	Color(0.79, 0.64, 0.25),  # 黄品：土黄
	Color(0.25, 0.66, 0.60),  # 玄品：青碧
	Color(0.83, 0.45, 0.25),  # 地品：赤金
	Color(0.62, 0.38, 0.84),  # 天品：紫气
]


## 由 0~14 的编号取品阶（0 凡 ~ 4 天）
static func tier_of(q: int) -> int:
	return clampi(q, MIN, MAX) / 3


## 由 0~14 的编号取阶次（0 下 ~ 2 上）
static func grade_of(q: int) -> int:
	return clampi(q, MIN, MAX) % 3


## 由品阶 + 阶次拼成编号
static func make(tier: int, grade: int) -> int:
	return clampi(tier, 0, 4) * 3 + clampi(grade, 0, 2)


## 强度倍率。整个游戏里所有“按品质放大”的地方都必须调它
static func mult(q: int) -> float:
	return pow(2.0, float(tier_of(q))) * pow(1.2, float(grade_of(q)))


## 完整名字，例如“玄品·上阶”
static func name_of(q: int) -> String:
	return TIER_NAMES[tier_of(q)] + "·" + GRADE_NAMES[grade_of(q)]


## 颜色，用于名字染色和边框
static func color_of(q: int) -> Color:
	return TIER_COLORS[tier_of(q)]


## 边框粗细：下阶细、中阶中、上阶粗，配合颜色做到“一眼看出档次”
static func border_width(q: int) -> int:
	return 1 + grade_of(q)


## 是否达到“上阶”（用来给开箱加光效）
static func is_top_grade(q: int) -> bool:
	return grade_of(q) == 2


## 把编号夹到合法范围
static func clamp_q(q: int) -> int:
	return clampi(q, MIN, MAX)
