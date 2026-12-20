extends RefCounted
## The title screen's voluntary sampler runs strictly in memory. These seven
## starting points use the same UI, inventory and combat as an ordinary slot.
const Art=preload("res://ui/world_art.gd")
const Style=preload("res://ui/ink_theme.gd")
const World=preload("res://core/systems/tiannan.gd")
const Council=preload("res://ui/council_hall.gd")
const Forge=preload("res://ui/artifact_workshop.gd")
const TITLES=["御剑天南","双印问火","山门掌印","雪夜守桥","归墟试剑"]
const HINTS=[
	"从白芦渡出发。点开听雪川与砚山道，滚轮放大，右键拖动画面。",
	"已配双印和赤羽破。启用借火，回到交锋看火术接力。",
	"以青篁剑门长老身份赴会。可以接印、改议，回到地图看渡口变化。",
	"已通过试阵。进霜桥卫试炼塔，借一套装备，试着护送药车过桥。",
	"查看第 400 层的受挫记录，再点「搭配试阵」比较三套预设，选择一套迎战。"
]

static func open(v):
	if v.g.has_save or v.page!="启程" or v.get_child(-1)!=v.note: return
	var bg=v.modal()
	var p=v.paper(110,99,1380,702,true,bg)
	p.scenery=false
	v.txt("试游天南",51,32,244,35,Style.INK,p)
	v.txt("体验卷不存档",243,48,292,21,Style.BRONZE,p)
	v.txt("雷劫试演",556,43,138,26,Style.PINE,p)
	v.btn("五成把握",697,36,194,choose.bind(v,bg,6),false,p).tooltip_text="炼气九层圆满，失败退回炼气七层"
	v.btn("十成把握",907,36,194,choose.bind(v,bg,5),true,p).tooltip_text="筑基九层圆满，体验三道金丹劫雷"
	v.btn("返回山门",1153,36,168,bg.queue_free,false,p)
	v.ribbon(47,116,1282,p)
	for n in 5:
		var i=[4,0,1,2,3][n]
		var x=49+260*n
		var tex=load(DataDB.get_entry("secret_realms","realm_abyss").background) if i==4 else Art.piece(load(Council.PLATES[[1,2,0,1][i]]),[3,3,0,0][i])
		var image=Art.image(v,p,tex,x,150,242,211)
		if i==4:
			var d=DataDB.get_entry("secret_realms","realm_abyss")
			var tile=DataDB.get_entry("monsters",d.waves[-1]).tile
			Art.image(v,image,preload("res://ui/spirit_art.gd").foe(int(tile)),16,2,210,210,true)
		v.ornament(0,0,242,211,Art.trim,image)
		Art.wrap(v,p,HINTS[i],x+4,384,234,149,21,Style.INK)
		var action=v.btn(TITLES[i],x,546,242,choose.bind(v,bg,i),true,p)
		if i==4: action.grab_focus()
	v.center("单独体验，不会改动三卷进度。点「设置 → 结束试游」退出，重新进入时从头体验。",50,635,1280,20,Style.PINE,p)

static func choose(v,bg,i):
	if bg.is_queued_for_deletion() or v.g.has_save: return
	bg.tree_exited.connect(begin.bind(v,i),CONNECT_DEFERRED)
	bg.queue_free()

static func gear(g,key,slot,stars):
	var id=g.gear_seq
	g.gear_seq+=1
	g.gears.append({"uid":id,"template":key,"quality":3,"refine":stars,"copies":1,"nurture":0.,"spirit":0})
	if slot!="": g.equipped_gear[slot]=id
	return id

static func begin(v,i):
	if not is_instance_valid(v) or v.g.has_save or v.page!="启程" or i not in [0,1,2,3,4,5,6]: return
	v.start(0,true)
	var g=v.g
	var sim=v.sim
	if i in [5,6]:
		g.set_realm(2 if i==5 else 1,9)
		g.recalculate_stats()
		sim.refresh()
		sim.cultivate(g.get_cultivation_required()+(g.Storm.capacity(g) if i==5 else 0.))
		sim.r.seconds=1140
		v.life=0
		v.note.hide()
		v.show_page("静修")
		return
	g.set_realm(6,1)
	g.talent_id="talent_jingxin_common"
	g.crystal=3280
	g.auto_breakthrough=false
	g.chests={"forest1":12,"volcano3":3,"trial_abyss4":1}
	gear(g,"artifact_volcano","artifact_1",3)
	gear(g,"artifact_trial_mountain","artifact_2",0)
	gear(g,"spell_volcano","spell_1",0)
	for key in sim.Temper.EFFECTS:
		if key not in ["artifact_volcano","artifact_trial_mountain"]: gear(g,key,"",0)
	g.recalculate_stats()
	sim.rng.seed=61903
	sim.r.seed=str(sim.rng.state)
	sim.r.root="火"
	sim.refresh()
	var world=World.new()
	world.setup(g)
	if i!=0:
		world.explore(1)
		world.explore(2)
	var line=sim.lineage
	sim.choose_lineage(line.order("home",0))
	line.row(0).merit=144
	line.row(0).credit=144
	line.promotion(0)
	line.row(0).rank=4
	line.row(0).recommend=true
	sim.refresh()
	v.life=0
	v.note.hide()
	match i:
		0: v.show_page("世界")
		1:
			sim.forge.visit()
			var m=sim.track("realm_volcano")
			m.level=173
			m.best=172
			sim.select("realm_volcano")
			v.bag_filter="法宝"
			v.show_page("行囊",true)
			Forge.open(v)
		2:
			v.show_page("宗门")
			Council.open(v,0,3)
		3:
			line.row(2).exam=true
			v.sect_index=2
			v.show_page("宗门")
			Council.open(v,2,5)
		4: crossing(v)

# Build actual inventory entries, play one real encounter and let the normal
# retry rule take over. The player alone chooses whether to change equipment.
static func crossing(v):
	var g=v.g
	var sim=v.sim
	var rules=preload("res://core/systems/outfit.gd")
	var sets=[
		{"manual_1":"g_qingxin","mind":"mind_ravine","neck":"neck_abyss","boots":"boots_abyss"},
		{"armor":"armor_forest","mind":"mind_forest","weapon":"weapon_forest","spell_2":"spell_ravine","ring_1":"ring_forest","hat":"hat_forest"},
		{"weapon":"weapon_trial_forest","ring_1":"ring_trial_ravine","spell_2":"spell_trial_abyss",
			"armor":"armor_trial_volcano","mind":"mind_trial_mountain"}]
	var base=g.equipped_gear.duplicate()
	for i in sets.size():
		g.equipped_gear=base.duplicate()
		for k in sets[i]: gear(g,sets[i][k],k,1)
		rules.store(sim,rules.NAMES[i])
	rules.apply(sim,rules.read_preset(sim,"静修"))
	var id="realm_abyss"
	var m=sim.track(id)
	m.level=400
	m.best=m.level-1
	m.stable=m.best
	sim.select(id)
	sim.journal.begin(sim)
	for tick in 120:
		sim.advance(1)
		if m.turn==0: break
	v.show_page("交锋")
	v.open_journal(2,id)
