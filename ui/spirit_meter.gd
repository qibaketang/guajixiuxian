extends ProgressBar
## 金丝镶玉，空条、满条及临界值均可一眼辨认。
const Ink = preload("res://ui/inkwork.gd")
var pigment := Color.WHITE
var growth_marks := false:
	set(enabled):
		if growth_marks == enabled: return
		growth_marks = enabled
		queue_redraw()

func _init():
	mouse_filter = MOUSE_FILTER_IGNORE
	show_percentage = false
	step = .001
	add_theme_stylebox_override("background",StyleBoxEmpty.new())
	add_theme_stylebox_override("fill",StyleBoxEmpty.new())

func _draw():
	var mid = size.y*.5
	var w = size.x
	var edge = Ink.cut(Rect2(0,-1,w,size.y+2),mid)
	Ink.wash(self,edge,Color("011f2b"),Color("214451"))
	Ink.rim(self,edge,Color("bb9158"),1.35)
	Ink.rim(self,Ink.cut(Rect2(1.4,.4,w-2.8,size.y-.8),mid-1),Color("ebce8677"),.85)
	var fill = (w-13)*get_as_ratio()
	if fill>.25:
		var band = Ink.cut(Rect2(6.5,2,fill,size.y-4),minf(3,fill*.45))
		Ink.wash(self,band,pigment.lightened(.30),pigment.darkened(.22))
		if fill>6:
			draw_line(Vector2(9,4),Vector2(4+fill,4),Color("fffce9bb"),1.4)
			Ink.lozenge(self,Vector2(5+fill,mid),Vector2(3,mid-2),Color("fffbea"))
	if growth_marks:
		for i in range(1,10):
			var x=6.5+(w-13)*i/10.0
			var unlocked=get_as_ratio()+0.000001>=i/10.0
			var ink=Color("11483ecc") if unlocked else Color("e3c89499")
			draw_line(Vector2(x,mid-2.5),Vector2(x,mid+2.5),ink,1.4,true)
	for x in [0,w]:
		Ink.lozenge(self,Vector2(x,mid),Vector2(6.3,6.3),Color("b78b4b"))
		Ink.lozenge(self,Vector2(x,mid),Vector2(4.4,4.4),Color("ffe2aa"))
		Ink.lozenge(self,Vector2(x,mid),Vector2(2.6,2.6),Color("0c574b"))
