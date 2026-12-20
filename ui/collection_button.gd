extends Button
## Shared focus ring and ink wash. Buttons keep their real text and keyboard focus.
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
enum Face { TAB, NAV, THING, BOOK, HEADER, SEAT, TARGET }
var back=Control.new()
var face=Face.TAB
var selected=false
var receiving=false
var missing=false
var accent=Style.PINE

func _init():
	for state in ["normal","hover","pressed","focus","disabled","hover_pressed"]:
		var box=StyleBoxEmpty.new()
		add_theme_stylebox_override(state,box)
	for sig in [mouse_entered,mouse_exited,focus_entered,focus_exited,button_down,button_up]:
		sig.connect(queue_redraw)
	mouse_default_cursor_shape=CURSOR_POINTING_HAND
	add_theme_font_size_override("font_size",21)

func _ready():
	back.mouse_filter=MOUSE_FILTER_IGNORE
	back.show_behind_parent=true
	add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.draw.connect(_paint)
	draw.connect(back.queue_redraw)

func setup(caption,kind,callback):
	face=kind
	text=caption
	pressed.connect(func():
		var prev=AudioManager.cue_serial
		callback.call()
		if prev==AudioManager.cue_serial: AudioManager.play_sfx("click"))
	mark(false)

func mark(on):
	selected=on
	var dark=face in [Face.HEADER,Face.TARGET,Face.SEAT]
	var tint=Style.WHITE if dark else Style.INK
	if on: tint=Style.GOLD if dark else Style.PINE
	add_theme_color_override("font_color",tint)
	add_theme_color_override("font_hover_color",(Style.GOLD if on else Style.JADE) if dark else Style.PINE)
	add_theme_color_override("font_pressed_color",Style.GOLD if dark else Style.PINE)
	add_theme_color_override("font_focus_color",Style.GOLD if dark else Style.PINE)
	add_theme_color_override("font_disabled_color",tint if on else Color("93aaa8" if dark else "607b74"))
	queue_redraw()

func _paint():
	var hot=not disabled and (is_hovered() or has_focus())
	var box=Rect2(Vector2.ONE,size-Vector2(2,2))
	var lit=selected or hot
	var shape=Ink.cut(box,7)
	match face:
		Face.TAB, Face.NAV:
			if lit:
				Ink.wash(back,shape,Color("9ec8a837"),Color("89b9a56f"))
			if selected:
				back.draw_line(Vector2(8,size.y-2),Vector2(size.x-8,size.y-2),Style.PINE,2,true)
				Ink.finial(back,Vector2(size.x*.5,size.y-2),Style.BRONZE,.74)
			if has_focus(): Ink.rim(back,shape,Color("38796f"),1)
		Face.HEADER, Face.TARGET:
			if selected:
				Ink.wash(back,shape,Color("31746f"),Color("155050"))
			else:
				back.draw_colored_polygon(shape,Color("204f52") if hot else Color("102e3880"))
			Ink.rim(back,shape,Style.GOLD if selected else Style.JADE if hot else Color("a9c4b780"),1.5 if lit else 1.0)
			if selected: Ink.lozenge(back,Vector2(1,size.y*.5),Vector2(4,5),Style.GOLD)
		Face.SEAT:
			Ink.wash(back,shape,Color("176063") if lit else Color("14464a"),Color("072932"))
			Ink.ridge(back,Rect2(6,21,size.x-13,size.y-27),.16,true)
			Ink.rim(back,shape,Style.GOLD if lit else Color("c7b785"),2 if lit else 1)
			Ink.rim(back,Ink.cut(box.grow(-4),5),Color("cddbbb4a"),1)
			if selected: Ink.finial(back,Vector2(size.x*.5,2),Style.GOLD)
			if receiving:
				Ink.rim(back,shape,Style.JADE,3)
				Ink.finial(back,Vector2(size.x*.5,2),Style.GOLD)
		Face.THING, Face.BOOK:
			var top=Color("fffdf3") if not missing else Color("e0eae3")
			var low=Color("eaf1e6").lerp(accent,.09) if not missing else Color("d4e3dd")
			if face==Face.BOOK: low=top.lerp(low,.65)
			if hot: low=low.lightened(.25)
			if selected:
				top=Color("fffbe9")
				low=Color("ffe8b7")
			Ink.wash(back,shape,top,low)
			var border=Color("af8843") if selected else (Style.PINE if hot else Color("9ab5a879"))
			Ink.rim(back,shape,border,2 if lit else 1)
			if selected:
				Ink.rim(back,Ink.cut(box.grow(-3),5),Color("b47c3580"),1)
				Ink.finial(back,Vector2(3,size.y*.5),Color("a77330"),.82)
				Ink.finial(back,Vector2(size.x-3,size.y*.5),Color("a77330"),.82)
			if receiving:
				Ink.rim(back,shape,Style.PINE,2.6)
				Ink.finial(back,Vector2(size.x*.5,2),Style.BRONZE)
			if has_focus(): Ink.rim(back,Ink.cut(box.grow(-2),5),Style.PINE,1.4)
	if button_pressed: back.draw_colored_polygon(shape,Color("0a34232a"))
