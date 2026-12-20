extends Control

const Painting = preload("res://ui/scene_painting.gd")
var background = Painting.new()
var tile = -1:
	set(value):
		tile = value
		background.display(Painting.CAVES[tile+1])
const HERO = preload("res://assets/art/characters/adept_meditating_v03.png")
const POT = preload("res://assets/art/items/censer_v03.png")
const SEAT = Rect2(507,266,568,426)
const BURNER = Rect2(1045,594,107,107)
const PROPS=[Rect2(390,453,160,160),Rect2(1155,545,145,132),Rect2(1308,563,138,138),Rect2(1290,500,176,192)]
const Art=preload("res://ui/world_art.gd")
var decorations={}
var field=false:
	set(value):
		if field==value: return
		field=value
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
	stage=sim.g.realm
	nearing=1.0 if sim.g.at_limit() else clampf(sim.g.cultivation/sim.g.get_cultivation_required(),0.,1.)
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
	mat.set_shader_parameter("atmosphere",Vector4(night,warmth,clouds,rain))
	mat.set_shader_parameter("location",tile+1)
	mat.set_shader_parameter("tempest",w)
	mat.set_shader_parameter("gleam",gleam)
	mat.set_shader_parameter("sky_time",time)
	var light=Vector3.ONE.lerp(Vector3(.56,.76,.94),night)
	light=light.lerp(Vector3(1.06,.945,.84),warmth).lerp(Vector3(.75,.88,.97),clouds*.67)
	light=light.lerp(Vector3(.68,.8,.96),w)
	adept.illuminate(time,SettingsManager.interface_motion,light,rain+w*2.,stage,nearing,gleam)

func aura(animated):
	var anchor=Vector2(805,488)
	var pct=smoothstep(.0,1.,nearing)
	var gold=smoothstep(.78,1.,nearing)
	var t=time if animated else 0.
	var intensity=.07+minf(.17,stage*.024)+pct*.18
	var tone=Color("76f7e2") if stage<6 else Color("c3c7ff")
	tone=tone.lerp(Color("ffda86"),gold)
	draw_texture_rect(haze,Rect2(518,209,566,561),false,Color(tone,intensity))
	# 临近圆满，内圈金辉沿人物两侧收拢，避开脸部和界面文字。
	if gold>0.:
		var glow=gold*(.88+.12*cos(t*1.8))
		var halo_center=anchor-Vector2(0,36)
		for n in 2:
			var radius=211.+n*10.-gold*12.
			for i in 8:
				var a=TAU*i/8.+t*(.063 if n==0 else -.052)
				draw_arc(halo_center,radius,a+.04,a+.68,28,Color(1.,.87,.56,glow*(.66-.22*n)),1.45,true)
				var spot=halo_center+Vector2.from_angle(a)*radius
				draw_circle(spot,2.4,Color(1.,.96,.8,.9*glow),true,-1,true)
				draw_texture_rect(haze,Rect2(spot-Vector2.ONE*16,Vector2.ONE*32),false,Color(1.,.76,.31,.8*glow))
	if stage>=5 and gold<1.:
		for n in 2:
			var r=195+26*n
			for i in 12:
				var angle=TAU*i/12.+t*(.049 if n==1 else -.043)
				draw_arc(anchor+Vector2(0,-33),r,angle+.02,angle+.49,28,Color(tone,.45*(1.-gold)),1.5,true)
				var p=anchor+Vector2(0,-33)+Vector2.from_angle(angle)*r
				draw_circle(p,2.1,Color("ffe6ab",1.-gold),true,-1,true)
	if not animated: return
	var center=Vector2(799,674)
	var phase=fposmod(t,6.)/6.
	draw_set_transform(center,0,Vector2(1,.218))
	draw_arc(Vector2.ZERO,169+phase*232,0,TAU,124,Color(tone,.49*sin(PI*phase)),2.1,true)
	draw_set_transform(Vector2.ZERO)
	var count=16+stage*2+int(pct*32)
	for i in count:
		var u=fposmod(t*(.104+.008*(i%5)) + i*.618034,1.)
		var a=i*2.39996+u*(.59+stage*.052+pct*.82)
		var rad=(1.-u*u)*(315+i%7*39.)
		var q=anchor+Vector2(rad*cos(a),rad*.5*sin(a)+70.-sin(u*PI)*80.)
		var alpha=sin(u*PI)*(.49+.44*pct)
		draw_texture_rect(haze,Rect2(q-Vector2.ONE*14.,Vector2.ONE*28.),false,Color(tone,alpha*.54))
		draw_circle(q,1.5+(i%3)*.4,Color(tone.lerp(Color.WHITE,.57),alpha),true,-1,true)

func _ready():
	add_child(background)
	_init_sky()
	add_child(adept)
	adept.rig(HERO,SEAT)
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
	if show_mist and tile!=0:
		for i in 6:
			var x = 205+i*232+sin(time*TAU/42+i*1.6)*107
			var y = 383+i%3*58+cos(time*TAU/32+i)*15
			draw_texture_rect(haze,Rect2(x-318,y-61,636,122),false,Color("fff8ed23"))
	var center=Vector2(799,674)
	draw_texture_rect(haze,Rect2(514,635,573,78),false,Color("1c150edc"))
	draw_texture_rect(haze,Rect2(982,674,202,32),false,Color("180e05bf"))
	# Qi flows in the plane of the floor, keeping the silhouette still and crisp.
	if show_ribbons:
		draw_set_transform(center,0,Vector2(1,.21))
		for index in [0,1]:
			var radius = 262.0+index*15
			draw_arc(Vector2.ZERO,radius,0,TAU,160,Color("fff1b798"),2,true)
			for j in 6:
				var start = j*TAU/6+time*TAU/(21 if index==0 else -42)
				draw_arc(Vector2.ZERO,radius,start,start+.31,20,Color("adfff3b0"),5.0,true)
				var p=Vector2.from_angle(start)*radius
				draw_circle(p,5,Color("fff8dd"),true,-1,true)
		draw_set_transform(Vector2.ZERO)
	if field: draw_field(center,animated)
	aura(animated)
	if animated and time-awakening<2.05: illumination((time-awakening)/2.05)
	for id in decorations: draw_prop(id)
	draw_texture_rect(POT,BURNER,false,Color.WHITE.lerp(Color("a9c4dd"),night))
	if show_smoke:
		for i in 3: incense(i)
	if animated: weather()


func draw_field(at,animated):
	var phase=fposmod(time,36.)*TAU/36. if animated else 0.
	draw_texture_rect(haze,Rect2(at-Vector2(401,145),Vector2(802,244)),false,Color("91ffdc58"))
	draw_set_transform(at,0.,Vector2(1.,.212))
	for radius in [281.,295.,308.]:
		draw_arc(Vector2.ZERO,radius,0.,TAU,150,Color("ffe3aab7"),1.8,true)
	for i in 12:
		var a=phase+TAU*i/12
		var dir=Vector2.from_angle(a)
		draw_arc(Vector2.ZERO,301.,a+.074,a+.445,18,Color("92f4e2cd"),4.,true)
		var mid=dir*294
		var edge=dir.orthogonal()*16.
		draw_colored_polygon([dir*267.,mid+edge,dir*325.,mid-edge],Color("fff4caae"))
		draw_colored_polygon([dir*277.,mid+edge*.6,dir*311.,mid-edge*.6],Color("239b85b2"))
	draw_set_transform(Vector2.ZERO)
	if animated:
		for i in 18:
			var a=phase+TAU*i/18
			var origin=at+Vector2(301.*cos(a),63.*sin(a))
			var t=fposmod(phase*6./TAU+i*.345,1.)
			var point=origin-Vector2(0,t*(72+11*(i%3)))
			draw_texture_rect(haze,Rect2(point-Vector2.ONE*9,Vector2.ONE*18),false,Color(.43,1.,.88,.72*sin(t*PI)))
			draw_circle(point,1.6,Color(.91,1.,.84,.9*sin(t*PI)),true,-1,true)

func incense(i):
	var path = PackedVector2Array()
	var colors = PackedColorArray()
	for j in 61:
		var u = j/60.0
		var phase = u*12.0-time*TAU/8+i*.68
		var bend = u*(29*sin(phase)+17*cos(phase*.5)-51*u)
		path.append(Vector2(1098+bend+4*(i-1),612-186*u))
		colors.append(Color(1,.98,.93,.52*(1-u)))
	draw_polyline_colors(path,colors,3.4-i*.85,true)

func awaken():
	if SettingsManager.interface_motion: awakening = time

func illumination(t):
	var fade = sin(t*PI)
	var center = Vector2(799,489)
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
		draw_polyline_colors([p,p+streak*.73,p+streak],[Color(glow,0.),glow,Color(glow,glow.a*.72)],.91,true)
	if tile==0: return
	for i in 18:
		var u=fposmod(time/1.97+i*.37,1.)
		var x=211+fposmod(i*163.,1110.)
		var y=622+sin(i*2.2)*53 if tile==-1 else (481+sin(i*2.2)*39)
		if tile==1 and x<405: continue
		if tile==2 and (x<450 or x>1250): continue
		draw_set_transform(Vector2(x,y),0,Vector2(1,.205))
		draw_arc(Vector2.ZERO,22*u,0,TAU,32,Color(.78,.94,1.,rain*.69*sin(PI*u)),1.6,true)
	draw_set_transform(Vector2.ZERO)
