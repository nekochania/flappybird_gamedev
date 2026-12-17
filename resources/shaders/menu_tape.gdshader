shader_type canvas_item;
render_mode unshaded;

uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_linear;

float noise(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	float tick = floor(TIME * 18.0);
	float band = fract(uv.y - TIME * 0.18);
	float tear = (1.0 - smoothstep(0.0, 0.014, band)) * step(0.74, noise(vec2(tick, 7.0)));
	uv.x += tear * px.x * 7.0;
	float split = px.x * (1.2 + tear * 2.0);
	vec3 rgb = vec3(texture(frame, uv + vec2(split, 0)).r,
					texture(frame, uv).g, texture(frame, uv - vec2(split, 0)).b);
	float grain = noise(floor(FRAGCOORD.xy / vec2(2.0, 1.0)) + tick);
	float scan = 0.965 + 0.035 * cos(FRAGCOORD.y * 2.0944);
	float radial = clamp(1.0 - length((uv - vec2(0.50, 0.42)) * vec2(1.15, 1.0)), 0.0, 1.0);
	rgb += vec3(0.055, 0.09, 0.22) * radial * radial;
	COLOR = vec4(rgb * scan + (grain - 0.5) * 0.035 + tear * 0.04, 1.0);
}
