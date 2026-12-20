extends SceneTree
# 仅在隔离的美术预览会话运行。无需替换正式场景。
func _initialize():
	run.call_deferred()

func run():
	if not OS.get_environment("APPDATA").ends_with("ChangshengArtReview"):
		quit(2)
		return
	var folder = ProjectSettings.globalize_path("res://../设计稿/")
	var view = load("res://main.tscn").instantiate()
	root.add_child(view)
	await process_frame
	view.set_process(false)
	view.start(1,true)
	view.note.hide()
	view.sim.advance(630)
	view.refresh()
	assert(view.meditation.visible)
	view.meditation.set_process(false)
	view.ui.hide()
	view.meditation.position.y = -63
	view.meditation.scale = Vector2(1,1.026)
	for tick in [0.0,2.0,4.0,6.0]:
		view.meditation.time = tick
		view.meditation.queue_redraw()
		await RenderingServer.frame_post_draw
		var frame = root.get_texture().get_image()
		frame.save_png(folder+"cave_01_layers_v02_%d.png"%tick)
	view.meditation.position.y = 0
	view.meditation.scale = Vector2.ONE
	view.ui.show()
	for res in [Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		root.size = res
		await process_frame
		await RenderingServer.frame_post_draw
		var shot = root.get_texture().get_image()
		print(shot.get_size())
		if shot.save_png(folder+"cave_01_ui_v02_%d.png"%res.x)!=OK:
			quit(4)
			return
	quit()
