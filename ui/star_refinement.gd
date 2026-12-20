extends Control
## Explicit quantity choice with a live quote. The default is always one star.
const Stars=preload("res://core/systems/star_refinement.gd")
const Ink=preload("res://ui/inkwork.gd")
const Style=preload("res://ui/ink_theme.gd")
const Art=preload("res://ui/world_art.gd")
const Option=preload("res://ui/collection_button.gd")
const Desk=preload("res://ui/outfit_desk.gd")
const Shelf=preload("res://ui/reliquary.gd")
var v
var shade
var item
var data
var target
var top
var quote={}
var steps={}
var before
var effect
var body
var band
var confirm
var cancel
var art

func open(game,gear):
	v=game
	item=gear
	data=DataDB.get_entry("gear",item.template)
	shade=get_parent()
	top=Stars.highest(item)
	mouse_filter=MOUSE_FILTER_IGNORE
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	v.glaze(0,0,1016,572,true,self).scenery=false
	v.paper(387,17,612,538,false,self).scenery=false
	var path=DataDB.get_entry("secret_realms",data.get("source","")).get("background",Desk.GATE)
	Art.image(v,self,load(path),18,18,356,536)
	v.ornament(18,18,356,536,_veil,self)
	v.ornament(64,86,264,264,Desk.jewel,self)
	art=v.treasure(data.type,91,113,210,Style.GOLD,self,item.template)
	v.outline(v.center(data.name,33,31,324,32,Style.GOLD,self),3)
	v.center(ItemQuality.name_of(item.quality),24,356,344,23,Style.WHITE,self)
	band=v.ornament(47,417,298,54,_stars,self)
	before=v.center("",32,487,328,20,Style.JADE,self)
	v.txt("道具升星",413,37,198,31,Style.INK,self)
	for i in range(int(item.refine)+1,top+1):
		var b=v.put(Option.new(),966-72*(top-i+1),35,68,49,self)
		b.setup("%d 星"%i,Option.Face.TAB,select.bind(i))
		b.add_theme_font_size_override("font_size",20)
		b.tooltip_text="消耗 %d 件同名副本"%Stars.cost(item.refine,i)
		steps[i]=b
	v.ribbon(414,97,554,self)
	cancel=v.btn("取消",416,478,192,shade.queue_free,false,self)
	cancel.grab_focus()
	confirm=v.btn("",624,478,344,commit,true,self)
	select(int(item.refine)+1)

static func _veil(c):
	Ink.gradient(c,Rect2(0,0,356,264),Color("031d29f9"),Color("06282e45"))
	Ink.gradient(c,Rect2(0,264,356,272),Color("06282e45"),Color("031f29ff"))
	Art.trim(c)

func _stars(c):
	for i in 5:
		var p=Vector2(29+i*60,27)
		var tone=Style.GOLD if i<item.refine else (Style.JADE if i<target else Color("acc8c6a3"))
		if i<4: c.draw_line(p+Vector2(16,0),p+Vector2(44,0),Color("e9cd9a68"),1.2,true)
		var points=PackedVector2Array()
		for k in 10:
			points.append(p+Vector2.from_angle(-PI*.5+k*PI/5)*(19. if k%2==0 else 8.7))
		c.draw_colored_polygon(points,tone if i<target else Color("112e36a7"))
		Ink.rim(c,points,tone,1.4)
		if i<target: Ink.lozenge(c,p,Vector2(4,6),Color("fffde6"))

func select(rank):
	target=rank
	quote=Stars.quote(v.g,item,target)
	confirm.disabled=quote.is_empty()
	if quote.is_empty(): return
	for k in steps: steps[k].mark(k==target)
	confirm.text="消耗 %d 件并升星"%quote.cost
	if target>quote.rank+1: confirm.text="消耗 %d 件升至 %d 星"%[quote.cost,target]
	before.text="%d 星   →   %d 星"%[quote.rank,target]
	band.queue_redraw()
	if is_instance_valid(body):
		remove_child(body)
		body.queue_free()
	body=v.put(Control.new(),407,108,570,355,self)
	body.mouse_filter=MOUSE_FILTER_IGNORE
	var after=item.duplicate()
	after.refine=target
	var rows=[]
	var a=v.g.gear_stats(item)
	var b=v.g.gear_stats(after)
	for k in a:
		if b[k]<=a[k]: continue
		var pct=k.ends_with("pct")
		var scale=100. if pct else 1.
		rows.append([Shelf.STATS[k],a[k]*scale,b[k]*scale,"%" if pct else ""])
	for k in data.get("mods",{}):
		var amount=data.mods[k]
		rows.append([k,amount*v.g.modifier_scale(item),amount*v.g.modifier_scale(after),"" if k in ["速度","真实伤害"] else "%"])
	v.txt("同名副本",10,2,160,21,Style.TEA,body)
	v.txt("现有 %d   −   消耗 %d   =   剩余 %d"%[item.copies,quote.cost,item.copies-quote.cost],148,1,412,21,Style.BRONZE,body).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	for i in rows.size():
		var row=rows[i]
		var y=56+i*43
		if i%2==0: v.block(4,y,560,42,Color("669e8c20"),body)
		v.txt(row[0],13,y+3,182,21,Style.INK,body)
		v.txt("%.1f"%row[1]+row[3],173,y+3,134,21,Style.TEA,body).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		v.center("›",313,y-3,75,28,Style.BRONZE,body)
		v.txt("%.1f"%row[2]+row[3],388,y+2,157,22,Style.PINE,body).horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	v.ribbon(10,236,550,body)
	var note="未穿戴    ·    升星后保留品质和本体"
	if v.equipped_slot(item.uid)!="":
		var stats=v.g.stats_with(v.g.equipped_gear,null,after)
		note="已穿戴    战力 %+.1f    气血 %+.1f"%[v.g.power_of(stats)-v.g.get_power(),stats.hp_max-v.g.hp_max]
	v.txt(note,10,249,553,22,Style.PINE,body)
	var extra="升星不改变现有组合与预设。"
	if top>item.refine+1: extra="上方可选目标星级，消耗按逐星费用相加。"
	if data.type=="artifact":
		var marks=[]
		if item.refine<2 and target>=2: marks.append("命中附破绽")
		if item.refine<3 and target>=3: marks.append("每四回合发动")
		if item.refine<5 and target>=5: marks.append("伤害倍率翻倍")
		extra="保留蕴养进度"+("    ·    "+"、".join(marks) if marks else "与已有器性")
	effect=Art.wrap(v,body,extra,10,294,550,60,18,Style.TEA)

func _process(_dt):
	if is_instance_valid(effect) and not quote.is_empty() and quote.level!=v.g.nurture_level(item):
		select(target)

func commit():
	if not is_inside_tree() or shade.is_queued_for_deletion() or v.sim.r.trial!="": return
	var power=v.g.get_power()
	if Stars.quote(v.g,item,target)!=quote:
		select(target)
		return
	if not Stars.commit(v.sim,quote):
		effect.text="未能保存，已退回副本并保留原有星级。"
		effect.add_theme_color_override("font_color",Style.SEAL)
		return
	shade.queue_free()
	AudioManager.play_sfx("star")
	if is_instance_valid(v.reliquary): v.reliquary.after_change(item.uid)
	else: v.show_page(v.page)
	v.tell("%s 已升至 %d 星    战力 %+.1f"%[data.name,target,v.g.get_power()-power])
