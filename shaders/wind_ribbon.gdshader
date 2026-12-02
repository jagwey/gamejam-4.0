shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D brush_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 core_color : source_color = vec4(0.957, 0.937, 0.902, 1.0);
uniform vec4 edge_color : source_color = vec4(0.588, 0.753, 0.847, 1.0);
uniform vec4 ink_color : source_color = vec4(0.141, 0.094, 0.086, 1.0);
uniform float flow_speed = 3.2;
uniform float intensity = 1.05;
uniform float fade_alpha = 1.0;

void fragment() {
	float b1 = texture(brush_tex, vec2(UV.x * 1.25 - TIME * flow_speed * 0.36, UV.y)).a;
	float b2 = texture(brush_tex, vec2(UV.x * 0.82 - TIME * flow_speed * 0.22 + 0.41, 1.0 - UV.y)).a;
	float brush = clamp(b1 * 1.02 + b2 * 0.44, 0.0, 1.0);

	float edge_dist = abs(UV.y * 2.0 - 1.0);
	float across = pow(clamp(1.0 - edge_dist, 0.0, 1.0), 1.25);
	float along = smoothstep(0.0, 0.06, UV.x) * pow(1.0 - clamp(UV.x, 0.0, 1.0), 1.10);

	// Delicate warm espresso ink contour whisper along outermost painted ribbon borders
	float rim_ink = smoothstep(0.68, 0.88, edge_dist) * (1.0 - smoothstep(0.88, 0.99, edge_dist)) * brush;
	vec3 cel_col = mix(edge_color.rgb, core_color.rgb, clamp(brush * 0.62 + across * 0.42, 0.0, 1.0));
	vec3 col = mix(cel_col * intensity, ink_color.rgb, rim_ink * 0.72);
	float alpha = clamp((brush * 0.84 + across * 0.14) * along * fade_alpha, 0.0, 0.94);

	ALBEDO = col;
	ALPHA = alpha;
}
