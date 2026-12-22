extends TextureRect
## One independent full plate per location. Use the same source at thumbnail scale.
const SCENES = "res://assets/art/scenes/"
const CAVES = ["cave_01_bg","cave_02_bg","cave_03_bg","cave_04_bg"]
const REALMS = ["realm_forest","realm_ravine","realm_mountain","realm_volcano","realm_abyss"]
var location := ""

static func fetch(key: String) -> Texture2D:
	if key==CAVES[0]:
		return load(SCENES+"cave_01_terrace_v04.png")
	return load(SCENES+key+"_v03.png")

func _init():
	expand_mode = EXPAND_IGNORE_SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	show_behind_parent = true
	material = ShaderMaterial.new()
	material.shader = preload("res://ui/landscape_detail.gdshader")
	size = Vector2(1600,900)

func display(key: String):
	if key!=location:
		location = key
		texture = fetch(key)
		# Reuse the same image for rain reflections without passing TEXTURE as a sampler.
		material.set_shader_parameter("terrace_plate",texture if key==CAVES[0] else null)
	material.set_shader_parameter("detail_enabled",SettingsManager.scene_detail)
