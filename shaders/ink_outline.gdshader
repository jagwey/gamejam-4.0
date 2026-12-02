shader_type spatial;
render_mode cull_front, unshaded;

uniform vec4 outline_color : source_color = vec4(0.141, 0.094, 0.086, 1.0);
uniform float thickness = 0.014;

void vertex() {
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = clamp(length(cam_pos - w_pos), 1.5, 28.0);
	float scaled_t = thickness * clamp(dist / 7.5, 0.72, 1.45);
	VERTEX += NORMAL * scaled_t;
}

void fragment() {
	ALBEDO = outline_color.rgb;
	ALPHA = outline_color.a;
}
