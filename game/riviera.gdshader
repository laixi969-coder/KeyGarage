shader_type sky;
uniform sampler2D vista : source_color, filter_linear_mipmap, repeat_disable;
uniform bool night=false;
uniform bool sunset=false;
uniform float horizon=.575;
uniform float vertical=1.19;
void sky(){
	// Mirror at both ends. The horizon remains level as the car turns and banks.
	float angle=atan(EYEDIR.x,EYEDIR.z);
	float u=1.-abs(fract(angle/3.14159265+.13)*2.-1.);
	float v=horizon-asin(clamp(EYEDIR.y,-1.,1.))*vertical;
	vec3 panorama=texture(vista,vec2(u,clamp(v,.001,.999))).rgb;
	COLOR=mix(panorama*1.15,vec3(.035,.24,.72),smoothstep(.54,1.,EYEDIR.y));
	if(sunset){
		vec3 d=normalize(EYEDIR);
		float h=d.y;
		float sun=distance(d,normalize(vec3(.24,.137,.97)));
		vec3 horizon_tint=vec3(1.65,.53,.17);
		vec3 dusk=mix(horizon_tint,vec3(.52,.14,.29),smoothstep(.035,.25,h));
		dusk=mix(dusk,vec3(.074,.043,.20),smoothstep(.19,.52,h));
		// Sculpt high cloud streaks above the three layers of far desert.
		float air=sin(angle*5.+h*5.)+sin(angle*11.-h*24.)+.29*sin(angle*46.);
		float cloud=sin(65.*h+air)+sin(129.*h-air*.57)*.27;
		dusk+=vec3(.57,.20,.06)*smoothstep(.52,1.26,cloud)*smoothstep(.05,.15,h)*(1.-smoothstep(.23,.48,h));
		dusk+=vec3(1.,.51,.16)*(1.26*exp(-sun*5.)+3.*exp(-sun*31.));
		dusk+=vec3(5.8,4.,1.7)*(1.-smoothstep(.054,.057,sun));
		float ridge=.034+.042*sin(angle*3.)+.029*cos(angle*17.)+.016*sin(angle*41.);
		float plateau=.027+.063*smoothstep(.44,.68,sin(angle*17.+cos(angle*5.)))+.003*cos(angle*90.);
		dusk=mix(vec3(.97,.30,.23),dusk,smoothstep(ridge,ridge+.006,h));
		dusk=mix(vec3(.56,.14,.16),dusk,smoothstep(plateau,plateau+.003,h));
		float rim=-.034+.049*sin(angle*7.)+.009*cos(angle*32.)+.007*cos(angle*71.);
		COLOR=mix(vec3(.25,.074,.12),dusk,smoothstep(rim,rim+.004,h));
	}else if(night){
		vec3 d=normalize(EYEDIR);
		float h=smoothstep(-.02,.54,d.y);
		vec3 tint=mix(vec3(.115,.055,.22),vec3(.007,.008,.06),h);
		vec3 cell=d*85.;
		vec3 point=fract(cell)-.5;
		float seed=fract(sin(dot(floor(cell),vec3(12.13,92.45,71.3)))*712.49);
		float stars=step(.83,seed)*(1.-smoothstep(.012,.095,length(point)));
		float moon=distance(d,normalize(vec3(-.14,.27,-1.)));
		vec3 halo=vec3(.86,.83,.58)*(.25*exp(-moon*9.)+1.6*(1.-smoothstep(.069,.071,moon)));
		COLOR=panorama*vec3(.081,.066,.157)+tint+halo+vec3(stars);
	}
}
