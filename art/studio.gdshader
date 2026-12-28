shader_type canvas_item;
render_mode unshaded;

uniform sampler2D hangar : source_color, filter_linear, repeat_disable;
uniform float library = 0.;
uniform float focus_x = .5;
uniform bool armory = false;

// The open bay frames the operator. Darken the walls behind the controls.
void fragment() {
	vec3 ink = vec3(.019,.055,.086);
	vec3 col = texture(hangar, UV).rgb;
	vec2 p = (UV - vec2(focus_x,.5))*vec2(1.77778,1.);
	float edge = smoothstep(.25,.87,length(p));
	float header = 1.-smoothstep(.07,.28,UV.y);
	float rails = smoothstep(.21,.38,abs(p.x));
	col = mix(col,ink,.10+.22*edge+.24*header);
	float footer = smoothstep(.45,.82,UV.y)*(1.-smoothstep(.14,.43,UV.x));
	col = mix(col,ink,.62*footer*(1.-library));
	col = mix(col,ink,library*(.27+.52*rails));
	if (armory) {
		// A dimmed inspection grid keeps silhouettes and grip markers legible.
		vec2 cell = p*15.;
		vec2 line = abs(fract(cell+.5)-.5)/max(fwidth(cell),vec2(.001));
		float grid = 1.-smoothstep(.0,1.,min(line.x,line.y));
		float cross = (1.-smoothstep(2.,4.,max(line.x,line.y)))*grid;
		float light = exp(-4.*dot(p,p));
		col = mix(col,ink,.86) + vec3(.05,.16,.20)*light;
		col += vec3(.28,.74,.8)*(.075*grid+.25*cross)*(.18+.82*light);
	}
	COLOR = vec4(col,1.);
}
