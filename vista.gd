extends Control
## 场景独立加载，妖物按图块绘制。战斗计时交给 journey，视觉效果不消耗战斗随机数。
const Painting = preload("res://ui/scene_painting.gd")
var background = Painting.new()
const FIGHTER = preload("res://assets/art/characters/adept_fight_v03.png")
const STRIKE = preload("res://assets/art/characters/adept_strike_v03.png")
const Spirits = preload("res://ui/spirit_art.gd")
var spirit: AtlasTexture
const TINTS = [Color("256e5a"),Color("465566"),Color("794620"),Color("ab341b"),Color("1c648c")]
var combat = false
var title = true
var boss = false
var elite = false
var danger = false
var region = 1
var tile = 0:
	set(value):
		if tile!=value or not spirit: spirit=Spirits.foe(value)
		tile=value
var clock = 0.0
var last_motion := true
var phase = 2.0
var actions = []
var victory = false
var wash = GradientTexture2D.new()

func _ready():
	spirit = Spirits.foe(tile)
	add_child(background)
	background.display("gate")
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE
	wash.gradient = Gradient.new()
	wash.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	wash.width = 256
	wash.height = 96
	wash.fill = GradientTexture2D.FILL_RADIAL
	wash.fill_from = Vector2(.5,.5)
	wash.fill_to = Vector2(1,.5)

func _process(delta):
	if not SettingsManager.interface_motion:
		if last_motion:
			last_motion = false
			phase = 2.0
			queue_redraw()
		return
	last_motion = true
	clock += delta
	phase += delta
	queue_redraw()

func play_victory():
	phase = 0.0
	actions.clear()
	victory = true

func play_turn(events):
	victory = false
	actions = events.duplicate()
	phase = 0.0

func _draw():
	if title:
		if not SettingsManager.interface_motion: return
		for i in 22:
			var u = fposmod(clock*.051+i*.287,1)
			var x = 1600-497*u+sin(clock*.66+i)*117
			var y = 136+u*788
			draw_set_transform(Vector2(x,y),clock+i)
			draw_colored_polygon([Vector2(-7,0),Vector2(0,-3),Vector2(6,0),Vector2(0,2)],Color("a5452ab0"))
		draw_set_transform(Vector2.ZERO)
		return
	if not combat: return
	if SettingsManager.interface_motion: atmosphere()
	var shade = TINTS[region-1]
	var enemy = Vector2(1155,653)
	var hero = Vector2(431,653)
	var movement = footwork()
	hero += movement[0]
	enemy += movement[1]
	var kind = tile%5
	var airborne = kind>=3
	var side = (353 if airborne else 378) if boss else (325 if elite else 273)
	if kind==1 and not boss: side+=40
	var bob = -28.0 if airborne else 0.0
	if airborne and SettingsManager.interface_motion: bob += sin(clock*1.9)*6
	# Soft environmental bounce and grounded contact shadows.
	for pos in [hero,enemy]:
		draw_texture_rect(wash,Rect2(pos.x-303,pos.y-435,606,494),false,Color("fff3cc54" if region<4 else "adbce840"))
		draw_texture_rect(wash,Rect2(pos.x-174,pos.y-22,348,42),false,Color("13212bd9"))

	if boss or elite:
		var radius = side*.47
		var halo = enemy+Vector2(0,-side*.43+bob)
		for j in 2:
			draw_arc(halo,radius+j*7,clock*.3+j*PI,clock*.3+j*PI+5.7,96,Color(shade,.56),1.6,true)
		for i in 8:
			var a = Vector2.from_angle(i*TAU/8+clock*.3)
			draw_line(halo+a*(radius-4),halo+a*(radius+11),shade,2,true)
	var thrust = false
	if SettingsManager.interface_motion and not victory:
		for j in actions.size():
			var beat = phase-j*.42
			if actions[j].player and not actions[j].guard and beat>.085 and beat<.355:
				thrust = true
	var figure: Texture2D = STRIKE if thrust else FIGHTER
	var fighter = Rect2(hero.x-256,hero.y-369,416,380)
	if thrust: fighter=Rect2(hero.x-244,hero.y-299,612,306)
	var extent = spirit.get_size() * (side / maxf(spirit.get_width(),spirit.get_height()))
	var foe = Rect2(enemy.x-extent.x*.5,enemy.y-extent.y*Spirits.BASE[tile]+bob,extent.x,extent.y)
	var cast = Vector2(3,4)
	draw_texture_rect(figure,Rect2(fighter.position+cast,fighter.size),false,Color("101b2259"))
	draw_texture_rect(spirit,Rect2(foe.position+cast,foe.size),false,Color("101b225c"))
	draw_texture_rect(figure,fighter,false)
	draw_texture_rect(spirit,foe,false)
	if not SettingsManager.interface_motion: return
	if victory and phase<.6:
		var u = phase/.6
		var p = enemy+Vector2(-22,-125+bob)
		for j in 12:
			var a = Vector2.from_angle(j*2.4)
			var end = p+a*(82+u*93)+Vector2(0,-u*43)
			var color = Color("a04022" if j%3==0 else "ad7428",.88*(1-u))
			draw_line(end-a*(27-17*u),end,color,3.4,true)
			draw_circle(end,4*(1-u),Color("ffedb9",1-u))
	for j in actions.size():
		var t = (phase-j*.42)/.47
		if t<0 or t>1: continue
		var action = actions[j]
		var from = hero+Vector2(348 if thrust else 90,-208) if action.player else enemy+Vector2(-65,-138+bob)
		var to = enemy+Vector2(-36,-117+bob) if action.player else hero+Vector2(-2,-167)
		var c = Color("008078") if action.player else shade
		if action.guard:
			for d in 3:
				draw_arc(hero+Vector2(0,-178),185+d*10,-1.4,1.4,67,Color("fada85" if d==1 else "9affec",sin(t*PI)),4.0 if d==1 else 2.0,true)
		elif action.hit:
			brush(from,to,c,t)

func brush(origin,target,col,t):
	var head = smoothstep(.04,.73,t)
	var start = smoothstep(.35,.91,t)
	var points = PackedVector2Array()
	for i in 25:
		var u = lerpf(start,head,i/24.0)
		points.append(origin.lerp(target,u)+Vector2(0,-61*sin(u*PI)))
	if head-start>.001:
		draw_polyline(points,Color(col,.68),10,true)
		draw_polyline(points,Color("ffedb9"),3.0,true)
	if t>.6:
		var u = (t-.6)/.4
		for k in 11:
			var a = Vector2.from_angle(k*2.4)
			draw_line(target+a*67*u,target+a*(104*u+7),Color(col,1-u),3.4,true)
			draw_circle(target+a*(125*u+3),3*(1-u),Color("ffe7a1"))

func footwork():
	var offsets = [Vector2.ZERO,Vector2.ZERO]
	if not SettingsManager.interface_motion: return offsets
	for j in actions.size():
		var u = (phase-j*.42)/.47
		if u<=0 or u>=1 or actions[j].guard: continue
		var i = 0 if actions[j].player else 1
		var direction = 1 if i==0 else -1
		var ease = sin(u*PI)
		var reach=125 if i==0 else 64
		offsets[i] += Vector2(direction*ease*ease*reach,-ease*5)
		if u>.59:
			var contact = sin(PI*(u-.59)/.41)
			offsets[1-i] += Vector2(direction*contact*(10 if actions[j].hit else 32),-contact*3)
	return offsets

func atmosphere():
	var tones = [Color("dfae66"),Color("f4fbff"),Color("ddac6b"),Color("ff9e39"),Color("daeeff")]
	for i in 30:
		var u = fposmod(clock/(6.0+i%8)+i*.38197,1.0)
		var x = fposmod(i*359.2+u*(235 if region==3 else 51)+22*sin(clock*.66+i),1600)
		var y = lerpf(130.0,684.0,u) if region<=2 else lerpf(657.0,290.0,u)
		var c = tones[region-1]
		c.a = sin(u*PI)*.83
		var point = Vector2(x,y)
		if region==1 and i%3==0:
			draw_set_transform(point,clock*.8+i)
			draw_colored_polygon([Vector2(-6,0),Vector2(1,-3),Vector2(6,0),Vector2(-1,2)],c)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_circle(point,1+i%3*.5,c,true,-1,true)
			if region==4: draw_texture_rect(wash,Rect2(x-9,y-9,18,18),false,Color(c,c.a*.45))
