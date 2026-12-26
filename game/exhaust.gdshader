shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;

// The unit sphere begins at the exhaust socket. Taper only its cross-section
// so leaning the bike or pulsing the jet cannot separate it from the pipe.
varying float along;
void vertex(){
	along=clamp(VERTEX.z+.5,0.,1.);
	VERTEX.xy*=mix(1.28,.38,along);
}

void fragment(){
	float facing=smoothstep(0.,.56,dot(NORMAL,VIEW));
	float heat=(1.-smoothstep(.05,.96,along))*facing;
	vec3 halo=mix(vec3(.026,.10,.98),vec3(.014,.85,1.),heat);
	ALBEDO=mix(halo,vec3(.94,1.,1.),smoothstep(.38,.96,heat));
	ALPHA=facing*(1.-smoothstep(.13,.95,along));
}
