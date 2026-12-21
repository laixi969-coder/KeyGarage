shader_type sky;
uniform sampler2D vista : source_color, filter_linear_mipmap, repeat_disable;
uniform bool night=false;
uniform float horizon=.575;
uniform float vertical=1.19;
void sky(){
	// Mirror at both ends. The horizon remains level as the car turns and banks.
	float angle=atan(EYEDIR.x,EYEDIR.z);
	float u=1.-abs(fract(angle/3.14159265+.13)*2.-1.);
	float v=horizon-asin(clamp(EYEDIR.y,-1.,1.))*vertical;
	vec3 panorama=texture(vista,vec2(u,clamp(v,.001,.999))).rgb;
	COLOR=mix(panorama*1.15,vec3(.035,.24,.72),smoothstep(.54,1.,EYEDIR.y));
	if(night){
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
