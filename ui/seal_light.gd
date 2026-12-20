extends Control
## 开匣点亮一瞬，动画结束后只绘制静止的金环。
const Ink=preload("res://ui/inkwork.gd")
var rare:=false
var phase:=1.0

func _init():
	mouse_filter=MOUSE_FILTER_IGNORE

func _draw():
	var at:=Vector2(237,225)
	var rise:=smoothstep(.09,.54,phase)
	var pulse:=sin(PI*smoothstep(.09,1.0,phase))
	var r:=lerpf(52,121,rise)+pulse*10
	var jade:=Color("abffde")
	var gold:=Color("ffe5a0") if rare else jade
	var light:=Color("fff8cb")
	for i in 10:
		draw_circle(at,r*(1.29-.075*i),Color("073138",.083*rise),true,-1,true)
		draw_circle(at,r*(1.09-.09*i),Color(gold,pulse*.052),true,-1,true)
	if rise<=0: return
	draw_arc(at,r,0,TAU,128,Color(gold,.69*rise),1.2,true)
	draw_arc(at,r-5,0,TAU,128,Color(light,.42*rise),1,true)
	for i in 8:
		var angle:=TAU*i/8.0+(.5-rise*.5)
		var n:=Vector2.from_angle(angle)
		draw_arc(at,r+6,angle+.1,angle+PI*.25-.1,28,Color(gold,.68*rise),1.2,true)
		Ink.finial(self,at+n*(r+6),Color(light,.96*rise),1.15 if i%2==0 else .66)
		if rare:
			draw_arc(at,r+10,angle+.19,angle+PI*.25-.19,20,Color(light,.68*rise),1,true)
	if pulse<=.001: return
	for i in (36 if rare else 18):
		var n:=Vector2.from_angle(i*2.39996+phase*.12)
		var p:=at+n*(r*.8+phase*(59+(i*13)%57))
		var alpha:=pulse*(.65+.35*sin(phase*12.0+i))
		draw_line(p-n*(12.0*pulse),p,Color(gold,alpha*.6),1.2,true)
		Ink.lozenge(self,p,Vector2(2.7,5.4)*(.72+alpha*.6),Color(light,alpha))
