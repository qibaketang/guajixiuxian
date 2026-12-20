extends Control
# All symbols share a 48-unit grid.
var symbol: String
var ink: Color
const SHEET = preload("res://assets/art/ui/emblems_v03.png")
const COURT = preload("res://assets/art/ui/courtyard_v04.png")
const BOOKS = preload("res://assets/art/items/treasures_v03.png")
const EXTRAS = ["角色","洞天","法宝","宗门"]
const PAINTED = ["静修","洞天","秘境","山海志","宝匣","行囊","坊市","设置","交锋","护","晶石","令"]

func _init(id,tint):
	symbol = {"世界":"山海志","收益":"山海志","开箱收获":"宝匣","搭配":"山海志","weapon":"交锋","洞府":"洞天"}.get(id,id)
	ink = tint
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_filter = MOUSE_FILTER_IGNORE

func stroke(coords,weight=2.2):
	var path = PackedVector2Array()
	for i in range(0,coords.size(),2):
		path.append(Vector2(coords[i],coords[i+1]))
	draw_polyline(path,ink,weight,true)

func ring(x,y,r):
	draw_arc(Vector2(x,y),r,0,TAU,48,ink,2,true)

func _draw():
	var cell = EXTRAS.find(symbol)
	if cell>=0:
		var half = COURT.get_size()*.5
		draw_texture_rect_region(COURT,Rect2(Vector2.ZERO,size),Rect2(Vector2(cell%2,int(cell/2))*half,half).grow(-4))
		return
	if symbol=="功法":
		var tile = BOOKS.get_size()/Vector2(4,3)
		draw_texture_rect_region(BOOKS,Rect2(Vector2.ZERO,size),Rect2(Vector2(0,tile.y),tile).grow(-4))
		return
	var index=PAINTED.find(symbol)
	if index>=0:
		var extent=SHEET.get_size()/Vector2(4,3)
		var from=Rect2(Vector2(index%4,int(index/4))*extent,extent).grow(-3)
		draw_texture_rect_region(SHEET,Rect2(Vector2.ZERO,size),from)
		return
	draw_set_transform(Vector2.ZERO,0,size/48.0)
	match symbol:
		"静修","洞府","mind":
			stroke([24,36,16,26,17,16,24,5,31,16,32,26,24,36])
			for i in 2:
				draw_set_transform(Vector2(size.x*i,0),0,Vector2((-1 if i else 1)*size.x/48,size.y/48))
				stroke([24,36,15,32,9,24,8,15,16,19])
				stroke([24,37,14,37,6,29,3,21,9,23])
				stroke([24,42,13,41,7,38])
		"洞天","山":
			stroke([2,35,14,13,20,24,29,7,45,35,2,35])
			stroke([14,35,20,24,26,35])
			stroke([25,16,29,20,33,16])
			stroke([11,41,37,41])
			ring(9,9,3)
		"秘境":
			stroke([4,14,9,16,18,12,24,6,30,12,39,16,44,14,40,20,8,20,4,14])
			stroke([11,20,11,41,17,41,17,21])
			stroke([31,21,31,41,37,41,37,20])
			stroke([6,26,42,26])
			stroke([6,41,42,41])
			stroke([20,37,28,37])
			stroke([24,2,24,7])
		"交锋","weapon":
			stroke([11,31,36,6,43,5,42,12,17,37])
			stroke([6,26,22,42],3)
			stroke([12,36,5,43],4)
			stroke([18,30,35,13],1.6)
			if symbol!="weapon":
				stroke([17,23,6,12,5,5,12,6,23,17])
				stroke([25,31,31,37,37,31,31,25])
				stroke([26,42,42,26],3)
				stroke([36,36,43,43],4)
		"宝匣","开箱收获":
			stroke([5,21,5,16,10,10,38,10,43,16,43,38,5,38,5,21,43,21])
			stroke([14,11,13,20,13,38])
			stroke([34,11,35,20,35,38])
			draw_rect(Rect2(20,19,8,10),ink)
		"行囊":
			stroke([18,14,12,6,23,8,33,5,30,14,39,24,41,35,34,41,12,41,7,34,10,23,18,14])
			stroke([14,14,34,14],3)
			stroke([24,21,30,28,24,35,18,28,24,21])
		"坊市":
			stroke([5,20,11,7,37,7,43,20,5,20,10,25,19,21,24,25,30,21,38,25,43,20])
			stroke([10,25,10,40,38,40,38,25])
			stroke([20,40,20,30,28,30,28,40])
			stroke([18,8,16,20])
			stroke([30,8,32,20])
		"设置":
			ring(24,24,7)
			ring(24,24,15)
			for i in 8:
				var a = Vector2.from_angle(i*PI/4)
				draw_line(Vector2(24,24)+a*15,Vector2(24,24)+a*21,ink,4,true)
		"晶石":
			stroke([24,3,39,16,34,35,24,45,13,35,9,16,24,3])
			stroke([24,3,18,19,24,44,30,19,24,3])
			stroke([9,16,18,19,30,19,39,16])
		"收益","manual","搭配","山海志":
			stroke([9,10,36,10,36,36,40,38,40,41,12,41,8,38,8,8,12,5,39,5,39,10])
			stroke([30,17,30,30])
			stroke([23,17,23,26])
			stroke([16,17,16,32])
		"令":
			stroke([24,4,40,13,40,33,24,44,8,33,8,13,24,4])
			stroke([15,22,24,14,33,22])
			stroke([17,25,31,25,24,34,21,31])
		"护","armor":
			stroke([24,4,41,11,39,28,33,36,24,43,15,36,9,28,7,11,24,4])
			stroke([24,11,24,35])
			stroke([15,20,33,20])
		"hat":
			stroke([5,32,10,10,20,23,24,6,28,23,38,10,43,32,5,32,9,40,39,40,43,32])
			ring(24,26,3)
		"boots":
			stroke([12,7,33,7,30,24,44,32,44,39,8,39,8,31,14,22,12,7])
			stroke([14,14,31,14])
			stroke([11,33,37,33])
		"artifact":
			ring(24,24,11)
			stroke([24,2,44,24,24,46,4,24,24,2])
			stroke([16,24,24,16,32,24,24,32,16,24])
		"lock":
			stroke([9,21,39,21,39,41,9,41,9,21])
			stroke([14,21,14,13,17,7,24,5,31,7,34,13,34,21])
			stroke([24,28,24,35],3)
		"ring","neck":
			ring(24,28,14)
			stroke([16,8,24,3,32,8,24,17,16,8])
		_:
			ring(24,24,16)
			stroke([24,3,29,19,45,24,29,29,24,45,19,29,3,24,19,19,24,3])
