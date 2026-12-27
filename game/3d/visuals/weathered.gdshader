shader_type spatial;
// Old, damp plaster: stains, bare bricks, moss near the ground. World space, so no textures are needed.

uniform vec3 paint : source_color = vec3(0.5);

varying vec3 world;
varying vec3 side;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float layers(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.27 + noise(p * 4.3 + 3.0) * 0.15 + noise(p * 9.1) * 0.08;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 facing = abs(side);
	vec2 at = facing.y > 0.6 ? world.xz : (facing.x > facing.z ? world.zy : world.xy);
	float is_wall = 1.0 - step(0.6, facing.y);
	float broad = layers(at * 0.55);
	float fine = layers(at * 3.0 + 11.0);
	float streak = layers(vec2(at.x * 2.6, at.y * 0.22)) * is_wall;

	vec3 color = paint * (0.72 + 0.5 * fine) * mix(1.0, 0.55, smoothstep(0.45, 0.75, streak));
	float height = fine * 0.35;

	vec2 brick = vec2(at.x / 0.34, at.y / 0.13);
	brick.x += 0.5 * mod(floor(brick.y), 2.0);
	vec2 joint = abs(fract(brick) - 0.5);
	float mortar = smoothstep(0.40, 0.47, max(joint.x * 1.05, joint.y));
	float bare = smoothstep(0.615, 0.64, broad) * is_wall;
	vec3 clay = mix(vec3(0.34, 0.15, 0.1) * (0.7 + 0.6 * hash(floor(brick))), vec3(0.2, 0.19, 0.18), mortar);
	color = mix(color, clay, bare);
	height -= bare * (0.5 + 0.5 * mortar);

	float damp = is_wall * (1.0 - smoothstep(0.1, 1.5 + broad, world.y));
	float moss = max(damp * smoothstep(0.35, 0.6, fine), (1.0 - is_wall) * smoothstep(0.42, 0.58, broad));
	color = mix(color * (1.0 - 0.4 * damp), vec3(0.07, 0.14, 0.05) * (0.7 + fine), moss * 0.85);

	// Relief from the height, without a normal map.
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float area = dot(dx, r1);
	vec3 slope = sign(area) * (dFdx(height) * r1 + dFdy(height) * r2) * 0.05;
	NORMAL = normalize(abs(area) * NORMAL - slope);

	ALBEDO = color;
	ROUGHNESS = mix(0.85, 0.38, clamp(damp + streak * 0.5, 0.0, 1.0));
	SPECULAR = 0.4;
}
