shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 world_pos;
void vertex(){
	world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 p=world_pos.xz;
	float d=distance(world_pos,CAMERA_POSITION_WORLD);
	float a=sin(p.x*1.41+p.y*2.37+TIME*.61)+sin(p.y*5.3+sin(p.x*.58+TIME));
	float b=sin(p.y*7.3+p.x*1.6+sin(TIME*.8+p.y*.31));
	float crest=smoothstep(1.97,2.85,a+b)*(1.-smoothstep(18.,108.,d));
	vec3 water=mix(vec3(.013,.68,.73),vec3(.013,.244,.478),smoothstep(2.,125.,d));
	ALBEDO=water*(1.+a*.061)+vec3(.61,.88,1.)*crest;
}
