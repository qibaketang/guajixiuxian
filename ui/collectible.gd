extends Control
## Five regional columns. Upper row from ordinary exploration, lower row from trials.
const ROOT = "res://assets/art/items/"
const TREASURES = preload("res://assets/art/items/treasures_v03.png")
const COLUMNS = ["realm_forest","realm_ravine","realm_mountain","realm_volcano","realm_abyss"]
const TYPES = ["feather","armor","manual","spell","mind","hat","boots","ring","neck","artifact","pill_heal_small","crystal"]
const GEAR = ["weapon","armor","manual","spell","mind","hat","boots","ring","neck","artifact"]
const CHESTS = ["chests_0","chests_1","chests","chests_3","chests_4"]
var sheet: Texture2D
var frame: Rect2

func _init(kind,trial=false,item_type="",grade=0):
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if kind in COLUMNS:
		var key = CHESTS[clampi(int(grade),0,4)]
		if item_type in GEAR:
			key = "relics" if item_type=="weapon" else "gear_"+item_type
		sheet = load(ROOT+key+"_v03.png")
		var column = COLUMNS.find(kind)
		frame = tile_rect(sheet.get_size(),Vector2i(5,2),column,int(trial),key)
	else:
		sheet = TREASURES
		var index = maxi(TYPES.find(kind),0)
		frame = tile_rect(sheet.get_size(),Vector2i(4,3),index%4,int(index/4),"")

static func tile_rect(dimensions,cells,column,row,_key):
	var tile = Vector2(dimensions)/Vector2(cells)
	var origin = Vector2(column,row)*tile
	return Rect2(origin,tile).grow(-3)

func _draw():
	var extent = frame.size*minf(size.x/frame.size.x,size.y/frame.size.y)
	draw_texture_rect_region(sheet,Rect2((size-extent)*.5,extent),frame)
