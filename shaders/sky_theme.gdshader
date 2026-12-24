shader_type spatial;
render_mode unshaded, shadows_disabled;
// Céu do menu dos temas da lojinha. Medidas em larguras de tela; y conta a partir de baixo.
// O texto do rodapé é escuro e o título das fases é claro: embaixo é sempre claro, em cima nunca.
#include "res://shaders/theme.gdshaderinc"
uniform int style = 1;          // 1 sakura, 2 noite lofi, 3 doceria, 4 espaço, 5 feito para uma pessoa
uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform bool drawn = false;     // tem imagem; sem ela, valem as três cores
uniform vec4 high = vec4(1.0);
uniform vec4 mid = vec4(1.0);
uniform vec4 low = vec4(1.0);
uniform float top = 0.0;        // recorte da tela no alto, em larguras

vec3 sakura(vec2 p, float h) {
	vec3 col = mix(vec3(1.0, 0.72, 0.74), vec3(0.62, 0.78, 0.96), smoothstep(0.55, 1.15, p.y)); col = mix(col, vec3(0.12, 0.34, 0.75), smoothstep(h * 0.62, h, p.y));
	float t = TIME * 0.006, lit;
	float a = bank(p + vec2(t, 0.0), h * 0.78, 0.13, 5.0, lit) * smoothstep(h * 0.60, h * 0.79, p.y); col = mix(col, mix(vec3(0.80, 0.86, 0.98), vec3(1.0), lit), a * 0.8);
	// montanha nevada
	float x = p.x - 0.5; float ridge = 1.13 - pow(abs(x) + 0.0008, 0.82) * 1.05; ridge = min(ridge, 1.075 + 0.006 * sin(p.x * 90.0));
	float m = smoothstep(0.003, -0.003, p.y - ridge);
	float snow = smoothstep(-0.004, 0.004, p.y - 0.90 - 0.035 * abs(fract(p.x * 9.0) * 2.0 - 1.0) - 0.02 * sin(p.x * 37.0));
	vec3 mc = mix(mix(vec3(0.34, 0.38, 0.66), vec3(0.75, 0.50, 0.68), smoothstep(0.95, 0.5, p.y)), vec3(0.97, 0.96, 1.0), snow); mc *= 1.0 - 0.10 * step(0.0, x + 0.02 * sin(p.y * 40.0));
	col = mix(col, mc, m);
	// copas de cerejeira em três camadas
	a = bank(p + vec2(2.0, 0.0), 0.56, 0.15, 3.0, lit); col = mix(col, mix(vec3(0.80, 0.38, 0.56), vec3(0.98, 0.62, 0.74), lit), a);
	a = bank(p + vec2(7.0, 0.0), 0.36, 0.19, 11.0, lit); col = mix(col, mix(vec3(0.90, 0.46, 0.62), vec3(1.0, 0.75, 0.83), lit), a);
	a = bank(p + vec2(4.0, 0.0), 0.12, 0.22, 27.0, lit); col = mix(col, mix(vec3(0.98, 0.70, 0.79), vec3(1.0, 0.90, 0.93), lit), a);
	return col;
}
// prédios com janelas acesas
float city(vec2 p, float cell, float base, float seed, out float win) {
	float i = floor(p.x / cell); float hgt = base + 0.34 * h1(i + seed); vec2 q = vec2(fract(p.x / cell) * cell, p.y);
	vec2 g = q / vec2(cell / 4.0, 0.034), id = floor(g), f = abs(fract(g) - 0.5);
	win = step(f.x, 0.26) * step(f.y, 0.28) * step(0.62, h2(id + i * 7.0 + seed)) * step(q.y, hgt - 0.03) * step(0.5, id.x) * step(id.x, 2.5);
	return step(q.y, hgt);
}
vec3 lofi(vec2 p, float h) {
	vec3 col = mix(vec3(0.42, 0.22, 0.42), vec3(0.055, 0.06, 0.20), smoothstep(0.45, h * 0.85, p.y));
	col += vec3(0.8, 0.85, 1.0) * stars(p, 13.0, 0.16, TIME) * smoothstep(0.9, 1.4, p.y);
	float md = length(p - vec2(0.80, h - 0.42 - top)); col += vec3(0.55, 0.50, 0.75) * 0.30 * smoothstep(0.34, 0.07, md); col = mix(col, vec3(1.0, 0.95, 0.80), smoothstep(0.076, 0.072, md));
	float w; float b = city(p + vec2(0.05, 0.0), 0.17, 0.70, 3.0, w); col = mix(col, mix(vec3(0.14, 0.11, 0.30), vec3(0.72, 0.50, 0.42), w), b);
	b = city(p, 0.23, 0.46, 9.0, w); col = mix(col, mix(vec3(0.07, 0.06, 0.18), vec3(1.0, 0.72, 0.36), w), b);
	// gotas escorrendo no vidro
	vec2 g = vec2(p.x * 16.0, p.y * 1.6 + TIME * 0.10 * (0.5 + h1(floor(p.x * 16.0)))); vec2 id = floor(g), f = fract(g); float s = h2(id);
	float x = (f.x - 0.5 - (s - 0.5) * 0.5 + 0.05 * sin(p.y * 40.0 + s * 9.0)); float drop = smoothstep(0.10, 0.02, length(vec2(x, (f.y - 0.25) * 9.0) * 0.5)) + 0.45 * smoothstep(0.07, 0.0, abs(x)) * smoothstep(0.25, 0.28, f.y) * smoothstep(0.75, 0.3, f.y);
	col += vec3(0.50, 0.55, 0.80) * drop * step(0.55, s) * 0.55;
	// moldura e parapeito iluminados pelo abajur
	float fr = min(p.x, 1.0 - p.x); col = mix(col, mix(vec3(0.16, 0.08, 0.12), vec3(0.48, 0.25, 0.17), smoothstep(1.1, 0.2, p.y)), step(fr, 0.028)); col *= 1.0 - 0.45 * smoothstep(0.045, 0.028, fr) * step(0.028, fr);
	col += vec3(1.0, 0.50, 0.20) * 0.32 * smoothstep(0.95, 0.15, length((p - vec2(0.5, 0.18)) * vec2(0.9, 1.3)));
	float wood = noise(p * vec2(3.0, 70.0)); vec3 sill = mix(vec3(0.93, 0.64, 0.40), vec3(1.0, 0.78, 0.54), wood) * (1.0 - 0.35 * abs(p.x - 0.5)); sill = mix(sill, vec3(1.0, 0.86, 0.64), smoothstep(0.222, 0.228, p.y));
	return mix(col, sill, step(p.y, 0.24));
}
float lolly(vec2 p, float r, vec3 ca, vec3 cb, inout vec3 col) {
	float st = step(abs(p.x), 0.008) * step(p.y, 0.0); col = mix(col, vec3(1.0, 0.97, 0.94), st);
	float d = length(p); float sp = smoothstep(-0.25, 0.25, sin(atan(p.y, p.x) * 3.0 + d / r * 7.0)); vec3 c = mix(ca, cb, sp); c += 0.25 * smoothstep(0.35 * r, 0.0, length(p - vec2(-0.35, 0.4) * r));
	col = mix(col, c, smoothstep(r, r - 0.004, d)); return d;
}
vec3 candy(vec2 p, float h) {
	vec3 col = mix(vec3(1.0, 0.93, 0.76), vec3(1.0, 0.62, 0.70), smoothstep(h * 0.48, h * 0.76, p.y)); col = mix(col, vec3(0.80, 0.34, 0.62), smoothstep(h * 0.72, h, p.y));
	float t = TIME * 0.006, lit;
	float a = bank(p + vec2(t, 0.0), h * 0.62, 0.12, 5.0, lit) * smoothstep(h * 0.42, h * 0.63, p.y); col = mix(col, mix(vec3(1.0, 0.78, 0.80), vec3(1.0, 0.97, 0.94), lit), a * 0.8);
	a = bank(p + vec2(3.0 - t, 0.0), 0.66, 0.16, 8.0, lit); col = mix(col, mix(vec3(0.62, 0.62, 0.90), vec3(0.80, 0.90, 1.0), lit), a * 0.9);
	lolly(p - vec2(0.115, 0.86), 0.085, vec3(0.93, 0.18, 0.36), vec3(1.0, 0.93, 0.92), col); lolly(p - vec2(0.885, 0.76), 0.075, vec3(0.16, 0.68, 0.66), vec3(0.92, 1.0, 0.94), col);
	a = bank(p + vec2(7.0, 0.0), 0.36, 0.21, 11.0, lit); col = mix(col, mix(vec3(0.94, 0.48, 0.62), vec3(1.0, 0.70, 0.78), lit), a);
	a = bank(p + vec2(4.0, 0.0), 0.13, 0.24, 27.0, lit); col = mix(col, mix(vec3(0.97, 0.80, 0.66), vec3(1.0, 0.95, 0.86), lit), a);
	// cobertura de chocolate escorrendo do alto
	float u = p.x * 8.0, i = floor(u), f = fract(u) - 0.5; float len = 0.03 + 0.10 * h1(i + 4.0), y = h - top - 0.16 - p.y;
	float edge = len * smoothstep(0.0, 1.0, smoothstep(0.46, 0.10, abs(f))) * sqrt(max(1.0 - 4.0 * f * f, 0.0)); float in_c = smoothstep(0.004, -0.004, y - edge);
	vec3 ch = mix(vec3(0.24, 0.09, 0.06), vec3(0.38, 0.16, 0.10), smoothstep(0.0, 0.3, y + 0.17)); ch += 0.20 * smoothstep(0.010, 0.0, length(vec2(f / 8.0 + 0.014, max(abs(y - len * 0.45) - 0.012, 0.0))));
	return mix(col, ch, in_c);
}
vec3 space(vec2 p, float h) {
	vec3 col = mix(vec3(0.34, 0.15, 0.50), vec3(0.03, 0.03, 0.13), smoothstep(0.3, h * 0.9, p.y));
	float n = noise(rot(p, 0.6) * 2.6 + TIME * 0.01) * 0.60 + noise(rot(p, 1.9) * 6.0) * 0.28 + noise(rot(p, 2.8) * 14.0) * 0.12; float band = smoothstep(0.55, 0.0, abs(p.y - h * 0.62 - (p.x - 0.5) * 0.7)); col += vec3(0.42, 0.12, 0.50) * band * smoothstep(0.35, 0.85, n) + vec3(0.02, 0.16, 0.30) * band * smoothstep(0.5, 0.1, n);
	col += vec3(1.0, 0.95, 0.9) * (stars(p, 12.0, 0.35, TIME) + 0.6 * stars(p + 3.7, 25.0, 0.30, TIME));
	vec4 b = planet(p - vec2(0.16, 0.74), 0.115, vec3(1.0, 0.68, 0.42), vec3(0.44, 0.13, 0.32), 9.0); col = mix(col, b.rgb, b.a);
	vec2 q = rot(p - vec2(0.83, h - 0.62 - top), 0.45); float ring = length(q * vec2(1.0, 3.6)); float ra = smoothstep(0.094, 0.099, ring) * smoothstep(0.150, 0.145, ring) * 0.85; vec3 rc = mix(vec3(0.95, 0.85, 0.70), vec3(0.65, 0.55, 0.80), smoothstep(-0.2, 0.2, sin(ring * 380.0)));
	b = planet(q, 0.080, vec3(0.45, 0.90, 0.92), vec3(0.10, 0.22, 0.52), 12.0); col = mix(col, rc, ra * step(0.0, q.y)); col = mix(col, b.rgb, b.a); col = mix(col, rc, ra * step(q.y, 0.0));
	// chão de lua
	float g = 0.30 - 0.35 * (p.x - 0.5) * (p.x - 0.5) + 0.008 * noise(p * 12.0); float moon = smoothstep(0.003, -0.003, p.y - g);
	vec3 mc = mix(vec3(0.66, 0.60, 0.86), vec3(0.88, 0.84, 0.98), smoothstep(0.0, 0.30, p.y)); vec2 cg = p * vec2(5.0, 9.0), id = floor(cg); float s = h2(id); vec2 cq = fract(cg) - 0.5 - (vec2(s, h1(s * 5.0)) - 0.5) * 0.4; float r = 0.12 + 0.16 * h1(s * 3.0);
	float cr = smoothstep(r, r - 0.03, length(cq)) * step(0.45, s); mc = mix(mc, mc * mix(0.84, 1.06, smoothstep(r, -r, cq.y)), cr); mc = mix(mc, vec3(1.0), 0.5 * smoothstep(0.012, 0.0, g - p.y));
	return mix(col, mc, moon);
}
void fragment() {
	float h = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x; vec2 p = vec2(SCREEN_UV.x, (1.0 - SCREEN_UV.y) * h); vec3 c;
	if (style == 5) {
		c = mix(mix(high.rgb, mid.rgb, smoothstep(0.0, 0.55, SCREEN_UV.y)), low.rgb, smoothstep(0.5, 1.0, SCREEN_UV.y));
		if (drawn) c = texture(art, cover(SCREEN_UV, h, vec2(textureSize(art, 0)))).rgb;
	} else if (style == 1) c = sakura(p, h); else if (style == 2) c = lofi(p, h); else if (style == 3) c = candy(p, h); else c = space(p, h);
	ALBEDO = seen(c, OUTPUT_IS_SRGB);
}
