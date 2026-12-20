extends Control
## A single brush stroke traces the seal. No input capture and no looping idle work.
const Ink = preload("res://ui/inkwork.gd")
var progress := 1.0

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	if SettingsManager.interface_motion:
		progress = 0
		var entry = create_tween()
		entry.tween_method(_trace,0.0,1.0,.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _trace(amount):
	progress = amount
	queue_redraw()

func _draw():
	if progress<=0: return
	var at = size*.5
	var r = at.x-10
	var ink = Color("a07136")
	draw_circle(at,r,Color("fffae956"),true,-1,true)
	draw_circle(at,r-6,Color("dec9952c"),true,-1,true)
	draw_arc(at,r-5,0,TAU,100,Color(ink,.28),1,true)
	var finish = TAU*progress-PI/2
	draw_arc(at,r,-PI/2,finish,128,Color(ink,.66),1.6,true)
	for i in 8:
		var theta = TAU*i/8-PI/2
		if theta>finish: break
		var spot = at+Vector2.from_angle(theta)*r
		Ink.lozenge(self,spot,Vector2(5,5) if i%2==0 else Vector2(2,2),ink)
		if i%2==0: Ink.lozenge(self,spot,Vector2(2.7,2.7),Color("fff3c6"))
	if progress<1:
		draw_circle(at+Vector2.from_angle(finish)*r,4.0,Color("fffae5"))
