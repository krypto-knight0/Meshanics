shader_type sky;

float hash(vec2 p) {
	return fract(52.982 * fract(dot(p, vec2(0.06711, 0.005837))));
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y,0.);
	vec3 air = mix(vec3(.99,.82,.68),vec3(.36,.72,.9),smoothstep(.0,.38,h));
	air = mix(air,vec3(.055,.22,.48),smoothstep(.21,.86,h));
	vec3 sun = normalize(vec3(-.55,.61,.46));
	air += vec3(.95,.77,.53)*pow(max(dot(d,sun),0.),25.);
	vec3 planet = normalize(vec3(.43,.37,-1.));
	float r = length(d-planet);
	float rim = smoothstep(.118,.159,r);
	vec3 moon = mix(vec3(.51,.69,.86),vec3(1.,.96,.88),.6*rim+.4*smoothstep(.32,.48,h));
	air = mix(air,moon, (1.-smoothstep(.157,.159,r))*.86);
	vec2 p = d.xz/max(.08,h)*vec2(1.7,4.);
	float bands = .61*noise(p)+.26*noise(2.4*p)+.13*noise(5.2*p);
	air = mix(air,vec3(1.,.947,.899),smoothstep(.54,.73,bands)*.69*smoothstep(.1,.26,h));
	COLOR = air;
}
