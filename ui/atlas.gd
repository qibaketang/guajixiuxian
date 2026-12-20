extends Control
## World screen. The game keeps running in main, this controller is live only while visible.
const World=preload("res://core/systems/tiannan.gd")
const Plates=preload("res://ui/atlas_plates.gd")
const Pin=preload("res://ui/atlas_pin.gd")
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
const Hero=preload("res://assets/art/atlas/sword_v07.png")
const Willow=preload("res://assets/art/atlas/willow_v07.png")
const Tian=preload("res://assets/art/atlas/tiannan_v07.png")
const MID=Vector2(800,450)
const GOLD=Style.GOLD
const JADE=Style.JADE
const WHITE=Style.WHITE
const DETAIL=1.53
const MAX_Z=4.5

var v
var model=World.new()
var paper
var brush
var plates_bound=false
var plates_mix=0.
var scene
var marks
var sky
var chrome
var regions=[]
var sites=[]
var spot_pins={}
const Art=preload("res://ui/world_art.gd")
var stones=[]
var panel
var location
var instruction
var zoom_text
var minus
var plus
var minimap
var miniature
var zoom=1.
var center=MID
var goal_zoom=1.
var goal_center=MID
var destination=Vector2.INF
var drag=false
var anchor=Vector2.ZERO
var pressed={}
var facing=1
var berth=0.
var clock=0.
var trail=[]
var wave=-1.
var source=Vector2.ZERO
var flow=Vector2.ZERO
var scan_radius=0.
var selected=-1
var focus_find=-1
var old_rank=-1
var last_region=-1
var dirty_save=false
var save_delay=0.
var riding=false
var following=false

func open(game):
	v=game
	model.setup(v.g)
	mouse_filter=MOUSE_FILTER_STOP
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	paper=v.put(TextureRect.new(),0,0,1600,900,self)
	paper.mouse_filter=MOUSE_FILTER_IGNORE
	paper.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	paper.texture=Willow
	brush=ShaderMaterial.new()
	brush.shader=preload("res://ui/atlas.gdshader")
	brush.set_shader_parameter("willow",Willow)
	brush.set_shader_parameter("landscape",Tian)
	brush.set_shader_parameter("motion",SettingsManager.interface_motion)
	brush.set_shader_parameter("detail",SettingsManager.scene_detail)
	flow=Vector2(1 if model.known(1) else 0,1 if model.known(2) else 0)
	brush.set_shader_parameter("painted",flow)
	paper.material=brush
	Plates.prepare(SettingsManager.scene_detail)
	load_paint(0.)
	scene=v.ornament(0,0,1600,900,draw_land,self)
	marks=layer()
	for i in World.AREAS.size():
		regions.append(pin("region",World.AREAS[i][0],i,visit_area.bind(i)))
	for i in World.SITES.size():
		sites.append(pin("site",World.SITES[i][0],i,show_site.bind(i)))
	for id in v.sim.river.SPOTS:
		spot_pins[id]=pin("story",v.sim.river.SPOTS[id][0],0,focus_spot.bind(id))
	sky=v.ornament(0,0,1600,900,draw_flight,self)
	var gems=layer()
	for i in World.FINDS.size():
		var gem=pin("find",World.FINDS[i][0],i,show_find.bind(i))
		gem.reparent(gems,false)
		stones.append(gem)
	chrome=layer()
	build_hud()
	if not v.map_view.is_empty():
		zoom=v.map_view.zoom
		goal_zoom=zoom
		center=v.map_view.center
		goal_center=center
	refresh()
	reposition()
	gui_input.connect(input_map)
	get_window().focus_exited.connect(stop)

func load_paint(dt):
	if not SettingsManager.scene_detail or plates_mix>=1. or Plates.failed: return
	if not plates_bound:
		if not Plates.ready(): return
		Plates.attach(brush)
		plates_bound=true
	# Fade in only if a fast player has already zoomed beyond the overview.
	plates_mix=minf(1.,plates_mix+dt*4.) if zoom>1.045 and SettingsManager.interface_motion else 1.
	brush.set_shader_parameter("plates_ready",smoothstep(0.,1.,plates_mix))

func layer():
	var c=v.put(Control.new(),0,0,1600,900,self)
	c.mouse_filter=MOUSE_FILTER_IGNORE
	return c

func pin(kind,name_text,idx,action):
	var b=Pin.new()
	marks.add_child(b)
	b.setup(kind,name_text,idx,func():
		AudioManager.play_sfx("click")
		action.call())
	b.gui_input.connect(input_marker.bind(b))
	return b

func _exit_tree():
	if dirty_save and v.g.has_save and v.g.journey.get("atlas",{})==model.state: v.g.autosave()

func build_hud():
	v.ornament(0,0,1600,900,border,chrome)
	v.icon("世界",29,14,68,GOLD,chrome)
	v.outline(v.txt("天南大陆",111,13,206,34,GOLD,chrome),3)
	location=v.outline(v.txt("",110,58,472,20,WHITE,chrome),3)
	v.activity=v.dusk("",612,20,376,v.return_to_run,chrome)
	v.activity.tooltip_text="返回修行  ·  Esc"
	v.dusk("尺牍",1000,20,124,v.read_mail,chrome).tooltip_text="查阅来信与旧航图"
	v.dusk("山海志",1136,20,132,v.show_page.bind("山海志"),chrome)
	if v.source_trace.is_empty():
		v.dusk("五境录",1280,20,132,v.show_page.bind("五境录"),chrome).tooltip_text="查看原有五处秘境和四方洞府"
	else:
		v.gilt("返回图鉴",1280,20,132,v.return_source,chrome)
	v.dusk("收起舆图",1424,20,150,v.return_to_run,chrome)
	miniature=v.put(TextureRect.new(),1358,104,210,118,chrome)
	miniature.mouse_filter=MOUSE_FILTER_IGNORE
	miniature.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	miniature.texture=Willow
	miniature.material=brush
	minimap=v.put(Control.new(),1358,104,210,118,chrome)
	minimap.draw.connect(draw_overview)
	minimap.gui_input.connect(input_overview)
	minimap.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	minimap.tooltip_text="点击移动视野"
	minus=v.dusk("−",27,825,59,zoom_by.bind(.8,MID),chrome)
	zoom_text=v.outline(v.center("",92,833,78,24,GOLD,chrome),4)
	plus=v.dusk("＋",174,825,59,zoom_by.bind(1.25,MID),chrome)
	v.dusk("全图",247,825,103,overview,chrome)
	v.dusk("定位",361,825,103,locate,chrome).tooltip_text="回到人物附近 · 空格"
	instruction=v.outline(v.center("",475,839,648,19,Style.MIST,chrome),4)
	v.dusk("操作",1138,825,101,help,chrome)
	v.dusk("地点",1250,825,112,places.bind(-1),chrome)
	v.gilt("神识探查  F",1374,825,198,scan,chrome)

static func border(c):
	Ink.gradient(c,Rect2(0,0,1600,125),Color("042126f8"),Color("03232c00"))
	Ink.gradient(c,Rect2(0,0,1600,90),Color("042126ce"),Color("03232c00"))
	Ink.gradient(c,Rect2(0,753,1600,147),Color("01212c00"),Color("04242bf8"))
	Ink.gradient(c,Rect2(0,812,1600,88),Color("01212cb9"),Color("04242bf0"))
	Ink.gilded_line(c,813)

func refresh():
	var local=World.area_at(model.pos)
	var rank=v.g.get_step()
	if local!=last_region or rank!=old_rank:
		last_region=local
		old_rank=rank
		location.text=World.AREAS[local][0]+"    ·    "+v.g.get_realm_text()+"层"+("    ·    试游" if v.g.current_slot==0 else "")
		reposition()
	var here=v.sim.current()
	var msg=DataDB.get_entry("caves",v.g.cave_id).name+" · 静修中"
	if here!="": msg=DataDB.get_entry("secret_realms",here).name+" · 第%d层"%v.sim.battle().level
	v.activity.text="返回 "+msg+"  ›"

func screen(p:Vector2) -> Vector2:
	return (p-center)*zoom+MID

func world(p:Vector2) -> Vector2:
	return center+(p-MID)/zoom

func bounded(p:Vector2,z:float) -> Vector2:
	var half=MID/z
	return p.clamp(half,MID*2-half)

func camera(p:Vector2,z:float):
	goal_zoom=clampf(z,1.,MAX_Z)
	goal_center=bounded(p,goal_zoom)
	if not SettingsManager.interface_motion:
		zoom=goal_zoom
		center=goal_center
		reposition()

func zoom_by(factor,p):
	var target=clampf(goal_zoom*factor,1.,MAX_Z)
	if is_equal_approx(target,goal_zoom): return
	camera(world(p)-(p-MID)/target,target)

func overview():
	close_card()
	following=false
	camera(MID,1.)

func locate():
	close_card()
	following=true
	camera(model.pos,maxf(2.25,goal_zoom))

# Keep cropped nameplates out of the fixed bars. They reappear on panning.
func clear_target(b):
	var r=b.get_rect()
	return r.position.x>=0 and r.end.x<=1600 and r.position.y>=76 and r.end.y<=813 and (not minimap.visible or not minimap.get_rect().intersects(r))

func reposition():
	brush.set_shader_parameter("camera_zoom",zoom)
	paper.position=screen(Vector2.ZERO)
	paper.scale=Vector2.ONE*zoom
	zoom_text.text="%.1f×"%zoom
	minus.disabled=goal_zoom<=1.001
	plus.disabled=goal_zoom>=MAX_Z-.001
	var detail=zoom>=DETAIL
	minimap.visible=detail and not is_instance_valid(panel)
	miniature.visible=minimap.visible
	minimap.queue_redraw()
	var waiting=false
	for i in regions.size():
		var b=regions[i]
		var opened=model.known(i)
		var can=model.ready_for(i)
		b.visible=can and (not detail or not opened)
		if not b.visible: continue
		b.ready_label=not opened
		b.modulate.a=1.-.82*smoothstep(1.385,DETAIL,zoom) if opened else 1.
		waiting=waiting or not opened
		b.tooltip_text="放大查看地点" if opened else "探索后永久显现，不改变挂机"
		var label=screen(World.AREAS[i][2])
		var offset=label-screen(model.pos)
		if absf(offset.x)<110. and absf(offset.y)<54.: label.y=screen(model.pos).y-62.
		b.fit(label,zoom)
		b.visible=clear_target(b)
		b.queue_redraw()
	for i in sites.size():
		var b=sites[i]
		b.visible=detail and (i!=5 or v.sim.river.invited()) and model.known(i/4) and (i<4 or flow[i/4-1]>.48)
		if not b.visible: continue
		b.art_blend=smoothstep(0.,1.,plates_mix)
		b.modulate.a=.23+.77*smoothstep(DETAIL,1.6,zoom)
		b.fit(screen(World.SITES[i][1]),zoom)
		b.visible=clear_target(b)
		b.tooltip_text=World.SITES[i][2]+"  ·  "+World.SITES[i][0]
		b.active=i==selected
		b.queue_redraw()
	for i in stones.size():
		var b=stones[i]
		b.visible=detail and i in model.state.seen and model.known(i/2)
		if not b.visible: continue
		b.taken=i in model.state.taken
		b.tooltip_text=World.FINDS[i][0]+(" · 已采集" if b.taken else " · 点击查看")
		b.fit(screen(World.FINDS[i][1]),zoom)
		b.visible=clear_target(b)
		b.queue_redraw()
	for id in spot_pins:
		var b=spot_pins[id]
		var data=v.sim.river.SPOTS[id]
		b.visible=zoom>=1.59 and v.sim.river.spot_known(id) and (data[2]==0 or flow[data[2]-1]>.56)
		if not b.visible: continue
		b.modulate.a=smoothstep(1.59,1.88,zoom)
		b.taken=v.sim.river.state.has(id)
		b.fit(screen(data[1])-Vector2(0,36),zoom)
		b.visible=clear_target(b)
		b.tooltip_text=data[0]+("  ·  已到访" if b.taken else "  ·  查看来历")
		b.queue_redraw()
	var hint="点击地域放大    ·    滚轮缩放    ·    右键拖动"
	if detail: hint="左键或 WASD 御剑    ·    右键拖动    ·    空格定位"
	if waiting and not detail: hint="境界已达    ·    点击新地名，展开当地山河"
	instruction.text=hint
	scene.queue_redraw()
	sky.queue_redraw()

func visit_area(i):
	if not model.ready_for(i): return
	close_card()
	if not model.known(i):
		if model.explore(i):
			following=false
			camera(MID,1.)
			AudioManager.play_sfx("chest")
			v.tell(World.AREAS[i][0]+"已探索    ·    可御剑或传送前往")
			if not SettingsManager.interface_motion:
				flow[i-1]=1.
				brush.set_shader_parameter("painted",flow)
			reposition()
	else:
		following=false
		# Fit all four sites between the top and bottom controls.
		var areas=[Vector2(345,625),Vector2(500,176),Vector2(1323,407)]
		camera(areas[i],[2.,2.,1.60][i])

func input_overview(e):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		following=false
		camera(e.position/minimap.size*MID*2,goal_zoom)

func input_marker(event,b):
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT or event is InputEventMouseMotion:
		input_map(event,b.position)

func input_map(e,offset=Vector2.ZERO):
	if not is_inside_tree() or v.get_child(-1)!=v.note: return
	if e is InputEventMouseMotion and drag:
		var delta=(e.position+offset)-anchor
		anchor+=delta
		center=bounded(center-delta/zoom,zoom)
		goal_center=center
		goal_zoom=zoom
		reposition()
		return
	if not e is InputEventMouseButton: return
	var point=(e.position+offset)
	match e.button_index:
		MOUSE_BUTTON_RIGHT:
			drag=e.pressed
			if drag:
				anchor=point
				following=false
				close_card()
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
			if not e.pressed: return
			following=false
			zoom_by(1.22 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.22,point)
			accept_event()
		MOUSE_BUTTON_LEFT:
			if not e.pressed or drag: return
			if is_instance_valid(panel): close_card(); return
			fly(world(point))

func handle_key(e):
	if not e is InputEventKey or e.echo: return false
	var k=e.physical_keycode if e.physical_keycode else e.keycode
	if k in [KEY_W,KEY_A,KEY_S,KEY_D]:
		if e.pressed:
			close_card()
			pressed[k]=true
			destination=Vector2.INF
			following=true
		else: pressed.erase(k)
		return true
	if not e.pressed: return false
	match k:
		KEY_SPACE: locate()
		KEY_F: scan()
		KEY_ESCAPE:
			if not is_instance_valid(panel) and not v.source_trace.is_empty():
				v.return_source()
				return true
			if not is_instance_valid(panel): return false
			close_card()
		_: return false
	return true

func stop():
	focus_find=-1
	pressed.clear()
	drag=false
	destination=Vector2.INF
	riding=false
	trail.clear()

func fly(p:Vector2):
	focus_find=-1
	var zone=World.area_at(p)
	if not model.known(zone):
		destination=Vector2.INF
		if model.ready_for(zone):
			v.tell("先点击「"+World.AREAS[zone][0]+"」探索这片地域")
			overview()
		else: v.tell("此地尚未显现    ·    "+Enums.realm_name(World.AREAS[zone][1])+"境可探索")
		return
	destination=p.clamp(World.BOUNDS.position,World.BOUNDS.end-Vector2.ONE)
	if goal_zoom<DETAIL: camera(model.pos,2.)
	following=true

func scan():
	close_card()
	if goal_zoom<DETAIL or not Rect2(170,180,1260,540).has_point(screen(model.pos)): locate()
	source=model.pos
	wave=0.
	scan_radius=model.sense_range(true)
	AudioManager.play_sfx("tap")
	var found=model.sense(true)
	if found.is_empty(): v.tell("神识所及，未发现新的灵物")
	else: announce(found)
	reposition()

func announce(found):
	var names=[]
	for id in found: names.append(World.FINDS[id][0])
	v.tell("感应到「"+"、".join(names)+"」    ·    点灵晶查看")
	if goal_zoom<DETAIL or not Rect2(80,110,1440,656).has_point(screen(World.FINDS[found[0]][1])):
		camera(model.pos,2.)

func travel_step(delta):
	var d=Vector2(int(pressed.has(KEY_D))-int(pressed.has(KEY_A)),int(pressed.has(KEY_S))-int(pressed.has(KEY_W)))
	var start=model.pos
	var next=start
	if d!=Vector2.ZERO:
		destination=Vector2.INF
		next+=d.normalized()*delta*112.
	elif destination.is_finite():
		next=start.move_toward(destination,delta*138.)
	if start.is_equal_approx(next):
		if destination.is_finite(): destination=Vector2.INF
		return false
	if not model.move(next):
		if destination.is_finite(): v.tell("前方地域尚未探索，请绕行或选择已知地点传送")
		destination=Vector2.INF
		return false
	if absf(next.x-start.x)>.02: facing=signf(next.x-start.x)
	if model.pos.is_equal_approx(destination): destination=Vector2.INF
	dirty_save=true
	save_delay=0.
	if SettingsManager.interface_motion:
		trail.push_front(start)
		if trail.size()>15: trail.pop_back()
	var found=model.sense(false)
	if not found.is_empty():
		announce(found)
		reposition()
	if following and goal_zoom>1.:
		camera(model.pos,goal_zoom)
	if last_region!=World.area_at(model.pos): refresh()
	return true

func _process(delta):
	if v.closing or not is_visible_in_tree(): return
	if v.get_child(-1)!=v.note:
		stop()
		return
	var dt=minf(delta,.07)
	clock+=dt
	var before_mix=plates_mix
	load_paint(dt)
	var turned=false
	for i in [1,2]:
		if model.known(i) and flow[i-1]<1.:
			flow[i-1]=minf(1.,flow[i-1]+dt*.87)
			turned=true
	if turned: brush.set_shader_parameter("painted",flow)
	riding=travel_step(dt)
	if focus_find>=0 and not is_instance_valid(panel) and not destination.is_finite():
		var id=focus_find
		focus_find=-1
		if model.pos.distance_to(World.FINDS[id][1])<=34: show_find(id)
	if not riding and not trail.is_empty(): trail.pop_back()
	# Ease into the space beside a landmark when landing. The logical point
	# stays anchored to the site and doesn't flip when the camera crosses it.
	var rest=0.
	var previous_berth=berth
	if zoom>=DETAIL and not riding:
		for i in sites.size():
			var site=World.SITES[i][1]
			if model.pos.distance_to(site)<1.:
				rest=(-1. if site.x>800 else 1.)*(sites[i].art_size*.5+36.)
				break
	berth=move_toward(berth,rest,dt*630.) if SettingsManager.interface_motion else rest
	if dirty_save:
		save_delay+=dt
		if save_delay>.65:
			dirty_save=false
			v.g.autosave()
	if center.distance_to(goal_center)>.02 or absf(goal_zoom-zoom)>.0001:
		var t=1.-exp(-dt*15.)
		# Interpolate in screen space. The terrain point under the cursor stays
		# fixed throughout a wheel zoom, including partially completed steps.
		var next_zoom=lerpf(zoom,goal_zoom,t)
		center=bounded((center*zoom).lerp(goal_center*goal_zoom,t)/next_zoom,next_zoom)
		zoom=next_zoom
		if absf(zoom-goal_zoom)<.002 and center.distance_to(goal_center)<.35:
			center=goal_center
			zoom=goal_zoom
		turned=true
	if turned or before_mix!=plates_mix: reposition()
	if wave>=0:
		wave+=dt*1.12
		if wave>=1.: wave=-1.
	if SettingsManager.interface_motion or riding or wave>=0 or wave==-1. or previous_berth!=berth:
		sky.queue_redraw()
		if wave==-1.: wave=-2.
	if riding or SettingsManager.interface_motion: scene.queue_redraw()
	if riding and zoom<DETAIL: reposition()
	elif riding and minimap.visible: minimap.queue_redraw()

# Small ferries are drawn independently of the terrain so the rigging
# and ripples retain clean edges even at the nearest camera distance.
func ferry(c,port,dir,scale_px,phase):
	var moving=SettingsManager.interface_motion
	var time=clock*.53+phase if moving else phase
	var p=screen(port+Vector2(sin(time)*4.,cos(time*.68)*.8))
	if not Rect2(-110,-110,1820,1120).has_point(p): return
	var amount=smoothstep(1.6,3.,zoom)
	var cloak=Color(1.,1.,1.,amount)
	var hull=Color("543e29")*cloak
	var rope=Color("875a31")*cloak
	var rim=Color("ffe8a7")*cloak
	var water=Color("fff5dcca")*cloak
	var k=scale_px*zoom*.28
	c.draw_set_transform(p,.019*sin(time*3.),Vector2(k*dir,k))
	for i in 4:
		var r=12.+i*5.+sin(2.*time+i)
		var y=i*2.+1.
		c.draw_polyline([Vector2(-r,y-1.),Vector2(-4,y+1.),Vector2(r*.7,y)],water,.78,true)
	c.draw_colored_polygon([Vector2(-21,-2),Vector2(19,-2),Vector2(11,4),Vector2(-14,4)],Color("0b656ba0")*cloak)
	c.draw_colored_polygon([Vector2(-22,-8),Vector2(8,-4),Vector2(24,-9),Vector2(15,-1),Vector2(-11,0)],hull)
	c.draw_polyline([Vector2(-20,-7),Vector2(-8,-4),Vector2(12,-5),Vector2(23,-9)],rim,1.4,true)
	c.draw_line(Vector2(-6,-7),Vector2(3,-7),rope,4.,true)
	c.draw_line(Vector2(0,-5),Vector2(0,-42),hull,1.35,true)
	c.draw_line(Vector2(-18,-7),Vector2(0,-38),rope,.6,true)
	c.draw_colored_polygon([Vector2(1,-39),Vector2(11,-32),Vector2(15,-23),Vector2(14,-13),Vector2(1,-10)],Color("fff6cc")*cloak)
	c.draw_colored_polygon([Vector2(-2,-32),Vector2(-12,-12),Vector2(-2,-11)],Color("ffdb89")*cloak)
	for j in 4:
		var y=-33.+j*6.
		c.draw_line(Vector2(1,y),Vector2(10.+minf(j*2.5,4.),y+3.-j*1.5),Color("ae753aac")*cloak,.9,true)
	c.draw_colored_polygon([Vector2(0,-42),Vector2(-10,-44+sin(time*3.)*1.5),Vector2(0,-38)],Color("c74723")*cloak)
	c.draw_set_transform(Vector2.ZERO)

func draw_footprints(c):
	var book=v.sim.river.state
	var alpha=smoothstep(1.65,2.3,zoom)
	if alpha<=.01: return
	var light=Color(1.,1.,1.,alpha)
	if book.has("w01"):
		var p=screen(v.sim.river.SPOTS.ford[1])
		var lamp=book.w01=="lamp"
		for j in (4 if lamp else 1):
			var at=p+Vector2(12+j*9,4+j*2)*zoom
			c.draw_line(at,at-Vector2(0,5*zoom),Color("633e2b")*light,1.4,true)
			at.y-=5.*zoom
			if lamp:
				for radius in [8.,5.,3.]:
					c.draw_circle(at,radius*zoom,Color("ffc2442a")*light)
				Ink.lozenge(c,at,Vector2(1.7,2.6)*zoom,Color("a63514")*light)
				Ink.lozenge(c,at,Vector2(1.3,1.8)*zoom,Color("fff8ac")*light)
			else:
				c.draw_colored_polygon([at,at+Vector2(6,1)*zoom,at+Vector2(0,3)*zoom],Color("ac4123")*light)
	if book.has("w02") and model.known(1) and flow.x>.65:
		var at=screen(v.sim.river.SPOTS.bridge[1])+Vector2(-9,3)*zoom
		if book.w02=="cart":
			c.draw_line(at,at-Vector2(0,11)*zoom,Color("5b3e31")*light,1.8,true)
			c.draw_rect(Rect2(at+Vector2(0,-11)*zoom,Vector2(5,7)*zoom),Color("ffedb7")*light)
			Ink.lozenge(c,at+Vector2(2.5,-7.5)*zoom,Vector2(1.6,2)*zoom,Color("a43b21")*light)
		else:
			for i in 3:
				c.draw_arc(at+Vector2(i*3,2)*zoom,(5.+i*2)*zoom,.48,2.2,20,Color("defff8")*light,1.6,true)

func draw_land(c):
	draw_footprints(c)
	if zoom>1.6 and SettingsManager.scene_detail:
		# The new Bai Lu painting already contains the three harbour boats.
		if flow.x>.47: ferry(c,Vector2(808,315),-1,.72,.9)
		if flow.y>.47: ferry(c,Vector2(1348,764),1,.92,1.6)
	if not SettingsManager.interface_motion: return
	# Small wind-borne petals and a travelling pair of cranes over the valley.
	for i in 28:
		var pt=Vector2(45.+fmod(482.*i+clock*6.,847.),460.+fmod(313.*i+sin(clock+i)*6.,300.))
		if not model.known(World.area_at(pt)): continue
		var p=screen(pt)
		var tint=Color("fffad3")
		tint.a=.40+.31*sin(clock*2.1+i)
		Ink.lozenge(c,p,Vector2(1.5,4.)*minf(1.5,zoom),tint)
	for i in 2:
		var t=fmod(clock*13.,930.)
		var pos=screen(Vector2(835.-t+27*i,520.+sin(clock*.28)*19.+i*14))
		var wing=sin(clock*3.7+i)*6.
		var scale_factor=clampf(zoom*.82,.85,1.86)
		c.draw_set_transform(pos,-.13,Vector2.ONE*scale_factor)
		c.draw_polyline([Vector2(-10,wing*.2),Vector2(-5,wing-2),Vector2.ZERO,Vector2(6,wing-1),Vector2(11,wing*.2)],Color("184544b2"),3.,true)
		c.draw_polyline([Vector2(-8,wing*.42),Vector2(-5,wing-3),Vector2.ZERO,Vector2(6,wing-2),Vector2(9,wing*.35)],Color("fffbed"),2.,true)
	c.draw_set_transform(Vector2.ZERO)

func draw_flight(c):
	var p=screen(model.pos)
	var motion=SettingsManager.interface_motion
	if wave>=0:
		var rad=scan_radius*zoom
		var effect=1.-pow(1.-wave,2) if motion else 1.
		var origin=screen(source)
		c.draw_circle(origin,rad*effect,Color(.41,1.,.88,.14*(1.-wave)))
		for j in 3:
			var r=rad*effect-j*6.
			if r>1.: c.draw_arc(origin,r,0,TAU,128,Color(.86,1.,.88,(1.-wave)*.85),2.5-j*.7,true)
	if destination.is_finite():
		var q=screen(destination)
		c.draw_arc(q,13,0,TAU,40,Color("134741"),4,true)
		c.draw_arc(q,13,0,TAU,40,GOLD,2,true)
		Ink.finial(c,q,WHITE)
	if zoom<DETAIL and not riding and not destination.is_finite():
		c.draw_circle(p,15.,Color("073932ed"),true,-1,true)
		c.draw_arc(p,15.,0,TAU,40,GOLD,1.75,true)
		Ink.finial(c,p,WHITE,1.47)
		return
	p.x+=berth
	var size_px=clampf(58.+zoom*14,62.,123.)
	var lift=sin(clock*2.7)*2.5 if motion else 0.
	var step=Vector2(facing,0)
	p+=Vector2(0,lift)
	if trail.size()>1:
		var prev=p
		for i in trail.size():
			var pt=screen(trail[i])+Vector2(0,lift)
			var width=1.-float(i)/trail.size()
			if pt.distance_to(prev)>.1:
				c.draw_line(prev,pt,Color(.32,.97,.91,.37*width),width*12.,true)
				c.draw_line(prev,pt,Color(1.,1.,.81,.98*width),width*3.,true)
			prev=pt
	c.draw_set_transform(p,0.,Vector2(1.,.21))
	for i in 5:
		c.draw_circle(Vector2(0,50.),size_px*(.47-.052*i),Color("0b2f3726"),true,-1,true)
	c.draw_set_transform(Vector2.ZERO)
	var offset=Vector2(.53 if facing>0 else .47,.83)*size_px
	var rect=Rect2(p-offset,Vector2.ONE*size_px)
	if facing<0: rect.size.x=-size_px
	c.draw_texture_rect(Hero,Rect2(rect.position+Vector2(2,3),rect.size),false,Color("08252e70"))
	c.draw_texture_rect(Hero,rect,false)
	if motion:
		Ink.lozenge(c,p+step*(size_px*.34)-Vector2(0,3),Vector2(4,6)*(.8+.24*sin(clock*5.)),WHITE)

func draw_overview():
	var c=minimap
	var r=Rect2(Vector2.ZERO,c.size)
	c.draw_rect(r.grow(2),Color("083139ee"),false,5.)
	c.draw_rect(r,Color("0a363e42"))
	for i in regions.size():
		if model.known(i): c.draw_circle(World.AREAS[i][2]/(MID*2)*c.size,4.,Style.PINE)
	var fr=Rect2(world(Vector2.ZERO)/(MID*2)*c.size,c.size/zoom)
	c.draw_rect(fr,Color("f3fff54a"))
	c.draw_rect(fr,Style.DARK,false,3.)
	c.draw_rect(fr,WHITE,false,1.3)
	var mark=model.pos/(MID*2)*c.size
	c.draw_circle(mark,5.,Style.WHITE)
	c.draw_circle(mark,4.,Style.SEAL)
	c.draw_rect(r.grow(2),GOLD,false,1.)

func close_card():
	focus_find=-1
	if not is_instance_valid(panel): return
	remove_child(panel)
	panel.queue_free()
	panel=null
	selected=-1
	focus_find=-1
	reposition()

func card(heading,kicker,h=375):
	close_card()
	stop()
	minimap.hide()
	miniature.hide()
	panel=v.glaze(1080,132,485,h,true,self)
	panel.mouse_filter=MOUSE_FILTER_STOP
	panel.scenery=false
	v.txt(kicker,31,26,356,18,JADE,panel)
	v.txt(heading,30,59,350,32,GOLD,panel)
	v.dusk("关闭",353,30,101,close_card,panel).size.y=47
	v.ribbon(30,117,425,panel)
	if SettingsManager.interface_motion: v.reveal(panel,.52,.12)

func paragraph(message,y,h=76):
	return Art.wrap(v,panel,message,31,y,423,h,20,WHITE)

func help():
	card("舆图行止","天南大陆   /   操作",606)
	var lines=[
		["看山河","滚轮缩放，按住右键拖动。空格定位自身。"],
		["游历","左键点地面或按 WASD 御剑。手动控制会取消原路线。"],
		["探新域","筑基可探听雪川，金丹可探砚山道。突破后点击地名显色。"],
		["寻灵物","靠近时可感应灵砂。按 F 主动探查，再点灵晶前往采集。"]
	]
	for i in lines.size():
		v.txt(lines[i][0],31,134+99*i,380,21,GOLD,panel)
		paragraph(lines[i][1],167+99*i,64)
	v.ribbon(30,539,425,panel)
	v.txt("游历不切换修行。传送途中不会发现灵物。",31,555,426,19,JADE,panel)

func places(zone=-1):
	if zone<0: zone=World.area_at(model.pos)
	var area=World.AREAS[zone]
	card(area[0] if model.ready_for(zone) else "未探地域","天南大陆    /    选择地域",625)
	for i in 3:
		var caption=World.AREAS[i][0] if model.ready_for(i) else Enums.realm_name(World.AREAS[i][1])+"可探"
		var b=v.dusk(caption,31+i*144,135,134,places.bind(i),panel)
		b.amber=i==zone
		b.add_theme_font_size_override("font_size",20)
	if not model.known(zone):
		if model.ready_for(zone):
			paragraph("境界已达。展开画卷，即可查看此地的山门、坊市与秘境。",228)
			v.gilt("探索"+area[0],31,520,424,visit_area.bind(zone),panel)
		else:
			paragraph("修至"+Enums.realm_name(area[1])+"境，方可探明此间山河。",240)
			v.dusk("返回当前地域",31,520,424,places.bind(World.area_at(model.pos)),panel)
		return
	for i in range(zone*4,zone*4+4):
		if i==5 and not v.sim.river.invited():
			var clue=v.dusk("寒灯街    ·    月牙鹰哨",31,208+i%4*73,424,v.read_mail.bind("whistle"),panel)
			clue.size.y=65
			continue
		var data=World.SITES[i]
		var row=v.dusk("",31,208+i%4*73,424,show_site.bind(i),panel)
		row.size.y=65
		row.accessibility_name=data[0]
		v.icon(data[2],15,9,44,WHITE,row)
		v.txt(data[0],72,13,185,23,WHITE,row)
		v.txt(data[2]+"    ›",297,16,117,20,GOLD,row)
	v.txt(area[3]+"  ·  "+area[4],31,508,427,17,Style.MIST,panel)
	v.gilt("查看"+area[0],31,548,424,visit_area.bind(zone),panel)

func focus_spot(id):
	var book=v.sim.river
	if not book.spot_known(id): return
	var data=book.SPOTS[id]
	var visited=book.state.has(id)
	card(data[0],World.AREAS[data[2]][0]+"    /    "+("已到访" if visited else "足迹未至"),607)
	var panorama={"ford":0,"town":0,"yard":1,"bridge":2,"nest":2}[id]
	var label={"ford":"渡边问路","town":"船匠的木案","yard":"潮声停处","bridge":"雪中认人","nest":"雪松旧巢"}[id]
	Art.landscape(v,panel,panorama,31,137,423,189,label)
	var note=""
	var job=Callable()
	var next=""
	match id:
		"town":
			note="老船匠正在试一把薄刃。手上的竹叶印和温芦那封信上的封泥极像。"
			if book.state.has("seal"):
				note="船匠认出了百年前的印子，抬手指向下游那片背风的河湾。"
				next="定位藏潮坞"
				job=focus_spot.bind("yard")
			elif visited:
				next="比对封泥"
				job=compare_seal
		"yard":
			note="从芦苇深处传来木槌声。岸边系着一艘老船，船舱里藏着一件小东西。"
			if visited:
				note="你拾到一艘百年前的船模。温芦擦干船底的水，指着两条平行的刻痕让你看。"
				next="细看船模"
				job=v.read_mail.bind("yard")
		"ford":
			note={"lamp":"四盏渡灯照亮了浅滩。最后一班船，正从河心缓缓靠岸。","herbs":"药箱上系着松针封签。温芦正守着一壶热茶，替晚归的人等船。"}.get(book.state.get("w01",""),"渡口来了一封没有地址的旧信。温芦坐在船头，望着桥那头等她送药的人。")
			next="渡边问路"
			job=v.read_mail.bind("w01")
		"bridge":
			note={"cart":"桥边的药棚新揭了帘子，车辙一直通到风雪尽头。","den":"冰层下多出一道水线，一直绕到桥墩背后。"}.get(book.state.get("w02",""),"巡桥人弯下腰，靴边有几行浅浅的爪印。桥头的药车又陷进雪里了。")
			next="雪中认人"
			job=v.read_mail.bind("w02")
		"nest":
			note="冰雪化去，一只白鹰落在松枝上。你捡到一根雪白的羽毛，它随风轻轻一颤。"
			next="月牙鹰哨"
			job=v.read_mail.bind("whistle")
	paragraph(note,342,105)
	v.ribbon(31,455,424,panel)
	if next!="":
		v.dusk(next,31,474,198,job,panel)
	v.gilt(("重访" if visited else "到访")+data[0],248 if next!="" else 31,474,206 if next!="" else 423,visit_spot.bind(id),panel)
	v.txt("到访时留下足迹    ·    原处照常修行",31,551,424,19,JADE,panel)
	following=false
	focus_card(data[1])
	reposition()

func compare_seal():
	if not v.sim.river.consult(): return
	AudioManager.play_sfx("chest")
	focus_spot("yard")
	v.tell("竹叶印相合    ·    藏潮坞已标在图上")

func visit_spot(id):
	if not v.sim.river.visit(id,model): return
	refresh()
	focus_spot(id)
	v.tell("已抵达"+v.sim.river.SPOTS[id][0]+"    ·    原处照常修行")

func show_site(i):
	if i==5 and not v.sim.river.invited(): return
	var zone=i/4
	if not model.known(zone): return
	var site=World.SITES[i]
	var key=World.REALMS[zone]
	var local=zone*2+i%4
	var side=-1
	if i%4 in [0,1]: side=v.sim.lineage.row(local).court.policy
	card(site[0],World.AREAS[zone][0]+"    /    "+site[2],473 if side==-1 else 632)
	selected=i
	paragraph(site[3],134)
	v.dusk("御剑前往",31,221,201,go_here.bind(site[1]),panel)
	v.dusk("快速传送",253,221,201,teleport.bind(i),panel)
	v.ribbon(31,299,424,panel)
	match i%4:
		0,1:
			var data=v.Folio.SCHOOLS[zone*2+i%4]
			v.txt(data[1]+"   ·   "+data[2]+"     /     "+data[3],31,316,428,21,JADE,panel)
			var actions_y=378
			if side!=-1:
				var atlas=load(preload("res://ui/council_hall.gd").PLATES[zone])
				var local_art=Art.image(v,panel,Art.piece(atlas,(local%2)*2+side),31,363,423,151)
				v.ornament(0,0,423,151,Art.shade,local_art)
				var title=v.sim.lineage.Council.plan(local,side)[0]
				v.outline(v.txt(title,17,96,384,23,WHITE,local_art),3)
				actions_y=536
			v.gilt("查看山门",31,actions_y,201,school.bind(local),panel)
			v.dusk("议事厅",253,actions_y,201,show_court.bind(local),panel)
		2:
			v.txt("掌柜指点    ·    当地陈设    "+v.sim.river.FURNITURE[zone][0],31,316,428,20,JADE,panel)
			v.gilt("进入坊市",31,378,424,v.enter_market.bind(zone),panel)
		3:
			var m=v.sim.r.maps.get(key,{})
			var info="最高通关 %d 层    ·    普通挂机不限次数"%int(m.get("best",0))
			v.txt(info,31,316,428,20,JADE,panel)
			v.dusk("掉落预览",31,378,181,v.preview.bind(key),panel)
			var caption="返回战斗" if key==v.sim.current() else "开始挂机"
			v.gilt(caption,228,378,226,v.Folio.travel.bind(v,key),panel)
	following=false
	focus_card(site[1])
	reposition()

func focus_card(p):
	var left=p.x>1100
	if left: panel.position.x=35
	var z=maxf(2.15,zoom)
	camera(p+Vector2(-234 if left else 234,0)/z,z)

func show_court(index):
	stop()
	preload("res://ui/council_hall.gd").open(v,index,2)

func school(index):
	v.sect_index=index
	v.sect_tab=0
	v.sect_product=""
	v.show_page("宗门")

func go_here(p):
	close_card()
	fly(p)

func teleport(i):
	if not model.teleport(i): return
	close_card()
	stop()
	wave=-2.
	locate()
	refresh()
	v.tell("已抵达"+World.SITES[i][0]+"    ·    原处照常修行")

func show_find(i):
	if i not in model.state.seen: return
	var item=World.FINDS[i]
	card(item[0],World.AREAS[i/2][0]+"    /    灵物",330)
	focus_find=i
	following=false
	focus_card(item[1])
	if i in model.state.taken:
		paragraph("这一处灵物已采集。",157)
		return
	paragraph("可获得 %d 晶石，采集后保留此处记录。"%item[3],142)
	if model.pos.distance_to(item[1])>34:
		v.gilt("御剑前往",31,230,424,approach.bind(i),panel)
	else:
		v.gilt("采集",31,230,424,claim.bind(i),panel)

func approach(i):
	go_here(World.FINDS[i][1])
	focus_find=i

func claim(i):
	var gain=model.collect(i)
	close_card()
	if gain>0:
		AudioManager.play_sfx("coin")
		v.tell(World.FINDS[i][0]+"    ·    晶石 +%d"%gain)
		reposition()
