extends RefCounted
## 松风台的炉烟与松尘。由静修层在画完香炉之后调用，共用场景时钟。

const STEPS = 64
# 每一行有一幅五点烟幕和两绺三点细烟。三层可以交错，边缘透明。
const STRIPS = [5, 3, 3]
const STRIDE = 11
static var triangles := PackedInt32Array()


static func draw(v):
	var moving: bool = SettingsManager.interface_motion
	var t: float = v.time if moving else 0.0
	var vent: Vector2 = v.BURNER.position + Vector2(53.5, 17)
	_ember(v, vent, t)
	if v.show_smoke:
		_plume(v, vent, t, v.breeze if moving else 0.8)
	if moving:
		_pollen(v, t)


static func _glow(v, at: Vector2, radii: Vector2, tint: Color):
	v.draw_texture_rect(v.haze, Rect2(at - radii, radii * 2.0), false, tint)


static func _ember(v, vent: Vector2, t: float):
	var heat := 0.91 + 0.06 * sin(t * 2.17) + 0.03 * cos(t * 3.83)
	var gleam: float = heat * (0.63 + 0.34 * v.night + 0.10 * v.rain)
	var ground := vent + Vector2(0, 84)
	# 两只前足压住石面。湿石在两足之间映出炉火的余光。
	for dx in [-26, 26]:
		_glow(v, ground + Vector2(dx, 0), Vector2(10, 2.3), Color("241508aa"))
	_glow(v, ground + Vector2(0, 3), Vector2(46, 8), Color(1, 0.62, 0.22, 0.20 * gleam))
	_glow(v, ground + Vector2(0, 10), Vector2(15, 16), Color(1, 0.75, 0.38, gleam * (0.08 + 0.22 * v.rain)))
	_glow(v, vent, Vector2(31, 27), Color(1, 0.54, 0.12, 0.29 * gleam))
	_glow(v, vent-Vector2(0, 7), Vector2(3.2, 4.6), Color(1, 0.88, 0.53, 0.86 * gleam))
	# 光从炉盖的镂空处透出，保留中间的青玉钮。
	for side in [-1, 1]:
		_glow(v, vent + Vector2(8 * side, 4), Vector2(6, 3), Color(1, 0.59, 0.13, 0.62 * gleam))
		_glow(v, vent + Vector2(13 * side, 10), Vector2(5, 3), Color(1, 0.73, 0.28, 0.45 * gleam))
	_glow(v, vent + Vector2(0, -7), Vector2(5, 6), Color(1, 0.88, 0.53, 0.51 * gleam))


static func _connect_rows():
	for row: int in STEPS:
		var base := row * STRIDE
		for count: int in STRIPS:
			for k: int in range(count - 1):
				var a := base + k
				var b := a + STRIDE
				triangles.append_array([a, b, a + 1, a + 1, b, b + 1])
			base += count


static func _plume(v, vent: Vector2, t: float, wind: float):
	if triangles.is_empty():
		_connect_rows()
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	points.resize((STEPS + 1) * STRIDE)
	colors.resize(points.size())
	var reach := 88.0 + 50.0 * minf(wind, 1.55)
	var height: float = 216.0 - 21.0 * v.rain
	var ink := Color("fffcf2").lerp(Color("c7e1f3"), v.night * 0.67)
	var light: float = 1.52 - 0.53 * v.night
	for j: int in STEPS + 1:
		var u := float(j) / STEPS
		var row := j * STRIDE
		# 炉口几乎垂直。烟丝随高度卷向左，先后各自舒卷，末端散入云海。
		var phase := u * (12.0 + 4.0 * u) - t * 1.42
		var eddy := sin(phase) + 0.32 * sin(phase * 1.83 + t * 0.37)
		var curl := 31.0 * u * (1.3 - u) * eddy
		var x := vent.x - reach * u * u * (1.65 - 0.65 * u) + curl
		var y := vent.y - height * u
		var fold := sin(phase + 1.1 + 0.6 * cos(t * 0.65 - u * 9.0))
		var spread := 4.0 + u * (19.0 + 8.0 * fold)
		var fade := (1.0 - smoothstep(0.41, 1.0, u)) * smoothstep(0.0, 0.045, u) * light
		var tint := ink.lerp(Color("ffdfac"), 1.0 - smoothstep(0.0, 0.13, u))
		var clear := Color(tint, 0.0)
		for k in 5:
			points[row + k] = Vector2(x + (k - 2) * spread * 0.5, y)
		colors[row] = clear
		colors[row + 1] = Color(tint, fade * 0.045)
		colors[row + 2] = Color(tint, fade * (0.15 - 0.05 * fold))
		colors[row + 3] = Color(tint, fade * 0.055)
		colors[row + 4] = clear
		for strand: int in 2:
			var start := row + 5 + strand * 3
			var wave := fold if strand == 0 else cos(phase * 1.52 + t * 0.32)
			var peak := x + (0.56 * wave + 0.28 * strand - 0.14) * spread
			var width := (2.0 + u * (3.0 + 2.0 * wave)) * (1.0 - 0.26 * strand)
			points[start] = Vector2(peak - width, y)
			points[start + 1] = Vector2(peak, y)
			points[start + 2] = Vector2(peak + width, y)
			colors[start] = clear
			colors[start + 1] = Color(tint, fade * (0.34 - 0.13 * strand - 0.07 * wave))
			colors[start + 2] = clear
	# 一次提交三条透明网格，着色和批次都留在原有画布上。
	RenderingServer.canvas_item_add_triangle_array(v.get_canvas_item(), triangles, points, colors)


static func _pollen(v, t: float):
	var light: float = (1.0 - v.rain) * (1.0 - 0.73 * v.night) * (0.60 + 0.37 * v.warmth)
	if light < 0.02:
		return
	for i: int in 16:
		var age := t / (8.7 + 0.37 * i) + i * 0.61803
		var u := fposmod(age, 1.0)
		var seed := floorf(age) + i * 7.0
		var x := 182.0 + fposmod(seed * 0.75488, 1.0) * 291.0 - u * 137.0
		var y := 180.0 + fposmod(seed * 0.56984, 1.0) * 274.0 + u * 79.0
		var p := Vector2(x - 7.0 * v.breeze, y + 9.0 * sin(t * 0.76 + i))
		var glint := 0.71 + 0.29 * sin(seed + u * 10.0)
		var alpha := sin(u * PI) * glint * light
		_glow(v, p, Vector2(7, 7), Color(1, 0.72, 0.26, 0.28 * alpha))
		_glow(v, p, Vector2(2.0, 2.6), Color(1, 0.94, 0.65, alpha))
