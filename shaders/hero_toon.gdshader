shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_back;
// v3.4 3D cel-shaded spirit hero: flat toon bands + optional face decal projected
// onto the front of the head sphere (object space, so it turns with the head 360°).

uniform vec4 albedo_color : source_color = vec4(1.0);
uniform vec3 shadow_tint : source_color = vec3(0.62, 0.52, 0.60);
uniform bool use_face = false;
uniform sampler2D face_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 face_rect = vec4(0.0, -0.02, 0.36, 0.34); // center xy, half-size xy (object space)
uniform float ember_warmth = 0.0;   // -1 ash .. +1 gold (moral state)
uniform float attack_flash = 0.0;
uniform float ghost = 0.0;          // wind form: pale spirit glow
uniform float light_scale = 1.0;    // dimmed inside brightly-lit memory rooms

varying vec3 v_obj;
varying vec3 v_obj_n;

void vertex() {
	v_obj = VERTEX;
	v_obj_n = NORMAL;
}

void fragment() {
	vec3 col = albedo_color.rgb;
	if (use_face && v_obj_n.z > 0.15) {
		vec2 uv = vec2(0.5 + (v_obj.x - face_rect.x) / (2.0 * face_rect.z),
				0.5 - (v_obj.y - face_rect.y) / (2.0 * face_rect.w));
		if (uv.x > 0.0 && uv.x < 1.0 && uv.y > 0.0 && uv.y < 1.0) {
			vec4 f = texture(face_tex, uv);
			col = mix(col, f.rgb, f.a * smoothstep(0.15, 0.45, v_obj_n.z));
		}
	}
	vec3 warm = mix(vec3(0.55, 0.58, 0.68), vec3(1.0, 0.86, 0.52), ember_warmth * 0.5 + 0.5);
	col = mix(col, col * warm * 1.15, abs(ember_warmth) * 0.18);
	col = mix(col, vec3(0.80, 0.90, 1.0), ghost * 0.55);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(1.0, 0.86, 0.55) * attack_flash * 0.6 + vec3(0.65, 0.82, 1.0) * (ghost * 0.55 + rim * 0.10);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float cel = smoothstep(0.02, 0.10, ndl * ATTENUATION);
	vec3 band = mix(shadow_tint, vec3(1.0), cel);
	// honour omni/spot distance falloff so stacked room lights don't blow out the face
	float falloff = mix(0.22, 1.0, clamp(ATTENUATION, 0.0, 1.0));
	DIFFUSE_LIGHT += ALBEDO * band * LIGHT_COLOR * 0.82 * falloff * light_scale;
}
