extends Control
## 白玉内容页与青釉悬窗共用金线云肩，保留直角内容安全区。
const Ink = preload("res://ui/inkwork.gd")
const Style = preload("res://ui/ink_theme.gd")
const STOCK = Color("f4f8edfc")
var trim = true
var scenery := true
var tint = STOCK
var jade := false
var light := false

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func _draw():
	var w = size.x
	var h = size.y
	var rect = Rect2(Vector2.ZERO,size)
	var d = 15.0 if trim else minf(11,h*.24)
	var outline = Ink.cut(rect,d)
	if trim or jade:
		for i in range(6,0,-1):
			var outer = rect.grow(i*1.65)
			outer.position.y+=4
			draw_colored_polygon(Ink.cut(outer,d+i*1.65),Color("04172410"))
	var upper = Color("104348f5") if jade else tint
	var lower = Color("052733f7") if jade else Color("e1efe7fb")
	if light: upper=Color("185c5de8")
	if not trim and not jade: upper = Color("fffdf5f5")
	Ink.wash(self,outline,upper,lower)
	var edge=Color("d1ae71") if jade else Color("966834")
	Ink.rim(self,outline,Color("061e28af") if jade else Color("1e4842c9"),3.4)
	Ink.rim(self,outline,edge,1.6)
	if scenery and h>=125:
		var span = minf(w-28,h*1.86)
		var height = span*.32
		var opacity = .14 if jade else (.09 if w>=700 else .13)
		Ink.ridge(self,Rect2(w-12-span,h-height-12,span,height),opacity)
	if not trim: return
	var foil = Color("ffe2a88c") if jade else Color("b98e5385")
	Ink.rim(self,Ink.cut(rect.grow(-6),d-3.5),foil,1.0)
	var fine=Color("ffe6ab") if jade else Color("a5793e")
	for at in [Vector2(0,0),Vector2(w,0),Vector2(w,h),Vector2(0,h)]:
		draw_set_transform(at,0,Vector2(1 if at.x==0 else -1,1 if at.y==0 else -1))
		draw_polyline([Vector2(5,38),Vector2(5,17),Vector2(17,5),Vector2(38,5)],fine,1.45,true)
		draw_polyline([Vector2(6,33),Vector2(12,27),Vector2(12,21),Vector2(21,12),Vector2(27,12),Vector2(33,6)],foil,1.2,true)
		Ink.lozenge(self,Vector2(12,12),Vector2(4,4),fine)
		draw_circle(Vector2(12,12),1.8,Color("22af99") if jade else Style.PINE,true,-1,true)
		for tip in [Vector2(6,42),Vector2(42,6)]:
			Ink.lozenge(self,tip,Vector2(2.5,2.5),fine)
	draw_set_transform(Vector2.ZERO)
