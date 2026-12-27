shader_type spatial;
// Wet paving with moss and puddles, in world space so every piece of ground matches.
#include "res://3d/visuals/noise.gdshaderinc"

uniform vec3 stone : source_color = vec3(0.30, 0.29, 0.31);
uniform vec3 moss : source_color = vec3(0.13, 0.25, 0.13);
uniform float tile = 1.0;
uniform vec3 sky : source_color = vec3(0.30, 0.42, 0.62);
uniform float puddles : hint_range(0.0, 1.0) = 0.47;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 at = world.xz;
	vec2 cell = at / tile;
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 edge = abs(fract(cell) - 0.5);
	float gap = smoothstep(0.455, 0.485, max(edge.x, edge.y));
	float broad = noise(at * 0.16) * 0.65 + noise(at * 0.7) * 0.35;
	float green = smoothstep(0.55, 0.72, noise(at * 0.35 + 40.0) * 0.7 + noise(at * 2.3) * 0.3);
	float water = smoothstep(1.0 - puddles, 1.03 - puddles, broad);
	vec3 color = stone * (0.78 + 0.4 * hash(floor(cell)));
	color = mix(color, stone * 0.35, gap);
	color = mix(color, moss, max(green, gap * 0.6) * (1.0 - water));
	ALBEDO = mix(color, vec3(0.018, 0.03, 0.045), water * 0.85);
	// The whole pavement is damp: it shines a little under the lamps.
	ROUGHNESS = mix(0.42 + 0.35 * noise(at * 1.7), 0.03, water);
	// Sky seen in the water, broken by slow ripples.
	float ripple = noise(at * vec2(1.2, 4.0) + vec2(TIME * 0.25, TIME * 0.1));
	EMISSION = sky * water * (0.1 + 0.22 * smoothstep(0.45, 0.9, ripple));
	SPECULAR = mix(0.45, 0.8, water);
}
