shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Optical density is packed by depth. All measurements are relative to the cupped hands.
uniform sampler2D gauze : filter_linear_mipmap, repeat_disable;
uniform sampler2D mist : filter_linear_mipmap, repeat_enable;
uniform bool front;
uniform float seconds;
uniform float night;
uniform float breath;
uniform float charge;
uniform float dim;
uniform float surge;
uniform float seal;
uniform float flash;
uniform float radiance;
uniform bool moon;
uniform bool ribbons;
uniform bool detailed;

const vec3 JADE = vec3(.115, .84, .77);
const vec3 ICE = vec3(.57, .965, 1.);
const vec3 GOLD = vec3(1., .54, .112);
const vec3 IVORY = vec3(1., .91, .60);

float puff(float t) {
	float v = max(0., 1. - .22 * t * t);
	return v*v*v*v;
}

// A folded edge of the green channel touches the atlas border.
// Feather it inside the image so the clamp never stretches a bright texel.
float fold(float x, float y) {
	return texture(gauze,vec2(x,.5+y)).g*(1.-smoothstep(.37,.49,abs(y)));
}

vec3 current(vec2 p, float side, vec3 noise0, vec3 noise1) {
	float d = abs(p.x);
	float phase = seconds * .81 + 2.08 * side;
	float drift = phase + d*.012;
	float fog = noise0.g + .31 * noise1.b;
	float wav = 26.*sin(drift) + 11.*sin(d*.027 - 1.9*phase);
	float t = p.y + 22.*noise0.r + 12.*fog + wav;
	float x = (d + 12.*noise0.g + 17.*sin(phase*.7 + p.y*.013)) / 585.;
	vec3 look = mix(JADE, ICE, .15 + .15*noise1.g);
	float across = smoothstep(34.,193.,d)*(1.-smoothstep(447.,562.,d));
	float volume = (.52 + .76*fog + .34*noise1.r);
	float body = 0.;
	float glow = 0.;
	if (front) {
		// Low clouds on the terrace and a fine fold curling across the lower sleeves.
		float bed = p.y - 116. + 24.*noise1.g + 15.*sin(p.x*.017 + seconds);
		body = puff(bed/39.) * max(.05, volume) * .19 * across;
		float line = p.y - 42. - 23.*sin(d*.014 + phase + .66) - 21.*fog;
		float eddy = line + 13.*sin(line*.042 - .022*d + phase);
		float veil = (.093*puff(eddy/28.) + .07*puff((eddy+4.+5.*noise1.b)/8.)) * smoothstep(24.,152.,d)*(1.-smoothstep(290.,470.,d));
		float cuff = p.y-15.+d*.051 + 17.*sin(drift+side)+7.*noise0.r;
		float layer = texture(gauze,vec2(x,.5+cuff/191.)).b;
		float floor_silk = fold(1.-x,(bed+11.*noise0.r)/114.);
		glow = (veil+.32*layer+.24*floor_silk) * (.81+.19*sin(drift+1.6)) * (1.-.43*surge);
	} else {
		float bank = t + 74. + 37.*sin(.015*d-phase);
		float crest = bank+21.*sin(.032*bank-.016*d+phase)+21.*noise0.g;
		float density = .28*puff(bank/88.)+.22*puff(crest/27.)+.12*puff((crest+10.+9.*noise1.b)/9.);
		body = density * max(.05,volume)*across;
		float a = texture(gauze,vec2(x,.5+(t+77.+26.*side+31.*sin(drift))/309.)).r;
		float b = fold(1.-x,(p.y+36.+10.*noise1.g+31.*cos(d*.021+phase*1.31))/222.);
		float c = texture(gauze,vec2(x,.5+(p.y+101.+39.*cos(d*.019-phase)+11.*noise0.g)/279.)).b;
		// A smoother fold below the turbulent layer sweeps back across the shoulder.
		float curl = p.y+42.+31.*sin(.014*d-phase)+25.*cos(d*.023+.58*phase)+14.*noise1.r;
		float satin = fold(x,curl/260.);
		glow = a*.71 + b*.64 + c*.37 + satin*.62;
	}
	body *= .74+.25*breath+.23*charge;
	glow *= (.86+.18*breath+.19*charge)*(.94+.27*noise1.b+.12*sin(.021*d+seconds*1.3));
	float attenuation = (1.-.49*seal)*(1.-.26*radiance);
	return attenuation*(look*body + mix(look, ICE, .35+.32*smoothstep(.11,.54,glow))*glow);
}

void fragment() {
	vec2 p = front ? UV*vec2(1120.,404.)-vec2(560.,200.) : UV*vec2(1120.,566.)-vec2(560.,362.);
	float d = abs(p.x);
	float side = smoothstep(-72.,72.,p.x)*2.-1.;
	float t = seconds;
	vec2 uv = vec2(d*.0018,p.y*.0031) + vec2(t*.066+side*.17,.029*t);
	vec3 n = texture(mist,uv).rgb-.5;
	vec3 n2 = texture(mist,uv*vec2(1.45,1.76)+.104*n.gr+vec2(t*.073,t*.049)).rgb-.5;
	vec3 color = vec3(0.);
	float density = 0.;
	if (ribbons) {
		vec3 air = current(p,side,n,n2);
		color += air;
		density = air.g;
	}
	vec3 signal_color = moon ? vec3(.30,.78,1.) : GOLD;
	// A wide body of vapor comes inwards. The two tides leave space above the hands.
	if (surge > .001) {
		float reach = 535.-451.*seal;
		vec2 q = p / reach;
		float a = seconds*2.;
		float altitude = moon ? .17*sin(7.*abs(q.x)-a+side*.56) : .08*q.x;
		q.y = (q.y+altitude)*(moon?4.55:3.24);
		float r = length(q);
		float depth = front ? smoothstep(-.21,.11,q.y) : 1.-smoothstep(-.21,.11,q.y);
		float wave = moon ? abs(q.x)*13. + a*2. + side : dot(q, vec2(cos(a),sin(a)))*4. + r*9.;
		float band = (.66+.34*cos(wave+2.2*n.g));
		float falloff = 1.-smoothstep(.22,1.08,r+.13*n.g);
		float gather = surge * depth * falloff * max(.12,.63+band*.41+n2.g+.4*n.b);
		vec3 rim = mix(JADE,signal_color,moon?.52:.25);
		color += mix(rim,IVORY,(.17+.78*seal)*(1.-smoothstep(.0,.81,r))) * gather*(.22+.41*seal);
		density += gather*.3;
	}
	if (front) {
		// Amber core, bloom and a single narrow glint. The peak is local to the figure.
		float len = length(p);
		float shine = .32+.28*breath+.39*charge+.56*seal+.23*radiance;
		float radius = 3.1+2.*breath+8.5*charge+6.*seal+5.*flash+4.5*radiance;
		float r = len / radius;
		vec3 palm = mix(GOLD,vec3(.29,.61,.78),moon ? .67*radiance : 0.);
		color += palm * (puff(r*.244)*.39 + .19*puff(r*.108)) * shine;
		color += mix(IVORY,vec3(1.),.24)*shine*(1.38*puff(r*1.27)+.55*puff(r*.79));
		color += palm*(.12*shine+.21*seal)*puff(length(p/vec2(88.,70.)));
		if (flash > .001) {
			color += flash*GOLD*(.62*puff(len/127.)+.83*puff(len/55.));
			color += flash*IVORY*(.96*puff(length(p/vec2(138.,3.2)))+.57*puff(length(p/vec2(6.,42.))));
		}
		float pool = length(vec2(p.x,(p.y-112.)*3.95));
		float reflect = (.16+max(.0,n2.b*.92+n.g*.6))*(1.-smoothstep(31.,354.,pool));
		color += reflect*(signal_color*(radiance*.48)+GOLD*flash*.63+JADE*surge*.38);
	}
	float bounds = smoothstep(0.,.065,UV.x)*(1.-smoothstep(.935,1.,UV.x))*smoothstep(0.,.073,UV.y)*(1.-smoothstep(.91,1.,UV.y));
	float coverage = dim*bounds*(detailed?1.:.78);
	color = vec3(1.)-exp(-color*1.65);
	float extinction = max(max(color.r,color.g),color.b);
	COLOR = vec4(color * coverage,clamp(coverage*(extinction*mix(.89,.62,night)+density*.19),0.,1.));
}
