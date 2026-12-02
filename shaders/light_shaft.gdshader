shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 ray_color : source_color = vec4(1.0, 0.88, 0.54, 1.0);
uniform float max_alpha = 0.11;

void fragment() {
	// Soft view-angle Fresnel edge falloff so cylinders never look like sharp polygons
	float ndotv = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float edge_fade = pow(clamp(ndotv, 0.0, 1.0), 2.2);

	// Smooth top & bottom longitudinal attenuation
	float vert_fade = smoothstep(0.0, 0.28, UV.y) * smoothstep(1.0, 0.42, UV.y);

	// Distance-from-camera fade so approaching the beam never blocks sightlines
	float cam_dist = length(VERTEX);
	float near_fade = smoothstep(2.4, 6.2, cam_dist);

	float shimmer = 0.92 + 0.08 * sin(TIME * 1.4 + UV.x * 6.28318);
	float a = clamp(edge_fade * vert_fade * near_fade * max_alpha * shimmer * ray_color.a, 0.0, 0.22);

	ALBEDO = ray_color.rgb * 1.15;
	ALPHA = a;
}
