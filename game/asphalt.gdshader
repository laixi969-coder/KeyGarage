shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool stretch=false;
varying vec3 ground;
void vertex(){
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float dust(vec2 p){
	vec3 seed=fract(p.xyx*vec3(.1031,.1079,.1217));
	seed+=dot(seed,seed.yzx+19.19);
	return fract((seed.x+seed.y)*seed.z);
}
void fragment(){
	float dist=length(VERTEX);
	if(stretch && dist>234. && dust(floor(FRAGCOORD.xy))<smoothstep(234.,333.,dist)){discard;}
	vec3 albedo=stretch ? pow(COLOR.rgb,vec3(2.2)) : vec3(.047,.065,.096);
	ROUGHNESS=.86;
	SPECULAR=.24;
	if(!stretch || UV.x>.5){
		vec2 p=ground.xz;
		float footprint=max(length(dFdx(p)),length(dFdy(p)));
		float grit=(dust(floor(p*44.))-.5)*(1.-smoothstep(.018,.063,footprint));
		float aggregate=(dust(floor(p*9.))-.5)*(1.-smoothstep(.06,.21,footprint));
		float striation=.027*cos(16.*p.x+1.7*sin(p.y));
		float shoulder=stretch ? smoothstep(6.7,8.1,abs(UV.y)) : 0.;
		albedo*=.77+.38*grit+.157*aggregate+striation+shoulder*.165;
		ROUGHNESS=.625+.17*grit+.12*shoulder;
		SPECULAR=.31;
	}
	ALBEDO=albedo;
}
