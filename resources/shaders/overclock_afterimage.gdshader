shader_type canvas_item;

varying vec4 trail_color;

void vertex() {
	trail_color = COLOR;
}

void fragment() {
	vec4 frame = texture(TEXTURE, UV);
	float detail = dot(frame.rgb, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(trail_color.rgb * (0.50 + detail * 0.50), frame.a * trail_color.a);
}
