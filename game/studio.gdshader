shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

// Reflected overhead softboxes. Keep the lights in world space when orbiting
// and use the actual smoothed panel normals rather than painted-on highlights.
void fragment(){
	vec3 n = normalize(NORMAL);
	vec3 r = normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n));
	float edge = pow(1.-clamp(dot(n,VIEW),0.,1.),3.);
	float a = abs(r.x+.25*r.z);
	float side = abs(r.z-.24*r.x);
	float y = r.y;
	float ribbon = (1.-smoothstep(.02,.045,abs(a-.46))) * smoothstep(.20,.43,y);
	float line = (1.-smoothstep(.004,.018,abs(a-.53))) * smoothstep(.25,.56,y);
	float panel = (1.-smoothstep(.022,.12,abs(side-.51))) * smoothstep(.22,.5,y);
	float horizon = (1.-smoothstep(.007,.05,abs(y-.12))) * smoothstep(.16,.31,abs(r.x));
	float sky = smoothstep(.01,.35,y)*(1.-smoothstep(.28,.84,y));
	float rim = (1.-smoothstep(.015,.046,abs(y+.34)))*smoothstep(.48,.69,abs(r.x));
	vec3 tint = vec3(.71,.84,1.);
	vec3 studio = vec3(.66*ribbon+.22*line+.31*panel)+tint*(.06*sky+.38*horizon+.12*rim);
	ALBEDO = studio*(.27+.82*edge)+tint*.13*edge;
}
