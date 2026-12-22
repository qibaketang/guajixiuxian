shader_type canvas_item;
render_mode unshaded;
uniform float breath_time=0.;
uniform float activity=0.;
uniform float wind_strength=0.;
uniform vec3 light_tint=vec3(1.);
uniform float core=0.;
uniform float power=0.;
uniform float spark=0.;
uniform float breath=.5;
uniform float bloom=0.;
uniform bool layered=false;
uniform float dawn=0.;
uniform float moon=0.;
// Inhale, palm flash, apparition and lunar tint share the retreat's clock.
uniform vec4 qi_light = vec4(0.);
uniform float qi_charge = 0.;

float zone(float x,float a,float b,float c,float d){
	return smoothstep(a,b,x)*(1.-smoothstep(c,d,x));
}

void vertex(){
	vec2 uv=UV;
	float t=breath_time;
	// Lift the ribcage under the collar. Both hands, knees, seat and face stay put.
	float rib=zone(uv.y,.283,.382,.448,.605)*zone(uv.x,.27,.395,.665,.78);
	float side=abs(uv.x-.529);
	float shoulder=zone(side,.06,.16,.19,.29)*zone(uv.y,.288,.37,.415,.665);
	float lift=(breath-.48)*(rib*3.8+shoulder*1.8);
	vec2 move=vec2((uv.x-.529)*lift*2.45,-lift);

	// A bend propagates outwards from the tie. The two silk tails lag behind the hair.
	float end=1.-smoothstep(.107,.458,uv.x);
	float thin=1.-smoothstep(.232,.325,uv.y);
	float hair=end*(1.-smoothstep(.395,.535,uv.y));
	float lag=end*2.45+uv.y*4.4;
	float crest=sin(t*1.04-lag)+.36*sin(t*1.68-1.65*lag);
	float whip=sin(t*1.13-3.3*end+uv.y*10.)+.23*sin(t*2.-end*6.);
	move.y+=hair*wind_strength*mix(7.8*crest,13.*whip,thin);
	move.x+=hair*wind_strength*(2.2*cos(t*.97-lag)+1.5*thin*whip);

	float train=(1.-smoothstep(.06,.353,uv.x))*zone(uv.y,.44,.53,.635,.79);
	float hem=smoothstep(.25,.515,side)*zone(uv.y,.45,.69,.82,.906);
	float silk=t*.815-uv.y*6.1+uv.x*9.6;
	move.y+=wind_strength*(train*10.6*sin(silk+.36*crest)+hem*4.6*sin(silk-1.5));
	move.x+=wind_strength*(train*3.8*cos(silk-.32)+hem*2.9*sin(t*.92+uv.y*4.));
	if(layered) {
		// Hair, silk and ties now swing independently behind the still head.
		move=vec2((uv.x-.529)*lift*2.45,-lift);
		float edge_weight=zone(uv.y,.694,.81,.88,.95)*smoothstep(.286,.448,side);
		move+=edge_weight*wind_strength*vec2(2.1*cos(silk),-3.6*(.52+.48*sin(silk)));
	}
	VERTEX+=activity*move;
}

float light_spot(vec2 offset,float scale){
	vec2 p=offset*vec2(1.333,1.)*scale;
	return exp(-dot(p,p));
}

void fragment(){
	vec4 tex=texture(TEXTURE,UV);
	vec3 c=tex.rgb*light_tint;
	float pulse=breath*(.75+.25*breath)*(layered ? .60 : 1.);
	// Warm reflected light follows the jade pendant and the tips of the fingers.
	float pendant=light_spot(UV-vec2(.531,.601),18.);
	float palm=light_spot(UV-vec2(.539,.722),14.);
	float point=light_spot(UV-vec2(.539,.722),78.);
	vec3 gold=vec3(1.,.75,.36);
	c+=gold*(.23*pendant+.28*palm+point*.55)*(.08+.75*pulse+bloom*.92);
	c+=core*light_spot(UV-vec2(.53,.599),7.6)*gold*power*(.25+.55*pulse+bloom);
	// The bright thread catches light instead of brightening the whole sleeve.
	float gold_thread=smoothstep(.085,.265,tex.r-tex.b)*smoothstep(.35,.80,tex.g);
	float edge=zone(UV.y,.337,.479,.787,.903)*smoothstep(.09,.235,abs(UV.x-.53));
	float trail=.5+.5*cos(18.*length((UV-vec2(.53,.64))*vec2(1.3,1.))-breath_time*1.15);
	c+=gold*gold_thread*edge*(.14*trail*trail+.29*bloom);
	// The forearm and knees reflect the moving tide. Keep the lifted light off the eyes.
	vec3 aqua = vec3(.15,.87,.94);
	vec3 amber = vec3(1.,.57,.20);
	vec3 silk_color = mix(amber,vec3(.35,.81,1.),qi_light.w);
	float cuff = light_spot(UV-vec2(.539,.722),4.4);
	float chest = light_spot(UV-vec2(.532,.507),6.);
	float under_chin = light_spot(UV-vec2(.548,.31),16.);
	float cloth = .23+.81*tex.g;
	float reflected = .15*moon+.08*qi_charge+.12*pulse+.14*qi_light.x+.44*qi_light.y;
	c += amber * cloth * reflected * (cuff+.54*chest+.28*under_chin)*smoothstep(.266,.31,UV.y);
	c += (aqua*qi_light.x+silk_color*qi_light.z)*edge*(.10+.27*gold_thread);
	// Preserve the finger and robe folds when the moon and the core overlap.
	float bounce = mix(.12,.072,qi_light.w);
	c += silk_color*qi_light.z*cloth*bounce*(1.-.55*cuff);
	c+=vec3(.48,.62,1.)*spark*(pow(max(0.,.63-UV.y),1.32)+.28*tex.r);
	if (layered) {
		float alpha1=texture(TEXTURE,UV-vec2(.003,.002)).a;
		float alpha2=texture(TEXTURE,UV-vec2(.011,.006)).a;
		float rim=(1.-alpha1)*.58+(1.-alpha2)*.30;
		float upper=1.-smoothstep(.66,.88,UV.y);
		// The hair behind the nape occludes this section of the key light.
		rim*=1.-.93*zone(UV.y,.16,.22,.37,.42)*zone(UV.x,.355,.41,.46,.495);
		vec3 key=mix(vec3(1.,.746,.405),vec3(.58,.8,1.),moon);
		c += (aqua*qi_light.x+silk_color*qi_light.z)*rim*.84;
		c+=key*rim*upper*(.33+.66*dawn+.32*moon);
		c+=key*upper*(1.-smoothstep(.31,.56,UV.x))*(.058+.08*dawn);
	}
	COLOR=vec4(min(c,vec3(1.)),tex.a);
}
