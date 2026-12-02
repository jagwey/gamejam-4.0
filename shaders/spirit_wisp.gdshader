shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform sampler2D flame_tex : source_color, filter_linear_mipmap;
uniform vec4 wisp_color : source_color = vec4(1.0, 0.88, 0.42, 1.0);
uniform float intensity = 1.65;
uniform float pulse_phase = 0.0;

void vertex() {
	// True view-aligned billboard keeping uniform scale cleanly
	mat4 mv = mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0)
	);
	vec3 view_pos = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = (mv * vec4(VERTEX, 1.0)).xyz + view_pos;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float t = TIME + pulse_phase;
	vec2 uv = UV;
	float rise_mask = smoothstep(0.9, 0.15, uv.y);
	uv.x += sin(uv.y * 8.5 - t * 3.6) * 0.045 * rise_mask;
	uv.y += cos(uv.x * 6.0 - t * 2.4) * 0.018 * rise_mask;

	float mask = texture(flame_tex, uv).a;
	// Ethereal inner hot core blending into soft colored aura
	float pulse = 0.88 + 0.12 * sin(t * 2.8);
	float core = smoothstep(0.65, 0.96, mask);
	vec3 col = mix(wisp_color.rgb, vec3(1.0, 0.99, 0.96), core * 0.68);
	ALBEDO = col * intensity * pulse;
	ALPHA = clamp(mask * wisp_color.a * pulse, 0.0, 1.0);
}
