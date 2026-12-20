extends RefCounted
## 独立输出目录，避免覆盖旧版实机截图。
static func file(label: String) -> String:
	var version=ProjectSettings.get_setting("application/config/version")
	var dest=ProjectSettings.globalize_path("res://../碧霄版-%s/实机截图"%version).simplify_path()
	DirAccess.make_dir_recursive_absolute(dest)
	return dest.path_join(label+".png")
