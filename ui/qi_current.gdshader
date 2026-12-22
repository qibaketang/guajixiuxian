shader_type canvas_item;
render_mode unshaded, blend_add;

// Ribbons and the bright grains caught in them share one moving centerline.
// z selects which side of the robe is lit, with a small cross-fade at each crossing.
uniform bool front;
uniform bool dust;
uniform bool moon;
uniform float seconds;
uniform float surge;
uniform float pull;
uniform float seal;
uniform float dim;
uniform float charge;
uniform float breath;
uniform float radiance;
uniform sampler2D mist : filter_linear_mipmap, repeat_enable;
varying vec2 st;
varying float intensity;
varying float heat;

float rnd(float i) {
	return fract(sin(i*39.63 + 1.747)*431.27);
}

vec3 path(float q, float arm) {
	float d = 1.-q;
	float radius = (1.-.91*seal)*d;
	float side = mod(arm,2.) < 1. ? -1. : 1.;
	float strand = floor(arm*.5);
	float drift = pull*6.6 + seal*2.;
	if (moon) {
		// Successive tides rise behind each shoulder and break across the cuffs.
		float wave = (q*1.52-pull)*6.283+strand*2.08+side*.25;
		float crest = sin(3.14159*q);
		float bow = (1.-seal)*crest;
		float x = 527.*radius + bow*(25.*sin(wave)+13.*sin(1.7*wave));
		float y = radius*(strand*49.-95.) + bow*(63.*sin(wave)+38.*cos(3.9*q+strand)-38.);
		y += 34.*sin(q*3.14)*(1.-seal)*strand;
		return vec3(side*x,y, smoothstep(.36,.60,q)*2.-1.+.56*strand);
	}
	// The lotus draws the same volume inwards along an inclined spiral.
	float angle = arm*1.04719755 + q*5.46 + drift;
	float r = 514.*radius*(1.-strand*.079);
	float z = sin(angle);
	float x = cos(angle)*r;
	float y = r*(.34*z-.055*cos(angle)-.073-.027*sin(angle*2.+arm));
	return vec3(x, y, mix(z,1.,smoothstep(.78,.99,q)));
}

void vertex() {
	float id = floor(UV.y*.5);
	float v = UV.y-2.*id;
	float seed = rnd(id);
	float other = rnd(id+139.);
	float t = seconds;
	if (dust) {
		st = 2.*vec2(UV.x,v)-1.;
		bool free = id < 53.;
		bool caught = id >= 135.;
		float q = fract(t/(4.7+other*3.1) + rnd(id+421.)+.046*breath);
		vec2 pos;
		float z;
		float size = 6.+8.*seed*seed;
		float weight;
		heat = step(.77,other)*.85;
		if (free) {
			pos = vec2((seed-.5)*1000. + 21.*sin(t*.91+other*32.), 99.-other*259.-137.*q+13.*sin(t*.74+id));
			z = id<10. ? 1. : -1.;
			weight = (.30+.23*charge)*(1.-.27*radiance);
			if (id<10.) {
				pos.y = 160.-other*132.-65.*q;
				size *= 1.72;
				weight *= .39;
			}
		} else if (caught) {
			q = fract(rnd(id+81.) + pull*(.78+other*.63)+.28*seal);
			float arm = mod(id,6.);
			vec3 at = path(q,arm);
			float spread = (1.-q)*(1.-.92*seal);
			pos = at.xy + spread*vec2(70.*(seed-.5),91.*(other-.5));
			z = at.z;
			weight = surge*(.6+.64*seed);
			heat = max(heat,smoothstep(.48,1.,q)*.66+.72*seal);
			size *= .97+.52*seal;
		} else {
			float r = (1.-q*q)*(229.+253.*seed);
			float side = mod(id,2.) < 1. ? 1. : -1.;
			float phase = 2.*q+6.283*other;
			pos = vec2(side*r*(.84+.16*cos(phase+t*.64)), (other-.62)*r*.62);
			pos.y -= sin(q*3.14159)*(61.+84.*seed+21.*sin(q*9.+id+t*.55));
			z = smoothstep(.27,.81,q)*2.-.90 + .35*sin(phase);
			weight = (.53+.43*charge+.12*breath)*(1.-.73*surge)*(1.-.64*radiance);
			heat = max(heat, .67*q*q);
		}
		float flicker = .64+.36*cos(5.*id+2.71*t+q*5.);
		float fade = smoothstep(0.,.14,q)*(1.-smoothstep(.90,1.,q));
		float visible_side = smoothstep(-.18,.18,z);
		intensity = fade*weight*(front?visible_side:1.-visible_side)*flicker;
		VERTEX = pos + st*size;
	} else {
		float q = UV.x;
		float edge = v*2.-1.;
		st = vec2(q,edge);
		vec3 at = path(q,id);
		// A projected radial cross-section stays smooth at sharp bends. Offsetting
		// along screen-space normals folded the strips over themselves at the tips.
		float angle = id*1.04719755 + q*5.46 + pull*6.6 + seal*2.;
		vec2 normal = moon ? vec2(0.,1.) : vec2(cos(angle),.34*sin(angle)-.055*cos(angle)-.073-.027*sin(angle*2.+id));
		float curve = q*12.-pull*7.+id;
		float width = (moon?53.:92.)*(.81+.19*sin(curve))*sin(q*3.14159);
		width *= 1.-.91*seal;
		VERTEX = at.xy+normal*width*edge;
		float visible_side = smoothstep(-.14,.14,at.z);
		intensity = surge*(front?visible_side:1.-visible_side)*(.42+.39*q+.13*seal);
		heat = q*q*.72 + seal*.85;
	}
}

void fragment() {
	vec3 rgb;
	float w;
	if (dust) {
		float r = dot(st,st);
		float spark = smoothstep(.37,.85,intensity);
		vec2 crosslight = abs(st)*vec2(1.,.71);
		float axis = min(crosslight.x,crosslight.y);
		w = exp(-r*5.)*.25 + exp(-r*62.)*1.43 + .41*spark*exp(-axis*axis*260.-r*3.);
		rgb = mix(vec3(.54,.99,1.),vec3(1.,.86,.49),min(1.,heat));
	} else {
		float q = st.x;
		vec2 uv = vec2(q*1.08-pull*.8,st.y*.20+q*.49);
		vec3 n = texture(mist,uv).rgb-.5;
		float e = st.y+.29*n.g+.16*sin(13.*q-pull*6.);
		float veil = exp(-4.9*e*e);
		float light = exp(-52.*e*e);
		float ray = exp(-220.*pow(abs(e+.24+.14*n.g),2.));
		w = (.25*veil+.32*light+.27*ray)*(.73+n.b+.35*n.g);
		w *= smoothstep(.0,.20,q)*(1.-smoothstep(.93,1.,q))*(1.-smoothstep(.74,1.,abs(st.y)));
		rgb = mix(mix(vec3(.07,.81,.71),vec3(.69,.97,1.),light*.61+.16),vec3(1.,.665,.242),min(1.,heat));
	}
	COLOR = vec4(rgb,clamp(w*intensity*dim,0.,1.));
}
