shader_type canvas_item;

uniform float tracking : hint_range(0.0, 1.0) = 0.0;
uniform float overclock : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D daylight_lut : filter_linear, repeat_disable;
uniform sampler2D dusk_lut : filter_linear, repeat_disable;
uniform float dusk_mix : hint_range(0.0, 1.0) = 0.0;
uniform float slow_amount : hint_range(0.0, 1.0) = 0.0;

const float LUT_SIZE = 32.0;

vec3 grade(sampler2D lut, vec3 color) {
	vec3 index = clamp(color, vec3(0.0), vec3(1.0)) * (LUT_SIZE - 1.0);
	float lower_slice = floor(index.b);
	float upper_slice = min(lower_slice + 1.0, LUT_SIZE - 1.0);
	// Each horizontal tile stores one blue slice, with red on X and green on Y.
	vec2 texel = vec2(1.0 / (LUT_SIZE * LUT_SIZE), 1.0 / LUT_SIZE);
	vec2 uv = (index.rg + vec2(0.5)) * texel;
	vec3 lower = texture(lut, uv + vec2(lower_slice / LUT_SIZE, 0.0)).rgb;
	vec3 upper = texture(lut, uv + vec2(upper_slice / LUT_SIZE, 0.0)).rgb;
	return mix(lower, upper, fract(index.b));
}

float noise(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float line = floor(FRAGCOORD.y);
	float field = floor(TIME * 18.0);
	float seam = fract(UV.y * 1.1 - TIME * 0.29);
	float tear = (1.0 - smoothstep(0.0, 0.027 + 0.02 * overclock, seam)) * max(tracking, 0.48 * overclock);
	float wobble = sin(line * 0.055 + TIME * 2.6) * 0.0007;
	float shift = wobble + tear * 0.016 * sign(sin(line * 1.9));
	vec2 uv = UV + vec2(shift, 0.0);
	float split = 0.0009 + tear * 0.004;
	vec3 rgb = vec3(texture(TEXTURE, uv + vec2(split, 0.0)).r,
		texture(TEXTURE, uv).g, texture(TEXTURE, uv - vec2(split, 0.0)).b);
	float grade_mix = mix(dusk_mix, 1.0, slow_amount);
	rgb = mix(grade(daylight_lut, rgb), grade(dusk_lut, rgb), grade_mix);
	rgb *= mix(vec3(1.0), vec3(0.82, 0.99, 1.12), slow_amount);
	float scanline = 1.0 - (0.10 + 0.08 * overclock) * step(0.67, fract(line / 3.0));
	float grain = noise(vec2(floor(FRAGCOORD.x / 2.0) + field * 13.0, line));
	COLOR = vec4(rgb * scanline + (grain - 0.5) * (0.037 + tear * 0.14), 1.0);
}
