shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec3 uv_scale = vec3(1.0, 1.0, 1.0);
uniform vec3 shadow_tint : source_color = vec3(0.58, 0.50, 0.60);
uniform float emission_energy = 0.0;
uniform vec3 emission_color : source_color = vec3(0.0);
// v3.4.1 per-material tone controls (defaults keep the original look)
uniform float saturation : hint_range(0.0, 1.5) = 1.0;
uniform float light_gain : hint_range(0.0, 2.0) = 1.0;

varying vec2 v_uv;

void vertex() {
	v_uv = UV * uv_scale.xy;
}

void fragment() {
	vec4 tex = texture(albedo_tex, v_uv);
	vec3 col = tex.rgb * albedo_color.rgb;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	ALBEDO = mix(vec3(luma), col, saturation);
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	EMISSION = emission_color * emission_energy;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float cel = smoothstep(0.04, 0.16, ndl * ATTENUATION);
	vec3 band = mix(shadow_tint, vec3(1.0), cel);
	DIFFUSE_LIGHT += ALBEDO * band * LIGHT_COLOR * 0.88 * light_gain;
}
