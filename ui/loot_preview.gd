extends Control
## Both pools stay visible. Selecting, comparing or pinning a goal never
## changes the simulated location or consumes a limited challenge.
const Style=preload("res://ui/ink_theme.gd")
const Ink=preload("res://ui/inkwork.gd")
const Art=preload("res://ui/world_art.gd")
const ButtonFace=preload("res://ui/collection_button.gd")
const Desk=preload("res://ui/outfit_desk.gd")
const Inventory=preload("res://ui/reliquary.gd")
const GOLD=Style.GOLD
const WHITE=Style.WHITE
const JADE=Style.JADE
const PALE=Style.MIST
const PINE=Style.PINE
const INK=Style.INK
const TEA=Style.TEA
const BRONZE=Style.BRONZE
var v
var shade
var area=""
var region={}
var owned={}
var goal={}
var pressed_id=""
var detail
var pools={}
var buttons={}
var badges={}
var close_button
var wish_button
var focus_label
var feedback
var chest_link
var totals={}
var last_stash={}
var level=1

func open(game,id,requested):
	v=game
	area=id
	region=DataDB.get_entry("secret_realms",id)
	shade=get_parent()
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	v.glaze(0,0,1392,764,true,self).scenery=false
	v.paper(15,79,854,668,false,self).scenery=false
	v.glaze(882,79,495,668,false,self).scenery=false
	for item in v.g.gears: owned[item.template]=int(item.uid)
	goal=v.sim.Wish.info(v.sim)
	level=int(v.sim.r.maps.get(id,{}).get("level",1))
	var count=0
	for trial in [false,true]:
		var source=("trial_" if trial else "")+region.prefix
		pools[trial]=DataDB.get_entry("chests",source+"0").pool
		for key in pools[trial]:
			if key in owned: count+=1
	_header(count)
	for i in 2: _pool(i)
	var first=pools[false][0]
	if not goal.is_empty():
		for target in goal.needs:
			if target in buttons:
				first=target
				break
	choose(requested if requested in buttons else first)
	close_button.grab_focus()

func _button(parent,text,x,y,w,h,action,sz=20,kind=ButtonFace.Face.HEADER):
	var b=v.put(ButtonFace.new(),x,y,w,h,parent)
	b.setup(text,kind,action)
	b.add_theme_font_size_override("font_size",sz)
	return b

func _header(count):
	v.icon("宝匣",27,15,49,GOLD,self)
	v.txt(region.name+"  ·  藏品图鉴",89,15,450,32,WHITE,self)
	v.txt("已得  %d / %d"%[count,pools[true].size()+pools[false].size()],538,24,238,20,JADE,self)
	var index=preload("res://core/systems/tiannan.gd").REALMS.find(area)
	if index>=0 and v.page in ["行囊","组合","属性","宝匣","秘境"] and v.sim.r.trial=="":
		var known=v.sim.river.knows(index)
		var b=_button(self,"图上定位" if known else "地域未探",964,15,166,48,locate)
		b.disabled=not known
		b.tooltip_text="只查看位置，原处照常修行" if known else "探明相应地域后即可定位"
	close_button=_button(self,"返回",1146,15,139,48,shade.queue_free)
	var cross=_button(self,"×",1306,15,56,48,shade.queue_free,32)
	cross.tooltip_text="关闭藏品图鉴   Esc"
	cross.accessibility_name="关闭藏品图鉴"

func _pool(row):
	var trial=row==1
	var y=94+row*325
	var prefix=("trial_" if trial else "")+region.prefix
	var tone=BRONZE if trial else PINE
	var title="限次挑战" if trial else "普通挂机"
	var desc="每次胜利获两只秘藏，各自独立抽取" if trial else "第 %d 层   ·   获匣后额外一匣 %.2f%%"%[level,v.sim.extra_chance(level)*100.]
	v.txt(title,39,y,152,24,tone,self)
	v.txt(desc,189,y+5,476,19,TEA,self)
	v.txt("获匣后各档占比",676,y+5,176,19,TEA,self)
	var rates=v.sim.weights(level,trial)
	for i in 5:
		var chest=DataDB.get_entry("chests",prefix+str(i))
		var x=36+i*163
		v.chest_icon(chest,x,y+48,58,tone,self)
		v.txt(chest.name.trim_prefix("秘藏·"),x+56,y+44,105,18,Style.GRADES[i],self)
		v.txt("%.3f%%"%(rates[i]*100.),x+56,y+72,105,17,TEA,self)
	for i in pools[trial].size():
		var key=pools[trial][i]
		var d=DataDB.get_entry("gear",key)
		var x=35+(i%5)*163
		var b=_button(self,"",x,y+118+int(i/5)*88,158,82,choose.bind(key),19,ButtonFace.Face.BOOK)
		b.missing=key not in owned
		b.accessibility_name="查阅"+d.name
		b.tooltip_text=d.name+"   ·   "+title+"\n本排任一宝匣均有机会开出"
		var pic=v.treasure(d.type,5,12,57,PINE,b,key)
		if b.missing: pic.modulate.a=.73
		v.txt(d.name,66,8,90,19,INK,b)
		badges[key]=v.txt("",67,42,88,17,TEA,b)
		buttons[key]=b
	if not trial: v.ribbon(41,401,801,self)

func _badges():
	for id in buttons:
		var label=badges[id]
		var hint="未获得"
		if id in owned: hint="已穿戴" if v.equipped_slot(owned[id])!="" else "已收入"
		var marked=not goal.is_empty() and id in goal.needs
		if marked: hint="追踪中" if id not in owned else "已寻得"
		label.text=hint
		label.add_theme_color_override("font_color",BRONZE if marked else (PINE if id in owned else TEA))

func choose(key):
	if key==pressed_id: return
	if pressed_id in buttons: buttons[pressed_id].mark(false)
	pressed_id=key
	buttons[key].mark(true)
	_badges()
	_details()

func _details():
	if is_instance_valid(detail):
		remove_child(detail)
		detail.queue_free()
	detail=v.put(Control.new(),882,79,495,668,self)
	detail.mouse_filter=MOUSE_FILTER_IGNORE
	var key=pressed_id
	var d=DataDB.get_entry("gear",key)
	var have=key in owned
	var trial=key in pools[true]
	var trial_name="挑战秘藏" if trial else "普通匣"
	var piece=v.g.find_gear(owned[key]) if have else {"template":key,"quality":0,"refine":0,"nurture":0}
	var quality=ItemQuality.name_of(piece.quality) if have else "未获得"
	var count=pools[trial].size()
	Art.image(v,detail,load(region.background),6,7,483,149)
	v.ornament(6,7,483,149,Desk.veil,detail)
	v.ornament(16,13,136,136,Desk.jewel,detail)
	v.treasure(d.type,32,29,104,GOLD,detail,key)
	v.outline(v.txt(d.name,173,20,292,32,GOLD,detail),3)
	v.txt(Inventory.TITLES.get(d.type,"旧藏")+"   ·   "+quality,174,67,291,20,WHITE,detail)
	v.txt(region.name+"   ·   "+trial_name,174,105,297,19,PALE,detail)
	var heading="当前道具" if have else "基础效果"
	v.txt(heading,25,173,202,23,GOLD,detail)
	var rank=""
	if not have: rank="品质与成长另计"
	elif d.type in Inventory.LEARNED: rank="修炼 %d 级"%(piece.refine+1)
	else: rank="%d 星"%piece.refine
	if have and d.type=="artifact": rank+="    蕴养 %d 级"%v.g.nurture_level(piece)
	v.txt(rank,212,178,256,19,JADE,detail).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var values=[]
	var extra=[]
	var power=v.g.gear_stats(piece)
	for k in power:
		if power[k]<=0: continue
		var pct=k.ends_with("pct")
		values.append(Inventory.STATS[k]+" +%.1f"%(power[k]*(100 if pct else 1))+("%" if pct else ""))
	for k in d.get("mods",{}):
		extra.append(k+" +%.1f"%(d.mods[k]*v.g.modifier_scale(piece))+("" if k in ["速度","真实伤害"] else "%"))
	if not values.is_empty(): v.txt("    ".join(values),25,217,447,21,WHITE,detail)
	var flavor="   ".join(extra) if not extra.is_empty() else d.get("desc","")
	Art.wrap(v,detail,flavor,25,255,443,65,19,PALE)
	v.ribbon(26,328,442,detail)
	v.txt("获得途径",25,344,221,23,GOLD,detail)
	focus_label=v.txt("",197,349,270,19,JADE,detail)
	focus_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	var text="五档"+trial_name+"均有 %.0f%% 机会开出，每匣抽取一件。"%(100./count)
	if v.g.realm<region.min_realm: text+="修炼至"+Enums.realm_name(int(region.min_realm))+"境可进入。"
	elif trial: text+="限次挑战需要主动发起。"
	else: text+="秘境挂机时可无限获取。"
	Art.wrap(v,detail,text,26,389,444,81,20,WHITE)
	var links=[]
	for code in DataDB.get_all("combos"):
		var rule=DataDB.get_entry("combos",code)
		if key in rule.needs: links.append(code)
	if links.is_empty():
		Art.wrap(v,detail,"首领  ·  "+region.boss_guide,26,472,441,69,18,PALE)
	else:
		v.txt("相关组合",25,476,110,19,PALE,detail)
		for i in links.size():
			var nameplate=DataDB.get_entry("combos",links[i]).name
			_button(detail,nameplate+" ›",134+i*169,469,160,45,jump_pair.bind(links[i]),19)
	feedback=v.txt("",25,534,444,18,JADE,detail)
	feedback.clip_text=true
	v.ribbon(26,574,443,detail)
	if have and key!=v.sim.r.wish:
		wish_button=v.dusk("行囊详情",21,591,208,inspect.bind(owned[key]),detail)
	else:
		wish_button=v.dusk("取消追踪" if key==v.sim.r.wish else "追踪此物",21,591,208,pin,detail)
		wish_button.tooltip_text=v.wish_tip(key)
	wish_button.disabled=v.sim.r.trial!=""
	chest_link=v.gilt("",239,591,235,visit,detail)
	_sync()
	_hint()

func _hint():
	if goal.is_empty(): feedback.text="可追踪一件道具或一组组合，开匣时提示进度。"
	else: feedback.text="正在追踪    "+goal.title+"    ·    "+goal.label

func _sync():
	last_stash=v.g.chests.duplicate()
	var n=0
	for id in last_stash:
		if v.sim.Wish.contains(id,pressed_id): n+=int(last_stash[id])
	focus_label.text="持有相关宝匣 %d 只"%n
	chest_link.text="查看宝匣" if n>0 else "查看秘境"
	chest_link.disabled=v.sim.r.trial!=""
	chest_link.tooltip_text="查看持有的宝匣，不会自动开启" if n>0 else "前往秘境选择，不会自动进入"

func _process(_dt):
	if is_instance_valid(chest_link) and last_stash!=v.g.chests: _sync()

func locate():
	v.locate_source(area,pressed_id,shade)

func pin():
	if not v.set_wish(pressed_id):
		feedback.text="未能保存，仍保留原有目标"
		return
	goal=v.sim.Wish.info(v.sim)
	_badges()
	_details()

func jump_pair(id):
	if shade.is_queued_for_deletion(): return
	shade.queue_free()
	v.open_pair(id)

func visit():
	if shade.is_queued_for_deletion() or v.sim.r.trial!="": return
	shade.queue_free()
	for id in v.g.chests:
		if v.g.chests[id]>0 and v.sim.Wish.contains(id,pressed_id):
			v.box_selection[0]=id
			v.box_tab=0
			v.show_page("宝匣",true)
			return
	v.show_page("秘境",true)
	v.gallery.choose(area)

func inspect(uid):
	if shade.is_queued_for_deletion(): return
	shade.queue_free()
	v.browsed["行囊"]=uid
	v.filter_items("全部")
