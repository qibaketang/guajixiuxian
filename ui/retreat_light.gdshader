shader_type canvas_item;
render_mode unshaded;

// Coordinates on the 1600 x 900 painting, with the origin underneath the seat.
uniform float clock_s;
uniform float breath;
uniform float charge;
uniform float bloom;
uniform float tide;
uniform float rank_glow;
uniform float field;
uniform bool engraved=false;
uniform sampler2D lotus : source_color, filter_linear_mipmap, repeat_disable;
uniform float floor_visible=1.;
uniform float dim=1.;
uniform vec3 jade=vec3(.41,.94,.84);
const vec3 GOLD=vec3(1.,.792,.415);
const vec3 IVORY=vec3(1.,.968,.804);

float ink(float d,float radius){
	return 1.-smoothstep(radius*.32,radius,abs(d));
}

void fragment(){
	vec2 p=UV*vec2(800.,620.)-vec2(400.,509.);
	float t=clock_s;
	float warm=smoothstep(.76,.97,charge);
	vec3 tone=mix(jade,GOLD,warm*.87);
	float pulse=.33+.67*breath;
	vec3 paint=vec3(0.);
	float alpha=0.;
	vec2 offset=p+vec2(0.,213.);
	float r=length(offset);
	float air=(1.-smoothstep(80.,292.,r))*(.095+charge*.12+rank_glow*.09+bloom*.17);
	paint+=tone*air;
	alpha+=air;

	// Broken arcs of gold leaf gather from the sides, with a brighter crest above the crown.
	float nimbus=.48*bloom;
	if (engraved) {
		// The engraved motif is for discoveries and the storm threshold.
		// Minor promotions have their own moving petals or tide.
		float reveal=.85*bloom;
		if (reveal>.002) {
			vec2 pos=p+vec2(0.,180.);
			float spread=233.+2.*pulse+23.*bloom;
			float rot=.053*sin(t*.148)+.04*bloom;
			vec2 coord=.5+mat2(vec2(cos(rot),sin(rot)),vec2(-sin(rot),cos(rot)))*pos/(2.*spread);
			if(max(abs(coord.x-.5),abs(coord.y-.5))<.5){
				vec4 leaf=textureLod(lotus,coord,1.);
				float foil=smoothstep(.12,.35,leaf.r-leaf.b);
				float contour=smoothstep(.78,.985,leaf.a);
				float edge=1.-smoothstep(.454,.5,length(coord-.5));
				float weight=leaf.a*reveal*(.22+.56*foil+.27*contour)*edge;
				paint+=leaf.rgb*vec3(1.,.967,.91)*weight;
				alpha+=weight;
			}
		}
	} else if (nimbus>.001 && r<284.) {
		float angle=atan(offset.x,-offset.y+.001);
		float radius=209.+9.*(1.-warm)+3.6*pulse;
		float d=r-radius;
		float pattern=cos(angle*8.+.26*sin(t*.43));
		float path=smoothstep(-.95,.38,pattern);
		float grain=pow(max(0.,cos(angle*3.-t*.54)),12.);
		float edge=(.42+.38*path+.17*grain)*ink(d,1.55)+.57*ink(d-6.,1.0)*path;
		float crescent=ink(d+7.+3.*pattern,1.35)*.41*path;
		float haze=ink(d,23.)*(.10+.12*grain);
		float gem=ink(abs(sin(angle*4.))*radius*.25*.95+abs(d)*.42,4.8);
		float halo=(edge+crescent+haze+gem)*nimbus*smoothstep(-147.,96.,-offset.y+125.);
		paint+=mix(tone,IVORY,.19+grain*.32)*halo;
		alpha+=halo;
	}

	// The floor is projected before calculating stroke width, so front arcs stay legible.
	if (abs(p.y)<106. && floor_visible+field>.01) {
		vec2 plane=p*vec2(1.,4.42);
		float dist=length(plane);
		float a=atan(plane.y,plane.x+.001);
		float width=length(vec2(cos(a),sin(a)*4.42));
		float rad=dist-(breath-.5)*5.;
		float front=.64+.36*smoothstep(-35.,32.,p.y);
		float flow=cos(2.*a-t*.545+.48*sin(t*.54));
		float sweep=pow(max(flow,0.),7.);
		float sweep_b=pow(max(cos(3.*a+t*.384-.6),0.),12.);
		float leaf=.5+.5*cos(12.*a);
		float tooth=1.-sqrt(max(.0,1.-leaf));
		// Paired lotus outlines, set into a diffuse jade reflection.
		float outer=231.+48.*tooth;
		float inner=198.+44.*leaf;
		float wo=max(width,.86*fwidth(rad-outer));
		float wi=max(width,.86*fwidth(rad-inner));
		float petals=ink((rad-outer)/wo,1.32)*.79+ink((rad-inner)/wi,1.1)*.46;
		float rim=.68*ink((rad-285.)/width,1.65)+.49*ink((rad-292.)/width,1.2);
		float pool=ink(rad-251.,84.)*(.135+.10*pulse+.09*field);
		float fill=smoothstep(180.,235.,rad)*(1.-smoothstep(outer-28.,outer,rad));
		float veins=ink((rad-258.-16.*flow)/width,1.65)*(.3+.7*sweep);
		float trace=ink((rad-283.)/width,2.+2.*sweep)*sweep;
		float flash=ink(rad-282.,20.)*(.62*sweep+.46*sweep_b);
		float bead=ink(abs(sin(6.*a))*44.+abs(rad-286.)*.34,3.15);
		float tint=front*(.74+.24*pulse+.24*bloom)*max(floor_visible,field);
		// Keep the inner light subordinate to the engraved stone.
		if(engraved) tint*=.08+.14*pulse+.19*warm+.35*field;
		float line=(petals*(.62+.38*pulse)+rim+bead*.86)*tint;
		float mist=(pool+.11*fill+flash*.69+veins*.49)*tint;
		paint+=mix(tone,IVORY,.52)*line+tone*mist+IVORY*trace*tint;
		alpha+=line+mist+trace*tint;
		if(field>.0) {
			float outer_rim=ink((rad-322.)/width,1.1);
			float spike=ink(abs(sin(6.*a-t*.15))*37.+abs(rad-308.)*.47,10.);
			float seal=field*(outer_rim*.6+.95*spike+ink((rad-314.)/width,1.9)*sweep_b);
			paint+=mix(GOLD,IVORY,.4)*seal;
			alpha+=seal;
		}
	}
	if(tide>.001) {
		float ripple=sin(.055*p.x+.016*p.y+t*3.)*sin(.06*p.y-.025*p.x-t*4.);
		float shore=ink(p.x,379.)*ink(p.y+23.,97.)*(.18+.064*ripple)*tide;
		paint+=vec3(.21,.86,1.)*shore;
		alpha+=shore;
	}
	COLOR=vec4(paint/max(.001,alpha),clamp(alpha*dim,0.,1.));
}
