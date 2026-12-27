// Stains drawn by tools/noise.py. Reading them costs much less than calculating them.
uniform sampler2D stains : hint_default_black, filter_linear_mipmap, repeat_enable;

// The picture repeats every 32 metres of `p`. Each value uses two channels, high and low.
const float CELLS = 32.0;
const vec2 JOIN = vec2(256.0, 1.0) / 257.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	return dot(texture(stains, p / CELLS).ba, JOIN);
}

// Four layers of noise added together, from big to small.
float layers(vec2 p) {
	return dot(texture(stains, p / CELLS).rg, JOIN);
}
