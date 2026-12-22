extends Node2D
## Full-moon apparition on the 1600 × 900 retreat stage. Its phase is independent of the sky.
const RELIEF = preload("res://assets/art/fx/qi_moon_relief_v25.png")
const TIDE = preload("res://ui/qi_moon.gdshader")
const SPAN := Vector2(1080, 656)
const ORIGIN := Vector2(540, 534)
var _phase := 0.0
var _glow := GradientTexture2D.new()
var _dust := Node2D.new()
var _material := ShaderMaterial.new()

func _init() -> void:
	var volume := ColorRect.new()
	volume.position = -ORIGIN
	volume.size = SPAN
	volume.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material.shader = TIDE
	_material.set_shader_parameter("relief", RELIEF)
	volume.material = _material
	add_child(volume)
	_glow.gradient = Gradient.new()
	_glow.gradient.offsets = PackedFloat32Array([0.0, 0.2, 0.55, 1.0])
	_glow.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0.62), Color(1,1,1,0.14), Color(1,1,1,0)])
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5,0.5)
	_glow.fill_to = Vector2(1.0,0.5)
	_glow.width = 64
	_glow.height = 64
	add_child(_dust)
	_dust.draw.connect(_spray)

func sample(progress: float, palm: Vector2, night: float) -> void:
	position = palm
	_phase = clampf(progress, 0.0, 1.0)
	_material.set_shader_parameter("phase", _phase)
	_material.set_shader_parameter("night", night)
	_dust.queue_redraw()

func _spray() -> void:
	# A few bright crests travel outward, fine spray lingers in the rising current.
	for i in 138:
		var h := fposmod(i * 0.75487766, 1.0)
		var v := fposmod(i * 0.3736199, 1.0)
		var t := clampf((_phase - h * 0.38) / (0.42 + v * 0.2), 0.0, 1.0)
		if t <= 0.0 or t >= 1.0:
			continue
		var angle := -1.83 + 3.66 * fposmod(i * 0.592413, 1.0)
		var spread := 1.0 - pow(1.0 - t, 3.0)
		var pos := Vector2(sin(angle) * (245.0 + v * 224.0), -cos(angle) * (110.0 + v * 260.0)) * spread
		pos += Vector2(48.0 - t * 56.0 + 16.0 * sin(5.0 * t + i), -t * 109.0)
		var size := 2.2 + 4.9 * h
		var light := Color("ffdf9d") if i % 6 == 0 else Color("acffff")
		light.a = sin(t * PI) * (0.62 + 0.25 * cos(13.0 * t + i))
		_dust.draw_texture_rect(_glow, Rect2(pos - Vector2.ONE * size, Vector2.ONE * size * 2.0), false, light)
		_dust.draw_circle(pos, size * 0.23, Color(Color.WHITE, light.a), true, -1, true)
