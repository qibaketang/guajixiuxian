extends Control
## Local scenes are optional. Every town can return to the same permanent shop.
const Art=preload("res://ui/world_art.gd")
const Style=preload("res://ui/ink_theme.gd")
const OWNERS=["温芦","纪禾","钟素"]
const TRADES=["渡口掌灯人","山街炭商","石笈关拓师"]
const CLUES=["看守势解毒","看四成血线","辨两枚镇岳印"]
const SIGNS=["山风过窗，灯里有水声。","炉中薄雪化成半壶茶。","石上铭文可随旧事重读。","拾于芦花深处的旧船坞。"]
var v
var book
var region=-1
var panel
var mode=""
var shade
var cave=""
var selected=0
var action_button
var priced

static func open(view):
	var market=view.put(load("res://ui/river_market.gd").new(),0,0,1600,900)
	market.mouse_filter=MOUSE_FILTER_IGNORE
	market.v=view
	market.book=view.sim.river
	market.region=view.market_index
	market.header()
	if market.region>=0:
		market.build()
		return market
	return null

static func collection(view,id=-1):
	if view.sim.r.trial!="" or view.get_child(-1)!=view.note: return
	var bg=view.modal()
	var shelf=view.put(load("res://ui/river_market.gd").new(),0,0,1600,900,bg)
	shelf.shade=bg
	shelf.v=view
	shelf.book=view.sim.river
	shelf.cave=view.g.cave_id
	if id<0:
		for i in 4:
			if shelf.book.owned(i):
				id=i
				break
	shelf.choose(maxi(0,id))

func header():
	v.btn("常售",380,168,123,to_store,region<0,self)
	var x=515
	for i in 3:
		if not book.knows(i): continue
		var seen=book.state.has("market"+str(i))
		var label=book.MARKETS[i] if seen else "访"+book.MARKETS[i]
		var b=v.btn(label,x,168,148,v.enter_market.bind(i),region==i,self)
		b.tooltip_text="再访"+OWNERS[i] if seen else "拜访当地掌柜    ·    不切换挂机"
		x+=159
	v.btn("洞府陈设",1002,168,176,collection.bind(v,-1),false,self)
	if region<0:
		v.btn("百炉巷",1121,674,203,preload("res://ui/artifact_workshop.gd").open.bind(v,true),false,self)
		v.txt("各地常售    ·    灵纹永久生效，回气丹在挑战中自动服用",240,696,811,19,Style.TEA,self)

func to_store():
	v.market_index=-1
	v.show_page("坊市",true)

func choose_mode(key):
	mode=key if key!=mode else ""
	build()

func talk():
	var lines=[
		"「我试过芦竹、油纸，到底还是故乡的白芦透光。你若拿一盏回去，夜里也找得到渡口。」",
		"「碎雪桥通了，山那头还冷着。歇会儿，烤烤手再赶路。炉边给你留了半块甜饼。」",
		"「一方砚，能留住一块碑落下的字。你带走这方石，也就带走了石笈关的一小截山脉。」"
	]
	var s=book.state
	if region==0 and s.has("yard"): return "「那艘船模还在你手里吧？我爹说，给船点盏灯，它就知道哪一头是家。」"
	if region==0 and s.get("w01")=="lamp": return "「昨夜最后一班船也平安靠岸啦。你挂上去的那几盏灯，清早还亮着呢。」"
	if region==0 and s.get("w01")=="herbs": return "「药箱送到桥头了。商队说有位巡桥人特意留了一壶热茶，等你往北去。」"
	if region==1 and s.get("w02")=="cart": return "「你推来的车如今成了药棚。裴霜捎了句话，桥头那壶茶，凉了她再煮。」"
	if region==1 and s.get("w02")=="den": return "「水线看清了，旧巢底下连着条暗渠。那张草图我已托人带去砚山。」"
	if region==1 and s.get("w01")=="herbs": return "「认得这枚松针印么？药箱一路到了这里，连封泥也没破。裴霜说，要等你亲手来拆。」"
	if region==2 and s.has("w03"): return "「往后有人来问这碑，我就把这一行字指给他看。石头能留的东西很多。」"
	return lines[region]

func renew():
	if is_instance_valid(panel):
		remove_child(panel)
		panel.queue_free()
	panel=v.put(Control.new(),0,0,1600,900,self)
	panel.mouse_filter=MOUSE_FILTER_IGNORE
	action_button=null
	priced=null

func build():
	renew()
	var data=book.FURNITURE[region]
	var portrait=Art.portrait(v,panel,Art.MARKET_FACES[region],216,260,367,468,OWNERS[region],TRADES[region])
	portrait.tooltip_text=book.MARKETS[region]
	v.txt(["白芦渡旁","碎雪桥下","石笈关外"][region]+"    /    "+book.MARKETS[region],621,262,438,21,Style.BRONZE,panel)
	v.txt(OWNERS[region],619,303,260,35,Style.INK,panel)
	v.btn("来信",897,273,134,v.read_mail.bind(["w01","w02","w03"][region]),false,panel)
	Art.wrap(v,panel,talk(),624,380,396,216,23,Style.INK)
	v.ribbon(617,582,414,panel)
	var line=v.sim.lineage
	var items=0
	for i in [region*2,region*2+1]:
		if not book.school_known(i): continue
		var court=line.row(i).court
		var label=""
		var page=2
		if court.policy>=0:
			label=line.Council.plan(i,court.policy)[0]
		elif "vip" in court.history and line.state.home!=i:
			label=line.Council.INVITES[i]
			page=0
		if label!="":
			var b=v.btn(label,621+items*204,594,193,preload("res://ui/council_hall.gd").open.bind(v,i,page),false,panel)
			b.add_theme_font_size_override("font_size",19)
			b.tooltip_text=line.NAMES[i]+"  ·  地方回音"
			items+=1
	if not items: v.txt("掌柜指点    ·    免费",621,606,390,20,Style.TEA,panel)
	v.btn("收起指点" if mode=="tip" else CLUES[region],622,661,387,choose_mode.bind("tip"),mode=="tip",panel)
	if mode=="tip":
		hint()
		return
	var paper=v.put(Panel.new(),1058,256,333,477,panel)
	paper.add_theme_stylebox_override("panel",Style.box(Color("fff5ddbd"),Color("c3ae78"),5))
	v.center("地方陈设   ·   "+book.SPACES[region],7,13,319,19,Style.BRONZE,paper)
	Art.furnishing(v,paper,region,66,48,202)
	v.center(data[0],12,252,309,30,Style.INK,paper)
	Art.wrap(v,paper,data[2],28,306,284,85,18,Style.TEA)
	if book.owned(region):
		v.center("已收藏    ·    全部洞府共用",5,383,323,18,Style.PINE,paper)
		v.btn("布置洞府",25,414,282,collection.bind(v,region),true,paper)
	elif mode=="pay":
		priced=v.center("",7,380,318,18,Style.TEA,paper)
		v.btn("暂缓",16,413,114,choose_mode.bind(""),false,paper)
		action_button=v.btn("确认购入",140,413,176,purchase,true,paper)
		refresh()
	else:
		v.center("永久收藏    ·    无属性加成",5,379,323,18,Style.TEA,paper)
		v.btn("购入   %d 晶石"%data[1],25,414,282,choose_mode.bind("pay"),true,paper)

func refresh():
	if not is_instance_valid(priced): return
	var price=book.FURNITURE[region][1]
	action_button.disabled=v.g.crystal<price
	priced.text="将扣 %d 晶石  ·  余 %s"%[price,v.num(v.g.crystal-price)] if not action_button.disabled else "还差 %d 晶石"%int(price-v.g.crystal)

func purchase():
	if mode!="pay": return
	if book.buy(region):
		AudioManager.play_sfx("coin")
		v.tell(book.FURNITURE[region][0]+"已收入洞府陈设")
		mode=""
		v.hud_refresh()
		build()
	else:
		refresh()

func hint():
	var title=["灯下看蛇毒","过桥莫贪攻","一名两印"][region]
	var note=[
		"幽林首领从第 2 回合起，每隔 4 回合蓄一次毒。每逢第 3 回合的倍数，你会在守势中解毒。",
		"断魂涧狼王出手时，若你气血低于四成，这一击会多六成伤害。挑战时记得备回气丹。",
		"乱石山普通宝匣可出磐岩印。挑战专匣可出镇岳印，二者都是土系法宝。"
	][region]
	var info="打过首领，便能在这里查到当时的回合。"
	if region==2: info="同名的镇岳印道印由乱石山通关进度领悟。佩戴可减伤，不占法宝位。"
	else:
		var m=book.state.get("cleanse" if region==0 else "peril",{})
		if not m.is_empty():
			var label="挑战" if m.trial==1 else "第 %d 层"%m.level
			info="首次"+("解毒" if region==0 else "跌破四成")+"   ·   "+label+"\n第 %d 回合，气血从 %s 降至 %s，上限 %s。"%[m.turn,v.num(m.before),v.num(m.after),v.num(m.max)]
	v.txt(title,1076,282,300,29,Style.PINE,panel)
	Art.wrap(v,panel,note,1076,354,293,161,20)
	v.ribbon(1074,523,295,panel)
	Art.wrap(v,panel,info,1076,549,299,168,20,Style.BRONZE)

func choose(id):
	selected=id
	renew()
	var p=v.paper(191,110,1218,676,true,panel)
	p.scenery=false
	v.txt("洞府陈设",49,31,271,34,Style.INK,p)
	v.txt("一处购得，各洞府单独布置",255,47,507,21,Style.PINE,p)
	v.btn("收起画卷",1000,32,163,shade.queue_free,false,p)
	v.ribbon(44,101,1129,p)
	var x=49
	for home in DataDB.get_all("caves"):
		if home not in v.g.owned_caves: continue
		var title=DataDB.get_entry("caves",home).name
		if home==v.g.cave_id: title+=" · 所居"
		v.btn(title,x,123,261,pick_home.bind(home),home==cave,p)
		x+=281
	for i in 4:
		if i==3 and not book.owned(i): continue
		var item=book.FURNITURE[i][0] if i<3 else "百年船模"
		var b=v.btn(item,49,218+i*85,242,choose.bind(i),selected==i,p)
		if book.placed(i,cave): v.txt("展",198,14,31,18,Style.GOLD if i==selected else Style.SEAL,b)
	Art.furnishing(v,p,id,319,210,348)
	v.center(book.SPACES[id]+"   ·   "+SIGNS[id],303,584,391,19,Style.TEA,p)
	var have=book.owned(id)
	var active=book.placed(id,cave)
	var name_text=book.FURNITURE[id][0] if id<3 else "百年前的船模"
	v.txt(name_text,720,222,431,33,Style.INK,p)
	v.txt("已陈设" if active else ("已收藏" if have else "未收藏"),720,286,389,21,Style.BRONZE,p)
	var detail=origin(id)
	if not have:
		detail="到"+book.MARKETS[id]+"拜访"+OWNERS[id]+"，可用 %d 晶石购入。\n\n"%book.FURNITURE[id][1]+book.FURNITURE[id][2]
	Art.wrap(v,p,detail,721,338,427,154,21)
	if have:
		var old=book.layout(cave).get(book.SPACES[id],-1)
		var tip="只改变洞府景致，随时可以收起。"
		if not active and old>=0: tip="替换案上旧物，原物仍在卷中。"
		v.txt(tip,720,515,451,19,Style.TEA,p)
		v.btn("收回卷中" if active else "摆在"+DataDB.get_entry("caves",cave).name,720,570,424,arrange.bind(id,not active),true,p)
	elif book.knows(id):
		v.btn("拜访"+book.MARKETS[id],720,570,424,shop.bind(id),true,p)
	else:
		v.txt("在世界舆图探明当地后可拜访。",720,574,450,21,Style.TEA,p)

func origin(id):
	match id:
		0: return "温芦记的第一场涨潮\n\n「亥时三刻，最高的那块桥石也浸了水。灯跟着浪浮起来。爹说，那晚每一盏都回来了。」"
		1: return "纪禾夹在炭袋里的口信\n\n「夜里雪急。路过碎雪桥时，瞧一瞧，车夫手里的那盏炭火还红不红。」"
		2:
			return {"paving":"砚底只有一个归字。墨池满了，字里便多了一叶归舟。","rubbing":"十七位匠人的名字绕砚一周。最后一笔，是一双小手留下的掌纹。"}.get(book.state.get("w03",""),"刻痕尚浅，等石笈关的人来信，或许能认出砚底的字。")
	return "藏潮坞的木匠在船底刻下两道水线。\n\n「头一艘船总有一天会回家。到那时，给第二艘也找个好去处。」"

func pick_home(home):
	cave=home
	choose(selected)

func arrange(id,show):
	if book.exhibit(id,show,cave):
		v.meditation.arrange(book)
		AudioManager.play_sfx("tap")
		choose(id)

func shop(id):
	shade.queue_free()
	v.enter_market(id)
