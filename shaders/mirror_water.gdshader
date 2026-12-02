shader_type spatial;
render_mode blend_mix, specular_schlick_ggx;

uniform vec4 deep_color : source_color = vec4(0.015, 0.024, 0.055, 0.95);
uniform vec4 rim_color : source_color = vec4(0.28, 0.56, 0.88, 1.0);

void fragment() {
	vec2 p = UV * 10.0;
	float r1 = sin(p.x * 1.4 + TIME * 1.3) * cos(p.y * 1.7 - TIME * 1.1);
	float r2 = sin((p.x + p.y) * 2.3 - TIME * 1.8) * 0.5;
	vec3 ripple_n = normalize(vec3((r1 + r2) * 0.045, (r2 - r1) * 0.045, 1.0));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(ripple_n, 0.0)).xyz, 0.25));

	float fresnel = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_color.rgb, rim_color.rgb * 0.45, fresnel * 0.55);
	METALLIC = 0.35;
	ROUGHNESS = 0.08 + 0.03 * abs(r1);
	EMISSION = rim_color.rgb * (fresnel * 0.35 + max(0.0, r1) * 0.03);
	ALPHA = deep_color.a;
}
