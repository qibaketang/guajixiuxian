extends Control
## The same book can be read at home, on the map, or in a shop.
const Art=preload("res://ui/world_art.gd")
const Style=preload("res://ui/ink_theme.gd")
const NAMES={
	"w01":["渡边问路","温芦","松陵郡 · 白芦渡",0,0],
	"w02":["雪中认人","裴霜","听雪川 · 碎雪桥",3,2],
	"w03":["碑上留名","钟素","砚山道 · 石笈关",7,3],
	"whistle":["月牙鹰哨","纪禾","听雪川 · 寒灯街",4,2],
	"bamboo":["借一片竹林","陆檐","青篁剑门 · 师信",1,0],
	"spring":["两岸的泉水","许澄","听泉观 · 师信",2,1],
	"boat":["竹叶封泥","温芦","松陵郡 · 旧信",0,1]
}
const PICKS={
	"w01":["先挂渡灯","送药过桥"],"w02":["护送药车","寻找旧巢"],
	"w03":["先垫桥基","先拓碑文"],"whistle":["托人归还","循声寻巢"],
	"bamboo":["一起削桨","留块练剑场"],"spring":["共挖分渠","先蓄一井"]
}
const ANSWERS={
	"lamp":["渡灯亮了","陆檐递来一根长竹竿。最后一盏灯挂稳时，空船第一次靠了岸。温芦俯身看船底，旧木板上刻着四个字。\n\n「白芦渡收。原来它一直知道家在哪儿。」"],
	"herbs":["药已过桥","行脚商过桥前，把一张旧回执塞进你的信封。上头有半枚褪色的手印，落款是裴霜的师父。\n\n温芦在药箱上重新封好一枚松针印，托人给你留了热茶。"],
	"cart":["桥头多了药棚","你和裴霜推着最后一辆药车上坡。等雪停了，纪禾把空车拆了半边，在桥头搭起一座能避风的小棚。\n\n她在送往砚山的信里添了一句「还缺一块好桥板」。"],
	"den":["雪下有条旧水线","你循着爪印找到埋在冰下的涵洞。幼狼早就从另一头钻了出去。\n\n裴霜在桥墩上刻了一道水线，纪禾照着它画了张疏水图，托人送去砚山。"],
	"paving":["桥下的一角字","桥面压实的那天，钟素顺着缝隙摸到一个「归」字。她没有把石头再掀起来，只把这一个字拓在了扇面上。"],
	"rubbing":["留下了造船人的名字","墨干以后，碑上浮出十七个匠人的名字。最下方有个小小的手印。钟素把整幅拓本挂在了廊下，桥也在次日修好。"],
	"courier":["收到一封鹰羽邀帖","巡桥人隔日送回一片折成鹰羽的信笺。\n\n「哨声落在雪里，鹰却还认得路。承君送还。若路过北岭，来楼上看一轮圆月。」\n\n抱月楼　容晏"],
	"eagle":["鹰领你到山门前","雪松上垂着半截旧绳。你把哨子放回巢边，白鹰从崖后衔来一封邀帖。\n\n「登楼时不必叩门。鹰先看见你，自会把门叫开。」\n\n抱月楼　容晏"],
	"oars":["一把竹桨","小满削坏了三块竹片，到第四块才肯听你说握刀的角度。陆檐看了看新桨，说你的手腕稳多了。第一批竹桨已经送到白芦渡。"],
	"bamboo":["林边的剑场","你在林外划好白线。白天渡工来取竹，黄昏小满照旧来练剑。第二天树上挂了一排新削的竹剑，最短的那柄刻着你的名字。"],
	"channel":["细水两分","阿缨带你用青石描旧水线。一渠流向观里，一渠流向岸边药圃。许澄点了点旧航图，教你辨出潮水能到的最远一湾。"],
	"well":["留给旱月的井","你和阿缨在药圃旁砌了一口蓄水井。许澄把一卷旧航图放在井栏上，图上那处背风的船坞，井边正好也能望见。"]
}
var v
var logbook
var shade
var panel
var key="w01"
var preview=""
var replay=false
var yard_view=false

static func open(view,chapter=""):
	var bg=view.modal()
	var book=load("res://ui/river_mail.gd").new()
	view.put(book,0,0,1600,900,bg)
	book.setup(view,bg,chapter)

func setup(view,bg,chapter):
	v=view
	shade=bg
	logbook=view.sim.river
	if chapter=="": chapter=next_entry()
	select(chapter)

func next_entry():
	for k in ["w01","w02","whistle","w03","bamboo","spring"]:
		if logbook.allowed(k) and not logbook.state.has(k): return k
	return "w01"

func close():
	shade.queue_free()
	if is_instance_valid(v.atlas): v.atlas.reposition()

func select(chapter):
	key=chapter if chapter in ["boat","yard","chart"] or logbook.allowed(chapter) else "w01"
	yard_view=key=="yard" and logbook.state.has("yard")
	if key in ["yard","chart"]: key="boat"
	if key=="w02": logbook.greet_snow()
	if key=="boat" and not logbook.state.has("letter") and not yard_view and chapter!="chart": logbook.read_old()
	preview=""
	replay=false
	build()

func build():
	if is_instance_valid(panel):
		remove_child(panel)
		panel.queue_free()
	panel=v.paper(162,108,1276,682,true,self)
	panel.scenery=false
	var data=NAMES[key]
	v.txt("天南尺牍",49,32,238,36,Style.INK,panel)
	v.txt("案上读信    ·    原处照常修行",276,48,650,20,Style.PINE,panel)
	v.btn("合卷",1071,34,147,close,false,panel)
	v.ribbon(44,103,1188,panel)
	var row=0
	for k in ["w01","boat","w02","whistle","w03","bamboo","spring"]:
		if k!="boat" and not logbook.allowed(k): continue
		var title=NAMES[k][0]
		if k=="boat" and logbook.has_yard(): title="藏潮坞"
		var b=v.btn(title,48,134+row*67,197,select.bind(k),k==key,panel)
		b.add_theme_font_size_override("font_size",22)
		if logbook.state.has(k):
			b.tooltip_text="已回信，可回顾"
			v.txt("印",161,14,30,16,Style.GOLD if k==key else Style.SEAL,b)
		row+=1
	v.txt("合卷后可随时续读",50,615,210,18,Style.TEA,panel)
	if key=="boat":
		draw_clue()
		return
	Art.portrait(v,panel,data[3],271,135,370,493,data[1],"")
	v.txt(data[2],682,137,480,21,Style.BRONZE,panel)
	if preview!="":
		draw_answer(preview)
	elif logbook.state.has(key):
		draw_answer(logbook.state[key])
	else:
		draw_question()

func draw_question():
	var text=""
	var tip=""
	match key:
		"w01":
			text="温芦从竹筐里取出一封旧信。封泥上印着竹叶。\n\n「我爹说，信往高处送，船往低处接。这封信等了一百年，也没写上往哪儿送。」\n\n「天黑以前，桥那头还差一箱药，这头还差一盏灯。帮我搭把手吧。」"
			tip="挂灯会照亮渡口，送药会留下封签。"
		"w02":
			text="「"+logbook.SNOW_LINES[logbook.greet_snow()]+"」\n\n裴霜伸出一只手，把你从雪里拉出来。药车只差几步就能过桥。桥墩下，一行小小的狼爪印消失在冰面上。\n\n「咱们分头走。你选哪条路？」"
			tip="护车会搭起药棚，寻巢能辨出旧水线。"
		"w03":
			var request={"cart":"纪禾捎来一封修桥信。","den":"纪禾的疏水图压在砚边。"}.get(logbook.state.get("w02",""),"桥头送来一段残碑。")
			text=request+"\n\n钟素拍去碑上的石屑。断碑刚好能垫住摇晃的桥基，可背面最后一行，还有造船人的名字。\n\n「立刻垫进去，今晚桥就能通。等我拓完，恐怕得等到明早。」"
			tip="垫桥留下残字，拓碑留住完整的匠人名录。"
		"whistle":
			text="「这哨子在炭堆里埋了一冬。昨儿我试着吹了一声，雪山上竟有鹰答我。」\n\n纪禾解下一枚月牙形的鹰哨。你听见屋檐上有东西轻轻扑了扑翅。\n\n「巡桥人认得它。或许你也认得？」"
			tip="两条线索都能找到来处。回信不会代你到访。"
		"bamboo":
			text="「小满说，练剑林里的新竹最适合削桨。可要把林子都借给渡工，往后她该去哪儿练剑？」\n\n信纸里夹着一片薄竹。陆檐在背面添了一行小字。\n\n「你也在林里练过剑，替我们拿个主意。」"
			tip="回信会留在本卷，不影响门望与贡献。"
		"spring":
			text="「阿缨要把药泉引入观中。引水不难，难的是旱月里，岸边的药圃也离不得水。」\n\n许澄送来一幅旧航图。你在图上找到了当年的水线，也看到了阿缨用炭笔画的那口井。"
			tip="两种办法都能保留师父的旧航图。"
	v.txt(NAMES[key][0],680,175,535,33,Style.INK,panel)
	Art.wrap(v,panel,text,682,235,526,270,21)
	Art.wrap(v,panel,tip,682,506,529,60,19,Style.PINE)
	for i in 2:
		v.btn(PICKS[key][i],682+269*i,579,252,try_reply.bind(i),true,panel)

func try_reply(i):
	preview=logbook.CHOICES[key][i]
	replay=logbook.state.has(key)
	build()

func draw_answer(answer):
	var data=ANSWERS[answer]
	var saved=preview==""
	v.txt(data[0],680,175,540,31,Style.INK,panel)
	Art.wrap(v,panel,data[1],682,242,530,251)
	var tag="确认后记入本卷。现在仍可改选。"
	if replay: tag="试读另一条回信，不会改动本卷。"
	elif saved:
		tag="已存于 "+logbook.state.get("dates",{}).get(key,"本卷")+"    ·    可试读另一条回信"
		if key=="w02" and logbook.state.has("late"): tag="补信　下游消息也到了，原信仍照旧留着。"
		if key=="whistle": tag="邀帖已收好。探明听雪川后可在地图查看山门。"
	Art.wrap(v,panel,tag,682,487,532,77,19,Style.PINE)
	if saved:
		var i=1-logbook.CHOICES[key].find(answer)
		v.btn("另一路 · 试读",682,579,247,try_reply.bind(i),false,panel)
		if key=="spring":
			v.btn("看师父的图",948,579,255,select.bind("chart"),true,panel)
		elif key=="w01":
			v.btn("查看旧信",948,579,255,select.bind("boat"),true,panel)
		else: v.btn("回到修行",948,579,255,close,true,panel)
	elif replay:
		v.btn("返回本卷",682,579,247,select.bind(key),true,panel)
	else:
		v.btn("再想想",682,579,247,select.bind(key),false,panel)
		v.btn("确认回信",948,579,255,send.bind(answer),true,panel)

func send(answer):
	if replay or answer!=preview: return
	if not logbook.decide(key,answer): return
	AudioManager.play_sfx("chest")
	if is_instance_valid(v.atlas): v.atlas.reposition()
	select(key)

func go(id):
	close()
	if not is_instance_valid(v.atlas): v.show_page("世界")
	v.atlas.focus_spot(id)

func chart():
	if logbook.use_chart():
		AudioManager.play_sfx("chest")
		if is_instance_valid(v.atlas): v.atlas.reposition()
		build()

func draw_clue():
	var s=logbook.state
	var known=logbook.has_yard()
	var visited=s.has("yard")
	var title="竹叶封泥"
	var desc="「芦溪下游，枯水时能听见凿船声。」\n\n温芦把封泥压在你手心。芦溪镇有位老船匠，兴许认得这片竹叶。"
	if not s.has("letter"):
		title="旧航图"
		desc="许澄替你标出了一处背风的河湾。\n\n「船行至此，潮声会停一刻。那时，听水底。」"
	if known:
		title="藏潮坞    ·    "+("已到访" if visited else "未到访")
		var how="师父的旧航图" if s.has("chart") else "船匠认出的竹叶封泥"
		if s.has("chart") and s.has("seal"): how="封泥和旧航图"
		desc=how+"指向同一片背风的河湾。\n\n顺着浅滩走到尽头，能听见一声一声凿木的闷响。"
	if visited:
		desc="船模底下刻着两条水线。第一艘船走丢了，船匠便照原样又造了一艘。\n\n「再造一艘，就能沿着它走过的路，去接他们回来。」"
	Art.landscape(v,panel,1 if known else 0,273,134,512,289,"天南大陆   /   松陵郡")
	v.txt(title,272,442,540,30,Style.INK,panel)
	Art.wrap(v,panel,desc,276,497,510,161,20)
	if visited:
		Art.furnishing(v,panel,3,838,122,248)
		v.txt("百年前的船模",866,370,325,22,Style.BRONZE,panel)
	else:
		Art.wrap(v,panel,"图上寻路",829,156,353,57,31)
		Art.wrap(v,panel,"定位只移动视野。\n点「到访」才会留下足迹，原处修行照常继续。",832,245,356,148,21,Style.TEA)
	if logbook.allowed("spring") and not s.has("chart"):
		v.btn("展开师门航图",841,409,340,chart,false,panel)
	if known: v.btn("定位藏潮坞",841,480,340,go.bind("yard"),true,panel)
	elif s.has("letter"): v.btn("定位芦溪镇",841,480,340,go.bind("town"),true,panel)
	if not s.has("letter"):
		v.btn("读竹叶封泥",841,550,340,select.bind("boat"),false,panel)
	elif known and not s.has("seal"):
		v.btn("找船匠补证",841,550,340,go.bind("town"),false,panel)
	else:
		v.btn("看看白芦渡",841,550,340,go.bind("ford"),false,panel)
