extends RefCounted
## A single presentation clock drives the near and far sides of the current.
## No game state, timers or callbacks outlive the visible retreat.
enum Form { NONE, GENTLE, TIDE }
const Frames = preload("res://ui/qi_frames.gd")
const SMALL_DURATION := float(Frames.GENTLE_COUNT) / Frames.FPS
const TIDE_DURATION := float(Frames.TIDE_COUNT) / Frames.FPS
const TIDE_FLASH := (252. - 96.) / (2. * Frames.FPS)
const Vapor = preload("res://ui/qi_vapor.gdshader")
const Current = preload("res://ui/qi_current.gdshader")
const MIST = preload("res://assets/art/fx/qi_turbulence_v25.png")
const SILK = preload("res://assets/art/fx/qi_gauze_v25.png")
var frames := Frames.new()

var kind := Form.NONE
var gather := 0.0
var flash := 0.0
var reveal := -1.0
var radiance := 0.0
var _start := 0.0
var _back: Node2D
var _front: Node2D
var _air: Array[CanvasItem] = []
var _dust: Array[MeshInstance2D] = []
static var grains: ArrayMesh

# A single indexed draw per layer. Each strip occupies a separate pair of UV rows.
# The current shader emits the final positions and keeps the dust attached to the flow.
static func _geometry(count: int, steps: int) -> ArrayMesh:
	var vertices := PackedVector2Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in count:
		for j in range(steps + 1):
			var f := float(j) / steps
			var a := vertices.size()
			for k in 2:
				vertices.append(Vector2(1120.*f - 560.,574.*k - 362.))
				uv.append(Vector2(f,2*i + k))
			if j < steps:
				indices.append_array(PackedInt32Array([a,a+1,a+2, a+1,a+3,a+2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func _current(parent: Node2D, front: bool) -> MeshInstance2D:
	var piece := MeshInstance2D.new()
	piece.mesh = grains
	var mat := ShaderMaterial.new()
	mat.shader = Current
	mat.set_shader_parameter("mist", MIST)
	mat.set_shader_parameter("front", front)
	mat.set_shader_parameter("dust", true)
	piece.material = mat
	parent.add_child(piece)
	return piece

func _plane(host: Node, front: bool) -> Node2D:
	var parent := Node2D.new()
	parent.name = "QiFront" if front else "QiBack"
	host.add_child(parent)
	var bank := ColorRect.new()
	bank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bank.size = Vector2(1120,404 if front else 566)
	bank.position = Vector2(-560,-200 if front else -362)
	var mat := ShaderMaterial.new()
	mat.shader = Vapor
	mat.set_shader_parameter("gauze", SILK)
	mat.set_shader_parameter("mist", MIST)
	mat.set_shader_parameter("front", front)
	bank.material = mat
	parent.add_child(bank)
	_air.append(bank)
	_dust.append(_current(parent, front))
	return parent

func attach(host: Control) -> void:
	if grains == null:
		# Only the ambient motes remain procedural. Captured particles are baked.
		grains = _geometry(135,1)
	_back = _plane(host,false)
	_back.show_behind_parent = true
	_front = _plane(host,true)
	frames.attach(host)

func begin(tide: bool, clock: float) -> bool:
	cancel()
	if not frames.open(tide):
		return false
	kind = Form.TIDE if tide else Form.GENTLE
	_start = clock
	return true

func cancel() -> void:
	kind = Form.NONE
	gather = 0.
	flash = 0.
	reveal = -1.
	radiance = 0.
	frames.clear()

func _advance(clock: float, palm: Vector2) -> void:
	var tide := kind == Form.TIDE
	var duration := TIDE_DURATION if tide else SMALL_DURATION
	var peak := TIDE_FLASH if tide else .8
	var t := clock - _start
	if t >= duration or t < 0.:
		cancel()
		return
	var opacity := 1.
	if tide:
		# Ease into an already flowing current and out of the residual spray.
		opacity = smoothstep(0.,.43,t) * (1.-smoothstep(duration-.48,duration,t))
	if not frames.sample(t,palm,opacity):
		cancel()
		return
	gather = smoothstep(0.,peak*.76,t) * (1.-smoothstep(peak-.1,peak+.13,t))
	flash = smoothstep(peak-.13,peak,t) * (1.-smoothstep(peak,peak+.25,t))
	reveal = (t-peak)/(duration-peak) if t>=peak else -1.
	radiance = smoothstep(0.,.22,reveal) * (1.-smoothstep(.35,.93,reveal))

func sky_shade() -> Vector2:
	if kind == Form.NONE: return Vector2.ZERO
	var shade := gather if reveal<0. else 1.-smoothstep(.28,.96,reveal)
	return Vector2(shade*(.83 if kind==Form.TIDE else .09),0.)

func update(view, palm: Vector2, moving: bool) -> void:
	if not _back: return
	if kind != Form.NONE:
		if not moving or view.in_ritual != (kind == Form.TIDE):
			cancel()
		else:
			_advance(view.time,palm)
	var ambient: bool = moving and not view.in_ritual
	_back.visible = ambient
	_front.visible = ambient
	if not ambient: return
	_back.position = palm
	_front.position = palm
	# The promotion tick resets the meter. Blend its old brightness into the new core.
	var light: float = maxf(view.energy,1.-smoothstep(0.,.35,reveal)) if kind == Form.GENTLE else view.energy
	var dim: float = 1. if view.tile==-1 else .87
	for i in 2:
		var mat: ShaderMaterial = _air[i].material
		mat.set_shader_parameter("ribbons",view.show_ribbons)
		mat.set_shader_parameter("detailed",SettingsManager.scene_detail)
		mat.set_shader_parameter("night",view.night)
		for piece in [_air[i],_dust[i]]:
			var fx: ShaderMaterial = piece.material
			fx.set_shader_parameter("seconds",view.time)
			fx.set_shader_parameter("charge",light)
			fx.set_shader_parameter("breath",view.breath)
			fx.set_shader_parameter("dim",dim * (1.-.34*gather-.26*radiance))
