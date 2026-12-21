shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 region;
uniform vec3 light : source_color = vec3(1.);
uniform vec3 roof : source_color = vec3(1.);
uniform bool dye = false;
uniform bool petals = false;
void fragment(){
	vec4 ink=texture(sheet,region.xy+UV*region.zw);
	if(ink.a<.43) discard;
	if(dye){
		float pink=smoothstep(.055,.21,ink.r-ink.g)*smoothstep(.004,.083,ink.b-ink.g);
		if(petals) pink=smoothstep(.028,.136,ink.r-ink.g)*smoothstep(.016,.104,ink.b-.55*ink.g);
		ink.rgb=mix(ink.rgb,roof*ink.r+vec3(.12)*ink.g,pink);
	}
	ALBEDO=ink.rgb*light;
}
