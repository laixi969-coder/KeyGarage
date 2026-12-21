shader_type spatial;
render_mode specular_schlick_ggx, diffuse_burley;

// Pigment and clear lacquer react separately. Reflections use world-space
// directions while the flake and weave patterns are fixed to the moving part.
uniform vec4 pigment : source_color = vec4(1.);
uniform sampler2D vista : source_color, filter_linear_mipmap, repeat_disable;
uniform int finish = 0;
uniform bool outdoors = false;
varying vec3 local_point;
void vertex() {
	local_point=VERTEX;
}
float band(float x, float centre, float width, float blur) {
	return 1.-smoothstep(width,width+blur,abs(x-centre));
}
void fragment() {
	vec3 n=normalize(NORMAL);
	float nv=max(dot(n,VIEW),0.);
	vec3 r=normalize(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,n));
	float edge=pow(1.-nv,4.);
	float y=r.y;
	float x=abs(r.x+.28*r.z);
	float side=abs(r.z-.26*r.x);
	vec3 sky=vec3(.62,.78,1.);
	float ribbon=band(x,.457,.031,.081)*smoothstep(.28,.6,y);
	float strip=band(side,.594,.021,.049)*smoothstep(.22,.48,y);
	float window=band(x,.812,.076,.097)*smoothstep(.01,.34,y);
	float rim=band(y,-.31,.011,.026)*smoothstep(.4,.74,abs(r.x));
	float sheen=band(y,.195,.012,.042);
	float soft=band(y,.36,.04,.32);
	// Long soft boxes in the ceiling leave an edge and a soft interior
	// across the curved fairings. The floor is the dark half of the studio.
	float beam=band(abs(r.x-.48*r.z),.69,.046,.024)*smoothstep(.33,.53,y);
	float arch=band(y+.095*r.x,.078,.017,.032);
	vec3 light=vec3(.61*ribbon+.48*strip+.27*window+.085*rim)+sky*(.23*sheen+.078*soft)+vec3(.39*beam+.15*arch);
	if (outdoors) {
		light=sky*(.31*sheen+.13*soft+.055*rim)+vec3(.13)*smoothstep(.27,.71,y)+vec3(.19*ribbon+.105*strip);
	}
	float u=1.-abs(fract(atan(r.x,r.z)/3.14159265+.13)*2.-1.);
	vec3 scene=vec3(0.);
	if(finish==0 || finish==1 || finish==3){
		scene=textureLod(vista,vec2(u,.59-.74*y),finish==1 ? 2.2 : 3.7).rgb;
	}
	float upper=smoothstep(-.65,.47,y);
	ALBEDO=pigment.rgb;
	ROUGHNESS=.235;
	METALLIC=.34;
	SPECULAR=.36;
	if (finish==0) {
		// Rich base below a thin dielectric top coat. Darken the reflected
		// ground and minimise sparkling noise when the camera pulls away.
		float grain=fract(sin(dot(floor(local_point*930.),vec3(19.32,61.85,27.06)))*12752.74);
		float micro=1.-smoothstep(.001,.006,length(fwidth(local_point)));
		float coat=.73+.48*upper;
		ALBEDO=pow(pigment.rgb,vec3(1.115))*coat*(1.-.17*edge);
		METALLIC=.245;
		ROUGHNESS=.225+(grain-.5)*.09*micro;
		CLEARCOAT=.39;
		CLEARCOAT_ROUGHNESS=.14;
		float daylight=outdoors ? .62 : 1.;
		vec3 lacquer=scene*(.044+.17*edge)*smoothstep(-.13,.25,y);
		EMISSION=daylight*(light*(.32+.59*edge)+lacquer)+pigment.rgb*(.137+.29*soft+.044*grain*micro);
	} else if (finish==1) {
		ALBEDO=pigment.rgb*(.31+.42*upper);
		METALLIC=.66;
		ROUGHNESS=.115;
		CLEARCOAT=.74;
		CLEARCOAT_ROUGHNESS=.12;
		float glass=outdoors ? 1. : .55+.45*smoothstep(.016,.028,abs(fract(u*12.)-.5));
		EMISSION=light*(.19+.59*edge)+sky*(.014*upper+.09*edge)+scene*(.105+.17*edge)*glass*smoothstep(-.32,.09,y);
	} else if (finish==2) {
		vec2 uv=(local_point.xy+vec2(.63,-.34)*local_point.z)*338.;
		float mask=1.-smoothstep(.6,2.7,length(fwidth(uv)));
		float weave=sin(uv.x+uv.y)*sin(uv.y-uv.x);
		ALBEDO=pigment.rgb*(.68+mask*.24*weave);
		ROUGHNESS=.32+.034*weave*mask;
		SPECULAR=.19;
		EMISSION=light*.036;
	} else if (finish==3) {
		METALLIC=.86;
		ROUGHNESS=.21;
		EMISSION=pigment.rgb*(.054+.213*upper+.38*scene*upper+.66*sheen)+light*.37;
	} else {
		ALBEDO=pigment.rgb*(.65+.3*upper);
		METALLIC=0.;
		ROUGHNESS=.71;
		SPECULAR=.22;
	}
}
