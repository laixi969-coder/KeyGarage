shader_type canvas_item;
render_mode unshaded;

// Keep the original pair at 3:2 in the safe area between the controls.
void fragment(){
	vec2 uv=(UV-vec2(.51,.50))*vec2(1280.,800.)/vec2(864.,576.)+.5;
	vec3 picture=texture(TEXTURE,uv).rgb;
	vec2 bg=UV*vec2(.9,.84)+vec2(.05,.08);
	vec3 glass=textureLod(TEXTURE,bg,6.).rgb;
	float side=min(uv.x,1.-uv.x);
	float edge=min(uv.y,1.-uv.y);
	float frame=smoothstep(-.008,.021,side)*smoothstep(-.005,.011,edge);
	COLOR=vec4(mix(glass*.19+vec3(.013,.061,.123),picture,frame),1.);
}
