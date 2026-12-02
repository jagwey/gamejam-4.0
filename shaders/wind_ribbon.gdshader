shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform sampler2D brush_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 core_color : source_color = vec4(0.86, 0.97, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.36, 0.80, 1.0, 1.0);
uniform float flow_speed = 4.5;
uniform float intensity = 2.1;
uniform float fade_alpha = 1.0;

void fragment() {
	float b1 = texture(brush_tex, vec2(UV.x * 1.35 - TIME * flow_speed * 0.42, UV.y)).a;
	float b2 = texture(brush_tex, vec2(UV.x * 0.88 - TIME * flow_speed * 0.26 + 0.41, 1.0 - UV.y)).a;
	float brush = clamp(b1 * 1.05 + b2 * 0.50, 0.0, 1.0);

	float across = pow(clamp(1.0 - abs(UV.y * 2.0 - 1.0), 0.0, 1.0), 1.4);
	float along = smoothstep(0.0, 0.05, UV.x) * pow(1.0 - clamp(UV.x, 0.0, 1.0), 1.15);

	vec3 col = mix(edge_color.rgb, core_color.rgb, clamp(brush * 0.72 + across * 0.35, 0.0, 1.0));
	float alpha = clamp((brush * 0.92 + across * 0.16) * along * fade_alpha, 0.0, 1.0);

	ALBEDO = col * intensity * (0.72 + brush * 0.65);
	ALPHA = alpha;
}
