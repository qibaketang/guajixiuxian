extends Button
## Map lettering is in screen pixels and stays readable at every camera scale.
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
const ART=preload("res://assets/art/atlas/sites_v07.png")
var kind=""
var caption=""
var idx=0
var ready_label=false
var active=false
var art_size=0.0
var art_blend=0.0
var label_drop=0.0
var taken=false

func setup(key,title,index,job):
	kind=key
	idx=index
	caption=title
	flat=true
	accessibility_name=title
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	focus_mode=Control.FOCUS_NONE
	for state in ["normal","hover","pressed","hover_pressed","focus","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	pressed.connect(job)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	mouse_force_pass_scroll_events=true

func fit(at:Vector2,z:float):
	var w=174.0 if kind=="region" else 134.0
	var h=60.0 if kind=="region" else 39.0
	if kind=="story": w=109; h=38
	if kind=="find": w=50; h=50
	if kind=="site":
		art_size=clampf(z*45.,78,193)
		# Leave space for the actual gate, which is larger than a map icon.
		var fall={0:12.,1:21.,4:48.,8:79.}.get(idx,0.)
		label_drop=fall*art_blend*clampf((z-1.22)/3.28,0.,1.)
		width_for_art(at,w,h+label_drop)
	else:
		size=Vector2(w,h)
		position=(at-size*.5).round()

func width_for_art(at,w,h):
	size=Vector2(maxf(w,art_size),h+art_size)
	position=(at-Vector2(size.x*.5,art_size*.66)).round()

func lettering(s,baseline,sz,col):
	var f=get_theme_default_font()
	draw_string(f,Vector2(0,baseline),s,HORIZONTAL_ALIGNMENT_CENTER,size.x,sz,col)

func _draw():
	var hot=is_hovered() or active
	var gold=Color("ffe6a5") if hot else Color("ddc38e")
	var top=0.0
	var w=size.x
	if kind=="find":
		var at=size*.5
		draw_circle(at,20.,Color("113e39ec"),true,-1,true)
		draw_arc(at,20.,0,TAU,40,gold,1.8,true)
		if taken: lettering("采",32,21,Style.MIST)
		else:
			Ink.lozenge(self,at,Vector2(9,15),gold)
			Ink.lozenge(self,at,Vector2(6,10),Color("139582"))
			Ink.lozenge(self,at-Vector2(1,3),Vector2(2.5,5),Style.WHITE)
		return
	if kind=="site":
		var tile=Vector2(ART.get_size())/Vector2(4,3)
		var src=Rect2(Vector2(idx%4,idx/4)*tile,tile).grow(-1.0)
		var side=art_size
		var dst=Rect2((w-side)*.5,-4 if hot else 0,side,side)
		# These four buildings are part of the painting at the nearest level.
		# Leave their clickable labels in place without covering their roofs.
		var opacity=1.-art_blend if idx in [0,1,4,8] else 1.
		if opacity>0.:
			draw_texture_rect_region(ART,dst,src,Color(.09,.12,.15,.33*opacity))
			dst.position.y-=4
			var ink=Color(1.16,1.12,1.06) if hot else Color.WHITE
			ink.a=opacity
			draw_texture_rect_region(ART,dst,src,ink)
		top=side-6+label_drop
		w=130
	var h=54 if kind=="region" else 39
	var r=Rect2((size.x-w)*.5,top+2,w,h)
	var d=13 if kind=="region" else 9
	draw_colored_polygon(Ink.cut(Rect2(r.position+Vector2(0,3),r.size),d),Color("0b1f2a66"))
	var shape=Ink.cut(r,d)
	var light=ready_label or hot
	Ink.wash(self,shape,Color("225e50") if light else Color("153d39"),Color("082e31"))
	Ink.rim(self,shape,gold,1.9)
	Ink.rim(self,Ink.cut(r.grow(-4),d-2),Color("d6bd7977"),1.)
	if kind=="story":
		var ix=Vector2(13,21)
		Ink.lozenge(self,ix,Vector2(6.,9.),gold)
		if taken: Ink.lozenge(self,ix,Vector2(4.,6.),Color("ae4226"))
		Ink.lozenge(self,Vector2(96,21),Vector2(3.,5.),gold)
		draw_string(get_theme_default_font(),Vector2(0,28),caption,HORIZONTAL_ALIGNMENT_CENTER,size.x,19,Style.GOLD)
		Ink.lozenge(self,Vector2(size.x*.5,43),Vector2(4.,6.),gold)
	elif kind=="region":
		Ink.finial(self,r.position+Vector2(14,h*.5),gold,.68)
		Ink.finial(self,r.end-Vector2(14,h*.5),gold,.68)
		if ready_label:
			lettering(caption,26,23,Style.GOLD)
			lettering("点击探索",46,16,Style.JADE)
		else:
			lettering(caption,39,29,Style.WHITE)
		Ink.lozenge(self,Vector2(size.x*.5,59),Vector2(6,8),gold)
	else:
		lettering(caption,top+29,21,Style.GOLD if hot else Style.WHITE)
