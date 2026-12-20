extends Control
## An ordinary route is ten stages long. Never advance a second clock here.
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
var level=0
var target=0
var best=0
var end=0
var start=0
var left
var right

func build(v):
	mouse_filter=MOUSE_FILTER_IGNORE
	left=v.center("",0,0,127,18,Style.MIST,self)
	right=v.center("",362,0,188,18,Style.GOLD,self)

func sync(m):
	if level==m.level and target==m.target and best==m.best: return
	level=int(m.level)
	target=int(m.target)
	best=int(m.best)
	var front=level if target==0 else target
	start=int((front-1)/10)*10+1
	end=start+9
	left.text="第 %d 层"%start if target==0 else "自动回刷" if level!=target else "再战"
	right.text=("首领" if end%100==0 else "精英")+"  ·  第 %d 层"%end if target==0 else "再战第 %d 层"%target
	right.add_theme_color_override("font_color",Style.GOLD if target==0 else Style.PEACH)
	queue_redraw()

func _draw():
	if level<=0: return
	var active=level if target==0 else target
	draw_line(Vector2(121,16),Vector2(355,16),Color("b1c9c07f"),1.4,true)
	draw_line(Vector2(121,16),Vector2(121+(active-start)*26,16),Style.JADE,1.65,true)
	for i in 10:
		var p=Vector2(121+i*26,16)
		var key=start+i
		var col=Style.JADE if key<=best else Color("9db6ae")
		var span=Vector2(5,5)
		if i==9:
			col=Style.GOLD
			span=Vector2(8,8)
		if key==active:
			col=Style.GOLD if target==0 else Style.PEACH
			Ink.lozenge(self,p,Vector2(11,11),col)
			Ink.lozenge(self,p,Vector2(8,8),Style.DARK)
			span=Vector2(6,6)
		Ink.lozenge(self,p,span,col)
		if key>best and key!=active: Ink.lozenge(self,p,span-Vector2(2,2),Style.DARK)
		if i==9 and end%100==0: Ink.finial(self,p,Style.GOLD,.73)

static func lower_wash(c):
	Ink.gradient(c,Rect2(0,0,c.size.x,60),Color("041f2b00"),Color("041f2b66"))
	Ink.gradient(c,Rect2(0,60,c.size.x,c.size.y-60),Color("041f2b66"),Color("041f2b9c"))
