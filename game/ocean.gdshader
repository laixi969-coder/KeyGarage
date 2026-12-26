shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 world_pos;
uniform bool still_water=false;
uniform int climate=1;
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=world_pos.xz;
	float d=distance(world_pos,CAMERA_POSITION_WORLD);
	float t=still_water ? 0. : TIME;
	float a=sin(p.x*1.41+p.y*2.37+t*.61)+sin(p.y*5.3+sin(p.x*.58+t));
	float b=sin(p.y*7.3+p.x*1.6+sin(t*.8+p.y*.31));
	float crest=smoothstep(1.97,2.85,a+b)*(1.-smoothstep(18.,108.,d));
	vec3 water=mix(vec3(.013,.68,.73),vec3(.013,.244,.478),smoothstep(2.,125.,d));
	vec3 wave=vec3(.61,.88,1.);
	if(climate==2) water=mix(vec3(.12,.63,.78),vec3(.043,.24,.41),smoothstep(0.,133.,d));
	if(climate==3) water=vec3(.038,.036,.135);
	if(climate==4) water=vec3(.17,.066,.117);
	float shine=dot(normalize(p-CAMERA_POSITION_WORLD.xz),normalize(climate==3 ? vec2(-.14,-1.) : vec2(.52,.85)));
	float glint=smoothstep(.935,1.,shine)*(.18+.82*smoothstep(.68,2.1,a+b));
	if(climate==4) wave=vec3(2.1,.68,.10);
	ALBEDO=water*(1.+a*.061)+wave*(crest+.54*glint);
}
