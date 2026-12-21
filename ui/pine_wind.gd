extends Node2D
## Each painted strip has a short chain of fixed-length segments. The two ends of
## a cross section share a normal, so the material turns with the spine.
const ATLAS = preload("res://assets/art/characters/adept_wind_v04.png")
const ROWS = [Vector2(0,328),Vector2(332,588),Vector2(592,941)]
const ROOTS = [Vector2(.955,.20),Vector2(.955,.155),Vector2(.955,.175)]
const BONES = 32
const HAIR = 0
const SCARLET = 1
const GAUZE = 2

class Streamer:
	var kind: int
	var root: Vector2
	var size: Vector2
	var tilt: float
	var depth: float
	var phase: float
	var pigment: Color
	var uv := PackedVector2Array()
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()

	func _init(row: int, pin: Vector2, extent: Vector2, slope: float, sway: float, lag: float, base: Color):
		kind = row
		root = pin
		size = extent
		tilt = slope
		depth = sway
		phase = lag
		pigment = base
		var bounds: Vector2 = ROWS[row] / float(ATLAS.get_height())
		for j in BONES+1:
			for side in 2:
				uv.append(Vector2(1.0-float(j)/BONES,bounds[side]))
		vertices.resize(uv.size())
		colors.resize(uv.size())

	func bend(t: float, wind: float, moving: bool, light: Color, dawn: float, lift: float):
		var anchor: Vector2 = ROOTS[kind]
		var stride := size.x / BONES
		var drop := tilt + (0.8-wind)*0.14
		var start := root + Vector2(0,lift if kind==GAUZE else 0.)
		var center := start + Vector2.RIGHT.rotated(-drop)*size.x*(1.-anchor.x)
		var freq := 1.16 if kind==SCARLET else (0.83 if kind==GAUZE else 1.01)
		var clock := t*freq-phase
		for j in BONES+1:
			var u := maxf(0.0,float(j)/BONES-(1.0-anchor.x))
			# A slower gust travels from the knot to the tips. A smaller wave rolls along the edge.
			var cycle := clock-5.1*u
			var wave := sin(cycle)+0.47*sin(cycle*1.68+phase-2.4*u)
			var weight := smoothstep(.0,.33,u)*depth*wind if moving else 0.
			var slope := drop + weight*(wave+.29*sin(clock*.44+phase))
			var tangent := Vector2.LEFT.rotated(-slope)
			var normal := Vector2(tangent.y,-tangent.x)
			var fold := 1.0+.26*weight*cos(cycle+.75)
			var light_edge := u*(.23+.39*dawn)+weight*(.27+.25*cos(cycle))
			var tint := light*pigment
			tint = tint.lerp(light*Color("ffdd9e"),light_edge*(.23 if kind==HAIR else .13))
			tint.a = pigment.a
			vertices[2*j] = center-normal*(size.y*anchor.y*fold)
			vertices[2*j+1] = center+normal*(size.y*(1.-anchor.y)*fold)
			colors[2*j] = tint
			colors[2*j+1] = tint.darkened(.06)
			center += tangent*stride

var strips: Array[Streamer] = []
var indices := PackedInt32Array()

func _init():
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for j in BONES:
		var k := 2*j
		indices.append_array([k,k+1,k+2,k+2,k+1,k+3])
	# The ends on the right disappear behind the left shoulder, nape and crown.
	strips = [
		Streamer.new(GAUZE,Vector2(711,472),Vector2(275,76),.37,.19,1.39,Color("cde8dcbc")),
		Streamer.new(HAIR,Vector2(784,348),Vector2(231,64),.40,.101,1.35,Color("565260e7")),
		Streamer.new(HAIR,Vector2(782,341),Vector2(278,79),.216,.137,.28,Color("857e88")),
		Streamer.new(GAUZE,Vector2(719,411),Vector2(384,72),.302,.161,.37,Color("def7eae9")),
		Streamer.new(SCARLET,Vector2(781,285),Vector2(240,51),.165,.143,.0,Color("ffcfcc"))
	]

func flow(t: float, wind: float, moving: bool, light: Vector3, dawn: float, breath: float):
	var shade := Color(light.x,light.y,light.z)
	for strip in strips:
		strip.bend(t,wind if moving else .8,moving,shade,dawn,-(breath-.48)*3.8)
	queue_redraw()

func _draw():
	for strip in strips:
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,strip.vertices,strip.colors,strip.uv,PackedInt32Array(),PackedFloat32Array(),ATLAS.get_rid())
