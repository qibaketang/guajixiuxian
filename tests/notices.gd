extends SceneTree

func _initialize():
	var output = FileAccess.open("res://../试玩版-0.23.0/Godot-LICENSE.txt",FileAccess.WRITE)
	if output==null:
		quit(1)
		return
	output.store_line(Engine.get_license_text())
	output.store_line("\nTHIRD-PARTY NOTICES\n")
	for component in Engine.get_copyright_info():
		output.store_line(component.name)
		for part in component.parts:
			output.store_line("Files: "+", ".join(part.files))
			output.store_line("Copyright: "+"\n".join(part.copyright))
			output.store_line("License: "+part.license+"\n")
	var licenses = Engine.get_license_info()
	for title in licenses: output.store_line("\n"+title+"\n\n"+licenses[title])
	output.close()
	print("THIRD PARTY NOTICES WRITTEN")
	quit()
