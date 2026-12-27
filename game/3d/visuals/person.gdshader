shader_type spatial;
render_mode cull_disabled;
// Skin, hair and clothes with their own colours. The photographic detail is kept.

uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Red skin, green hair, blue clothes.
uniform sampler2D parts : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform bool is_hair = false;
uniform float rough = 0.8;
uniform vec4 skin : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 hair : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec4 clothes : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// Average of the photo in each part, in linear light.
uniform vec3 skin_mean = vec3(0.5);
uniform vec3 hair_mean = vec3(0.1);
uniform vec3 clothes_mean = vec3(0.2);
// Dirt of a drowned city: 0 clean, 1 filthy.
uniform float dirt : hint_range(0.0, 1.0) = 0.25;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 dyed(vec3 color, vec4 dye, vec3 mean) {
	float shade = dot(color, LUMA) / max(dot(mean, LUMA), 0.002);
	return mix(color, dye.rgb * min(shade, 3.0), dye.a);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec4 color = texture(photo, UV);
	vec3 where_is = is_hair ? vec3(0.0, 1.0, 0.0) : texture(parts, UV).rgb;
	vec3 base = color.rgb;
	base = mix(base, base * skin.rgb / max(skin_mean, vec3(0.01)), where_is.r * skin.a);
	base = mix(base, dyed(color.rgb, hair, hair_mean), where_is.g);
	base = mix(base, dyed(color.rgb, clothes, clothes_mean), where_is.b);
	float stain = smoothstep(0.35, 0.8, noise(UV * 9.0) * 0.6 + noise(UV * 31.0) * 0.4);
	base = mix(base, base * vec3(0.42, 0.35, 0.27), stain * dirt * (1.0 - where_is.r * 0.6));
	ALBEDO = base;
	NORMAL_MAP = texture(relief, UV).rgb;
	ROUGHNESS = mix(rough, 0.52, where_is.r);
	SPECULAR = 0.35;
	BACKLIGHT = vec3(0.16, 0.05, 0.03) * where_is.r;
	if (is_hair) {
		ALPHA = color.a;
		ALPHA_SCISSOR_THRESHOLD = 0.45;
	}
}
