extends Node2D
## 玉莲照夜。父层控制晋升时钟和显隐，本层只在掌心金光收束后播放。

const PETALS := preload("res://assets/art/fx/qi_lotus_petals_v25.png")
const GLOW := preload("res://assets/art/fx/qi_lotus_spark_v25.png")
const PETAL_SHADER := preload("res://ui/qi_lotus.gdshader")
const GOLD := Color(1.0, 0.60, 0.22)
const PEARL := Color(1.0, 0.91, 0.68)
const TILE_SIZE := Vector2(512, 1024)
const PETAL_RECT := Rect2(-256, -918, 512, 1024)
# 层号，瓣序，最终倾角，长度，半宽，延迟，图集列号。左右两侧沿同一花托分别舒展。
const BOWLS := [
	[0, 2, 1.014, 347.0, 81.0, 0.048, 1],
	[0, 1, 0.520, 364.0, 84.0, 0.017, 0],
	[0, 0, -0.019, 397.0, 85.0, 0.0, 0],
	[1, 3, 1.245, 347.0, 79.0, 0.154, 2],
	[1, 2, 0.839, 318.0, 74.0, 0.114, 1],
	[1, 1, 0.366, 310.0, 87.0, 0.082, 2],
	[2, 2, 1.532, 273.0, 50.0, 0.205, 3],
	[2, 1, 1.070, 226.0, 63.0, 0.186, 2]
]

var _progress := 0.0
var _anchor := Vector2.ZERO
var _fx := ShaderMaterial.new()


func _init() -> void:
	_fx.shader = PETAL_SHADER
	material = _fx
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func sample(progress: float, palm: Vector2, night: float) -> void:
	_progress = clampf(progress, 0.0, 1.0)
	_anchor = palm + Vector2(-8, 39)
	_fx.set_shader_parameter("progress", _progress)
	_fx.set_shader_parameter("night", clampf(night, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	if _progress <= 0.0 or _progress >= 1.0:
		return
	var heat := smoothstep(0.0, 0.27, _progress) * (1.0 - smoothstep(0.56, 0.96, _progress))
	_light(_anchor + Vector2(0, -119), Vector2(637, 486), GOLD, 0.39 * heat)
	_light(_anchor + Vector2(0, -90), Vector2(389, 227), PEARL, 0.31 * heat)
	for bowl in BOWLS:
		if bowl[1] != 0:
			_petal(bowl, -1)
		_petal(bowl, 1)
	_pollen()


func _petal(bowl: Array, side: int) -> void:
	var row: int = bowl[0]
	var index: int = bowl[1] * side
	var seed := fposmod(0.6447 * index + row * 0.3274 + 0.27, 1.0)
	var age := _progress - float(bowl[5]) - 0.014 * seed
	if age <= 0.0:
		return
	var opacity := smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.56 + 0.05 * seed, 0.99, _progress))
	var reach := smoothstep(0.0, 0.31, age)
	var open := smoothstep(0.017, 0.365, age)
	var drift := smoothstep(0.58, 1.0, _progress)
	var phase := _progress * TAU + seed * 17.0
	var turn := float(bowl[2]) * side * (0.255 + 0.745 * open + 0.125 * drift) + 0.023 * sin(phase)
	var height := float(bowl[3]) * (0.12 + 0.874 * reach + 0.01 * sin(phase)) * (1.0 + drift * 0.021)
	var half_width := float(bowl[4]) * (0.18 + 0.82 * open) * (0.87 + 0.17 * seed)
	var base := _anchor + Vector2([9, 19, 32][row] * index * open - 23 * drift * drift, [0, 24, 35][row] - 52 * drift)
	var uv := Rect2(float(bowl[6]) * TILE_SIZE.x, 0, TILE_SIZE.x, TILE_SIZE.y)
	draw_set_transform(base, turn, Vector2(side * half_width / 127.0, height / 822.0))
	draw_texture_rect_region(PETALS, PETAL_RECT, uv, Color(1, 1, 1, opacity))
	draw_set_transform(Vector2.ZERO)
	var tip := base + Vector2(sin(turn), -cos(turn)) * height
	var intensity := opacity * reach * (0.76 + 0.24 * sin(phase))
	_light(tip, Vector2.ONE * 60, GOLD, 0.13 * intensity)
	_light(tip, Vector2.ONE * 22, PEARL, 0.28 * intensity)


func _light(at: Vector2, radius: Vector2, tone: Color, intensity: float) -> void:
	draw_texture_rect(GLOW, Rect2(at - radius, radius * 2.0), false, Color(tone, intensity))


func _pollen() -> void:
	# 各粒子使用确定相位，快进和低帧率时仍跟随同一轮绽放。
	for i in 184:
		var seed := fposmod(i * 0.75487766 + 0.19 * sin(i * 4.37), 1.0)
		var depth := fposmod(i * 0.618033989 + 0.14 * cos(i * 5.11), 1.0)
		var t := (_progress - 0.31 * seed) / (0.55 + 0.14 * depth)
		if t <= 0.0 or t >= 1.0:
			continue
		var angle := 3.42 * (fposmod(i * 0.324717957, 1.0) - 0.5)
		var reach := (70 + 297 * depth) * (1.0 - pow(1.0 - t, 2.77))
		var offset := Vector2(sin(angle), -cos(angle) * 0.86) * reach
		offset += Vector2(17 * sin(t * 5 + seed * 9) * t - 37 * t * t, -t * (63 + 97 * seed))
		var opacity := sin(t * PI) * (0.47 + 0.36 * sin(t * 13 + seed * 41))
		var at := _anchor + offset
		var radius := 2.1 + 4.7 * depth
		_light(at, Vector2.ONE * radius * 3.7, GOLD, 0.31 * opacity)
		_light(at, Vector2.ONE * radius, PEARL, opacity)
	var pulse := smoothstep(0.30, 0.55, _progress) * (1.0 - smoothstep(0.65, 1.0, _progress))
	if pulse <= 0.0:
		return
	for i in 138:
		var seed := fposmod(i * 0.7320508 + 0.26 * cos(i * 2.933), 1.0)
		var t := smoothstep(0.33 + 0.24 * seed, 1.0, _progress)
		var angle := 3.63 * (fposmod(i * 0.41421356 + 0.18 * sin(i * 1.71), 1.0) - 0.5)
		var reach := (159 + 197 * fposmod(0.56984 * i + 0.19 * sin(i), 1.0)) * (1.0 + 0.144 * t)
		var at := _anchor + Vector2(sin(angle), -cos(angle)) * reach
		at += Vector2(-t * (37 + 54 * seed), -t * (85 + 122 * seed))
		var shine := pulse * pow(0.5 + 0.5 * cos(seed * 15 + _progress * TAU), 2)
		_light(at, Vector2.ONE * (2.0 + 4.0 * seed), PEARL, shine * 0.86)
