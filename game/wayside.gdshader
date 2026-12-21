shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform sampler2D models : source_color,filter_linear_mipmap,repeat_disable;
uniform bool night=false;
varying flat vec4 tile;
void vertex(){
	// Each tree or building stays upright, rooted at the original road elevation.
	vec3 up=vec3(0.,1.,0.);
	vec3 right=normalize(cross(up,INV_VIEW_MATRIX[2].xyz));
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec2 size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec3 point=centre+VERTEX.x*right*size.x+VERTEX.y*up*size.y;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
	tile=INSTANCE_CUSTOM;
}
void fragment(){
	vec4 c=texture(models,tile.xy+UV*tile.zw);
	if(c.a<.48) discard;
	ALBEDO=c.rgb*(night ? vec3(.32,.29,.58) : vec3(1.09));
}
