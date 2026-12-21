shader_type spatial;
render_mode unshaded, shadows_disabled;
// Céu de anime ao entardecer: degradê, estrelas e bancos de nuvem em camadas.
uniform vec4 c0 : source_color = vec4(0.42, 0.46, 0.90, 1.0);
uniform vec4 c1 : source_color = vec4(0.79, 0.62, 0.95, 1.0);
uniform vec4 c2 : source_color = vec4(1.0, 0.69, 0.77, 1.0);
uniform vec4 c3 : source_color = vec4(1.0, 0.86, 0.70, 1.0);
float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
// 1 dentro da nuvem; edge devolve a altura acima da borda para sombrear
float bank(vec2 p, float base, float cell, float seed, out float lit) {
	float inside = 0.0; lit = 0.0; float i0 = floor(p.x / cell);
	for (int k = -2; k <= 2; k++) {
		float i = i0 + float(k); float r = cell * mix(0.55, 1.25, h(i + seed));
		vec2 c = vec2((i + 0.5 + (h(i * 3.1 + seed) - 0.5) * 0.5) * cell, base + cell * 0.45 * sin(i * 0.9 + seed));
		vec2 q = p - c; q.y = max(q.y, 0.0); float d = length(q) - r;
		float a = smoothstep(0.004, -0.004, d);
		if (a > 0.0) { inside = max(inside, a); vec2 n = (p - c) / r; lit = max(lit, a * smoothstep(-0.15, 0.95, n.y * 0.9 - n.x * 0.35)); }
	}
	return inside;
}
void fragment() {
	float asp = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y; vec2 p = vec2(SCREEN_UV.x * asp, 1.0 - SCREEN_UV.y);
	vec3 col = mix(c3.rgb, c2.rgb, smoothstep(0.05, 0.38, p.y)); col = mix(col, c1.rgb, smoothstep(0.32, 0.68, p.y)); col = mix(col, c0.rgb, smoothstep(0.62, 1.0, p.y));
	vec2 g = p * 15.0; vec2 id = floor(g); float s = h(id.x * 7.3 + id.y * 31.7); vec2 sp = fract(g) - 0.5 - (vec2(h(s * 9.0), h(s * 17.0)) - 0.5) * 0.6;
	float tw = 0.55 + 0.45 * sin(TIME * (1.0 + s * 2.0) + s * 40.0); float star = 0.010 / (abs(sp.x) * 9.0 * abs(sp.y) * 9.0 + 0.012 + dot(sp, sp) * 1.6);
	col += vec3(1.0, 0.95, 0.9) * clamp(star - 0.12, 0.0, 1.0) * step(0.80, s) * tw * smoothstep(0.52, 0.85, p.y);
	float lit; float t = TIME * 0.006;
	float a = bank(p + vec2(t, 0.0), 0.36, 0.105, 3.0, lit); col = mix(col, mix(c2.rgb * vec3(0.93, 0.80, 0.98), vec3(1.0, 0.86, 0.90), lit), a * 0.85);
	a = bank(p + vec2(t * 1.9 + 4.0, 0.0), 0.22, 0.13, 11.0, lit); col = mix(col, mix(vec3(0.84, 0.66, 0.90), vec3(1.0, 0.93, 0.93), lit), a * 0.95);
	a = bank(p + vec2(t * 3.4 + 9.0, 0.0), 0.05, 0.16, 27.0, lit); col = mix(col, mix(vec3(0.90, 0.78, 0.96), vec3(1.0, 0.985, 0.97), lit), a);
	ALBEDO = col;
}
