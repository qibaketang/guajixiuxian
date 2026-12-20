extends RefCounted
## Permanent voluntary scenes and clues. Neither the battle clock nor offline
## settlement can open a letter, visit a location, or pick a story branch.
const Atlas=preload("res://core/systems/tiannan.gd")
const SPOTS={
	"ford":["白芦渡",Vector2(309,700),0],
	"town":["芦溪镇",Vector2(440,419),0],
	"yard":["藏潮坞",Vector2(835,742),0],
	"bridge":["碎雪桥",Vector2(712,258),1],
	"nest":["鹰巢",Vector2(465,119),1]
}
const MARKETS=["松针集","寒灯街","砚台市"]
const FURNITURE=[
	["芦花灯",120,"灯里夹了几茎白芦。点亮后，灯花随山风一齐摇曳。"],
	["暖雪炭盆",320,"桥头的旧炉添了银霜炭。坐在旁边，仿佛还能听见马铃。"],
	["古碑砚",900,"用造船碑旁的一块余石打磨。砚边那行浅痕，像一叶小舟。"]
]
const SPACES=["灯台","炉边","案上","案上"]
const CHOICES={
	"w01":["lamp","herbs"],"w02":["cart","den"],
	"w03":["paving","rubbing"],"whistle":["courier","eagle"],
	"bamboo":["oars","bamboo"],"spring":["channel","well"]
}
const SNOW_LINES={
	"lamp":"昨夜那一点光，让最后一辆车找到了桥。",
	"herbs":"封泥没破。我把你那份热茶留着了。",
	"met":"又见面了，快来帮我推一把。",
	"new":"借过，雪要埋过车辙了。"
}
const FLAGS=["letter","seal","chart","ford","town","yard","bridge","nest","market0","market1","market2","home0","home1","home2","late","ship"]
var g
var state:Dictionary

func init(game):
	g=game
	var raw=g.journey.get("river",{})
	if not raw is Dictionary: raw={}
	state={"version":1}
	for k in FLAGS:
		if raw.get(k)==true: state[k]=true
	for k in CHOICES:
		if raw.get(k) in CHOICES[k]: state[k]=raw[k]
	if raw.get("greeting") in SNOW_LINES: state.greeting=raw.greeting
	if state.has("w02") and not state.has("greeting"): state.greeting="new"
	if state.has("w01") or state.has("seal"): state.letter=true
	if state.has("yard") and not has_yard(): state.erase("yard")
	if state.has("yard"): state.ship=true
	if not state.has("yard"): state.erase("ship")
	if raw.get("layout") is Dictionary:
		for cave in DataDB.get_all("caves"):
			if not raw.layout.get(cave) is Dictionary: continue
			for key in raw.layout[cave]:
				var id=raw.layout[cave][key]
				if typeof(id) not in [TYPE_INT,TYPE_FLOAT] or id!=int(id) or not owned(int(id)): continue
				if SPACES[int(id)]!=key: continue
				if not state.has("layout"): state.layout={}
				if not state.layout.has(cave): state.layout[cave]={}
				state.layout[cave][key]=int(id)
	for metric in ["cleanse","peril"]:
		var entry=raw.get(metric,{})
		if not entry is Dictionary: continue
		var clean={}
		for k in ["turn","level","max","after","before","trial"]:
			if typeof(entry.get(k)) in [TYPE_INT,TYPE_FLOAT] and is_finite(entry[k]):
				clean[k]=maxi(0,int(entry[k]))
		if clean.size()==6 and clean.max>0 and clean.turn>0: state[metric]=clean
	if raw.get("dates") is Dictionary:
		for k in CHOICES:
			if state.has(k) and raw.dates.get(k) is String:
				if not state.has("dates"): state.dates={}
				state.dates[k]=raw.dates[k].left(10)
	g.journey.river=state

func has_yard():
	return state.has("chart") or state.has("seal")

func invited():
	return state.has("whistle")

func knows(zone):
	return zone in Atlas.regions_for(g)

func spot_known(id):
	if not SPOTS.has(id) or not knows(SPOTS[id][2]): return false
	match id:
		"yard": return has_yard()
		"nest": return state.get("whistle")=="eagle" or state.get("w02")=="den"
		"town": return state.has("letter")
	return true

func school_known(id:int):
	return id>=0 and id<6 and knows(id/2) and (id!=3 or invited())

func allowed(key):
	match key:
		"w01": return true
		"w02","whistle": return g.realm>=2
		"w03": return g.realm>=3
		"bamboo","spring": return key in g.journey.get("lineage",{}).get("letters",[])
	return false

func locked():
	return g.journey.get("trial","")!="" or not g.has_save

func commit(changes:Dictionary):
	if locked() or changes.is_empty(): return false
	var previous=state.duplicate(true)
	state.merge(changes,true)
	if state==previous: return false
	if g.autosave(): return true
	state.clear()
	state.merge(previous)
	return false

func read_old():
	return commit({"letter":true})

func consult():
	if not state.has("letter") or not state.has("town"): return false
	return commit({"seal":true})

func use_chart():
	if "spring" not in g.journey.get("lineage",{}).get("letters",[]): return false
	return commit({"chart":true})

func visit(id,model):
	if locked() or not spot_known(id) or model.g!=g: return false
	var at=SPOTS[id][1]
	if not model.known(Atlas.area_at(at)): return false
	var old_pos=model.pos
	var visited=state.has(id)
	model.place(at)
	state[id]=true
	var keepsake=state.has("ship")
	if id=="yard": state.ship=true
	if g.autosave(): return true
	model.place(old_pos)
	if not visited: state.erase(id)
	if not keepsake: state.erase("ship")
	return false

func market(id):
	if id<0 or id>=MARKETS.size() or not knows(id) or locked(): return false
	var key="market"+str(id)
	return state.has(key) or commit({key:true})

func greet_snow():
	if state.has("greeting"): return state.greeting
	var answer=state.get("w01","met" if state.has("bridge") else "new")
	if allowed("w02"): commit({"greeting":answer})
	return answer

func decide(key,answer):
	if not allowed(key) or state.has(key) or answer not in CHOICES[key]: return false
	var patch={key:answer}
	var dates=state.get("dates",{}).duplicate()
	dates[key]=Time.get_date_string_from_system()
	patch.dates=dates
	if key=="w01":
		patch.letter=true
		if state.has("greeting"): patch.late=true
	if key=="w02": patch.greeting=greet_snow()
	return commit(patch)

func owned(id):
	if id==3: return state.has("ship")
	return id>=0 and id<FURNITURE.size() and state.has("home"+str(id))

func layout(cave=""):
	if cave=="": cave=g.cave_id
	return state.get("layout",{}).get(cave,{})

func placed(id,cave=""):
	return owned(id) and layout(cave).get(SPACES[id],-1)==id

func record(metric,m,life_before,hp):
	if state.has(metric): return
	state[metric]={"turn":int(m.turn),"level":int(m.level),"max":int(hp),
		"before":int(life_before),"after":maxi(0,int(m.life)),"trial":1 if g.journey.get("trial","")!="" else 0}

func buy(id):
	if locked() or id<0 or id>=FURNITURE.size() or not knows(id) or owned(id): return false
	if not state.has("market"+str(id)): return false
	var price=FURNITURE[id][1]
	if not g.spend_crystal(price): return false
	if commit({"home"+str(id):true}): return true
	g.add_crystal(price)
	return false

func exhibit(id,show=true,cave=""):
	if cave=="": cave=g.cave_id
	if not owned(id) or cave not in g.owned_caves or placed(id,cave)==show: return false
	var all=state.get("layout",{}).duplicate(true)
	if not all.has(cave): all[cave]={}
	if show: all[cave][SPACES[id]]=id
	else: all[cave].erase(SPACES[id])
	return commit({"layout":all})
