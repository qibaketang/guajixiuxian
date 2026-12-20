extends RefCounted
## These are registered 2×2 sheets. No labels or UI are painted onto the source.
const PEOPLE=[preload("res://assets/art/world/portrait0_v09.png"),preload("res://assets/art/world/portrait1_v09.png"),preload("res://assets/art/world/portrait2_v11.png")]
const SCENES=preload("res://assets/art/world/vistas_v09.png")
const DECOR=preload("res://assets/art/world/decor_v09.png")
const TEX=preload("res://assets/art/world/school_v10.png")
const SCHOOL_FACES=[1,2,3,5,6,7]
const MARKET_FACES=[0,4,7]
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")

static func piece(sheet,i):
	var tex=AtlasTexture.new()
	var dim=sheet.get_size()*.5
	tex.atlas=sheet
	tex.region=Rect2(dim*Vector2(i%2,(i%4)/2),dim).grow(-3)
	tex.filter_clip=true
	return tex

static func image(v,parent,tex,x,y,w,h,contain=false):
	var rect=v.put(TextureRect.new(),x,y,w,h,parent)
	rect.texture=tex
	rect.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED if contain else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
	rect.clip_contents=true
	return rect

static func trim(c):
	var r=Rect2(Vector2.ZERO,c.size)
	c.draw_rect(r.grow(2),Color("0d3335"),false,4.,true)
	c.draw_rect(r,Color("c8ac75"),false,1.4,true)
	c.draw_rect(r.grow(-5),Color("fff0b082"),false,1.,true)
	for a in [r.position+Vector2(6,6),r.end-Vector2(6,6),Vector2(r.end.x-6,6),Vector2(6,r.end.y-6)]:
		Ink.finial(c,a,Style.GOLD,.57)

static func shade(c):
	var r=Rect2(Vector2(0,c.size.y-99),Vector2(c.size.x,99))
	Ink.gradient(c,r,Color("002a3100"),Color("002129fc"))
	trim(c)

static func portrait(v,parent,id,x,y,w,h,title="",caption=""):
	var panel=image(v,parent,piece(PEOPLE[id/4],id),x,y,w,h)
	v.ornament(0,0,w,h,shade if title!="" else trim,panel)
	if title!="":
		v.outline(v.txt(title,22,h-65,w-33,29,Style.WHITE,panel),3)
		if caption!="":
			var label=v.outline(v.txt(caption,22,h-58,w-44,19,Style.GOLD,panel),3)
			label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	return panel

static func landscape(v,parent,id,x,y,w,h,caption=""):
	var panel=image(v,parent,piece(SCENES,id),x,y,w,h)
	v.ornament(0,0,w,h,shade if caption!="" else trim,panel)
	if caption!="": v.outline(v.txt(caption,23,h-61,w-46,24,Style.WHITE,panel),3)
	return panel

static func token(v,parent,id,x,y,side):
	var tex=piece(TEX,id)
	if id==3: tex.region=Rect2(657,610,601,657)
	elif id==1: tex.region=Rect2(651,16,611,582)
	return image(v,parent,tex,x,y,side,side,true)

static func object_tex(id):
	var tex=piece(DECOR,id)
	if id==1: tex.region=Rect2(642,0,632,574)
	elif id==3: tex.region=Rect2(643,582,636,695)
	return tex

static func furnishing(v,parent,id,x,y,side):
	return image(v,parent,object_tex(id),x,y,side,side,true)

static func wrap(v,parent,s,x,y,w,h,font_size=22,color=Style.INK):
	var label=v.txt("",x,y,w,font_size,color,parent)
	label.clip_text=true
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size=Vector2(w,h)
	label.add_theme_constant_override("line_spacing",4)
	label.text=s
	label.set_meta("wrapped",Vector2(w,h))
	return label
