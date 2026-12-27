shader_type spatial;
render_mode cull_disabled;
// Leaves and grass that sway. The colour of each one comes from its instance.

uniform float sway = 0.06;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.4 + at.x * 0.7 + at.z * 0.9) + 0.4 * sin(TIME * 3.7 + at.x * 2.0);
	VERTEX.x += wind * sway * UV.y;
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.7 + 0.5 * UV.y);
	ROUGHNESS = 0.55;
	BACKLIGHT = COLOR.rgb * 0.6;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
