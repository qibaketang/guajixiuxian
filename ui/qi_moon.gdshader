shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// R is lunar albedo. G and B are two seamless fields of billowing mist.
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;
uniform float phase = 0.0;
uniform float night = 0.0;

float bell(float z) {
	return exp(-z * z);
}

void fragment(){
	vec2 p = UV * vec2(1080.,656.) - vec2(540.,534.);
	float rise = 1. - pow(1. - smoothstep(0.,.53,phase),1.86);
	float ebb = smoothstep(.60,1.,phase);
	float light = smoothstep(0.,.18,phase) * (1.-smoothstep(.62,1.,phase));
	vec2 center = vec2(70.*rise - 19.*ebb, -224.*rise - 30.*ebb);
	float radius = 28. + 158.*rise + 8.*ebb;
	vec2 q = (p-center)/radius;
	float r = length(q);
	vec2 air = texture(relief, p*vec2(.0012,.0039) + vec2(phase*.38,.27)).gb-.5;
	vec2 spray = texture(relief, p*vec2(.003,.007) + air*.23 + vec2(phase*.24,.3)).gb-.5;
	float mist = air.g + spray.g*.34;
	float dissolve = 1. - smoothstep(.06,1.,ebb*(1.25+mist*.51+q.y*.25));
	float rim_distance = abs(r-1.);
	float halo = .18*bell(r*.72) + .24*exp(-rim_distance*4.) + .22*exp(-rim_distance*15.);
	float edge = max(fwidth(r),.004);
	float core = 1.-smoothstep(1.-edge,1.+edge,r);
	float albedo = texture(relief, clamp(q*.486+.50,vec2(.01),vec2(.99))).r;
	float silver = smoothstep(.04,.99,albedo);
	vec3 moon = mix(vec3(.42,.708,.82),vec3(1.,.998,.918),.12+.88*silver);
	moon = mix(moon,vec3(.68,1.,1.),.37*smoothstep(.74,1.,r));
	float gleam = bell((q.x + .48*q.y + 1.56 - phase*4.)*3.7);
	moon += vec3(.21,.135,.075)*gleam + vec3(.1,.11,.14)*bell(rim_distance*41.);
	float alpha = core * mix(.93,.885,night);
	vec3 shine = vec3(.27,.78,1.)*halo*(1.02 + .36*mist);
	vec3 col = (moon*alpha + shine*(1.-core*.9))*dissolve;
	alpha *= dissolve;

	// Silken horizontal cloud banks pass between the figure and the lunar disc.
	float veil = p.y-center.y-67.+air.x*51.+spray.x*16.+17.*sin(p.x*.012+phase*5.);
	float haze = (.28*bell(veil/28.)+.27*bell((veil-45.-spray.g*42.)/50.))
		* smoothstep(-.47,.42,mist+.15)*bell(p.x/309.)*rise;
	vec3 haze_color = mix(vec3(.17,.55,.704),vec3(.81,1.,1.),.42+spray.y*.53);
	col = col*(1.-haze)+haze_color*haze;
	alpha += (1.-alpha)*haze;

	// Broken silver crests reveal the reflected light under the moon.
	float side = abs(p.x);
	float head = side - 485.*rise;
	float slope = p.y + 61. + .14*side;
	float flow = side*.015 - phase*8.5;
	float swell = slope + 47.*sin(flow) + 21.*sin(p.x*.021+phase*5.) + air.x*37.;
	float foam = swell + 29.*sin(swell*.033+flow) + 12.*spray.y;
	float mask = (1.-smoothstep(-155.,41.,head))*smoothstep(0.,.3,phase);
	float surf = .23*bell(foam/33.) + .34*bell(foam/9.)
			+ .29*bell((foam-33.+air.y*53.)/16.);
	float glint = .16*bell((slope+mist*26.)/74.) * (1.+sin(p.y*.23+air.x*14.));
	col += (vec3(.27,.95,.92)*surf*max(0.,.66+mist)+vec3(.71,.94,1.)*glint)*mask;
	float border = smoothstep(0.,.11,min(UV.x,1.-UV.x))*smoothstep(0.,.092,min(UV.y,1.-UV.y));
	COLOR = vec4(col,alpha)*light*border;
}
