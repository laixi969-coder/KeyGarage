shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool stretch=false;
uniform int climate=1;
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
		if(stretch){
			// A satin wheel track and a coarser strip of gravel beside the guardrail.
			float wheel=1.-smoothstep(.10,.48,abs(abs(abs(UV.y)-4.25)-.88));
			float edge=smoothstep(5.9,7.5,abs(UV.y));
			ROUGHNESS-=wheel*.13;
			if(climate==2){
				albedo=mix(albedo*vec3(.97,1.08,1.23),vec3(.36,.47,.59),edge*(.5+.1*aggregate));
				ROUGHNESS-=.076;
			}
			if(climate==3){
				ROUGHNESS-=.113;
				albedo+=edge*vec3(.013,.018,.07);
			}
			if(climate==4){
				albedo=mix(albedo,vec3(.36,.14,.08),edge*(.45+.12*aggregate));
				SPECULAR=.21;
				ROUGHNESS+=.074;
			}
		}
	}
	ALBEDO=albedo;
}
