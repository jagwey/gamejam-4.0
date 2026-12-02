shader_type spatial;
render_mode depth_prepass_alpha, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D hero_tex : source_color, filter_linear_mipmap;
uniform float flip_x = 1.0;
uniform float tail_sway = 1.0;
uniform float move_lean = 0.0;
uniform float overhead_blend = 0.0;
uniform float attack_flash = 0.0;
uniform float ember_warmth = 0.0;
uniform float wind_ghost_alpha = 1.0;
uniform vec4 tint_color : source_color = vec4(1.0);

void vertex() {
	vec3 scl = vec3(
		length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz)
	);
	vec3 cam_right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 cam_up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 flat_right = vec3(cam_right.x, 0.0, cam_right.z);
	if (length(flat_right) < 0.001) {
		flat_right = vec3(1.0, 0.0, 0.0);
	} else {
		flat_right = normalize(flat_right);
	}

	vec3 r_dir = normalize(mix(flat_right, cam_right, clamp(overhead_blend, 0.0, 1.0)));
	vec3 u_dir = normalize(mix(vec3(0.0, 1.0, 0.0), cam_up, clamp(overhead_blend, 0.0, 1.0)));
	vec3 f_dir = normalize(cross(r_dir, u_dir));

	mat4 bb_model = mat4(
		vec4(r_dir * scl.x, 0.0),
		vec4(u_dir * scl.y, 0.0),
		vec4(f_dir * scl.z, 0.0),
		MODEL_MATRIX[3]
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb_model;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV;
	if (flip_x < 0.0) {
		uv.x = 1.0 - uv.x;
	}

	// Ethereal floating ghost-tail ripple below waist (UV.y near 1.0 is bottom tip of tail)
	float tail_w = smoothstep(0.58, 0.96, uv.y);
	float wave = sin(uv.y * 9.5 - TIME * 4.2) * 0.026 * tail_sway * tail_w;
	uv.x += wave + move_lean * 0.065 * tail_w * (-flip_x);
	uv = clamp(uv, vec2(0.002), vec2(0.998));

	vec4 tex = texture(hero_tex, uv);
	if (tex.a < 0.08) {
		discard;
	}
	// Softly taper ghost-tail lower translucency for weightless spirit look
	float edge_alpha = mix(1.0, 0.88, tail_w);
	float alpha = clamp(tex.a * tint_color.a * edge_alpha * clamp(wind_ghost_alpha, 0.0, 1.0), 0.0, 1.0);

	// Dynamic ember scar glow: ash gray on regret (-1), warm orange default (0), bright gold on redemption (+1)
	float ember_mask = smoothstep(0.24, 0.56, tex.r - tex.b) * smoothstep(0.25, 0.7, tex.r);
	float ew = clamp(ember_warmth, -1.0, 1.0);
	vec3 ash_ember = vec3(0.45, 0.36, 0.44);
	vec3 base_ember = vec3(1.0, 0.48, 0.14);
	vec3 gold_ember = vec3(1.0, 0.88, 0.42);
	vec3 ember_col = ew < 0.0 ? mix(base_ember, ash_ember, -ew) : mix(base_ember, gold_ember, ew);
	float ember_strength = ew < 0.0 ? mix(0.85, 0.32, -ew) : mix(0.85, 1.65, ew);

	vec3 col = tex.rgb * tint_color.rgb;
	col = mix(col, vec3(0.66, 0.90, 1.0), (1.0 - clamp(wind_ghost_alpha, 0.0, 1.0)) * 0.45);
	col = mix(col, vec3(0.84, 0.95, 1.0), clamp(attack_flash, 0.0, 1.0) * 0.45);

	ALBEDO = col;
	EMISSION = col * 0.14 + ember_col * (ember_mask * ember_strength) + vec3(0.75, 0.92, 1.0) * (attack_flash * 0.95);
	ALPHA = alpha;
	ROUGHNESS = 0.72;
}
