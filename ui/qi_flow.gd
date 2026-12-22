extends RefCounted
## A single presentation clock drives the near and far sides of the current.
## No game state, timers or callbacks outlive the visible retreat.
enum Form { NONE, MOON, LOTUS }
const INHALE := 1.65
const RELEASE := 3.45
const Vapor = preload("res://ui/qi_vapor.gdshader")
const Current = preload("res://ui/qi_current.gdshader")
const MIST = preload("res://assets/art/fx/qi_turbulence_v25.png")
const SILK = preload("res://assets/art/fx/qi_gauze_v25.png")
const Moon = preload("res://ui/qi_moon.gd")
const Lotus = preload("res://ui/qi_lotus.gd")

var kind := Form.NONE
var gather := 0.0
var seal := 0.0
var flash := 0.0
var reveal := -1.0
var radiance := 0.0
var _start := 0.0
var _back: Node2D
var _front: Node2D
var _moon: Node2D
var _lotus: Node2D
var _air: Array[CanvasItem] = []
var _dust: Array[MeshInstance2D] = []
var _streams: Array[MeshInstance2D] = []
static var grains: ArrayMesh
static var waves: ArrayMesh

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

func _current(parent: Node2D, front: bool, dust: bool) -> MeshInstance2D:
	var piece := MeshInstance2D.new()
	piece.mesh = grains if dust else waves
	var mat := ShaderMaterial.new()
	mat.shader = Current
	mat.set_shader_parameter("mist", MIST)
	mat.set_shader_parameter("front", front)
	mat.set_shader_parameter("dust", dust)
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
	_streams.append(_current(parent, front, false))
	_dust.append(_current(parent, front, true))
	return parent

func attach(host: Control) -> void:
	if grains == null:
		grains = _geometry(298,1)
		waves = _geometry(6,162)
	_back = _plane(host,false)
	_back.show_behind_parent = true
	_moon = Moon.new()
	_lotus = Lotus.new()
	for effect in [_moon,_lotus]:
		effect.show_behind_parent = true
		host.add_child(effect)
	_front = _plane(host,true)
	cancel()

func begin(step: int, clock: float) -> void:
	kind = Form.MOON if step % 2 == 1 else Form.LOTUS
	_start = clock

func cancel() -> void:
	kind = Form.NONE
	gather = 0.
	seal = 0.
	flash = 0.
	reveal = -1.
	radiance = 0.
	if is_instance_valid(_moon):
		_moon.hide()
		_lotus.hide()
		for current in _streams: current.hide()

func _advance(clock: float) -> void:
	if kind == Form.NONE: return
	var t := clock - _start
	if t >= INHALE + RELEASE or t < 0.:
		cancel()
		return
	# Let the wide current form before tightening the last turn to the hand.
	gather = smoothstep(0.,.51,t) * (1.-smoothstep(INHALE-.07,INHALE+.24,t))
	seal = smoothstep(.45,INHALE,t) * (1.-smoothstep(INHALE+.24,INHALE+.64,t))
	flash = smoothstep(INHALE-.18,INHALE,t) * (1.-smoothstep(INHALE,INHALE+.40,t))
	reveal = (t-INHALE)/RELEASE if t>=INHALE else -1.
	radiance = smoothstep(0.,.33,reveal) * (1.-smoothstep(.57,1.,reveal))

func sky_shade() -> Vector2:
	if kind == Form.NONE: return Vector2.ZERO
	# Keep the sky still through the handoff from compression to bloom.
	var shade := .55*gather*(1.-seal)+seal if reveal<0. else 1.-smoothstep(.53,1.,reveal)
	var eclipse := seal if reveal<0. else 1.-smoothstep(.71,.99,reveal)
	return Vector2(shade,eclipse if kind==Form.MOON else 0.)

func update(view, palm: Vector2, moving: bool) -> void:
	if not _back: return
	var enabled: bool = moving and not view.in_ritual
	_back.visible = enabled
	_front.visible = enabled
	if not enabled:
		cancel()
		return
	_advance(view.time)
	_back.position = palm
	_front.position = palm
	_moon.visible = reveal >= 0. and kind == Form.MOON
	_lotus.visible = reveal >= 0. and kind == Form.LOTUS
	if _moon.visible: _moon.sample(reveal,palm,view.night)
	if _lotus.visible: _lotus.sample(reveal,palm,view.night)
	var pull := clampf((view.time-_start)/INHALE,0.,1.) if kind else 0.
	var light: float = maxf(view.energy,1.-smoothstep(0.,.31,reveal)) if kind else view.energy
	var dim: float = (1.-view.tempest*.6) * (1. if view.tile==-1 else .87)
	var surge: float = gather if view.show_ribbons else 0.
	for i in 2:
		var mat: ShaderMaterial = _air[i].material
		mat.set_shader_parameter("ribbons",view.show_ribbons)
		mat.set_shader_parameter("detailed",SettingsManager.scene_detail)
		mat.set_shader_parameter("flash",flash)
		mat.set_shader_parameter("night",view.night)
		_streams[i].visible = surge>.001
		for piece in [_air[i], _dust[i], _streams[i]]:
			if not piece.visible: continue
			var fx: ShaderMaterial = piece.material
			fx.set_shader_parameter("seconds",view.time)
			fx.set_shader_parameter("charge",light)
			fx.set_shader_parameter("breath",view.breath)
			fx.set_shader_parameter("dim",dim)
			fx.set_shader_parameter("surge",surge)
			fx.set_shader_parameter("seal",seal)
			fx.set_shader_parameter("moon",kind==Form.MOON)
			fx.set_shader_parameter("radiance",radiance)
			if piece != _air[i]:
				fx.set_shader_parameter("pull",pull)
