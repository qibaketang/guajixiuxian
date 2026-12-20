extends RefCounted
## Design-space footprints. Adjacent paintings share terrain along each edge.
## The last index on a close-up selects its parent for the offline frame tool.
const AREAS=[
	["songling",0,364,636,536],
	["tingxue",0,0,704,438],
	["yanshan",1032,0,568,538],
	["jianghai",534,360,620,540],
	["qinghu",614,0,522,438],
	["fenghai",1056,452,544,448]
]
const FOCUS=[
	["bailu",218,566,406,302,0],
	["shuangqiao",318,16,386,298,1],
	["fuyue",1192,212,408,322,2]
]
const DIRECTORY="res://assets/art/atlas/near/"
const EXT="_v08.png"

# Cache once per session. Loading never runs in the pan/zoom path.
static var waiting={}
static var cache={}
static var started=false
static var failed=false

static func prepare(enabled):
	if started or not enabled: return
	started=true
	for entry in AREAS+FOCUS:
		var path=DIRECTORY+entry[0]+EXT
		if ResourceLoader.load_threaded_request(path,"Texture2D")!=OK:
			failed=true
			push_warning("Missing terrain plate "+path)
		else:
			waiting[entry[0]]=path

static func ready() -> bool:
	for key in waiting.keys():
		var path=waiting[key]
		match ResourceLoader.load_threaded_get_status(path):
			ResourceLoader.THREAD_LOAD_LOADED:
				cache[key]=ResourceLoader.load_threaded_get(path)
				waiting.erase(key)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			_:
				failed=true
				waiting.erase(key)
				push_warning("Unable to stream "+path)
	return started and not failed and waiting.is_empty()

# Close outstanding engine requests even when a session never visited the map.
# Only called as the main scene exits. Camera motion never waits on a worker.
static func finish():
	for key in waiting.keys():
		cache[key]=ResourceLoader.load_threaded_get(waiting[key])
		waiting.erase(key)

static func attach(brush):
	for entry in AREAS+FOCUS:
		brush.set_shader_parameter(entry[0],cache[entry[0]])
		brush.set_shader_parameter(entry[0]+"_box",Vector4(entry[1],entry[2],entry[3],entry[4]))
