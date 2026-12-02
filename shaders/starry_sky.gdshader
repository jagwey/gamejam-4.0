shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.042, 0.036, 0.058);
uniform vec3 horizon_color : source_color = vec3(0.110, 0.098, 0.142);
uniform vec3 mist_color : source_color = vec3(0.24, 0.21, 0.30);
uniform float star_boost = 1.0;
uniform float sky_warmth = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float elev = clamp(d.y * 0.5 + 0.5, 0.0, 1.0);
	float h_band = exp(-abs(d.y) * 4.2);

	vec3 base = mix(horizon_color, zenith_color, smoothstep(0.45, 0.92, elev));

	// Warm charcoal-plum storybook dusk clouds shifted gently by moral choices
	float sw = clamp(sky_warmth, -1.0, 1.0);
	vec3 neb_tint = sw > 0.0 ? mix(mist_color, vec3(0.42, 0.34, 0.24), sw * 0.55) : mix(mist_color, vec3(0.09, 0.08, 0.12), -sw * 0.45);
	vec2 sky_uv = d.xz / (abs(d.y) + 0.35);
	float n1 = noise2(sky_uv * 1.3 + vec2(TIME * 0.008, -TIME * 0.005));
	float n2 = noise2(sky_uv * 2.5 - vec2(TIME * 0.005, TIME * 0.009));
	float neb = smoothstep(0.46, 0.86, n1 * 0.65 + n2 * 0.35) * smoothstep(-0.04, 0.52, d.y);
	base += neb_tint * neb * 0.26;
	base = mix(base, horizon_color * 1.18, h_band * 0.28);
	if (sw < 0.0) {
		base = mix(base, vec3(0.032, 0.028, 0.042), -sw * 0.36);
	}

	// Crisp quiet storybook pinprick stars (no blinding sci-fi glare)
	float sb = clamp(star_boost, 0.40, 1.8);
	if (d.y > -0.05) {
		vec2 grid1 = floor(sky_uv * 52.0);
		float s1 = hash21(grid1);
		if (s1 > 0.988) {
			vec2 cell = fract(sky_uv * 52.0) - 0.5;
			float dist = length(cell);
			float twinkle = 0.72 + 0.28 * sin(TIME * (1.4 + fract(s1 * 71.0) * 1.8) + s1 * 40.0);
			float core = smoothstep(0.24, 0.03, dist) * twinkle * smoothstep(-0.02, 0.24, d.y);
			vec3 scol = mix(vec3(0.78, 0.86, 0.92), vec3(0.98, 0.88, 0.68), clamp(fract(s1 * 33.0) + max(sw, 0.0) * 0.35, 0.0, 1.0));
			base += scol * core * 0.95 * sb;
		}
		vec2 grid2 = floor(sky_uv * 98.0);
		float s2 = hash21(grid2 + vec2(17.3, 9.1));
		if (s2 > 0.993) {
			vec2 cell2 = fract(sky_uv * 98.0) - 0.5;
			float core2 = smoothstep(0.22, 0.03, length(cell2)) * smoothstep(0.0, 0.28, d.y);
			base += vec3(0.88, 0.84, 0.78) * core2 * 0.48 * sb;
		}
	}

	COLOR = base;
}
