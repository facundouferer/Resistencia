// Dark, slow water with moving glints. It hides what is below, unless it is CLEAR.
uniform vec3 deep : source_color = vec3(0.035, 0.11, 0.13);
uniform vec3 shallow : source_color = vec3(0.10, 0.24, 0.24);
varying vec3 place;

float ripple(vec2 at, float time) {
	return sin(at.x * 1.7 + time * 0.8) + sin(at.y * 2.3 - time * 0.6) + sin((at.x + at.y) * 3.1 + time * 1.3) * 0.5;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float here = ripple(place.xz, TIME);
	vec2 slope = vec2(ripple(place.xz + vec2(0.05, 0.0), TIME) - here, ripple(place.xz + vec2(0.0, 0.05), TIME) - here);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-slope.x * 0.9, 1.0, -slope.y * 0.9)), 0.0)).xyz);
	ALBEDO = mix(deep, shallow, smoothstep(-2.0, 2.5, here));
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
#ifdef CLEAR
	ALPHA = 0.62;
#endif
}
