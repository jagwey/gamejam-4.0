shader_type sky;

uniform vec3 zenith_color : source_color = vec3(0.015, 0.022, 0.058);
uniform vec3 horizon_color : source_color = vec3(0.078, 0.112, 0.245);
uniform vec3 mist_color : source_color = vec3(0.22, 0.34, 0.58);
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
	float h_band = exp(-abs(d.y) * 4.5);

	vec3 base = mix(horizon_color, zenith_color, smoothstep(0.45, 0.92, elev));

	// Flowing deep nocturnal nebula / aurora ribbons shifted by moral warmth
	float sw = clamp(sky_warmth, -1.0, 1.0);
	vec3 neb_tint = sw > 0.0 ? mix(mist_color, vec3(0.55, 0.46, 0.28), sw * 0.50) : mix(mist_color, vec3(0.12, 0.14, 0.22), -sw * 0.45);
	vec2 sky_uv = d.xz / (abs(d.y) + 0.35);
	float n1 = noise2(sky_uv * 1.4 + vec2(TIME * 0.012, -TIME * 0.008));
	float n2 = noise2(sky_uv * 2.9 - vec2(TIME * 0.007, TIME * 0.014));
	float neb = smoothstep(0.42, 0.85, n1 * 0.65 + n2 * 0.35) * smoothstep(-0.05, 0.55, d.y);
	base += neb_tint * neb * 0.34;
	base = mix(base, horizon_color * 1.25, h_band * 0.32);
	if (sw < 0.0) {
		base = mix(base, vec3(0.025, 0.030, 0.052), -sw * 0.35);
	}

	// Crisp multi-scale twinkling stars in upper hemisphere
	float sb = clamp(star_boost, 0.35, 2.2);
	if (d.y > -0.1) {
		vec2 grid1 = floor(sky_uv * 48.0);
		float s1 = hash21(grid1);
		if (s1 > 0.986) {
			vec2 cell = fract(sky_uv * 48.0) - 0.5;
			float dist = length(cell);
			float twinkle = 0.65 + 0.35 * sin(TIME * (1.8 + fract(s1 * 71.0) * 2.5) + s1 * 40.0);
			float core = smoothstep(0.28, 0.02, dist) * twinkle * smoothstep(-0.05, 0.25, d.y);
			vec3 scol = mix(vec3(0.75, 0.88, 1.0), vec3(1.0, 0.92, 0.72), clamp(fract(s1 * 33.0) + max(sw, 0.0) * 0.35, 0.0, 1.0));
			base += scol * core * 1.25 * sb;
		}
		vec2 grid2 = floor(sky_uv * 95.0);
		float s2 = hash21(grid2 + vec2(17.3, 9.1));
		if (s2 > 0.992) {
			vec2 cell2 = fract(sky_uv * 95.0) - 0.5;
			float core2 = smoothstep(0.26, 0.03, length(cell2)) * smoothstep(0.0, 0.3, d.y);
			base += vec3(0.82, 0.88, 1.0) * core2 * 0.65 * sb;
		}
	}

	COLOR = base;
}
