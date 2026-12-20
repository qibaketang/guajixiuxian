extends RefCounted
## 每处秘境的普通妖与首领共用一张图。记录非等宽构图和足部落点。
const SHEETS = ["forest", "ravine", "mountain", "volcano", "abyss"]
const SPLITS = [866,865,898,781,865]
const BASE = [.956,.855,.97,.94,.971,.972,.86,.982,.897,.99]

static func foe(tile: int) -> AtlasTexture:
	var index = tile % 5
	var atlas = AtlasTexture.new()
	atlas.atlas = load("res://assets/art/enemies/"+SHEETS[index]+"_v03.png")
	var x = 0 if tile<5 else SPLITS[index]
	var end = SPLITS[index] if tile<5 else atlas.atlas.get_width()
	atlas.region = Rect2(x,0,end-x,atlas.atlas.get_height())
	atlas.filter_clip = true
	return atlas
