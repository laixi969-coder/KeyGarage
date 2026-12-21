shader_type sky;
uniform sampler2D vista : source_color, filter_linear_mipmap, repeat_disable;
uniform float horizon=.575;
uniform float vertical=1.19;
void sky(){
	// Mirror at both ends. The horizon remains level as the car turns and banks.
	float angle=atan(EYEDIR.x,EYEDIR.z);
	float u=1.-abs(fract(angle/3.14159265+.13)*2.-1.);
	float v=horizon-asin(clamp(EYEDIR.y,-1.,1.))*vertical;
	vec3 panorama=texture(vista,vec2(u,clamp(v,.001,.999))).rgb;
	COLOR=mix(panorama*1.15,vec3(.035,.24,.72),smoothstep(.54,1.,EYEDIR.y));
}
