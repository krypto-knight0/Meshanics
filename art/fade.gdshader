shader_type canvas_item;
uniform float library;
void fragment(){
	float edge=smoothstep(.14,.48,abs(UV.x-.5));
	float fade=smoothstep(.63,1.05,UV.y);
	COLOR=vec4(.012,.039,.066,fade*mix(.90,.41,library)+edge*.12);
}
