shader_type spatial;
render_mode specular_disabled;
uniform sampler2D mirrored : source_color, filter_linear, repeat_disable;
varying vec2 surface_pos;
void vertex(){
	surface_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
	float radius=length(surface_pos);
	vec2 texel=1./vec2(textureSize(mirrored,0));
	vec2 footprint=abs(surface_pos)/vec2(1.33,2.47);
	float contact=smoothstep(.76,1.24,max(footprint.x,footprint.y));
	vec2 blur=texel*(.78+.85*contact);
	vec3 reflection=texture(mirrored,uv).rgb*.4;
	reflection+=.15*(texture(mirrored,uv+blur).rgb+texture(mirrored,uv-blur).rgb
		+texture(mirrored,uv+vec2(blur.x,-blur.y)).rgb+texture(mirrored,uv+vec2(-blur.x,blur.y)).rgb);
	vec3 base=mix(vec3(.018,.029,.064),vec3(.028,.044,.079),contact);
	vec2 tile=abs(fract(surface_pos*.53+.5)-.5);
	float seam=smoothstep(.496,.5,max(tile.x,tile.y));
	float glow=abs(radius-3.57);
	vec3 gold=vec3(1.,.53,.103);
	ALBEDO=base*(1.-.32*seam);
	ROUGHNESS=.21;
	EMISSION=reflection*vec3(.42,.47,.56)*mix(.27,.94,contact)
		+gold*(.33*exp(-glow*9.)+2.1*(1.-smoothstep(.016,.034,glow)));
}
