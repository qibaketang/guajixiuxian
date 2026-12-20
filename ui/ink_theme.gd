extends RefCounted
## Shared color roles and control states for the entire game.
const INK = Color("102f32")
const TEA = Color("465c5c")
const PINE = Color("06685f")
const SEAL = Color("ab3a2b")
const BRONZE = Color("885623")
const WHITE = Color("fff9e8")
const DARK = Color("062c33")
const GOLD = Color("ffdfa1")
const JADE = Color("96ecd8")
const MIST = Color("c7e3df")
const PEACH = Color("ffb99b")
const RULE = Color("64898580")
const GRADES = [Color("344e50"),Color("16644d"),Color("17597e"),Color("623987"),Color("ae351e")]

static func box(fill,edge,radius=3):
	var b = StyleBoxFlat.new()
	b.bg_color=fill
	b.border_color=edge
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	return b

static func button(b,primary):
	b.primary = primary
	var empty = StyleBoxEmpty.new()
	for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
		b.add_theme_stylebox_override(state,empty)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,WHITE if primary else INK)
	b.add_theme_color_override("font_disabled_color",Color("475f5c"))

static func theme(font):
	var t=Theme.new()
	t.default_font=font
	t.set_font_size("font_size","TooltipLabel",21)
	t.set_color("font_color","TooltipLabel",WHITE)
	var tip=box(DARK,GOLD)
	tip.set_content_margin_all(11)
	t.set_stylebox("panel","TooltipPanel",tip)
	for key in ["scroll","scroll_focus","grabber","grabber_highlight","grabber_pressed"]:
		var track=key.begins_with("scroll")
		var color=Color("bfd6ca") if track else (Color("4c877f") if key=="grabber" else PINE)
		var bar=box(color,color,5)
		bar.set_content_margin_all(6)
		t.set_stylebox(key,"VScrollBar",bar)
	return t

static func knob(hovered):
	var gradient=GradientTexture2D.new()
	gradient.width=28
	gradient.height=28
	gradient.fill=GradientTexture2D.FILL_RADIAL
	gradient.fill_from=Vector2(.5,.5)
	gradient.fill_to=Vector2(1,.5)
	gradient.gradient=Gradient.new()
	gradient.gradient.colors=PackedColorArray([WHITE,GOLD,PINE if not hovered else SEAL,PINE if not hovered else SEAL,BRONZE,Color.TRANSPARENT])
	gradient.gradient.offsets=PackedFloat32Array([0,.3,.38,.67,.72,.85])
	return gradient
