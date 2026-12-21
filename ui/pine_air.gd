extends RefCounted
## Close pine and two hand-painted cloud banks travel at different depths.
const MIST = preload("res://assets/art/scenes/cave_01_mist_v04.png")
const PINE = preload("res://assets/art/scenes/cave_01_pine_v04.png")

static func draw(v):
	var t: float = v.time if SettingsManager.interface_motion else 0.
	var flash: float = v.gleam*.38
	var cloud := Color.WHITE.lerp(Color("96b7c6"),v.clouds*.76)
	cloud = cloud.lerp(Color("406488"),v.night).darkened(v.tempest*.29).lightened(flash)
	if v.show_mist:
		var wisp := Rect2(0,110,1672,278)
		var bank := Rect2(0,554,1672,315)
		var breeze := sin(t*.173+1.3)
		v.draw_texture_rect_region(MIST,Rect2(391+58*cos(t*.131),327+breeze*6,565,68),wisp,Color(cloud,.41))
		v.draw_texture_rect_region(MIST,Rect2(740+77*breeze,407+6*sin(t*.26),582,123),bank,Color(cloud,.51))
		v.draw_texture_rect_region(MIST,Rect2(327+93*cos(t*.202),436+9*sin(t*.17),515,98),wisp,Color(cloud,.54))
	var needles := Color.WHITE.lerp(Color("a9c6da"),.71*v.clouds)
	needles = needles.lerp(Color("5f85ac"),v.night).darkened(v.tempest*.37).lightened(flash)
	var yaw := .012*sin(t*.79)+.004*sin(t*1.62)
	v.draw_set_transform(Vector2(322,-71),.017+yaw)
	v.draw_texture_rect(PINE,Rect2(0,0,721,240),false,needles)
	v.draw_set_transform(Vector2.ZERO,0.)
