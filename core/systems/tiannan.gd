extends RefCounted
## World coordinates use the atlas's 1600 × 900 design space.
## Only the map controller calls these methods. No link to Journey.advance/resume_game.
const START = Vector2(447,730)
const BOUNDS = Rect2(34,106,1532,688)
const AREAS = [
	["松陵郡",1,Vector2(345,625),"白芦渡","沿溪西行，青篁剑门在飞瀑上方。"],
	["听雪川",2,Vector2(523,176),"碎雪桥","北望雪峰，循寒灯街可至断魂涧。"],
	["砚山道",3,Vector2(1323,405),"石笈关","红枫深处，石匠沿山开出砚台市。"]
]
# Four public destinations per region, in the same order as the painted atlas.
const SITES = [
	["青篁剑门",Vector2(207,513),"宗门","剑修在瀑顶练剑，第一剑要劈开一道水帘。"],
	["听泉观",Vector2(543,600),"宗门","入山先听泉。观中弟子凭水声的缓急调息。"],
	["松针集",Vector2(662,746),"坊市","渡口开集，药商和刻符人沿着松林摆摊。"],
	["幽林秘境",Vector2(115,704),"秘境","古木掩住山径，青鳞蛇妖在石门之后出没。"],
	["霜桥卫",Vector2(600,166),"宗门","守桥人轮班护送药车，风雪再大也不熄灯。"],
	["抱月楼",Vector2(322,150),"宗门","楼前一泓冰泉，晴夜能映出两轮明月。"],
	["寒灯街",Vector2(846,236),"坊市","暮色一起，卖炭人便把灯挂在桥头。"],
	["断魂涧",Vector2(158,174),"秘境","循雪上的爪印前行，过了索桥便是狼巢。"],
	["负岳宗",Vector2(1420,369),"宗门","山门嵌在石壁上，守山弟子以背石登阶入道。"],
	["琢玉院",Vector2(1146,213),"宗门","匠人凭玉声辨识灵材，凿痕中藏着阵纹。"],
	["砚台市",Vector2(1222,533),"坊市","山下的石铺陈列着新磨的砚台与旧碑拓片。"],
	["乱石山",Vector2(1469,576),"秘境","岩峰围成天然石阵，山魈披甲守在阵中。"]
]
const REALMS = ["realm_forest","realm_ravine","realm_mountain"]
# First hint is sensed on approach, second requires an explicit pulse.
const FINDS = [
	["芦间灵砂",Vector2(328,629),false,18],
	["渡口沉玉",Vector2(517,738),true,24],
	["雪松凝晶",Vector2(410,215),false,30],
	["寒潭玉髓",Vector2(719,138),true,42],
	["枫谷赤砂",Vector2(1302,346),false,55],
	["海隅灵矿",Vector2(1398,689),true,70]
]
var g
var state
var pos: Vector2

# Match the long hand-painted frontier from the western hills to the coast.
static func area_at(p:Vector2) -> int:
	var x=p.x
	var ridge=251.0+.112*x+maxf(0,x-600)*.46+maxf(0,x-1010)*.43+maxf(0,x-1160)*2.0
	ridge+=13*sin(x*.021)+8*sin(x*.043)
	if p.y>=ridge: return 0
	return 1 if x<1140.0-p.y*.51+22*sin(p.y*.037) else 2

# Godot's JSON reader loads numeric array members as floats. Array.has
# distinguishes floats from ints, so restore IDs before checking membership.
static func indices(raw,limit:int) -> Array:
	var result=[]
	if raw is Array:
		for value in raw:
			if typeof(value) not in [TYPE_INT,TYPE_FLOAT]: continue
			if value>=0 and value<limit and int(value)==value and int(value) not in result:
				result.append(int(value))
	return result

static func regions_for(game) -> Array:
	var old=game.journey.get("atlas",{})
	var open=[0]
	if old is Dictionary:
		for i in indices(old.get("regions"),AREAS.size()):
			if i>0 and game.realm>=AREAS[i][1]: open.append(i)
	return open

func setup(game):
	g=game
	var old=g.journey.get("atlas",{})
	if not old is Dictionary: old={}
	var taken=indices(old.get("taken"),FINDS.size())
	var seen=indices(old.get("seen"),FINDS.size())
	for id in taken:
		if id not in seen: seen.append(id)
	state={"regions":regions_for(g),"seen":seen,"taken":taken}
	pos=START
	if typeof(old.get("x")) in [TYPE_INT,TYPE_FLOAT] and typeof(old.get("y")) in [TYPE_INT,TYPE_FLOAT]:
		var saved=Vector2(old.x,old.y)
		if BOUNDS.has_point(saved) and known(area_at(saved)): pos=saved
	g.journey.atlas=state
	place(pos)

func ready_for(i:int) -> bool:
	return i>=0 and i<AREAS.size() and g.realm>=AREAS[i][1]

func known(i:int) -> bool:
	return i in state.regions and ready_for(i)

func explore(i:int) -> bool:
	if not ready_for(i) or known(i): return false
	state.regions.append(i)
	g.autosave()
	return true

func place(p:Vector2):
	pos=p
	state.x=p.x
	state.y=p.y

func move(p:Vector2) -> bool:
	var end=p.clamp(BOUNDS.position,BOUNDS.end-Vector2.ONE)
	if not known(area_at(end)) or end.is_equal_approx(pos): return false
	place(end)
	return true

func teleport(id:int) -> bool:
	if id<0 or id>=SITES.size() or not known(id/4): return false
	if id==5 and not g.journey.get("river",{}).has("whistle"): return false
	place(SITES[id][1])
	g.autosave()
	return true

func sense_range(active:bool) -> float:
	return (124.0 if active else 53.0)+minf(8,g.realm-1)*(8.0 if active else 3.0)

func sense(active:bool) -> Array:
	var found=[]
	for i in FINDS.size():
		if i in state.seen or not known(i/2): continue
		if (FINDS[i][2] and not active) or pos.distance_to(FINDS[i][1])>sense_range(active): continue
		state.seen.append(i)
		found.append(i)
	if not found.is_empty(): g.autosave()
	return found

func collect(id:int) -> int:
	if id<0 or id>=FINDS.size() or not known(id/2): return 0
	if id not in state.seen or id in state.taken or pos.distance_to(FINDS[id][1])>34: return 0
	state.taken.append(id)
	var amount=FINDS[id][3]
	g.add_crystal(amount)
	g.autosave()
	return amount
