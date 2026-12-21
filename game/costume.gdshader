shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D sisters : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D violet : source_color, filter_linear_mipmap, repeat_disable;
uniform int hair;
uniform int dress;
uniform int crown;
uniform int cheek;
uniform int sticker;
uniform vec3 fabric : source_color;
uniform vec3 rouge : source_color;
uniform vec3 gloss : source_color;
uniform float hem;
uniform bool night;
uniform bool asleep;
uniform bool makeup;

float oval(vec2 p,vec2 size){
	return 1.-smoothstep(.18,1.,length(p/size));
}
float star(vec2 p, float radius){
	vec2 d=sqrt(abs(p/radius));
	return 1.-smoothstep(.89,1.12,d.x+d.y);
}
void fragment(){
	// Each half of an atlas is a portrait. All accessory coordinates use its own pixel grid.
	vec2 p=UV*vec2(768.,1024.);
	bool brown=night || hair==1;
	bool right=night ? (asleep || p.y>194.) : hair==2;
	vec2 uv=vec2((UV.x+float(right))*.5,UV.y);
	vec4 sample_color=brown ? texture(violet,uv) : texture(sisters,uv);
	// Skirts have a shared fitted waist. The upper costume keeps the chosen
	// hair, sleeves and jewellery; swap the cut and train below the sash.
	if(!night && p.y>384.){
		vec2 cut=vec2((UV.x+float(dress==2))*.5,UV.y);
		vec4 skirt=dress==1 ? texture(violet,cut) : texture(sisters,cut);
		sample_color=mix(sample_color,skirt,smoothstep(384.,415.,p.y));
	}
	if(sample_color.a<.42 || UV.y>hem) discard;
	vec3 rgb=sample_color.rgb;
	vec2 face=p-(brown ? vec2(390.,128.) : (right ? vec2(374.,126.) : vec2(391.,126.)));
	vec2 side=vec2(abs(face.x),face.y);
	if(!night){
		// Recolour fabric only, protecting skin, white embroidery and gold trim.
		if(dress!=hair && p.y>214. && p.y<402.){
			float dye=hair==0 ? rgb.b-rgb.g : rgb.b-rgb.r;
			float light=dot(rgb,vec3(.34,.38,.28));
			vec3 tinted=fabric*(light*2.1)+vec3(smoothstep(.48,1.,light)*.32);
			rgb=mix(rgb,tinted,.91*smoothstep(.012,.083,dye));
		}
		// Fine belt and brooch where the bodice joins the skirt.
		float waist=p.y-389.+abs(p.x-384.)*.106;
		if(abs(p.x-384.)<74. && abs(waist)<6.) rgb=mix(fabric,vec3(1.,.816,.456),smoothstep(1.,5.,abs(waist)));
		vec2 brooch=p-vec2(384.,389.);
		rgb=mix(rgb,vec3(.96,.676,.252),star(brooch,19.));
		rgb=mix(rgb,vec3(.94,.984,1.),star(brooch,12.));
		vec2 pin=side-vec2(70.,-38.);
		if(crown==0){
			for(int i=0;i<3;i++){
				vec2 bead=pin-vec2(5.*float(i),8.*float(i));
				rgb=mix(rgb,vec3(.74,.95,1.),oval(bead,vec2(5.5)));
			}
		}else if(crown==1){
			rgb=mix(rgb,vec3(1.,.56,.04),star(pin,21.));
			rgb=mix(rgb,vec3(1.,.98,.73),star(pin,13.));
		}else{
			for(int i=0;i<5;i++){
				float a=6.2831853*float(i)/5.;
				rgb=mix(rgb,vec3(.92,.57,1.),oval(pin-7.*vec2(cos(a),sin(a)),vec2(7.)));
			}
			rgb=mix(rgb,vec3(1.,.74,.25),oval(pin,vec2(5.)));
		}
		if(makeup){
			if(cheek>0)rgb=mix(rgb,rouge,.34*oval(side-vec2(38.,21.),vec2(23.,14.)));
			float lip=oval(face-vec2(1.,39.),vec2(17.,8.))*smoothstep(.14,.29,rgb.r-rgb.g);
			rgb=mix(rgb,gloss,.49*lip);
			vec2 gem=side-vec2(44.,20.);
			if(sticker==1)rgb=mix(rgb,vec3(1.,.96,.58),star(gem,11.)+star(gem-vec2(-9.,4.),5.));
			if(sticker==2){
				float petals=cos(5.*atan(gem.y,gem.x+.0001));
				rgb=mix(rgb,vec3(1.,.34,.55),1.-smoothstep(5.+petals,6.+petals,length(gem)));
				rgb=mix(rgb,vec3(1.,.95,.7),oval(gem,vec2(3.)));
			}
		}
	}
	ALBEDO=rgb*(asleep ? vec3(.52,.54,.83) : vec3(1.));
}
