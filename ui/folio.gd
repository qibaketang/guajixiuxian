extends RefCounted
## Existing inventory, combat and location data stay authoritative. No separate progression.
const Ink = preload("res://ui/inkwork.gd")
const Style = preload("res://ui/ink_theme.gd")
const Locations = preload("res://ui/collectible.gd")
const GOLD = Style.GOLD
const WHITE = Style.WHITE
const INK = Style.INK
const PINE = Style.PINE
const TEA = Style.TEA
const BRONZE = Style.BRONZE
const SCHOOLS = [
	["青篁剑门","陆檐","剑修","折枝","每场战斗第一次命中时，剑劲更强。","陆檐递来两柄竹剑，示意你挑一柄。","realm_forest"],
	["听泉观","许澄","静修","听息","在洞府打坐时，修为积累更快。","许澄把窗推开一线，远处传来山泉声。","cave_03"],
	["霜桥卫","裴霜","守御","压阵","卫士为过桥的药商挡下第一轮狼袭。","桥尉裴霜轻敲盾面，守桥人随声换阵。","realm_ravine"],
	["抱月楼","容晏","追踪","逐月","门人以月影辨认山间的足迹。","容晏收起鹰哨，示意你看冰面上的倒影。","cave_03"],
	["负岳宗","石远","炼体","背山","背石登山，借山势炼体。","石远把一块粗砚递给你，砚底刻着上山的路。","realm_mountain"],
	["琢玉院","钟素","阵法","解理","从石脉的走向推演阵法。","钟素在碑拓上描出几道细线，阵眼就在其中。","cave_04"]
]

static func open(v):
	match v.page:
		"五境录": world(v)
		"宗门": schools(v)

static func plate(v,path,x,y,w,h):
	var art=v.put(TextureRect.new(),x,y,w,h)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.texture=load(path)
	art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	v.ornament(x,y,w,h,Ink.gallery_frame)

static func go_world(v,index):
	v.world_index=index
	v.show_page("五境录")

static func world(v):
	v.txt("山川舆图    ·    浏览各地时，原处照常修行",392,180,630,22,PINE)
	v.btn("山海志",1013,168,168,v.show_page.bind("山海志"),true)
	var order=Locations.COLUMNS
	var key=order[v.world_index]
	var d=DataDB.get_entry("secret_realms",key)
	for i in order.size():
		var loc=DataDB.get_entry("secret_realms",order[i])
		var b=v.btn(loc.name,210,258+i*77,266,go_world.bind(v,i),key==order[i])
		b.size.y=63
		v.icon("秘境",10,10,40,GOLD,b)
	v.btn("四方洞府",210,660,266,v.show_page.bind("洞天"))
	plate(v,d.background,504,258,887,272)
	v.txt(d.name,534,463,314,36,GOLD)
	var zone=v.txt(Enums.realm_name(int(d.min_realm))+"境开放    ·    "+d.element+"属",996,478,360,22,WHITE)
	zone.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.txt(d.desc,509,542,866,21,INK)
	v.world_action=[v.txt("",509,589,862,21,PINE)]
	v.btn("山海见闻",509,656,184,v.inspect_mark.bind(key))
	v.btn("掉落预览",711,656,188,v.preview.bind(key))
	v.btn("秘境列表",918,656,186,v.show_page.bind("秘境"))
	v.world_action.append(v.btn("",1124,656,258,travel.bind(v,key),true))

static func travel(v,key):
	if v.sim.current()==key: v.return_to_run()
	else: v.enter(key,false)

static func refresh_world(v):
	var key=Locations.COLUMNS[v.world_index]
	var loc=DataDB.get_entry("secret_realms",key)
	var m=v.sim.r.maps.get(key,{})
	var locked=v.g.realm<loc.min_realm
	var here=key==v.sim.current()
	v.world_action[0].text="最高通关 %d 层      ·      首领招式    %s"%[m.get("best",0),loc.boss_skill]
	var b=v.world_action[1]
	b.disabled=locked
	b.text=Enums.realm_name(int(loc.min_realm))+"境可入" if locked else ("返回当前战斗" if here else "挂机 · 第 %d 层"%m.get("level",1))

static func schools(v):
	v.hall=v.put(preload("res://ui/school_hall.gd").new(),0,0,1600,900)
	v.hall.open(v)

static func logbook(v):
	v.open_journal(1)
