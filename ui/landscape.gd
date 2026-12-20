extends Control
## 静态画层只在切换洞天、地图或调整尺寸时重绘。
var is_title := false
var region := 0
var combat := false
var rand := RandomNumberGenerator.new()
var ridge := FastNoiseLite.new()

func configure(menu,area,fight):
	if menu!=is_title or area!=region or combat!=fight:
		is_title = menu
		region = area
		combat = fight
		queue_redraw()

func _ready():
	ridge.frequency = 0.008
	ridge.fractal_octaves = 6
	ridge.fractal_gain = 0.53
	ridge.seed = 863
	mouse_filter = MOUSE_FILTER_IGNORE

func poly(pts,c):
	draw_colored_polygon(PackedVector2Array(pts),c)

func gradient(rect,a,b,horizontal=false):
	var p = rect.position
	var s = rect.size
	draw_polygon([p,p+Vector2(s.x,0),p+s,p+Vector2(0,s.y)],[a,b if horizontal else a,b,a if horizontal else b])

func pine(x,y,h,c):
	draw_line(Vector2(x,y),Vector2(x+h*0.04,y-h),c,maxf(1,h*0.045))
	for k in 5:
		var p = Vector2(x+0.04*h,y-h+h*k*0.16)
		var w = h*(0.08+k*0.028)
		poly([p,p+Vector2(-w,h*.23),p+Vector2(0,h*.17),p+Vector2(w,h*.25)],c)

func temple(at,scale_factor,c):
	draw_set_transform(at,0,Vector2.ONE*scale_factor)
	for i in 4:
		var y = -i*29
		var w = 36-i*5
		draw_rect(Rect2(-w,y-29,w*2,31),c)
		for j in 5:
			if rand.randf()>.3:
				draw_rect(Rect2(-w+(j+0.5)*w*.4,y-21,3,9),Color("fadc9b"))
		var roof = w*1.6
		poly([Vector2(-roof,y-38),Vector2(-roof*.85,y-31),Vector2(-w*.68,y-34),Vector2(0,y-51),Vector2(w*.68,y-34),Vector2(roof*.85,y-31),Vector2(roof,y-38),Vector2(roof*.86,y-24),Vector2(-roof*.86,y-24)],c)
		draw_line(Vector2(-w-6,y-6),Vector2(w+6,y-6),c,5)
	draw_line(Vector2(0,-134),Vector2(0,-167),c,3)
	draw_circle(Vector2(0,-151),4,c)
	draw_set_transform(Vector2.ZERO)

func _draw():
	if size.x<1: return
	rand.seed = 1371
	var sun = Vector2(1100 if is_title else 800,330 if combat else 342)
	var sky = [Color("275666"),Color("27616b"),Color("434e76"),Color("3a596a"),Color("783e48"),Color("264675")][region%6]
	var horizon = [Color("ffd793"),Color("ffde9f"),Color("ffbea0"),Color("ffd09c"),Color("ffab60"),Color("efcbbe")][region%6]
	gradient(Rect2(0,0,1600,316),sky,sky.lerp(horizon,.64))
	gradient(Rect2(0,316,1600,235),sky.lerp(horizon,.64),horizon)
	gradient(Rect2(0,551,1600,350),Color("efc484"),Color("155665"))
	for i in range(42,0,-1):
		draw_circle(sun,112+i*8,Color(horizon,0.017))
	draw_circle(sun,113,Color("ffedbc"),true,-1,true)
	draw_circle(sun,106,Color("fff4d5"),true,-1,true)
	for i in 72:
		var x = rand.randf_range(0,1580)
		var y = rand.randf_range(110,450)
		var l = rand.randf_range(40,285)
		var h = rand.randf_range(1,5)
		poly([Vector2(x,y),Vector2(x+l*.37,y-h),Vector2(x+l,y),Vector2(x+l*.62,y+h*.3)],Color("fff2c830"))
	for i in 440:
		var y = rand.randf_range(552,810)
		var x = sun.x+rand.randfn(0,(y-550)*.5+33)
		draw_line(Vector2(x,y),Vector2(x+rand.randf_range(1,55),y),Color("ffecaa55"),rand.randf_range(.5,2))
	var colors = [Color("ceaa86"),Color("a1907d"),Color("667f78"),Color("355f66"),Color("16404b"),Color("0b2b36")]
	for layer in 6:
		var rock = colors[layer].lerp(sky,.16)
		var edge = PackedVector2Array()
		var foot = 504+layer*25
		var tower = Vector2(0,900)
		for j in 401:
			var x = j*4.0
			var noise = ridge.get_noise_2d(x,layer*391.0+region*24.0)
			var dist = clampf(absf(x-sun.x)/(680-layer*42.0),0,1)
			var gap = smoothstep(0.0,0.75,dist)
			var height = (100-layer*10+gap*(155+layer*22))*(.95+noise*.82)
			var y = foot-height+layer*layer*4
			if layer>=3: y+= (1.0-gap)*layer*30
			y = minf(y,foot)
			edge.append(Vector2(x,y))
			if layer==3 and x>sun.x-435 and x<sun.x-280 and y<tower.y: tower=Vector2(x,y)
		if layer==3: temple(tower+Vector2(0,12),.75,rock)
		edge.append_array([Vector2(1600,foot+1),Vector2(0,foot+1)])
		var shades = PackedColorArray()
		for p in edge: shades.append(rock.lerp(horizon,clampf((p.y-foot+80)/150.0,0,.46)))
		draw_polygon(edge,shades)
		for j in 215:
			var idx = rand.randi_range(0,397)
			var p = edge[idx]
			if p.y>=foot-3: continue
			if layer>=3 and j%2==0: pine(p.x,p.y+4,rand.randf_range(5,7+5*layer),rock)
			var deep = minf(foot-p.y,rand.randf_range(25,148))
			poly([p,p+Vector2(-deep*.22,deep),p+Vector2(2,deep*.57)],Color("09293514"))
		for j in 16:
			var x = rand.randf_range(-240,1600)
			var y = foot-rand.randf_range(0,40)
			var end = x+rand.randf_range(80,540)
			poly([Vector2(x,y),Vector2((x+end)*.5,y-6),Vector2(end,y),Vector2(x+140,y+2)],Color("ffdfad19"))
	for side in [-1,1]:
		var bank = Color("092731")
		for i in 15:
			var x = i*29+rand.randf_range(0,15)
			pine(x if side<0 else 1600-x,710-x*.05,rand.randf_range(70,290)*(1-x/480.0),bank)
	gradient(Rect2(0,605,1600,215),Color("081f2900"),Color("071b24"))
	draw_rect(Rect2(0,820,1600,81),Color("071b24"))
	gradient(Rect2(0,0,1600,245),Color("031820de"),Color("03182000"))
	if is_title:
		gradient(Rect2(0,0,960,900),Color("041821fc"),Color("061d2500"),true)
		gradient(Rect2(0,0,840,900),Color("041821cf"),Color("061d2500"),true)
	else:
		for x in [0,1120]:
			var a = Color("05192397")
			var b = Color("05192300")
			gradient(Rect2(x,0,480,900),a if x==0 else b,b if x==0 else a,true)
