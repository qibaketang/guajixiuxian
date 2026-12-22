// A separate weather pass on the landscape only. Never grade the HUD.
uniform bool retreat = false;
uniform sampler2D vapor : filter_linear_mipmap, repeat_enable;
uniform sampler2D terrace_plate : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 qi_sky = vec2(0.0); // exposure, eclipse of the distant orb
uniform vec4 atmosphere = vec4(0.0); // moonlight, amber light, cloud cover, rain
uniform float sky_time = 0.0;
uniform float tempest = 0.0;
uniform float gleam = 0.0;
uniform int location = 0;
uniform bool drift_enabled = true;
// Days since the start of the lunar cycle. Negative selects the original painted sun.
uniform float pine_day = -1.;

float vapor_at(vec2 uv) {
	return texture(vapor,uv).r;
}

float patch_mask(vec2 p,vec2 center,vec2 span) {
	return 1.-smoothstep(.48,1.,length((p-center)/span));
}

// Each cascade is a bounded patch in the painted cliff, with water moving down its own slope.
float fall(vec2 p,vec4 bounds,float slope) {
	float along=(p.y-bounds.y)/(bounds.w-bounds.y);
	float across=p.x-bounds.x-along*slope;
	float edge=1.-smoothstep(.57,1.,abs(across)/bounds.z);
	return edge*smoothstep(.0,.16,along)*(1.-smoothstep(.76,1.,along));
}

vec3 landscape_motion(vec3 paint,vec2 uv) {
	vec2 p=uv*vec2(1600.,900.);
	float t=sky_time;
	float luma=dot(paint,vec3(.26,.62,.12));
	float cascades=0.;
	float water=0.;
	float mist=0.;
	float light=0.;
	float spray=0.;
	bool terrace=location==0 && pine_day>=0.;
	if(terrace) {
		cascades=fall(p,vec4(1487.,223.,49.,307.),-14.)+fall(p,vec4(1470.,304.,52.,377.),-12.);
		cascades+=fall(p,vec4(1377.,379.,60.,477.),-20.);
		spray=patch_mask(p,vec2(1356.,462.),vec2(113.,53.))+
			.56*patch_mask(p,vec2(1461.,368.),vec2(87.,28.));
		mist=patch_mask(p,vec2(827.,469.),vec2(643.,116.))+
			.71*patch_mask(p,vec2(618.,352.),vec2(435.,72.));
		light=patch_mask(p,vec2(414.,289.),vec2(370.,218.));
	} else if(location==0) {
		cascades=fall(p,vec4(1479.,226.,52.,303.),-7.)+fall(p,vec4(1465.,299.,37.,362.),-13.);
		cascades+=fall(p,vec4(1369.,370.,70.,531.),-26.);
		spray=patch_mask(p,vec2(1345.,504.),vec2(126.,56.));
		mist=patch_mask(p,vec2(738.,475.),vec2(599.,122.))+
			.62*patch_mask(p,vec2(481.,357.),vec2(325.,62.));
		light=patch_mask(p,vec2(456.,354.),vec2(430.,292.));
	} else if(location==1) {
		cascades=fall(p,vec4(1484.,233.,35.,485.),-51.);
		mist=patch_mask(p,vec2(336.,316.),vec2(116.,128.));
		light=patch_mask(p,vec2(414.,446.),vec2(260.,257.));
	} else if(location==2) {
		cascades=fall(p,vec4(1314.,192.,30.,290.),-14.)+fall(p,vec4(1245.,287.,56.,424.),-12.);
		water=patch_mask(p,vec2(965.,513.),vec2(524.,79.));
		spray=patch_mask(p,vec2(1244.,418.),vec2(85.,37.));
		mist=patch_mask(p,vec2(914.,401.),vec2(598.,93.));
		light=patch_mask(p,vec2(881.,215.),vec2(439.,230.));
	} else {
		cascades=fall(p,vec4(603.,242.,53.,361.),9.);
		water=patch_mask(p,vec2(840.,488.),vec2(518.,62.));
		spray=patch_mask(p,vec2(616.,341.),vec2(112.,41.));
		mist=patch_mask(p,vec2(799.,347.),vec2(438.,116.));
		light=patch_mask(p,vec2(1111.,297.),vec2(365.,247.));
	}

	// The rock, pines, distant buildings and foreground are never resampled or moved.
	if(cascades>.0) {
		vec2 streaks=vec2(p.x+p.y*.125,p.y);
		float run=vapor_at(streaks*vec2(.026,.005)-vec2(.0,t*.73));
		float fine=vapor_at(streaks*vec2(.054,.011)+vec2(.18,-t*1.33));
		float veil=smoothstep(.32,.74,luma)*cascades;
		if(terrace) veil*=smoothstep(.42,.74,paint.b)*smoothstep(-.01,.08,paint.b-paint.r)+.30;
		paint+=vec3(.70,.88,1.)*(run*.44+fine*.24-.317)*veil;
	}
	if(water>.0) {
		vec2 stream=p*vec2(.0027,.035);
		float ripples=vapor_at(stream+vec2(t*.032,-t*.106));
		float echo=vapor_at(stream*vec2(1.62,.51)-vec2(t*.054,t*.064));
		float glint=smoothstep(.62,.82,(ripples+echo)*.5);
		float surface=water*(1.-smoothstep(.76,.94,luma));
		paint+=(vec3(.42,.81,.87)*(.14*(ripples-.5))+vec3(.36,.43,.45)*glint)*surface;
	}
	if(drift_enabled && mist+spray>.001) {
		vec2 band=p*vec2(.0013,.0052);
		float low=vapor_at(band+vec2(t*.021,.063*sin(.137*t)));
		float high=vapor_at(band*vec2(1.92,1.55)+vec2(.45+t*.034,.69+.034*cos(t*.223)));
		float fog=smoothstep(.34,.70,low*.64+high*.36);
		float foam=vapor_at(band*vec2(2.,1.4)+vec2(-t*.08,t*.24));
		float depth=smoothstep(.23,.58,luma);
		float opacity=(mist*(.038+.31*fog)+spray*.55*foam)*depth;
		if(terrace) {
			// Drifting strands are most visible against the half-covered ridges.
			float strand=smoothstep(.36,.69,high+.17*(low-.5));
			float ridge=smoothstep(.37,.69,luma);
			float bank=mist*(.055+.25*strand)+.46*spray*foam;
			opacity=min(.56,bank*ridge*(1.+.56*atmosphere.z));
			paint*=1.-.096*mist*(1.-fog);
		}
		paint=mix(paint,vec3(.895,.967,1.),opacity);
	}
	// Passing shadows cross only sunlit patches of the stone floor and window lattice.
	if (!terrace && location<=1 && p.y>540. && p.x<771.) {
		float sunspot=patch_mask(p,vec2(375.,613.),vec2(390.,96.));
		float underfoot=sunspot*smoothstep(551.,594.,p.y);
		vec2 drift=vec2(.023*sin(t*.79)+.014*sin(t*.349),.01*cos(t*.61));
		float shade=vapor_at(p*vec2(.004,.012)+drift);
		paint*=1.+(.12*shade-.058)*underfoot*(1.-atmosphere.z);
	}
	if(light>.0) {
		float beam=uv.x-uv.y*.29+.007*sin(t*.23);
		float ray=vapor_at(vec2(beam*5.6+t*.017,.38));
		float shafts=smoothstep(.41,.78,ray);
		if(terrace) {
			// Oblique shafts from under the pine, occluded by the trunk and needles.
			float brush=vapor_at(vec2((uv.x-uv.y*.389)*9.4+t*.0041,.78));
			float edge=smoothstep(.36,.76,brush);
			float beam_mask=light*(1.-atmosphere.z)*smoothstep(.32,.72,luma);
			paint+=vec3(.051,.038,.023)*beam_mask*(shafts*.46+edge*.59);
		} else {
			paint+=vec3(.072,.062,.041)*light*shafts*(1.-atmosphere.z);
		}
	}
	return clamp(paint,vec3(0.),vec3(1.));
}

// The engraved stone is kept dry near the cushion. Only the two low areas by the
// edges reflect the painted sky, with a broken waterline and wind-driven ripples.
vec3 pine_stone(vec3 paint,vec2 p,float luma) {
	float floor_mask=smoothstep(557.,602.,p.y);
	float t=sky_time;
	float amber=smoothstep(.075,.193,paint.r-paint.b);
	float gilded=amber*smoothstep(.55,.75,paint.g);
	float sunlight=1.-atmosphere.z;
	float dapple=patch_mask(p,vec2(357.,678.),vec2(435.,191.));
	dapple+=.51*patch_mask(p,vec2(1182.,624.),vec2(392.,121.));
	if(dapple>.0) {
		vec2 grain=vec2(p.x-p.y*1.38,p.y)*vec2(.0036,.011);
		vec2 gust=vec2(.024*sin(.79*t)+.013*sin(.349*t),.009*cos(.62*t));
		float fine=vapor_at(grain+gust);
		float bough=vapor_at(grain*.47+gust*.48);
		float shade=smoothstep(.37,.61,fine*.58+bough*.42);
		float pattern=(shade-.51)*floor_mask*dapple*sunlight;
		paint+=vec3(.218,.179,.128)*pattern*(.48+gilded);
		// Diffuse overcast light suppresses the patches in the original stone.
		paint-=max(vec3(0.),paint-vec3(.56,.53,.49))*atmosphere.z*dapple*floor_mask*.54;
	}
	float pool=patch_mask(p,vec2(257.,697.),vec2(316.,132.))+
		patch_mask(p,vec2(1321.,654.),vec2(251.,94.));
	float rain=atmosphere.w*pool*floor_mask*(1.-smoothstep(1400.,1490.,p.x));
	if(rain>.001) {
		float level=vapor_at(p*vec2(.00153,.0063));
		float grain=vapor_at(p*vec2(.0047,.025));
		float puddle=smoothstep(.44,.53,level*.66+grain*.34);
		float ripple=vapor_at(p*vec2(.0063,.037)+vec2(t*.021,-t*.127))-.5;
		vec2 reflected=vec2(p.x+ripple*21.,546.-(p.y-548.)*1.77+ripple*52.);
		vec3 hills=textureLod(terrace_plate,clamp(reflected/vec2(1600.,900.),vec2(.01),vec2(.98)),1.35).rgb;
		float wet=rain*(.13+.87*puddle)*(1.-.76*gilded);
		paint=mix(paint,hills*vec3(.92,.98,1.02),wet*(.43+.27*(1.-luma)));
		paint+=vec3(.16,.225,.26)*wet*smoothstep(.12,.35,ripple);
	}
	return paint;
}

// A few warm windows illuminate individual groups of roofs. Keep the rest of
// the distant buildings in shadow instead of turning the whole palace orange.
vec3 pine_lamps(vec3 col,vec3 paint,vec2 p,float night) {
	if(night<.001 || p.x<979. || p.y>320.) return col;
	float windows=patch_mask(p,vec2(1028.,283.),vec2(19.,8.));
	windows+=patch_mask(p,vec2(1256.,204.),vec2(16.,7.));
	windows+=patch_mask(p,vec2(1394.,218.),vec2(24.,7.));
	windows+=patch_mask(p,vec2(1358.,148.),vec2(16.,8.));
	windows+=patch_mask(p,vec2(1476.,130.),vec2(46.,13.));
	windows+=patch_mask(p,vec2(1563.,196.),vec2(19.,7.));
	if(windows<.001) return col;
	// Warm wall panels receive the light. Reuse the painted posts and dark eaves.
	float wall=smoothstep(.034,.205,paint.r-paint.b)*smoothstep(.39,.89,paint.g);
	float glow=wall*(.49+.84*vapor_at(p*vec2(.026,.012)));
	float ember=.95+.05*sin(.68*sky_time+p.x*.19);
	return mix(col,vec3(1.,.751,.368),night*ember*windows*(.095+.616*glow));
}

// One lunar cycle in thirty game days. Fractional days wrap at dawn. Both
// discs have a separate rising interval so the light never jumps at midnight.
vec3 pine_orb(vec3 col,vec3 paint,vec2 p) {
	float clear=(1.-atmosphere.z)*(1.-tempest)*(1.-qi_sky.y);
	if(clear<.001 || p.x>815. || p.y>514.) return col;
	float d=fract(pine_day);
	float eve=fract(d+.5);
	float sun=smoothstep(.036,.077,d)*(1.-smoothstep(.577,.638,d));
	float moon=smoothstep(.144,.194,eve)*(1.-smoothstep(.50,.541,eve));
	bool lunar=moon>sun;
	float height=lunar ? smoothstep(.143,.299,eve)*(1.-smoothstep(.455,.545,eve)) :
		smoothstep(.077,.318,d)*(1.-smoothstep(.355,.575,d));
	vec2 center=mix(vec2(329.,296.),vec2(418.,238.),height);
	float radius=lunar?23.5:27.;
	vec2 disk=(p-center)/radius;
	float r=length(disk);
	float cycle=6.28318531*pine_day/30.;
	float visibility=clear*max(sun,moon)*smoothstep(.43,.72,paint.g);
	float glow=(.294*exp(-.406*r)+.105*exp(-1.64*abs(r-1.)))*(1.-smoothstep(4.5,7.6,r));
	if(lunar) {
		float bright=.28+.72*(.5+.5*cos(cycle));
		col+=vec3(.73,.79,.82)*glow*visibility*bright;
	} else {
		// Use a warm, translucent aureole. An additive one clips the pale daytime sky.
		col=mix(col,vec3(1.,.911,.659),min(1.,glow*2.69)*visibility);
	}
	if(r<1.05) {
		vec3 shade=vec3(1.,.988,.851);
		if(lunar) {
			vec3 normal=vec3(disk,sqrt(max(0.,1.-r*r)));
			float lit=smoothstep(-.11,.075,dot(normal,vec3(sin(cycle),0.,cos(cycle))));
			float marble=vapor_at(disk*.236+vec2(.46,.39));
			float tone=.75+.24*smoothstep(.21,.63,marble);
			shade=mix(col*.71,vec3(1.,.971,.874)*tone,lit);
		} else {
			// Let the farthest ridge cover the lower edge of the rising sun.
			float ridge=304.-.067*(p.x-329.)+1.4*cos(p.x*.117)+.65*cos(p.x*.38);
			visibility*=1.-smoothstep(ridge-1.,ridge+2.,p.y);
		}
		col=mix(col,shade,visibility*(1.-smoothstep(.946,1.034,r)));
	}
	return col;
}

vec3 pine_grade(vec3 paint,vec2 uv) {
	vec2 p=uv*vec2(1600.,900.);
	float luma=dot(paint,vec3(.245,.63,.125));
	if(p.y>557.) paint=pine_stone(paint,p,luma);
	float gray=atmosphere.z;
	float dusk=atmosphere.y;
	float night=atmosphere.x*(1.-.94*dusk);
	float zenith=1.-smoothstep(106.,348.,p.y+.14*max(0.,p.x-655.));
	// Depth follows the silhouette of the cliff and the floor. A luminance key
	// would turn pale strokes into dark outlines along the needles and ridges.
	float cliff=1.-smoothstep(91.,216.,p.x-.89*max(0.,p.y-303.));
	float near=max(smoothstep(537.,609.,p.y),cliff);
	float sky=zenith*(1.-near);
	vec3 gold=paint*vec3(1.08,.943,.838);
	gold+=vec3(.098,.021,.005)*patch_mask(p,vec2(350.,313.),vec2(480.,216.));
	vec3 day=mix(paint,gold,dusk);
	// Remove the baked warm horizon without washing out the green pine or red maple.
	vec3 overcast=mix(paint,vec3(dot(paint,vec3(.245,.63,.125))),.64-.27*near);
	overcast*=mix(vec3(.786,.873,.934),vec3(.90,.957,.978),near);
	overcast+=vec3(.02,.028,.037)*(.66+sky);
	day=mix(day,overcast,gray);
	vec3 muted=mix(paint,vec3(luma),.47);
	vec3 midnight=vec3(.019,.049,.089)+muted*vec3(.231,.388,.538);
	midnight+=vec3(.205,.168,.129)*luma*luma*luma*luma;
	vec3 blue=vec3(.017,.036,.066)+paint*vec3(.127,.219,.271);
	// Preserve the glints on the pine bark without brightening the blue sky.
	float crown=(1.-smoothstep(101.,252.,p.y))*(1.-smoothstep(789.,1036.,p.x));
	blue+=vec3(.40,.344,.264)*luma*crown*smoothstep(-.19,.127,paint.r-paint.b);
	midnight=mix(midnight,blue,sky);
	vec3 stone=mix(paint,vec3(luma),.36)*vec3(.57,.65,.697)+vec3(.009,.026,.041);
	midnight=mix(midnight,stone,near);
	vec3 col=mix(day,midnight*(1.-.105*gray),night);
	col=pine_orb(col,paint,p);
	return pine_lamps(col,paint,p,night);
}

vec3 sky_light(vec3 paint, vec2 uv) {
	if(uv.y<.799) paint=landscape_motion(paint,uv);
	float night=atmosphere.x, dusk=atmosphere.y, gray=atmosphere.z;
	vec2 axis=(uv-vec2(.5,.057))*vec2(1.77778,1.);
	vec2 window=(uv-vec2(.223,.28))*vec2(1.778,1.);
	float court=location==1?max(1.-smoothstep(.145,.19,length(window)),smoothstep(.81,.91,uv.x)):1.;
	float sky=(1.-smoothstep(.15,.535,uv.y))*court;
	float ground=smoothstep(.47,.85,uv.y);
	float luma=dot(paint,vec3(.245,.63,.125));
	float wind=sky_time*.003;
	bool terrace=location==0 && pine_day>=0.;
	vec3 col;
	if(terrace) {
		col=pine_grade(paint,uv);
		night*=1.-.94*dusk;
		// Keep the stars and ordinary cloud cover off the pine and palace.
		court=smoothstep(.28,.84,luma)*smoothstep(-.108,.199,paint.b-paint.r);
		court*=1.-smoothstep(.55,.925,uv.x)*smoothstep(.068,.269,uv.y);
		sky*=court;
	} else {
		float lamp=smoothstep(.125,.41,paint.r-paint.b)*smoothstep(.45,.94,paint.r);
		if(location==0 || location==3) lamp*=ground*.35;
		vec3 sun=paint*vec3(1.09,.897,.789)+vec3(.095,.018,.02)*sky;
		sun+=vec3(.153,.04,.011)*smoothstep(.54,1.,luma)*(.85-ground*.6);
		col=mix(paint,sun,dusk);
		vec3 moon=vec3(.017,.053,.111)+paint*vec3(.16,.34,.55);
		moon+=vec3(.15,.28,.34)*pow(luma,4.)*(1.-sky*.85);
		moon=mix(moon,paint*vec3(1.05,.96,.9),lamp*.94);
		col=mix(col,moon,night);
		float fog=vapor_at(uv*vec2(.93,1.16)+vec2(wind,.27));
		vec3 muted=mix(col,vec3(dot(col,vec3(.24,.64,.12)))*vec3(.77,.93,1.),.5);
		col=mix(col,muted*(.71+.19*fog)+vec3(.012,.031,.051),gray*(1.-lamp*.72));
	}
	if(location==0 && !terrace) {
		// Match the sun disk already present in the Songfeng plate.
		vec2 p=(uv-vec2(.2523,.3355))*vec2(1.77778,1.);
		float r=length(p);
		float halo=.23*exp(-13.*r)+.23*exp(-44.*r);
		col+=vec3(.57,.88,1.)*halo*night*(1.-gray);
		col=mix(col,vec3(.87,.965,1.),night*(1.-gray*.85)*(1.-smoothstep(.022,.025,r)));
	}
	if(night>.01 && uv.y<.32 && sky>.01) {
		vec2 stars=uv*vec2(114.,64.);
		vec2 cell=floor(stars);
		float seed=fract(sin(dot(cell,vec2(41.49,93.83)))*3274.32);
		float star=1.-smoothstep(.009,.083,length(fract(stars)-vec2(fract(seed*61.),fract(seed*237.))));
		col+=vec3(.87,.986,1.)*step(.923,seed)*star*night*sky*(1.-gray)*smoothstep(.53,.88,luma)*(.66+.21*sin(seed*115.+sky_time*.46));
	}
	float veil=max(gray*.67,tempest);
	if(veil>.001 && uv.y<.64) {
		float d=length(axis*vec2(1.,1.46));
		float rot=tempest*(1.43-d*1.58+sky_time*.087);
		mat2 flow=mat2(vec2(cos(rot),sin(rot)),vec2(-sin(rot),cos(rot)));
		vec2 swirl=flow*(axis*vec2(.9,1.93));
		float h=vapor_at(swirl*.73+vec2(.44-wind,.44));
		float m=vapor_at(swirl*1.74+vec2(.23+wind,.28-sky_time*.009));
		float strata=h*.65+m*.35;
		float rim=1.-smoothstep(.008,.18,abs(strata-.59));
		float density=smoothstep(.14,.65,strata);
		float cover=1.-smoothstep(.085,.44,uv.y-(strata-.5)*.61);
		vec3 cloud=mix(vec3(.065,.127,.207),vec3(.675,.79,.84),density);
		cloud*=1.-.62*night;
		cloud=mix(cloud,mix(vec3(.025,.046,.105),vec3(.19,.276,.418),density)+vec3(.095,.076,.16)*rim,tempest);
		float inner=exp(-d*4.)*(.52+rim*.48);
		cloud+=vec3(.31,.39,.69)*inner*tempest*(.65+gleam*1.7);
		cloud+=vec3(.43,.54,.77)*gleam*rim*exp(-1.5*d);
		col=mix(col,cloud,veil*cover*mix(court*smoothstep(.05,.62,luma),1.,tempest));
	}
	if(location==1 || location==2) {
		vec2 pos=uv*vec2(1600.,900.);
		float lantern=location==1?patch_mask(pos,vec2(1266.,443.),vec2(122.,155.)):
			patch_mask(pos,vec2(384.,286.),vec2(88.,116.))+patch_mask(pos,vec2(127.,180.),vec2(87.,144.));
		float candle=.61+.20*cos(sky_time*2.76)+.15*sin(sky_time*4.82);
		col+=vec3(.167,.081,.019)*lantern*candle*(.25+night);
	}
	col=mix(col,col*vec3(.38,.48,.66)+vec3(.024,.023,.052),tempest*(.4+.6*smoothstep(.16,.5,uv.y)));
	col+=gleam*vec3(.27,.32,.39)*(.2+.8*pow(1.-min(1.,abs(axis.x)),2.));
	// Hold detail behind the silk on pale clouds without grading the character or HUD.
	if (qi_sky.x>0.) {
		float zone=1.-smoothstep(.29,1.,length((uv-vec2(.502,.47))*vec2(1.97,1.65)));
		col*=vec3(1.)-mix(vec3(.55,.413,.31),vec3(.31,.245,.19),night)*qi_sky.x*zone;
	}
	return clamp(col,vec3(0.),vec3(1.));
}
