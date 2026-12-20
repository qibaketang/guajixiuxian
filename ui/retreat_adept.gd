extends MeshInstance2D
## Anchors and cloth weights are evaluated on a fixed mesh in local portrait coordinates.
const COLS=96
const ROWS=72

func rig(image,rect):
	position=rect.position
	texture=image
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material=ShaderMaterial.new()
	material.shader=preload("res://ui/retreat_adept.gdshader")
	var vertices=PackedVector2Array()
	var uv=PackedVector2Array()
	var indices=PackedInt32Array()
	for j in ROWS+1:
		for i in COLS+1:
			var p=Vector2(float(i)/COLS,float(j)/ROWS)
			vertices.append(p*rect.size)
			uv.append(p)
			if i<COLS and j<ROWS:
				var a=i+j*(COLS+1)
				var b=a+COLS+1
				indices.append_array([a,b,a+1,a+1,b,b+1])
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=indices
	mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func illuminate(t,animate,light,wind,realm,phase,spark,breath,bloom):
	material.set_shader_parameter("breath",breath)
	material.set_shader_parameter("bloom",bloom)
	material.set_shader_parameter("breath_time",t)
	material.set_shader_parameter("activity",1. if animate else 0.)
	material.set_shader_parameter("light_tint",light)
	material.set_shader_parameter("wind_strength",wind)
	material.set_shader_parameter("core",1. if realm>=3 else .38)
	material.set_shader_parameter("power",.18+.23*phase)
	material.set_shader_parameter("spark",spark)
