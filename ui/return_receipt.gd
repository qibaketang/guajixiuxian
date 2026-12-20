extends RefCounted
## The panel only reads the snapshot taken at the end of an idle period.
const Ink = preload("res://ui/inkwork.gd")
const Style = preload("res://ui/ink_theme.gd")
const Journey = preload("res://journey.gd")
const Meter = preload("res://ui/spirit_meter.gd")

static func banner(canvas,tex):
	var size = canvas.size
	var source = tex.get_size()
	var height = source.x*size.y/size.x
	var area = Rect2(Vector2.ZERO,size)
	canvas.draw_texture_rect_region(tex,area,Rect2(0,(source.y-height)*.46,source.x,height))
	Ink.gradient(canvas,Rect2(0,0,size.x*.55,size.y),Color("02232efb"),Color("05333738"),true)
	Ink.gradient(canvas,Rect2(size.x*.55,0,size.x*.45,size.y),Color("05333738"),Color("02232ef5"),true)
	canvas.draw_rect(area,Color("bc9657"),false,1.8)

static func duration(value):
	var s = int(value)
	if s>86400: return "%d 天 %d 小时"%[int(s/86400),int(s/3600)%24]
	if s>=3600: return "%d 时 %02d 分 %02d 秒"%[int(s/3600),int(s/60)%60,s%60]
	if s>=60: return "%d 分 %02d 秒"%[int(s/60),s%60]
	return "%d 秒"%s

static func present(v,shade,data,replay):
	var wrap = v.paper(232,109,1136,682,true,shade)
	var cave = data.track.is_empty()
	var src = DataDB.get_entry("caves" if cave else "secret_realms",data.place)
	var texture = load(src.background)
	v.ornament(21,21,1094,123,banner.bind(texture),wrap)
	v.icon("静修" if cave else "秘境",49,51,63,Style.GOLD,wrap)
	v.outline(v.txt("静修归来" if cave else "历练归来",132,31,450,37,Style.WHITE,wrap))
	v.outline(v.txt(data.location+("    ·    上次结算" if replay else "    ·    收益已入账"),134,90,540,20,Style.GOLD,wrap))
	var span = "离线  "+duration(data.elapsed)
	var time = v.outline(v.txt(span,598,45,485,26,Style.WHITE,wrap))
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var clock = "按 8 小时上限结算" if data.capped else ("突破 %d 层"%int(data.after.step-data.before.step) if cave and data.after.step>data.before.step else "洞府静修" if cave else "得胜 %d 场"%data.wins)
	var detail = v.outline(v.txt(clock,601,91,482,20,Style.GOLD,wrap))
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var values = ["+"+v.num(data.earned),"+%d"%data.coins,"× %d"%data.boxes]
	if v.g.at_limit(data.before.step): values[0] = "已圆满"
	var names = ["获得修为","秘境晶石","新获宝匣"]
	var icons = ["静修","晶石","宝匣"]
	if cave:
		names = ["获得修为","战力","气血上限"]
		values[1] = data.power
		values[2] = data.hp
		icons = ["静修","交锋","护"]
	for i in 3:
		var x = 42+355*i
		var card = v.put(Panel.new(),x,170,342,108,wrap)
		card.add_theme_stylebox_override("panel",Style.box(Color("d6ece2de"),Color("92b5a8"),7))
		v.icon(icons[i],17,26,53,Style.BRONZE,card)
		v.txt(names[i],87,8,245,20,Style.TEA,card)
		v.txt(values[i],86,44,247,30 if values[i].length()<11 else 24,[Style.BRONZE,Style.PINE,Style.INK][i],card)

	if cave:
		cave_detail(v,wrap,data)
	else:
		expedition_detail(v,wrap,data)
	var news = []
	var storm=data.after.get("storm",{})
	if not storm.is_empty():
		var message=storm.get("name",storm.target+"雷劫")+"   "+storm.label+" 把握"
		if storm.odds==1000: message+="   ·   已封存 "+v.num(storm.bank)+" 修为"
		news.append(message+"   ·   等待主动渡劫")
	var report=data.get("school",{})
	if report is Dictionary and report.get("line","")!="": news.append(report.line)
	if not data.discoveries.is_empty(): news.append("山海志    "+"、".join(data.discoveries))
	if not data.opened.is_empty(): news.append("新开放    "+"、".join(data.opened))
	if not cave:
		v.txt("境界  "+data.realm+"      战力  "+data.power+"      气血  "+data.hp,50,499 if not news.is_empty() else 530,1030,20,Style.TEA,wrap)
	if not news.is_empty():
		var text="    ·    ".join(news)
		var line=preload("res://ui/world_art.gd").wrap(v,wrap,text,50,(509 if text.length()>49 else 530) if cave else 537,1030,67 if cave else 37,18 if text.length()>49 else 20,Style.BRONZE)
		if not cave:
			line.autowrap_mode=TextServer.AUTOWRAP_OFF
			line.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		line.clip_text = true
		line.tooltip_text = line.text
		line.mouse_filter = Control.MOUSE_FILTER_PASS
	elif cave:
		v.txt("小境界可自动突破。九层圆满后，继续修炼可以提高渡劫成功率。" if data.after.step>data.before.step else "洞府打坐专注积累修为。前往普通秘境可同时收集晶石与宝匣。",50,530,1030,20,Style.TEA,wrap)
	v.ribbon(46,578,1044,wrap)
	var footer = "上次离线记录，收益已入账" if replay else "已在"+data.location+("继续静修" if cave else "接续自动战斗")
	v.txt(footer,49,612,527 if cave else 355,21 if cave else 19,Style.TEA,wrap)
	if not cave and v.sim.r.trial=="" and not v.sim.journal.latest(data.place).is_empty():
		v.btn("最新复盘",401 if data.boxes>0 else 610,604,193,func():
			shade.tree_exited.connect(v.open_journal.bind(2,data.place),CONNECT_DEFERRED)
			shade.queue_free(),false,wrap)
	if not cave and data.boxes>0 and v.sim.r.trial=="":
		v.btn("查看宝匣",610,604,211,func():
			shade.queue_free()
			v.show_page("宝匣"),false,wrap)
	v.gilt("继续挂机",844,604,244,shade.queue_free,wrap).grab_focus()

static func cave_detail(v,wrap,data):
	v.txt("离开时",53,310,445,22,Style.TEA,wrap)
	v.txt("结算时",644,310,420,22,Style.TEA,wrap)
	for i in 2:
		var stat = [data.before,data.after][i]
		var x = 53+i*591
		var full = v.g.at_limit(stat.step)
		v.txt(stat.realm+"层",x,354,440,32,Style.INK if i==0 else Style.PINE,wrap)
		var meter = v.put(Meter.new(),x,419,431,15,wrap)
		meter.value = 100 if full else 100.0*stat.balance/stat.required
		meter.pigment = Color("5c9790") if i==0 else Color("12aa88")
		var amount = "修为圆满" if full else "修为    "+v.num(stat.balance)+" / "+v.num(stat.required)
		if not stat.get("storm",{}).is_empty():
			amount="九层圆满    ·    渡劫把握 "+stat.storm.label
			meter.value=stat.storm.odds/10.
			meter.pigment=Color("ce913c")
		v.txt(amount,x,452,446,22,Style.INK,wrap)
	v.center("→",501,358,113,43,Style.BRONZE,wrap)
	if data.after.step>data.before.step:
		v.center("突破 %d 层"%int(data.after.step-data.before.step),485,420,153,20,Style.BRONZE,wrap)

static func expedition_detail(v,wrap,data):
	var m = data.track
	var path = "第 %d 层  →  第 %d 层"%[m.start,m.level]
	var best = "最高通关 %d 层"%m.best if m.best>0 else "首层历练中"
	if m.new>0: best += "    ·    新增 %d 层"%m.new
	v.txt(path,49,296,500,31,Style.PINE,wrap)
	var record = v.txt(best,560,305,526,22,Style.TEA,wrap)
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var status = "自动推层中    ·    第 %d 层，第 %d 回合"%[m.level,m.turn]
	if m.target>0:
		if m.level==m.target: status = "正在重试第 %d 层    ·    第 %d 回合"%[m.target,m.turn]
		else: status = "回刷第 %d 层    ·    "%m.level+Journey.retry_text(m.target,m.retry)
	v.txt("结算时    "+status,50,354,1044,23,Style.BRONZE if m.target>0 else Style.INK,wrap)
	v.ribbon(46,403,1044,wrap)
	if data.loot.is_empty():
		v.icon("宝匣",49,433,54,Style.TEA,wrap)
		v.txt("这次没有掉落宝匣，普通秘境会继续自动寻宝。",121,444,946,22,Style.TEA,wrap)
	for i in data.loot.size():
		var chest = DataDB.get_entry("chests",data.loot[i].id)
		var color = Style.GRADES[int(chest.get("grade",0))]
		var x = 41+i*211
		v.chest_icon(chest,x,428,70,color,wrap)
		v.txt(chest.name,x+72,424,139,20,color,wrap)
		v.txt("× %d"%data.loot[i].amount,x+72,461,139,23,Style.INK,wrap)
