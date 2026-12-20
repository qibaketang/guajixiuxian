class_name TimeUtils
## 【时间工具】时间戳、时长格式化、离线时长计算。


## 取当前时间戳（从 1970 年到现在过了多少秒）。存档时记下来，下次用来算离线多久
static func now() -> float:
	return Time.get_unix_time_from_system()


## 把秒数转成便于阅读的时长。
## 例：format_duration(3720) 返回 "1小时3分"
static func format_duration(seconds: float) -> String:
	var s: int = int(maxf(seconds, 0.0))

	if s < 60:
		return "%d秒" % s

	var minutes: int = s / 60
	var secs: int = s % 60

	if minutes < 60:
		return "%d分%d秒" % [minutes, secs]

	var hours: int = minutes / 60
	var rest_minutes: int = minutes % 60

	if hours < 24:
		return "%d小时%d分" % [hours, rest_minutes]

	var days: int = hours / 24
	return "%d天%d小时" % [days, hours % 24]


## 计算两个时间戳之间过了多久，并限制上限。
## 用途：离线收益不能无限算，最多按 cap_hours 小时结算
static func elapsed_since(timestamp: float, cap_hours: float) -> float:
	var diff: float = now() - timestamp
	var cap_seconds: float = cap_hours * 3600.0
	return clampf(diff, 0.0, cap_seconds)
