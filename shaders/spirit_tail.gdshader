shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back, depth_draw_always;
// v3.4 swaying 3D ghost tail: lower body fades out like a spirit, ink rim instead of hull outline.

uniform float light_scale = 1.0;
uniform vec4 tail_color : source_color = vec4(0.93, 0.86, 0.88, 1.0);
uniform vec4 ink_color : source_color = vec4(0.141, 0.094, 0.086, 1.0);
uniform float half_height = 0.45;
uniform float sway = 1.0;
uniform float lean = 0.0;
uniform float ghost = 0.0;
uniform float ember_warmth = 0.0;

varying float v_k; // 0 top (waist) .. 1 tip

void vertex() {
	float k = clamp((half_height - VERTEX.y) / (2.0 * half_height), 0.0, 1.0);
	v_k = k;
	float kk = k * k;
	VERTEX.x += sin(TIME * 2.3 + k * 3.2) * 0.13 * kk * sway;
	VERTEX.z += (cos(TIME * 1.7 + k * 2.6) * 0.06 * sway - lean * 0.34) * kk;
}

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 base = tail_color.rgb;
	base = mix(base, base * vec3(1.05, 0.92, 0.78), max(ember_warmth, 0.0) * 0.25);
	base = mix(base, vec3(0.80, 0.90, 1.0), ghost * 0.5);
	float ink = smoothstep(0.62, 0.86, rim) * (1.0 - v_k * 0.6);
	ALBEDO = mix(base, ink_color.rgb, ink);
	EMISSION = vec3(0.70, 0.80, 1.0) * (0.10 + ghost * 0.4) * (1.0 - ink);
	ALPHA = clamp((1.0 - smoothstep(0.35, 1.0, v_k)) * (0.92 - ghost * 0.35), 0.0, 1.0);
	ROUGHNESS = 1.0;
}

void light() {
	float cel = smoothstep(0.02, 0.10, dot(NORMAL, LIGHT) * ATTENUATION);
	DIFFUSE_LIGHT += ALBEDO * mix(vec3(0.70, 0.64, 0.74), vec3(1.0), cel) * LIGHT_COLOR * 0.78 * mix(0.22, 1.0, clamp(ATTENUATION, 0.0, 1.0)) * light_scale;
}
