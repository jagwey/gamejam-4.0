shader_type canvas_item;

uniform vec4 mood_tint : source_color = vec4(1.0, 0.98, 0.95, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.5) = 0.42;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.58;
uniform float grain_strength : hint_range(0.0, 0.15) = 0.022;
uniform float pulse_amount : hint_range(0.0, 0.6) = 0.0;
uniform vec4 pulse_color : source_color = vec4(0.9, 0.35, 0.25, 1.0);

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered * vec2(1.15, 0.95));
	float vig = smoothstep(0.32, 0.32 + vignette_softness, dist) * vignette_strength;

	// Subtle animated film grain
	float n = hash12(uv * vec2(1920.0, 1080.0) + fract(TIME * 17.3) * 120.0) - 0.5;
	float grain = n * grain_strength;

	vec3 edge_col = mix(vec3(0.02, 0.02, 0.04), pulse_color.rgb, pulse_amount * 0.65);
	vec3 tint_shift = (vec3(1.0) - mood_tint.rgb) * 0.35;
	vec3 col = mix(edge_col, tint_shift, 0.18) + vec3(grain);

	float alpha = clamp(vig + pulse_amount * smoothstep(0.2, 0.78, dist) * 0.45 + abs(grain) * 0.4, 0.0, 0.92);
	COLOR = vec4(col, alpha);
}
