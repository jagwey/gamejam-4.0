shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ring_color : source_color = vec4(0.95, 0.85, 0.55, 0.9);
uniform vec4 inner_color : source_color = vec4(0.66, 0.78, 0.91, 0.45);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0;
	float r = length(p);
	float target = mix(0.08, 0.92, progress);
	float thickness = mix(0.14, 0.045, progress);

	float ring = exp(-pow((r - target) / thickness, 2.0));
	float trail = exp(-pow((r - target * 0.72) / (thickness * 1.4), 2.0)) * 0.55;
	float angle = atan(p.y, p.x);
	float shimmer = 0.85 + 0.15 * sin(angle * 6.0 + progress * 10.0);

	float fade = (1.0 - smoothstep(0.55, 1.0, progress)) * (1.0 - smoothstep(0.85, 1.0, r));
	vec3 col = mix(inner_color.rgb, ring_color.rgb, clamp(ring, 0.0, 1.0));
	float alpha = clamp((ring * ring_color.a + trail * inner_color.a) * shimmer * fade, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
