// A separate weather pass on the landscape only. Never grade the HUD.
uniform bool retreat = false;
uniform sampler2D vapor : filter_linear_mipmap, repeat_enable;
uniform vec4 atmosphere = vec4(0.0); // moonlight, amber light, cloud cover, rain
uniform float sky_time = 0.0;
uniform float tempest = 0.0;
uniform float gleam = 0.0;
uniform int location = 0;
uniform bool drift_enabled = true;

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
	if(location==0) {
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
		paint=mix(paint,vec3(.895,.967,1.),opacity);
	}
	// Passing shadows cross only sunlit patches of the stone floor and window lattice.
	if (location<=1 && p.y>540. && p.x<771.) {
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
		paint+=vec3(.072,.062,.041)*light*shafts*(1.-atmosphere.z);
	}
	return clamp(paint,vec3(0.),vec3(1.));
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
	float lamp=smoothstep(.125,.41,paint.r-paint.b)*smoothstep(.45,.94,paint.r);
	if(location==0 || location==3) lamp*=ground*.35;
	vec3 sun=paint*vec3(1.09,.897,.789)+vec3(.095,.018,.02)*sky;
	sun+=vec3(.153,.04,.011)*smoothstep(.54,1.,luma)*(.85-ground*.6);
	vec3 col=mix(paint,sun,dusk);
	vec3 moon=vec3(.017,.053,.111)+paint*vec3(.16,.34,.55);
	moon+=vec3(.15,.28,.34)*pow(luma,4.)*(1.-sky*.85);
	moon=mix(moon,paint*vec3(1.05,.96,.9),lamp*.94);
	col=mix(col,moon,night);
	float wind=sky_time*.003;
	float fog=vapor_at(uv*vec2(.93,1.16)+vec2(wind,.27));
	vec3 muted=mix(col,vec3(dot(col,vec3(.24,.64,.12)))*vec3(.77,.93,1.),.5);
	col=mix(col,muted*(.71+.19*fog)+vec3(.012,.031,.051),gray*(1.-lamp*.72));
	if(location==0) {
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
	return clamp(col,vec3(0.),vec3(1.));
}
