shader_type canvas_item;

uniform float pulse : hint_range(0.0, 1.0) = 0.0;
uniform int color_mode : hint_enum("Original", "Negative", "Monochrome", "Terminal", "Vaporwave", "RGB damage", "Dither", "VHS tracking") = 0;
uniform int atlas_columns = 1;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float columns = float(atlas_columns);
	float column = floor(UV.x * columns);
	float left = column / columns + TEXTURE_PIXEL_SIZE.x * 0.5;
	float right = (column + 1.0) / columns - TEXTURE_PIXEL_SIZE.x * 0.5;
	float field = floor(TIME * 14.0);
	float band = step(0.69, fract(floor(UV.y * 24.0) * 0.618 + field * 0.37));
	float damage = max(pulse, color_mode == 5 ? 0.23 : 0.0);
	float tracking = color_mode == 7 ? 1.0 - smoothstep(0.0, 0.06, fract(UV.y - TIME * 0.37)) : 0.0;
	float shift = max(TEXTURE_PIXEL_SIZE.x, 0.003 / columns) * damage * (band * 10.0 - 2.0);
	shift += tracking * 0.043 * sin(floor(UV.y * 170.0));
	vec2 source_uv = UV;
	if (color_mode == 6) {
		vec2 grid = vec2(56.0, 40.0);
		source_uv = (floor(UV * grid) + 0.5) / grid;
	}
	vec2 uv = vec2(clamp(source_uv.x + shift, left, right), source_uv.y);
	vec4 sample_color = texture(TEXTURE, uv);
	float split = max(TEXTURE_PIXEL_SIZE.x, 0.003 / columns) * 2.0 * damage + tracking * 0.009;
	vec3 rgb = vec3(
		texture(TEXTURE, vec2(clamp(uv.x + split, left, right), uv.y)).r,
		sample_color.g,
		texture(TEXTURE, vec2(clamp(uv.x - split, left, right), uv.y)).b
	);
	float luminance = dot(rgb, vec3(0.299, 0.587, 0.114));

	if (color_mode == 1) {
		rgb = 1.0 - rgb;
	} else if (color_mode == 2) {
		rgb = vec3(luminance);
	} else if (color_mode == 3) {
		rgb = mix(vec3(0.025, 0.10, 0.08), vec3(0.54, 1.0, 0.68), luminance);
		rgb *= 0.90 + 0.10 * step(0.5, fract(UV.y * 70.0));
	} else if (color_mode == 4) {
		rgb = mix(vec3(0.10, 0.06, 0.27), vec3(1.0, 0.60, 0.90), luminance);
	} else if (color_mode == 6) {
		float checker = mod(floor(UV.x * 112.0) + floor(UV.y * 80.0), 2.0);
		rgb = floor(clamp(rgb * 4.0 + checker * 0.55, vec3(0.0), vec3(4.0))) / 4.0;
	} else if (color_mode == 7) {
		float grain = fract(sin(dot(floor(FRAGCOORD.xy) + field, vec2(12.9898, 78.233))) * 43758.5453);
		rgb += (grain - 0.5) * (0.07 + 0.27 * tracking);
	}
	COLOR = vec4(rgb, sample_color.a) * tint;
}

