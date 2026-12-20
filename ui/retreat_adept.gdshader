shader_type canvas_item;
render_mode unshaded;
uniform float breath_time=0.;
uniform float activity=0.;
uniform float wind_strength=0.;
uniform vec3 light_tint=vec3(1.);
uniform float core=0.;
uniform float power=0.;
uniform float spark=0.;

void vertex(){
	vec2 uv=UV;
	float t=breath_time;
	float chest=sin(t*1.24-.6)+.13*sin(2.48*t-.9);
	float seated=1.-smoothstep(.42,.82,uv.y);
	float spine=1.-smoothstep(.105,.276,abs(uv.x-.52));
	// Body anchored at knees, hair rooted at the crown. Phase lag travels to the free ends.
	// Keep the face and topknot still. The collar and shoulders rise below the jaw.
	float lift=chest*activity*seated*spine*smoothstep(.285,.429,uv.y);
	VERTEX.y-=lift*1.75;
	VERTEX.x+=(uv.x-.52)*lift*4.;
	float hair=(1.-smoothstep(.04,.43,uv.x))*(1.-smoothstep(.42,.66,uv.y));
	float silk=(smoothstep(.12,.48,abs(uv.x-.515)))*smoothstep(.40,.66,uv.y)*(1.-smoothstep(.86,.99,uv.y));
	float sway=t*.98+uv.x*6.6+uv.y*2.;
	float gust=(1.+wind_strength*.44)*activity;
	VERTEX.y+=gust*(hair*(4.2*sin(sway)+1.4*sin(t*1.42+uv.x*14.))+silk*3.3*sin(sway-1.));
	VERTEX.x+=gust*(hair*1.84*cos(sway+.21)+silk*2.13*sin(t*.81+uv.y*7.4));
}

void fragment(){
	vec4 tex=texture(TEXTURE,UV);
	vec2 p=(UV-vec2(.524,.626))*vec2(1.335,1.);
	float heart=exp(-dot(p,p)*63.);
	float ridge=pow(max(0.,.63-UV.y),1.32);
	vec3 c=tex.rgb*light_tint;
	c+=core*heart*vec3(1.,.72,.25)*power*(.88+.12*sin(breath_time*1.24));
	c+=vec3(.48,.62,1.)*spark*(ridge+.28*tex.r);
	COLOR=vec4(min(c,vec3(1.)),tex.a);
}
