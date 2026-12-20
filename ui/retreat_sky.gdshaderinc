// A separate weather pass on the landscape only. Never grade the HUD.
uniform bool retreat = false;
uniform sampler2D vapor : filter_linear_mipmap, repeat_enable;
uniform vec4 atmosphere = vec4(0.0); // moonlight, amber light, cloud cover, rain
uniform float sky_time = 0.0;
uniform float tempest = 0.0;
uniform float gleam = 0.0;
uniform int location = 0;

float vapor_at(vec2 uv) {
	return texture(vapor,uv).r;
}

vec3 sky_light(vec3 paint, vec2 uv) {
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
	col=mix(col,col*vec3(.38,.48,.66)+vec3(.024,.023,.052),tempest*(.4+.6*smoothstep(.16,.5,uv.y)));
	col+=gleam*vec3(.27,.32,.39)*(.2+.8*pow(1.-min(1.,abs(axis.x)),2.));
	return clamp(col,vec3(0.),vec3(1.));
}
