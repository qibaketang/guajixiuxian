class_name FormatUtils
## 【格式化工具】把数值转成玩家容易读的文字。


## 修为显示：最多保留一位小数。例：format_amount(1234.56) 返回 "1234.6"
static func format_amount(value: float) -> String:
	return "%.1f" % value


## 倍率显示。例：format_mult(1.5) 返回 "1.5倍"
static func format_mult(value: float) -> String:
	return "%.1f倍" % value


## 境界全称：大境界 + 小境界。例："炼气三层"
static func format_realm(realm: int, sub_level: int) -> String:
	var cn: Array[String] = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]
	if realm == Enums.Realm.MORTAL:
		return "凡人"
	return Enums.realm_name(realm) + cn[clampi(sub_level - 1, 0, 8)] + "层"


## 品质全称：品质名 + 物品名。例："黄品 · 吐纳之体"
static func format_quality_name(quality: int, name: String) -> String:
	return Enums.quality_name(quality) + " · " + name
