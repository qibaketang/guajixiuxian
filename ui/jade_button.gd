extends Button
## Keep native text, keyboard activation and hit testing on a stationary Button.
## All painting and movement happens beneath it.
const Ink = preload("res://ui/inkwork.gd")
const Style = preload("res://ui/ink_theme.gd")
static var halo: GradientTexture2D
var face := Control.new()
var primary := false
var amber := false
var glass := false
var tab := false
var selected := false
var cabinet := false
var unowned := false
var accent := Style.PINE
var warmth := 0.0
var hover_tween: Tween
var targeted := false

func _ready():
	face.mouse_filter = MOUSE_FILTER_IGNORE
	face.show_behind_parent = true
	face.draw.connect(_paint)
	add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	draw.connect(_sync)
	resized.connect(face.queue_redraw)

func _sync():
	var lit = not disabled and (is_hovered() or has_focus())
	mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
	if lit!=targeted:
		targeted = lit
		if hover_tween: hover_tween.kill()
		var target = 1.0 if lit else 0.0
		if SettingsManager.interface_motion and not disabled:
			hover_tween = create_tween()
			hover_tween.tween_method(_warm,warmth,target,.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			warmth = target
	face.queue_redraw()

func _warm(value):
	warmth = value
	face.queue_redraw()

func _paint():
	var down = get_draw_mode() in [DRAW_PRESSED,DRAW_HOVER_PRESSED]
	if cabinet:
		_draw_cabinet(down)
		return
	if tab:
		_draw_tab(down)
		return
	var outside = Rect2(1,3 if down else 1,size.x-2,size.y-4)
	var cut = minf(outside.size.y*.35,13 if size.x>=114 else 9)
	var shape = Ink.cut(outside,cut)
	var wash = 0.0 if disabled else warmth
	var top = Color("10766f") if primary else Color("fffef0")
	var low = Color("054449") if primary else Color("d5e7df")
	var edge = Color("e3bc74") if primary else Color("907044")
	var inlay = Style.GOLD if primary else Color("9d844d")
	if glass:
		top = Color("15474fe8")
		low = Color("082532f2")
		edge = Color("8bb1a4")
		inlay = Style.GOLD
	if amber:
		top = Color("ffebba")
		low = Color("ebb975")
		edge = Color("fce0a2")
		inlay = Color("a96c26")
	if disabled:
		top = Color("c6d5cf")
		low = Color("b5c7c0")
		edge = Color("819991")
	elif down:
		top = low.darkened(.14)
		low = low.lightened(.04)
	else:
		top = top.lerp(Color("26998a") if primary or glass else Color("fffefa"),wash)
		low = low.lerp(Color("126169") if primary or glass else Color("ffdb92"),wash)
		edge = edge.lerp(Color("ffe8ab") if primary or glass else Color("d88832"),wash)
		face.draw_colored_polygon(Ink.cut(Rect2(outside.position+Vector2(0,2.5),outside.size),cut),Color("00192170"))
	Ink.wash(face,shape,top,low)
	Ink.rim(face,shape,edge,1.6 if primary or amber or targeted else 1.15)
	if disabled: return
	var dark = primary or glass
	var tint = Color(inlay,(.59 if dark else .33)+.27*wash)
	Ink.rim(face,Ink.cut(outside.grow(-3.5),cut-2),tint,1)
	var mid = outside.get_center().y
	var span = get_theme_font("font").get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,get_theme_font_size("font_size")).x
	var inset = size.x-span
	if not text.is_empty() and inset>=54 and (dark or amber or wash>0):
		for i in 2:
			face.draw_set_transform(Vector2(size.x*i,mid),0,Vector2(1-2*i,1))
			var x = 12+wash*2.0
			var c = Color(inlay,.92 if dark or amber else wash)
			Ink.lozenge(face,Vector2(x,0),Vector2(5,3),c)
			face.draw_polyline([Vector2(x+1,-7),Vector2(x+8,0),Vector2(x+1,7)],tint,1,true)
		face.draw_set_transform(Vector2.ZERO)
	if has_focus():
		Ink.rim(face,Ink.cut(outside.grow(1.45),cut+1),Color("ffa842"),2.25)

func _draw_tab(down):
	var w = size.x
	var h = size.y
	var mid = w*.5
	var gold = Style.GOLD
	var shape = Ink.cut(Rect2(5,3,w-10,h-8),10)
	if h>100 and w<180:
		var center = Vector2(mid,h*.48)
		if halo==null:
			halo=GradientTexture2D.new()
			halo.width=128
			halo.height=128
			halo.fill=GradientTexture2D.FILL_RADIAL
			halo.fill_from=Vector2(.5,.5)
			halo.fill_to=Vector2(1,.5)
			halo.gradient=Gradient.new()
			halo.gradient.offsets=PackedFloat32Array([0,.47,1])
			halo.gradient.colors=PackedColorArray([Color("031f2bfa"),Color("031f2bbc"),Color("031f2b00")])
		var span = Vector2(150,155)
		face.draw_texture_rect(halo,Rect2(center-span*.5,span),false,Color(1,1,1,.94 if w<120 else .63))
		if warmth>0 or selected or down:
			var value = 1.0 if selected or down else warmth
			var radius = (33 if w<120 else 39) + value*2
			var pos = Vector2(mid,radius)
			face.draw_circle(pos,radius,Color("72c6aa",.28*value),true,-1,true)
			face.draw_circle(pos,radius,Color(gold,value),false,1.6,true)
			for sign_x in [-1,1]: Ink.finial(face,pos+Vector2(sign_x*radius,0),gold)
			if down: face.draw_circle(pos,radius,Color("062c33ab"))
		if has_focus(): Ink.rim(face,shape,gold,1.6)
		return
	if selected or warmth>0 or down:
		var alpha = 1.0 if selected else warmth*.58
		var wash = Color("21786e") if not down else Color("0b2834")
		Ink.wash(face,shape,Color(wash,alpha),Color(wash,alpha*.05))
		Ink.rim(face,shape,Color(gold,alpha*.38),1.1)
	if selected:
		face.draw_polyline([Vector2(15,3),Vector2(mid-15,3),Vector2(mid,9),Vector2(mid+15,3),Vector2(w-15,3)],gold,1.3,true)
		Ink.finial(face,Vector2(mid,4),gold,.94)
		Ink.lozenge(face,Vector2(mid,h-7),Vector2(w*.38,1.35),gold)
	if has_focus(): Ink.rim(face,shape,gold,2.25)

func _draw_cabinet(down):
	var lit=selected or down
	var shape=Ink.cut(Rect2(Vector2(3,3),size-Vector2(6,6)),8)
	var start=Color("fff2cb") if lit else Color("fffdf3").lerp(Color("d9f7ec"),warmth)
	var end=Color("e5dfbe") if lit else Color("dfece4").lerp(Color(accent,1),.065)
	if unowned:
		start=Color("d6e5dc").lerp(Color("f4f3d9"),warmth)
		end=Color("c1d6cf")
	Ink.wash(face,shape,start,end)
	Ink.rim(face,shape,Style.BRONZE if lit else Color(Style.PINE,.32+warmth*.5),2 if lit else 1.1)
	var p=Vector2(size.x*.5,39 if size.y>100 else 31)
	face.draw_circle(p,30 if size.y>100 else 24,Color(accent,.05))
	face.draw_arc(p,32 if size.y>100 else 25,PI*.13,PI*.88,30,Color(accent,.21),1.0,true)
	if lit or has_focus():
		var tone=Style.PINE if has_focus() else Color("bd812b")
		Ink.rim(face,Ink.cut(Rect2(Vector2.ONE,size-Vector2(2,2)),9),tone,1.7)
		for x in [5,size.x-5]: Ink.finial(face,Vector2(x,69),tone,.78)
		Ink.lozenge(face,Vector2(p.x,5),Vector2(13,3),tone)
