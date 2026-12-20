shader_type canvas_item;
render_mode unshaded;
uniform sampler2D willow : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D landscape : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 painted = vec2(0.);
uniform bool motion = true;
uniform bool detail = true;
uniform float camera_zoom = 1.;
uniform float plates_ready = 0.;

uniform sampler2D songling : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 songling_box;
uniform sampler2D tingxue : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tingxue_box;
uniform sampler2D yanshan : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 yanshan_box;
uniform sampler2D jianghai : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 jianghai_box;
uniform sampler2D qinghu : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 qinghu_box;
uniform sampler2D fenghai : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 fenghai_box;
uniform sampler2D bailu : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 bailu_box;
uniform sampler2D shuangqiao : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 shuangqiao_box;
uniform sampler2D fuyue : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 fuyue_box;

// The same world point samples the same feature in every frame. The footprint
// also determines the texture mip, independently of the user's display size.
vec3 read_plate(sampler2D sheet, vec2 uv, vec2 extent, float pixel) {
	vec2 ratio=vec2(textureSize(sheet,0))*pixel/extent;
	float lod=max(0.,log2(max(ratio.x,ratio.y))-.18);
	return textureLod(sheet,uv,lod).rgb;
}

float margin(vec2 p, vec4 box) {
	vec2 low=p-box.xy;
	vec2 high=box.xy+box.zw-p;
	// No fade against the physical outer edges of the continent.
	low+=vec2(100.)*(1.-step(vec2(.1),box.xy));
	high+=vec2(100.)*step(vec2(1599.9,899.9),box.xy+box.zw);
	return min(min(low.x,low.y),min(high.x,high.y));
}

vec4 district(sampler2D sheet, vec2 p, vec4 box, float pixel) {
	float w=smoothstep(3.,61.,margin(p,box));
	if(w<=0.) return vec4(0.);
	w=w*w;
	vec3 color=read_plate(sheet,(p-box.xy)/box.zw,box.zw,pixel);
	return vec4(color*w,w);
}

vec3 close_view(sampler2D sheet, vec2 p, vec4 box, float pixel, vec3 base, float t) {
	float a=t*smoothstep(5.,54.,margin(p,box));
	if(a<=0.) return base;
	return mix(base,read_plate(sheet,(p-box.xy)/box.zw,box.zw,pixel),a);
}

vec3 terrain(vec2 p, float pixel, float zoom) {
	vec4 layer=vec4(0.);
	layer+=district(songling,p,songling_box,pixel);
	layer+=district(tingxue,p,tingxue_box,pixel);
	layer+=district(yanshan,p,yanshan_box,pixel);
	layer+=district(jianghai,p,jianghai_box,pixel);
	layer+=district(qinghu,p,qinghu_box,pixel);
	layer+=district(fenghai,p,fenghai_box,pixel);
	vec3 color=layer.rgb/max(.0001,layer.a);
	float t=smoothstep(2.48,3.68,zoom);
	if(t>0.) {
		color=close_view(bailu,p,bailu_box,pixel,color,t);
		color=close_view(shuangqiao,p,shuangqiao_box,pixel,color,t);
		color=close_view(fuyue,p,fuyue_box,pixel,color,t);
	}
	return color;
}

void fragment() {
	vec2 p=UV*vec2(1600.,900.);
	float pixel=fwidth(p.x);
	float brush=sin(p.y*.074+sin(p.x*.123))*6.+sin(p.x*.041+p.y*.053)*9.;
	float split=p.x-(1140.-p.y*.51+22.*sin(p.y*.037))+brush;
	float east=smoothstep(-53.,53.,split);
	float d1=distance(p,vec2(523.,176.))+brush;
	float d2=distance(p,vec2(1323.,405.))+brush;
	vec2 dye=smoothstep(vec2(0.),vec2(98.),painted*1600.-vec2(d1,d2));
	float reveal=mix(dye.x,dye.y,east);
	float ridge=251.+.112*p.x+max(0.,p.x-600.)*.46+max(0.,p.x-1010.)*.43+max(0.,p.x-1160.)*2.;
	float south=smoothstep(0.,115.,p.y-ridge);
	float amount=mix(reveal,min(dye.x,dye.y),south);
	// Never leak a painted building onto unopened paper. Keep the inset
	// overview at the original level even though it shares the same material.
	float explored=max(reveal,smoothstep(15.,96.,p.y-ridge));
	float near_mix=detail && pixel<2. ? plates_ready*explored*smoothstep(1.045,1.615,camera_zoom) : 0.;
	vec3 col=vec3(0.);
	if(near_mix<1.) {
		if(amount<1.) col=read_plate(willow,UV,vec2(1600.,900.),pixel)*(1.-amount);
		if(amount>0.) col+=read_plate(landscape,UV,vec2(1600.,900.),pixel)*amount;
	}
	if(near_mix>0.) {
		col=mix(col,terrain(p,pixel,camera_zoom),near_mix);
	}
	if (motion) {
		float gleam=sin(p.y*2.09+sin(p.x*.22+TIME)+TIME*2.)*sin(p.x*.18+p.y*.41-TIME*1.5);
		float stream=smoothstep(.225,.51,col.g-col.r)*smoothstep(.07,.32,col.b-col.r);
		col+=vec3(.21,.18,.12)*smoothstep(.81,1.,gleam)*stream;
	}
	COLOR=vec4(col,COLOR.a);
}
