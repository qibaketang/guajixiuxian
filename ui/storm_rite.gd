extends Control
## 选择渡劫时锁定并保存结果。落雷、跳过、关闭页面都不参与判定。
const Style=preload("res://ui/ink_theme.gd")
const Ink=preload("res://ui/inkwork.gd")
const Retreat=preload("res://ui/meditation.gd")
const CORE=Vector2(805,482)
const RADIUS=248.
var v
var shade
var phase="choice"
var choice
var odds
var gauge
var hint
var risk
var fail_title
var keep_note
var stamp
var last_state={}
var result={}
var field
var flash
var caption
var skip
var timer=0.
var strike=0
var since=10.
var impact
var lines=[]
var duration=0.
var spacing=0.
var tide_started=false
var sounded=false

func setup(view,bg):
	v=view
	shade=bg
	var g=v.g
	var gate=g.Storm.status(g)
	choice=v.glaze(342,166,916,568,true,self)
	choice.scenery=false
	v.center(gate.name,60,28,796,40,Style.GOLD,choice)
	v.center(g.get_realm_text()+"层圆满    ·    "+str(gate.bolts)+" 道天雷",60,87,796,22,Style.MIST,choice)
	v.ribbon(51,140,814,choice)
	gauge=v.ornament(54,165,246,246,draw_gauge,choice)
	v.center("渡劫成功率",32,55,182,22,Style.MIST,gauge)
	odds=v.center("",13,89,220,49,Style.GOLD,gauge)
	stamp=v.center("",32,156,182,20,Style.JADE,gauge)
	v.txt("渡劫成功",338,166,483,24,Style.JADE,choice)
	v.txt("晋入"+gate.target+("，解锁"+"、".join(gate.opens) if gate.opens.size() else "，战力与气血提升"),338,205,543,24,Style.WHITE,choice)
	fail_title=v.txt("渡劫失败",338,261,483,24,Style.PEACH,choice)
	risk=v.txt("退至"+g.realm_text_at(maxi(1,g.sub_level-gate.loss))+"层，从该层零修为重新修炼",338,300,539,23,Style.WHITE,choice)
	keep_note=v.txt("装备、道具和秘境进度均保留",338,341,530,21,Style.MIST,choice)
	hint=v.center("",26,414,864,21,Style.GOLD,choice)
	var rest=v.dusk("继续修炼",191,478,240,back,choice)
	v.gilt("引动雷劫",485,478,240,confirm,choice)
	v.dusk("×",831,30,51,back,choice).size.y=46
	rest.grab_focus()
	update_gate()

func draw_gauge(c):
	if last_state.is_empty(): return
	var p=c.size*.5
	var fade=Color("568e92")
	var value=last_state.odds/1000.
	c.draw_circle(p,103.,Color("042430"))
	for r in [99,111]:
		c.draw_arc(p,r,0,TAU,144,Color("e7bd7fbb"),1.35,true)
	c.draw_arc(p,105.,0,TAU,144,Color("205056"),6.,true)
	c.draw_arc(p,105.,-PI*.5,TAU*value-PI*.5,144,Style.GOLD,5.,true)
	for i in 60:
		var dir=Vector2.from_angle(TAU*i/60.-PI*.5)
		c.draw_line(p+dir*88,p+dir*(97 if i%5==0 else 92),Style.GOLD if i<value*60 else fade,1.6,true)
		if i%15==0: Ink.lozenge(c,p+dir*111.,Vector2(5,6),Style.GOLD)
	var edge=p+Vector2.from_angle(TAU*value-PI*.5)*105.
	c.draw_circle(edge,5.,Color.WHITE,true,-1,true)

func update_gate():
	var gate=v.g.Storm.status(v.g)
	if gate.is_empty():
		back()
		return
	last_state=gate
	odds.text=gate.label
	stamp.text="十成把握" if gate.odds==1000 else "尚有风险"
	if gate.odds==1000:
		fail_title.text="十成必成"
		fail_title.add_theme_color_override("font_color",Style.GOLD)
		risk.text="已无跌境风险，可随时引动雷劫"
		keep_note.text="继续修炼可为下一境界积累修为"
		hint.text="必定成功    ·    已封存 "+v.num(gate.bank)+" 修为，渡劫后继承    ·    继续修炼按 %d%% 封存"%roundi(gate.factor*100)
	else:
		var eta="    ·    静修约 "+v.time_left(v.sim.estimated_rest(gate.remaining)) if v.sim.current()=="" else ""
		hint.text="再积累 "+v.num(gate.remaining)+" 修为即可必成"+eta
	gauge.queue_redraw()

func back():
	if phase=="casting":
		finish()
	elif phase!="closed":
		phase="closed"
		shade.queue_free()

func confirm():
	if phase!="choice": return
	phase="saving"
	result=v.g.Storm.attempt(v.sim)
	if result.is_empty():
		phase="choice"
		back()
		v.tell("未能保存渡劫结果，原有修为已保留")
		return
	play_result()

func play_result():
	phase="casting"
	timer=0.
	choice.hide()
	choice.queue_free()
	shade.color=Color.TRANSPARENT
	v.refresh()
	field=v.put(Retreat.new(),0,0,1600,900,self)
	field.tile=v.meditation.tile
	field.in_ritual=true
	field.arrange(v.sim.river)
	field.sync(v.sim)
	field.stage=v.g.realm-(1 if result.won else 0)
	field.nearing=1.
	field.time=v.meditation.time
	flash=v.ornament(0,0,1600,900,paint,self)
	caption=v.outline(v.center("劫云汇聚",385,777,830,33,Style.GOLD,self),5)
	skip=v.dusk("跳过演出",1370,810,176,finish,self)
	duration=6.+(result.bolts-1)*.72
	spacing=(duration-4.)/maxi(1,result.bolts-1)
	if not SettingsManager.interface_motion: finish()

func _process(delta):
	if phase=="choice":
		timer+=delta
		if timer>=.25:
			timer=0.
			update_gate()
		return
	if phase!="casting": return
	if not SettingsManager.interface_motion:
		finish()
		return
	timer+=delta
	since+=delta
	if tide_started:
		var elapsed=timer-duration
		if elapsed>=field.qi.TIDE_FLASH and not sounded:
			sounded=true
			AudioManager.play_sfx("breakthrough")
			caption.text="晋入"+result.after
		if elapsed>=field.qi.TIDE_DURATION or field.qi.kind!=field.qi.Form.TIDE:
			finish()
		return
	if strike<result.bolts and timer>=(3.4 if result.bolts==1 else 1.85)+strike*spacing:
		strike+=1
		since=0.
		lightning()
		AudioManager.play_sfx("thunder",-4. if strike==result.bolts else -7.)
		caption.text="%s    ·    第 %d / %d 道"%[result.name,strike,result.bolts]
	var final=timer-duration+1.58
	if final>0: caption.text="劫云渐散" if result.won else "护体灵光破碎"
	field.tempest=smoothstep(0.,1.6,timer)*(1.-smoothstep(.1,1.6,final)*(.96 if result.won else .51))
	field.gleam=.56*exp(-since*6.)+.045*field.tempest
	flash.queue_redraw()
	if timer>=duration and strike==result.bolts:
		# Settlement was saved before the first strike. Only an uninterrupted
		# victory can enter this sequence. Skip always goes straight to finish().
		if result.won and field.qi.begin(true,field.time):
			tide_started=true
			timer=duration
			flash.hide()
			field.tempest=0.
			field.gleam=0.
			field.sync(v.sim)
			caption.text="劫云已散    ·    灵潮汇聚"
		else:
			finish()

# The forked discharge keeps a continuous path across frames. Deflection decreases
# at each subdivision so the trunk reads clearly against moving clouds.
func branch(a,b,dice,depth):
	var path=PackedVector2Array([a,b])
	for level in depth:
		var next=PackedVector2Array([a])
		for i in path.size()-1:
			var delta=path[i+1]-path[i]
			var p=path[i]+delta*dice.randf_range(.35,.65)
			p+=delta.orthogonal()*dice.randf_range(-.24,.24)
			next.append(p)
			next.append(path[i+1])
		path=next
	return path

func lightning():
	var dice=RandomNumberGenerator.new()
	dice.seed=1577+strike*247+result.bolts*929
	var angle=-PI*.5+(0. if strike==result.bolts else dice.randf_range(-.78,.78))
	impact=CORE+Vector2.from_angle(angle)*RADIUS
	var side=1. if strike%2==0 else -1.
	var start=Vector2(impact.x+side*dice.randf_range(96.,210.),-26.)
	var trunk=branch(start,impact,dice,6)
	lines=[trunk]
	for i in 6:
		var base=trunk[11+i*7]
		var dir=side if i%2==0 else -side
		var dest=base+Vector2(dice.randf_range(148.,357.)*dir,dice.randf_range(73.,174.))
		var fork=branch(base,dest,dice,5)
		lines.append(fork)
		for j in 2:
			var root=fork[9+13*j]
			var length=dice.randf_range(57.,150.)
			lines.append(branch(root,root+Vector2(dir*length,dice.randf_range(-42.,113.)),dice,4))

func paint(c):
	var tail=timer-duration+1.58
	var glow=exp(-since*4.6)
	var bright=smoothstep(0.,1.5,timer)*(1.-smoothstep(0.,1.4,tail))
	var ink=Color("98f7ef") if tail<0 or result.won else Color("ffa986")
	var radius=RADIUS-8.*glow+maxf(0.,tail)*(82. if result.won else -56.)
	Ink.gradient(c,Rect2(0,646,1600,254),Color("031c2700"),Color("020e21e6"))
	for i in 3:
		c.draw_arc(CORE,radius+i*6,0,TAU,180,Color(ink,(.31+glow*.46)*bright),2.,true)
	for i in 24:
		var a=TAU*i/24.+timer*.116
		var dir=Vector2.from_angle(a)
		var p=CORE+dir*radius
		var span=dir.orthogonal()*6.
		c.draw_colored_polygon([p+dir*16.,p-span,p-dir*9.,p+span],Color(Style.GOLD,.94*bright))
		c.draw_arc(CORE,radius-11,a+.031,a+.233,17,Color(Style.GOLD,.8*bright),1.4,true)
		for j in 4:
			var n=Vector2.from_angle(a+j*.06545)
			c.draw_line(CORE+n*(radius+7.),CORE+n*(radius+11.),Color(ink,.76*bright),1.45,true)
	if since<1.1:
		c.draw_texture_rect(field.haze,Rect2(impact-Vector2.ONE*127,Vector2.ONE*254),false,Color(.75,.93,1.,glow*.73))
		for j in range(lines.size()-1,-1,-1):
			var w=1. if j==0 else (.37 if j%3==1 else .19)
			var alpha=exp(-since*(3.6 if j==0 else 5.3))*(1. if j==0 else .52)
			c.draw_polyline(lines[j],Color(.26,.49,1.,.26*alpha),w*31.,true)
			c.draw_polyline(lines[j],Color(.54,.76,1.,.97*alpha),w*11.,true)
			c.draw_polyline(lines[j],Color(.95,1.,1.,minf(1.,1.65*alpha)),w*3.8,true)
		c.draw_arc(impact,1.+150.*since,0,TAU,70,Color(ink,glow),2.2,true)
		for i in 42:
			var d=Vector2.from_angle(i*2.4)
			var p=impact+d*(11.+i%9*4.+(46.+(i%9)*64.)*since)+Vector2.DOWN*159.*since*since
			c.draw_line(p,p+d*(2.+i%8),Color(Style.GOLD,.95-since*.85),1.6,true)
	if tail>0:
		for i in 90:
			var dir=Vector2.from_angle(i*2.4)
			var p=CORE+dir*(RADIUS+tail*(i%7)*44.)+Vector2.DOWN*tail*tail*(-70. if result.won else 190.)
			Ink.lozenge(c,p,Vector2(2.5,7.),Color(Style.GOLD if result.won else ink,bright))

func finish():
	if phase!="casting": return
	phase="result"
	flash.queue_free()
	caption.queue_free()
	skip.queue_free()
	field.tempest=0. if result.won else .43
	field.gleam=0.
	field.qi.cancel()
	field.sync(v.sim)
	if not sounded:
		AudioManager.play_sfx("breakthrough" if result.won else "lose")
	var banner=v.glaze(326,572,948,302,true,self)
	banner.scenery=false
	var tint=Style.GOLD if result.won else Style.PEACH
	v.center("渡劫成功" if result.won else "渡劫失败",32,12,884,37,tint,banner)
	v.center(result.before+"    →    "+result.after,35,72,878,27,Style.WHITE,banner)
	v.center("战力  %s → %s         气血  %s → %s"%[v.num(result.power),v.num(result.new_power),v.num(result.hp),v.num(result.new_hp)],28,119,892,23,Style.MIST,banner)
	var extra="装备与秘境进度已保留，重新修至九层圆满即可再渡劫"
	if result.won:
		extra="新开穿戴位    "+"、".join(result.opens) if result.opens.size() else "境界已提升"
		if result.bank>0: extra+="    ·    继承封存修为 "+v.num(result.bank)
	v.center(extra,16,169,916,21,tint,banner)
	v.gilt("继续修行",349,222,250,back,banner).grab_focus()
	v.refresh()
