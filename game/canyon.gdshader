shader_type spatial;
render_mode diffuse_burley, specular_disabled;
varying vec3 pos;
void vertex() {
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
	// The beds of sandstone are continuous across adjoining buttresses.
	float band=pos.y+.83*sin(dot(pos.xz,vec2(.27,.093)))+.31*cos(pos.z*.57);
	float grain=fract(sin(dot(floor(pos*5.), vec3(2.91,49.71,21.79)))*8133.54);
	float fine=1.-smoothstep(27.,76.,length(VERTEX));
	float vein=smoothstep(.88,.99,sin(band*2.8))*fine;
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	vec3 rock=mix(base*vec3(.51,.42,.65),base*vec3(1.13,1.28,1.04),smoothstep(-.17,.04,cos(band*.57)));
	rock=mix(rock,vec3(.95,.43,.19),.52*smoothstep(.72,.84,sin(.89*band))+.24*vein);
	ALBEDO=rock*(.94+.055*cos(band*1.7)+.08*(grain-.5)*fine);
	ROUGHNESS=.94;
}
