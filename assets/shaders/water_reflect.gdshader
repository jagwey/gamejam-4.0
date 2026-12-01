shader_type canvas_item;

uniform vec4 water_color : source_color = vec4(0.03, 0.04, 0.07, 0.92);
uniform vec4 shimmer_color : source_color = vec4(0.85, 0.76, 0.52, 0.22);
uniform float ripple_speed : hint_range(0.2, 4.0) = 1.4;

void fragment() {
	vec2 uv = UV;
	float wave1 = sin(uv.x * 28.0 + TIME * ripple_speed + uv.y * 12.0);
	float wave2 = cos(uv.x * 46.0 - TIME * ripple_speed * 0.8 + uv.y * 22.0);
	float crest = smoothstep(0.72, 1.0, (wave1 + wave2) * 0.5);

	float edge_x = smoothstep(0.0, 0.14, uv.x) * (1.0 - smoothstep(0.86, 1.0, uv.x));
	float edge_y = smoothstep(0.0, 0.22, uv.y) * (1.0 - smoothstep(0.78, 1.0, uv.y));
	float mask = edge_x * edge_y;

	vec3 col = mix(water_color.rgb, shimmer_color.rgb, crest * shimmer_color.a);
	float alpha = water_color.a * mask;
	COLOR = vec4(col, alpha);
}
