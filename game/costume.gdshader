shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform sampler2D sisters : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D violet : source_color, filter_linear_mipmap, repeat_disable;
uniform int hair;
uniform sampler2D gown : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 face_origin;
uniform vec2 portrait_span;
uniform sampler2D hair_mask : filter_linear, repeat_disable;
uniform vec2 hair_cell;
uniform int native_hair;
uniform bool right_side;
uniform int crown;
uniform int cheek;
uniform int sticker;
uniform vec3 rouge : source_color;
uniform vec3 gloss : source_color;
uniform float hem=1.;
uniform bool night;
uniform bool asleep;
uniform bool makeup=true;

float oval(vec2 p,vec2 size){
	return 1.-smoothstep(.18,1.,length(p/size));
}
float star(vec2 p, float radius){
	vec2 d=sqrt(abs(p/radius));
	return 1.-smoothstep(.89,1.12,d.x+d.y);
}
// Preserve highlights and shadows in the original curls and braid.
// Pigments are in linear colour, with a separate silver highlight ramp.
vec3 tint_hair(vec3 original){
	float light=dot(original,vec3(.299,.587,.114));
	float mid=native_hair==2 ? .57 : (native_hair==1 ? .102 : .32);
	float value=clamp(light/mid,0.,2.5);
	vec3 dye=hair==2 ? vec3(.62,.51,.45) : (hair==0 ? vec3(.62,.282,.10) : vec3(.165,.044,.018));
	if(native_hair==1){
		// Leave the ivory floral hair ties alone and compress bright curls.
		float gold=smoothstep(.28,.62,(original.r-original.b)/max(.001,original.r));
		return mix(original,dye*pow(value,.64)+.035*max(value-1.,0.),gold);
	}
	float shine=pow(max(0.,value-1.),2.);
	return clamp(dye*pow(value,hair==2 ? .59 : 1.45)+.11*shine,0.,1.);
}
void fragment(){
	// Each half of an atlas is a portrait. All accessory coordinates use its own pixel grid.
	vec2 pixel=vec2(portrait_span.x+UV.x*portrait_span.y,UV.y*1024.);
	vec2 p=pixel-vec2(float(right_side)*768.,0.);
	vec2 cell=pixel/vec2(1536.,1024.);
	vec4 sample_color=texture(gown,cell);
	vec2 face=p-face_origin;
	if(night){
		bool closed=asleep || p.y>194.;
		sample_color=texture(violet,vec2((UV.x+float(closed))*.5,UV.y));
	}else if(hair!=native_hair && p.y<512.){
		// The hair below each ear follows different seams on puffed sleeves,
		// capes and collars. Register the new hairstyle at the eyes.
		vec2 mask_uv=(hair_cell+p/vec2(768.,512.))/vec2(3.,4.);
		float amount=texture(hair_mask,mask_uv).a;
		sample_color.rgb=mix(sample_color.rgb,tint_hair(sample_color.rgb),amount);
		vec2 anchor=hair==0 ? vec2(391.,126.) : (hair==1 ? vec2(390.,128.) : vec2(374.,126.));
		vec2 head=(face+anchor)/vec2(768.,1024.);
		head.x=(head.x+float(hair==2))*.5;
		vec4 portrait=hair==1 ? texture(violet,head) : texture(sisters,head);
		float join=smoothstep(157.,193.,p.y+clamp((abs(face.x)-54.)*.35,0.,38.));
		sample_color=mix(portrait,sample_color,join);
	}
	if(sample_color.a<.42 || UV.y>hem) discard;
	vec3 rgb=sample_color.rgb;
	vec2 side=vec2(abs(face.x),face.y);
	if(!night){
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
