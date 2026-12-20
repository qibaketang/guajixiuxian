extends SceneTree
## Read-only alpha audit of the Bixiao runtime source files.
const Spirits = preload("res://ui/spirit_art.gd")
func _initialize():
	var total = 0
	for group in ["characters","enemies","items","ui","scenes"]:
		var path="res://assets/art/"+group+"/"
		for file in DirAccess.get_files_at(path):
			if not file.ends_with("_v03.png"): continue
			total += 1
			var tex = load(path+file)
			assert(tex and tex.get_image().has_mipmaps(),file)
			if group=="scenes" or file.contains("portrait"): continue
			var source=tex.get_image()
			assert(source and source.detect_alpha()==Image.ALPHA_BLEND)
			var counts=Vector2i.ONE
			if group=="enemies": counts=Vector2i(2,1)
			if group=="ui" or file.contains("treasures"): counts=Vector2i(4,3)
			if file.contains("chests") or file.contains("relics") or file.begins_with("gear_"): counts=Vector2i(5,2)
			var split = -1
			if group=="enemies":
				var number = Spirits.SHEETS.find(file.trim_suffix("_v03.png"))
				assert(number>=0)
				split = Spirits.SPLITS[number]
				assert(Spirits.foe(number).region.end.x==split and Spirits.foe(number+5).region.position.x==split)
				for y in source.get_height():
					for x in range(split-3,split+4):
						assert(source.get_pixel(x,y).a<.2,"Adjacent sprite at "+file)
			print(file,"  ",stats(source,counts,split))
	assert(total==37,"Expected 37 source textures, current count "+str(total))
	print("ART SOURCE PASS")
	quit()

func stats(img,counts,split):
	var rows=[]
	var step=Vector2(img.get_size())/Vector2(counts)
	for j in counts.y:
		var row=[]
		for i in counts.x:
			var begin=Vector2i(roundi(i*step.x),roundi(j*step.y))
			var end=Vector2i(roundi((i+1)*step.x),roundi((j+1)*step.y))
			if split>=0:
				if i==0: end.x=split
				else: begin.x=split
			var a=end
			var b=begin
			var core=0
			for y in range(begin.y,end.y,2):
				for x in range(begin.x,end.x,2):
					var alpha=img.get_pixel(x,y).a
					if alpha<.5: continue
					core+=1
					a.x=mini(a.x,x)
					a.y=mini(a.y,y)
					b.x=maxi(b.x,x)
					b.y=maxi(b.y,y)
			assert(core>1200)
			row.append([a.x,a.y,b.x,b.y])
		rows.append(row)
	return rows
