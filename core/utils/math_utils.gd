class_name MathUtils
## 【数学工具】常用的数值计算，全部是“纯函数”——不保存任何数据，调用就有结果。


## 把数值限制在 min_v 和 max_v 之间。
## 例：clamp_value(150, 0, 100) 返回 100
static func clamp_value(value: float, min_v: float, max_v: float) -> float:
	return clampf(value, min_v, max_v)


## 把 from 到 to 之间的进度换算成 0~1。
## 例：progress(50, 0, 100) 返回 0.5
static func progress(current: float, from: float, to: float) -> float:
	if is_equal_approx(from, to):
		return 1.0
	return clampf((current - from) / (to - from), 0.0, 1.0)


## 等比数列的第 n 项：base × growth 的 n 次方。
## 境界修为需求、怪物血量成长都靠它
static func geo(base: float, growth: float, n: int) -> float:
	return base * pow(growth, n)


## 修为主读数保留个位，避免单位缩写吞掉每秒增量。
static func grouped_total(value: float) -> String:
	var digits := str(floori(value))
	for pos in range(digits.length() - 3, 0, -3):
		digits = digits.insert(pos, ",")
	return digits


## 大数字缩写。超过万位用“万”，超过亿位用“亿”。
## 例：format_number(123456) 返回 "12.3万"
static func format_number(value: float) -> String:
	var v: float = absf(value)
	var sign_text: String = "-" if value < 0 else ""

	if v >= 1.0e12:
		return sign_text + _trim(v / 1.0e12) + "万亿"
	if v >= 100000000.0:
		return sign_text + _trim(v / 100000000.0) + "亿"
	elif v >= 10000.0:
		return sign_text + _trim(v / 10000.0) + "万"

	return sign_text + str(int(round(v)))


## 把浮点数显示成最多两位小数，并去掉末尾多余的 0
static func _trim(value: float) -> String:
	var text: String = "%.2f" % value
	while text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
	if text.ends_with("."):
		text = text.substr(0, text.length() - 1)
	return text


## 带上下限的随机整数。例：rand_int(8, 18) 可能返回 8 到 18 的任意整数
static func rand_int(min_v: int, max_v: int) -> int:
	return randi_range(min_v, max_v)


## 按权重随机选一项。
## 参数：一个 {选项: 权重} 的字典。例：{"金": 5, "铁": 30}，金的概率是 5/35
static func pick_weighted(weights: Dictionary) -> Variant:
	var total: float = 0.0
	for key in weights:
		total += float(weights[key])

	if total <= 0.0:
		return null

	var roll: float = randf() * total
	for key in weights:
		roll -= float(weights[key])
		if roll <= 0.0:
			return key

	return weights.keys().back()


## 百分比显示（整数）。例：format_percent(0.78) 返回 "78%"
static func format_percent(ratio: float) -> String:
	return "%d%%" % int(round(ratio * 100.0))
