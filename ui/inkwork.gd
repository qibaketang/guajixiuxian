extends RefCounted
## 碧霄 · 公用纹样。所有坐标均为 1600×900 设计像素。
const Style = preload("res://ui/ink_theme.gd")
const RIDGE = preload("res://assets/art/ui/misty_ridge_v01.png")
const PORTRAIT = preload("res://assets/art/characters/adept_portrait_v03.png")

static func cut(rect: Rect2, d: float) -> PackedVector2Array:
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([
		Vector2(a.x+d,a.y), Vector2(b.x-d,a.y), Vector2(b.x,a.y+d), Vector2(b.x,b.y-d),
		Vector2(b.x-d,b.y), Vector2(a.x+d,b.y), Vector2(a.x,b.y-d), Vector2(a.x,a.y+d)
	])

static func rim(c, points: PackedVector2Array, ink: Color, weight=1.0):
	var path = points.duplicate()
	path.append(points[0])
	c.draw_polyline(path,ink,weight,true)

static func wash(c, points: PackedVector2Array, top: Color, bottom: Color):
	var colors = PackedColorArray()
	for p in points:
		colors.append(top.lerp(bottom,inverse_lerp(points[0].y,points[4].y,p.y)))
	c.draw_polygon(points,colors)

static func gradient(c,rect: Rect2,a: Color,b: Color,horizontal=false):
	var p=rect.position
	var s=rect.size
	c.draw_polygon([p,p+Vector2(s.x,0),p+s,p+Vector2(0,s.y)],[a,b if horizontal else a,b,a if horizontal else b])

static func lozenge(c, at: Vector2, span: Vector2, ink: Color):
	var cross = Vector2(span.x,0)
	var rise = Vector2(0,span.y)
	c.draw_colored_polygon([at-rise,at+cross,at+rise,at-cross],ink)

static func ridge(c, rect: Rect2, alpha: float, flip=false):
	if flip: rect.size.x *= -1
	c.draw_texture_rect(RIDGE,rect,false,Color(.56,.89,.88,alpha))

static func finial(c, p: Vector2, col: Color, s=1.0):
	lozenge(c,p,Vector2(7,4)*s,col)
	lozenge(c,p,Vector2(3.4,7)*s,col)
	lozenge(c,p,Vector2(2,2)*s,Style.PINE)

static func divider(c):
	var w = c.size.x
	var color = Color("b0864a")
	c.draw_line(Vector2(0,5),Vector2(w,5),Color(color,.57),1.15,true)
	for end in [0,w]:
		c.draw_set_transform(Vector2(end,5),0,Vector2(1 if end==0 else -1,1))
		lozenge(c,Vector2.ZERO,Vector2(5,3),color)
		lozenge(c,Vector2(11,0),Vector2(2,2),color)
		c.draw_colored_polygon([Vector2(18,-1.2),Vector2(minf(97,w*.3),0),Vector2(18,1.2)],color)
	c.draw_set_transform(Vector2.ZERO)

static func gallery_frame(c):
	var w=c.size.x
	var h=c.size.y
	gradient(c,Rect2(0,h-108,w,108),Color("032b3000"),Color("02222afa"))
	c.draw_rect(Rect2(4,4,w-8,h-8),Color("ffda9499"),false,1.2)
	for x in [6,w-6]: finial(c,Vector2(x,h-6),Style.GOLD,.8)

static func gate_wash(c):
	gradient(c,Rect2(0,0,478,900),Color("031c26ec"),Color("042834bd"),true)
	gradient(c,Rect2(478,0,365,900),Color("042834bd"),Color("04283400"),true)
	gradient(c,Rect2(0,708,1600,192),Color("02192300"),Color("021923a4"))
	var ink=Color("ffda9390")
	c.draw_line(Vector2(55,0),Vector2(55,900),ink,1.1)
	for y in [96,804]:
		finial(c,Vector2(55,y),Style.GOLD,1.5)
		c.draw_circle(Vector2(55,y),14,ink,false,1.25,true)
	for n in 4:
		var arc=Rect2(-142,-184+n*7,850+n*9,545+n*9)
		c.draw_set_transform(arc.get_center(),-.34,Vector2(1,.7))
		c.draw_arc(Vector2.ZERO,arc.size.x/2,4.25,6.54,100,Color("ffdd9950"),1,true)
	c.draw_set_transform(Vector2.ZERO)

static func header(c):
	var w=c.size.x
	gradient(c,Rect2(0,0,w,93),Color("031d28fb"),Color("083641e9"))
	gradient(c,Rect2(0,93,w,35),Color("03232d7c"),Color("03232d00"))
	for a in [0,w-481]: ridge(c,Rect2(a,2,481,89),.18,a==0)
	gilded_line(c,91)
	c.draw_line(Vector2(0,87),Vector2(w,87),Color("9ce8d333"),1)

static func gilded_line(c,y):
	var w=c.size.x
	c.draw_line(Vector2(0,y),Vector2(w,y),Color("936932"),2.5)
	c.draw_line(Vector2(0,y-.6),Vector2(w,y-.6),Color("ffdda0dd"),1.1)
	for x in [0,w]:
		c.draw_set_transform(Vector2(x,y),0,Vector2(1 if x==0 else -1,1))
		c.draw_polyline([Vector2(0,-5),Vector2(212,-5),Vector2(219,0)],Color("f3cf8490"),1.35,true)
		finial(c,Vector2(222,0),Style.GOLD,.8)
	c.draw_set_transform(Vector2.ZERO)

static func riverbank(c):
	var w=c.size.x
	gradient(c,Rect2(0,-27,w,28),Color("021d2600"),Color("021d2677"))
	gradient(c,Rect2(0,0,w,c.size.y),Color("0d4045f0"),Color("031b28ff"))
	for x in [0,w*.5]: ridge(c,Rect2(x,1,w*.5,c.size.y),.18,x==0)
	gilded_line(c,2)
	c.draw_line(Vector2(0,c.size.y-5),Vector2(w,c.size.y-5),Color("deb27055"),1)

static func portrait(c):
	# UV crop of the approved source. The illustration is never baked into labels.
	var p = c.size*.5
	var r = p.x-6
	var vs=PackedVector2Array()
	var uv=PackedVector2Array()
	for i in 80:
		var dir=Vector2.from_angle(i*TAU/80)
		vs.append(p+dir*r)
		uv.append((Vector2(511,174)+dir*134)/PORTRAIT.get_size())
	c.draw_circle(p,r+5.5,Color("0b262d"),true,-1,true)
	c.draw_circle(p,r+3.5,Style.GOLD,false,1.35,true)
	c.draw_polygon(vs,[Color.WHITE],uv,PORTRAIT)
	c.draw_circle(p,r+.35,Color("c99751"),false,1.8,true)
	for i in 2:
		var a=i*PI
		c.draw_arc(p,r+6.5,a-.65,a+.65,24,Color("f5cf88"),1.3,true)
		finial(c,p+Vector2.from_angle(a)*(r+6.5),Style.GOLD,.7)
