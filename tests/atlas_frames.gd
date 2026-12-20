extends SceneTree
# Independent scenery-only viewports for artwork registration. World units.
const Plates=preload("res://ui/atlas_plates.gd")
const AREAS=Plates.AREAS
const FOCUS=Plates.FOCUS
func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("Frames08"):
		quit(2)
		return
	var pic=preload("res://assets/art/atlas/tiannan_v07.png")
	var inset="focus" in OS.get_cmdline_user_args()
	var list=FOCUS if inset else AREAS
	for f in list:
		var viewport=SubViewport.new()
		var density=3 if inset else 2
		viewport.size=Vector2i(f[3],f[4])*density
		viewport.disable_3d=true
		root.add_child(viewport)
		var map=Sprite2D.new()
		var box=[0,0,1600,900]
		if inset:
			var parent=AREAS[f[5]]
			map.texture=ImageTexture.create_from_image(Image.load_from_file("res://assets/art/atlas/near/"+parent[0]+"_v08.png"))
			box=parent.slice(1,5)
		else: map.texture=pic
		map.centered=false
		map.scale=Vector2(box[2],box[3])*density/map.texture.get_size()
		map.position=Vector2(box[0]-f[1],box[1]-f[2])*density
		viewport.add_child(map)
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		assert(viewport.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../开发验证-0.25.1/取景/"+f[0]+".png"))==OK)
		viewport.queue_free()
	print("FRAMES PASS ",list.size())
	quit()
