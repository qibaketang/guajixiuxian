extends Control

const Painting = preload("res://ui/scene_painting.gd")
var background = Painting.new()
var tile = -1:
	set(value):
		if value==tile: return
		tile = value
		background.display(Painting.CAVES[tile+1])
		if is_node_ready(): _place_adept()
const HERO = preload("res://assets/art/characters/adept_meditating_v03.png")
const POT = preload("res://assets/art/items/censer_v03.png")
const SEAT = Rect2(507,266,568,426)
const PINE_BODY = preload("res://assets/art/characters/adept_still_v04.png")
const PINE_SEAT = Rect2(507,251,568,426)
const PineAir = preload("res://ui/pine_air.gd")
const PineIncense = preload("res://ui/pine_incense.gd")
var streamers = preload("res://ui/pine_wind.gd").new()
const BURNER = Rect2(1045,594,107,107)
const PROPS=[Rect2(390,453,160,160),Rect2(1155,545,145,132),Rect2(1308,563,138,138),Rect2(1290,500,176,192)]
const Art=preload("res://ui/world_art.gd")
var decorations={}
var field=false:
	set(value):
		if field==value: return
		field=value
		if is_node_ready(): light_plate.material.set_shader_parameter("field",1. if field else 0.)
		queue_redraw()
var time := 0.0
var awakening := -10.0
var haze := GradientTexture2D.new()
var show_mist := true
var show_ribbons := true
var show_smoke := true

var adept=preload("res://ui/retreat_adept.gd").new()
var world_second=0
var sky_title=""
var night=0.
var warmth=0.
var clouds=0.
var rain=0.
var stage=1
var nearing=0.
var waiting=false
var tempest=0.
var gleam=0.
var in_ritual=false
var light_plate=ColorRect.new()
var foreground=Node2D.new()
var breath=.5
var breeze=1.
var bloom=0.
var energy=0.
var held_energy=0.
var last_tick_light=0.
var light_tick_time=-1.
var jade=Color("76f7e2")
static var sky_tex:Texture2D
const WEATHER=[0,1,2,1,0,0,1,2,0,1,0,2]

func _init_sky():
	if sky_tex==null:
		var noise=FastNoiseLite.new()
		noise.seed=903
		noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency=.0072
		noise.fractal_octaves=6
		noise.fractal_gain=.575
		var tex=noise.get_seamless_image(640,640)
		tex.generate_mipmaps()
		sky_tex=ImageTexture.create_from_image(tex)
	background.material.set_shader_parameter("retreat",true)
	background.material.set_shader_parameter("vapor",sky_tex)

func sync(sim):
	var step_light=1.0 if sim.g.at_limit() else clampf(sim.g.cultivation/sim.g.get_cultivation_required(),0.,1.)
	# Blend ordinary one-second ticks only. Jumps during a load or cave change snap to the real state.
	if step_light!=nearing:
		last_tick_light=energy if int(sim.r.seconds)==world_second+1 and step_light>nearing and step_light-nearing<.12 else step_light
		light_tick_time=time
		nearing=step_light
	stage=sim.g.realm
	waiting=sim.g.gate_ready()
	set_sky(int(sim.r.seconds))

func set_sky(seconds):
	world_second=seconds
	var local=posmod(seconds+900,3600)
	var phase="清晨" if local<600 else ("白昼" if local<1800 else ("黄昏" if local<2400 else "夜晚"))
	night=1.-smoothstep(0.,460.,local)+smoothstep(2030.,2400.,local)
	warmth=smoothstep(25.,280.,local)*(1.-smoothstep(280.,600.,local)) + smoothstep(1800.,2080.,local)*(1.-smoothstep(2080.,2380.,local))
	var period=posmod(floori(seconds/600.),WEATHER.size())
	var blend=smoothstep(0.,75.,posmod(seconds,600))
	var a=WEATHER[posmod(period-1,WEATHER.size())] if seconds>=600 else 0
	var b=WEATHER[period]
	clouds=lerpf(mini(a,1),mini(b,1),blend)
	rain=lerpf(1. if a==2 else 0.,1. if b==2 else 0.,blend)
	sky_title=phase+"  ·  "+["晴","阴","雨"][a if blend<.5 else b]
	_light()
	queue_redraw()

func _light():
	var mat=background.material
	var w=tempest if in_ritual else (.33 if waiting else 0.)
	var moving=SettingsManager.interface_motion
	# A single breath drives the shoulders, palm light and intake of motes.
	var phase=time*TAU/5.6
	breath=.5-.5*cos(phase+.19*sin(phase)) if moving else .44
	var draft=.80+.24*sin(time*.79-.42)+.15*sin(time*.349+1.6)
	breeze=(draft+.22*rain+w*.60)*(.57 if tile==0 else 1.)
	var since=time-awakening
	bloom=sin(PI*since/2.05) if moving and since>=0. and since<2.05 else 0.
	# Carry the pre-promotion light into the burst, independently of the reset meter.
	var gathering=lerpf(last_tick_light,nearing,smoothstep(0.,.76,time-light_tick_time))
	energy=maxf(gathering,held_energy*(1.-smoothstep(.0,1.65,since))) if moving else nearing
	jade=Color("66f4df") if stage<6 else Color("c2daff")
	var fx=light_plate.material
	fx.set_shader_parameter("clock_s",time)
	fx.set_shader_parameter("charge",energy)
	fx.set_shader_parameter("breath",breath)
	fx.set_shader_parameter("bloom",bloom)
	fx.set_shader_parameter("rank_glow",smoothstep(3.,8.,float(stage)))
	fx.set_shader_parameter("field",1. if field else 0.)
	fx.set_shader_parameter("floor_visible",1. if show_ribbons else 0.)
	fx.set_shader_parameter("engraved",tile==-1)
	fx.set_shader_parameter("dim",1.-.43*w)
	fx.set_shader_parameter("jade",Vector3(jade.r,jade.g,jade.b))
	foreground.queue_redraw()
	mat.set_shader_parameter("atmosphere",Vector4(night,warmth,clouds,rain))
	mat.set_shader_parameter("location",tile+1)
	mat.set_shader_parameter("pine_day",float(posmod(world_second+900,3600*30))/3600. if tile==-1 else -1.)
	mat.set_shader_parameter("drift_enabled",show_mist)
	mat.set_shader_parameter("tempest",w)
	mat.set_shader_parameter("gleam",gleam)
	mat.set_shader_parameter("sky_time",time)
	var light=Vector3.ONE.lerp(Vector3(.56,.76,.94),night)
	light=light.lerp(Vector3(1.06,.945,.84),warmth).lerp(Vector3(.75,.88,.97),clouds*.67)
	light=light.lerp(Vector3(.68,.8,.96),w)
	if tile==-1:
		light=light.lerp(Vector3(.85,.91,.99),night*.42)
		streamers.flow(time,breeze,moving,light.lerp(Vector3.ONE,gleam*.2),warmth,breath)
		adept.material.set_shader_parameter("dawn",warmth*(1.-clouds))
		adept.material.set_shader_parameter("moon",night)
	adept.illuminate(time,moving,light,breeze,stage,energy,gleam,breath,bloom)

func aura(animated):
	if not animated: return
	var tone=jade.lerp(Color("ffdd8e"),smoothstep(.76,1.,energy))
	var strength=energy*.56+minf(.23,.026*stage)+(.21 if field else 0.)
	# Independent periods and positions prevent the motes from forming a rotating grid.
	for i in 76:
		var weight=clampf(22.+54.*strength-i,0.,1.)
		if weight<=0.: break
		var seed=fposmod(i*.75487766,.9999)
		var u=fposmod(time/(5.6+3.7*seed)+i*.56984029,1.)
		var radius=(1.-u*u)*(227.+fposmod(i*137.4,194.))
		var angle=i*2.39996+u*(1.15+seed)+.16*breath
		var p=Vector2(806,630)+Vector2(radius*cos(angle),.31*radius*sin(angle))
		p.y-=sin(PI*u*.85)*(117.+fposmod(i*81.7,180.))
		p.x-=breeze*14.*sin(u*PI)
		var alpha=sin(u*PI)*(.47+.36*energy+.16*breath)*weight
		if tile==-1: alpha*=.54+.32*energy
		var extent=9.+8.*seed
		if night<.6:
			draw_circle(p,2.45+seed,Color(.09,.37,.38,.26*alpha*(1.-night)),true,-1,true)
		draw_texture_rect(haze,Rect2(p-Vector2.ONE*extent,Vector2.ONE*extent*2),false,Color(tone,alpha*.54))
		draw_circle(p,1.+1.36*seed,Color(tone.lerp(Color.WHITE,.62),alpha),true,-1,true)
	if show_ribbons:
		for side in [-1.,1.]:
			silk_arc(self,side,false,tone)

# Wisps appear behind the figure, then pass over just the lower edge of the sleeves.
func silk_arc(layer,side,near,tone):
	var path=PackedVector2Array()
	var shine=PackedColorArray()
	var veil=PackedColorArray()
	var rhythm=time*.91+side*1.73
	var sweep=fposmod(time/6.8+side*.27,1.)
	var strength=(.42+.35*breath+.23*energy)*(1.-tempest*.58)
	if tile==-1: strength*=.43+.21*energy
	for j in 49:
		var u=j/48.
		var taper=sin(u*PI)
		var wobble=sin(5.9*u-rhythm)*(.55+.45*breeze)
		var point:Vector2
		if near:
			point=Vector2(800.+side*lerpf(317.,24.,u),655.+51.*sin(PI*u*.79)-22.*u)
			point.y+=taper*(14.*wobble-26.*breath)
		else:
			point=Vector2(800.+side*(225.+74.*sin(PI*u*1.52)+17.*wobble),665.-246.*u)
			point.y+=taper*(21.*wobble-18.*breath)
		var gleam_at=exp(-pow((sweep-u)*8.,2.))
		var alpha=taper*strength
		path.append(point)
		shine.append(Color(tone.lerp(Color.WHITE,.55),alpha*(.39+.54*gleam_at)))
		veil.append(Color(tone,alpha*(.092+.076*gleam_at)))
	var marker=minf(47.9999,sweep*48.)
	var index=floori(marker)
	var star=path[index].lerp(path[index+1],marker-index)
	layer.draw_polyline_colors(path,veil,9.5,true)
	layer.draw_polyline_colors(path,shine,1.45,true)
	layer.draw_texture_rect(haze,Rect2(star-Vector2.ONE*12.,Vector2.ONE*24.),false,Color(tone,sin(PI*sweep)*strength*.7))

func nearer_light():
	if not SettingsManager.interface_motion: return
	var tone=jade.lerp(Color("ffe2a1"),smoothstep(.74,1.,energy))
	if show_ribbons:
		for side in [-1.,1.]:
			silk_arc(foreground,side,true,tone)
	# Golden specks float in from the cuffs. The eye line and hands remain unobstructed.
	for i in 14:
		var u=fposmod(time/(4.6+.28*(i%7))+i*.38196,1.)
		var side=-1. if i%2==0 else 1.
		var radius=lerpf(266.,31.,u)
		var p=Vector2(812.+side*radius,647.-80.*u+18.*sin(u*TAU+i))
		p.y+=sin(u*PI)*(i%4*13.-10.)
		var alpha=sin(u*PI)*(.32+.36*energy+.28*breath)
		foreground.draw_texture_rect(haze,Rect2(p-Vector2.ONE*10.,Vector2.ONE*20.),false,Color(tone,alpha*.48))
		foreground.draw_circle(p,1.35,Color("ffefc1",alpha),true,-1,true)

func _place_adept():
	var on_terrace: bool = tile==-1
	streamers.visible=on_terrace
	adept.texture=PINE_BODY if on_terrace else HERO
	adept.position=PINE_SEAT.position if on_terrace else SEAT.position
	adept.material.set_shader_parameter("layered",on_terrace)
	_light()
	queue_redraw()

func _ready():
	add_child(background)
	_init_sky()
	light_plate.size=Vector2(800,620)
	light_plate.position=Vector2(400,156)
	light_plate.mouse_filter=MOUSE_FILTER_IGNORE
	light_plate.show_behind_parent=true
	light_plate.material=ShaderMaterial.new()
	light_plate.material.shader=preload("res://ui/retreat_light.gdshader")
	light_plate.material.set_shader_parameter("lotus",preload("res://assets/art/fx/cave_01_bloom_v04.png"))
	add_child(light_plate)
	add_child(streamers)
	add_child(adept)
	adept.rig(HERO,SEAT)
	_place_adept()
	add_child(foreground)
	foreground.draw.connect(nearer_light)
	set_sky(0)
	background.display(Painting.CAVES[tile+1])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE
	haze.gradient = Gradient.new()
	haze.gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0)])
	haze.width = 256
	haze.height = 128
	haze.fill = GradientTexture2D.FILL_RADIAL
	haze.fill_from = Vector2(.5,.5)
	haze.fill_to = Vector2(1,.5)

func arrange(book):
	decorations.clear()
	for id in book.layout().values():
		decorations[id]=Art.object_tex(id)
	queue_redraw()

func draw_prop(id):
	var r=PROPS[id]
	var w=r.size.x
	var base=Vector2(r.get_center().x,r.end.y-[28.,10.,12.,22.][id])
	draw_texture_rect(haze,Rect2(base-Vector2(w*.63,w*.135),Vector2(w*1.26,w*.27)),false,Color("160e0ada"))
	if id<2:
		var glow=Color("ffab44")
		glow.a=.56+sin(time*3.8+id)*.07
		draw_texture_rect(haze,r.grow(56),false,glow)
	draw_texture_rect(decorations[id],r,false)
	if id<2 and SettingsManager.interface_motion:
		for i in 9:
			var t=fposmod(time/(2.1+.13*i)+i*.45,1.)
			var point=r.get_center()+Vector2(-33.+i*8.+sin((time+i)*1.6)*8.,-t*(64+i*4))
			draw_circle(point,1.7,Color(1.,.85,.49,.87*sin(t*PI)),true,-1,true)

func _process(delta):
	if not is_visible_in_tree() or not SettingsManager.interface_motion: return
	time += delta
	_light()
	queue_redraw()

func _draw():
	var animated = SettingsManager.interface_motion
	if tile==-1:
		PineAir.draw(self)
		draw_texture_rect(haze,Rect2(527,604,573,109),false,Color("15192384"))
		draw_texture_rect(haze,Rect2(569,645,451,47),false,Color("160f09b8"))
		draw_texture_rect(haze,Rect2(594,662,405,24),false,Color("190f0ac6"))
		for x in [569.,998.]:
			draw_texture_rect(haze,Rect2(x-74.,635,171,34),false,Color("120d0a9f"))
	else:
		draw_texture_rect(haze,Rect2(535,638,516,63),false,Color("1c150ebf"))
	draw_texture_rect(haze,Rect2(982,674,202,32),false,Color("180e05bf"))
	aura(animated)
	if animated and time-awakening<2.05: illumination((time-awakening)/2.05)
	for id in decorations: draw_prop(id)
	draw_texture_rect(POT,BURNER,false,Color.WHITE.lerp(Color("a9c4dd"),night))
	if tile==-1:
		PineIncense.draw(self)
	elif show_smoke:
		for i in 3: incense(i)
	if animated: weather()


func incense(i):
	var path = PackedVector2Array()
	var colors = PackedColorArray()
	for j in 61:
		var u = j/60.0
		var phase = u*10.8-time*1.31+i*.52
		var bend = u*(24*sin(phase)+14*cos(phase*.54)-u*(36.+26.*breeze))
		path.append(Vector2(1098+bend+3*(i-1),611-182*u))
		colors.append(Color(.94,.98,1.,(.14 if i==0 else .31)*(1.-u*u)*(1.-u*.56)))
	draw_polyline_colors(path,colors,[7.4,2.8,1.35][i],true)

func awaken():
	if SettingsManager.interface_motion:
		held_energy=nearing
		awakening=time

func illumination(t):
	var fade = sin(t*PI)
	var center = Vector2(799,489)
	if tile==-1:
		# The painted bloom is under the adept. Only sparks escape past its edge.
		for i in 35:
			var a=Vector2.from_angle(i*2.39996)
			var at=center+a*(96.+i%8*13.+116.*(1.-pow(1.-t,2.)))-Vector2(0.,51.*t)
			var trail=Rect2(at-Vector2(11,11),Vector2(22,22))
			draw_texture_rect(haze,trail,false,Color(1.,.71,.25,.73*fade))
			draw_circle(at,(1.5+i%3*.8)*fade,Color(1.,.96,.76,fade),true,-1,true)
		return
	var extent = 180+113*(1-pow(1-t,3))
	draw_texture_rect(haze,Rect2(center-Vector2.ONE*332,Vector2.ONE*664),false,Color(1,.86,.52,fade*.88))
	# Fine golden rings are broken into arcs like a compass around the adept.
	for i in 8:
		var angle = TAU*i/8+t*.23
		draw_arc(center,extent,angle+.042,angle+TAU/8-.042,32,Color(.44,.25,.13,.55*fade),3,true)
		draw_arc(center,extent,angle+.042,angle+TAU/8-.042,32,Color(1,.91,.66,.97*fade),1.7,true)
		draw_arc(center,extent-11,angle+.11,angle+TAU/8-.11,32,Color(1,.92,.77,.9*fade),1,true)
		var a = Vector2.from_angle(angle)
		var b = a.orthogonal()
		var p = center+a*extent
		draw_colored_polygon([p-a*15,p+b*6,p+a*15,p-b*6],Color(.86,.53,.17,fade))
		draw_line(p-a*9,p+a*9,Color(1,.96,.71,fade),2,true)
	for i in 43:
		var a = Vector2.from_angle(i*2.4+t*.22)
		var p = center+a*lerpf(95+i%7*20,312+i%4*16,t)
		draw_texture_rect(haze,Rect2(p-Vector2.ONE*14,Vector2.ONE*28),false,Color(1,.7,.15,.72*fade))
		draw_circle(p,(2+i%3)*fade,Color(1,.98,.77,fade),true,-1,true)

func weather():
	if rain<=.001: return
	for i in 246:
		var speed=252.+i%11*21.
		var drift=.18+.043*sin(time*.61)
		var y=fposmod(time*speed+i*119.6,656.)
		var x=fposmod(i*613.65+tile*83.-y*drift+21.*cos(i*3.27),1600.)
		if tile==0 and not (Vector2(x-360,y-321).length()<157. or x>1370 and y<474): continue
		if tile==1 and (x<365 or x>1480 or y>574): continue
		if tile==2 and (x<316 or x>1240 or y>518): continue
		if tile==-1 and x<528 and y<145: continue
		var p=Vector2(x,y)
		var streak=Vector2(-drift,1.)*speed*(.024+.002*(i%9))
		var glow=Color(.85,.96,1.,rain*(.16+.026*(i%7))*sin(y*PI/656.))
		if tile==-1:
			glow.a*=1.6
			streak*=1.28
		draw_polyline_colors([p,p+streak*.73,p+streak],[Color(glow,0.),glow,Color(glow,glow.a*.72)],.91,true)
	if tile==0: return
	# A new sample for each impact, including the ripple after the initial drop.
	# Use the actual horizontal surfaces so no rings appear on the wall or the bridge.
	var plane=Rect2(157,579,1271,108)
	if tile==1: plane=Rect2(451,462,862,94)
	if tile==2: plane=Rect2(425,445,790,72)
	for i in 21:
		var age=time/(1.26+.137*(i%6))+i*.61803
		var mark=floorf(age)+i*17.
		var u=fposmod(age,1.)
		var hit=plane.position+plane.size*Vector2(fposmod(mark*.75488,1.),fposmod(mark*.56984,1.))
		if tile==-1 and hit.x>495. and hit.x<1152.: continue
		var reach=14.+9.*fposmod(mark*.34732,1.)
		var bright=rain*(.3+.16*fposmod(mark*.25891,1.))
		if u<.23:
			var tip=hit-Vector2(1.2,5.)*sin(u*PI/.23)
			draw_line(hit,tip,Color(.84,.97,1.,bright*(1.-u/.23)),1.2,true)
		for lag in [0.,.21]:
			if u<=lag: continue
			var wave=(u-lag)/(1.-lag)
			var radius=reach*(1.-pow(1.-wave,2.))
			var opacity=bright*sin(PI*pow(wave,.66))*(1.-lag*2.)
			var arc=PackedVector2Array()
			for j in 29:
				arc.append(hit+Vector2.from_angle(TAU*j/28.)*Vector2(radius,radius*.195))
			draw_polyline(arc,Color(.78,.94,1.,opacity),1.08,true)
