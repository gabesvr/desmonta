shader_type spatial;
render_mode specular_disabled;
// Mesa dos temas da lojinha. O placar é escrito em azul-escuro no alto: ali a mesa é sempre clara.
#include "res://shaders/theme.gdshaderinc"
uniform int style = 1;          // 1 sakura, 2 noite lofi, 3 doceria, 4 espaço, 5 feito para uma pessoa
uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform bool drawn = false;     // tem imagem; sem ela, valem as três cores
uniform vec4 high = vec4(1.0);
uniform vec4 mid = vec4(1.0);
uniform vec4 low = vec4(1.0);
uniform float top = 0.0;        // recorte da tela no alto, em larguras
varying vec3 lp;
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 planks(vec2 p, float w, vec3 a, vec3 b) {
	float i = floor(p.x / w); float f = fract(p.x / w); vec2 q = vec2(p.x, p.y + h1(i) * 20.0);
	float g = noise(q * vec2(7.0, 0.55)) * 0.6 + noise(q * vec2(26.0, 0.9)) * 0.4; vec3 c = mix(a, b, g) * (0.95 + 0.09 * h1(i + 3.0));
	return c * mix(0.80, 1.0, smoothstep(0.0, 0.022, min(f, 1.0 - f)));
}
vec3 sakura(vec2 p) {
	vec3 c = planks(p, 2.1, vec3(0.96, 0.84, 0.70), vec3(0.87, 0.70, 0.54));
	vec2 g = p / 1.7, id = floor(g); float s = h2(id + 5.0); vec2 q = rot((fract(g) - 0.5 - (vec2(h1(s * 7.0), h1(s * 13.0)) - 0.5) * 0.45) * 1.7, s * 40.0);
	float on = step(0.52, s), r = 0.17 + 0.07 * h1(s * 3.0);
	c *= 1.0 - 0.16 * on * smoothstep(0.05, -0.05, petal(q - rot(vec2(0.05, 0.06), s * 40.0), r));
	return mix(c, mix(vec3(1.0, 0.66, 0.76), vec3(1.0, 0.86, 0.90), smoothstep(-r, r, q.x)), on * smoothstep(0.012, -0.012, petal(q, r)));
}
vec3 lofi(vec2 p, vec2 s) {
	vec3 c = planks(p, 2.6, vec3(0.36, 0.25, 0.32), vec3(0.25, 0.17, 0.26));
	float d = length((s - vec2(0.5, 0.12 + top)) * vec2(0.95, 1.0));   // luz do abajur
	c = mix(c * mix(vec3(0.62, 0.66, 1.0), vec3(1.25, 0.95, 0.75), smoothstep(1.25, 0.35, d)), c * 0.35 + vec3(0.86, 0.60, 0.34), smoothstep(0.52, 0.20, d));
	return c;
}
vec3 candy(vec2 p) {
	float n = noise(rot(p, 0.6) * 1.1) * 0.5 + noise(rot(p, 1.9) * 5.0) * 0.3 + noise(p * 17.0) * 0.2; vec3 c = mix(vec3(0.84, 0.62, 0.38), vec3(0.97, 0.80, 0.55), n);
	vec2 h = fract(p / 2.0) - 0.5; float d = length(h) * 2.0; c *= mix(0.72, 1.0, smoothstep(0.09, 0.13, d)); c *= 1.0 + 0.06 * smoothstep(0.05, 0.0, abs(d - 0.17));
	vec2 g = p / 1.25 + 0.5, id = floor(g); float s = h2(id + 9.0); vec2 q = rot((fract(g) - 0.5 - (vec2(h1(s * 7.0), h1(s * 13.0)) - 0.5) * 0.4) * 1.25, s * 60.0); float on = step(0.50, s);
	c *= 1.0 - 0.22 * on * smoothstep(0.05, -0.04, pill(q - rot(vec2(0.04, 0.05), s * 60.0), 0.15, 0.055));
	float k = floor(h1(s * 21.0) * 4.0); vec3 sc = k < 1.0 ? vec3(1.0, 0.62, 0.74) : (k < 2.0 ? vec3(0.62, 0.86, 0.90) : (k < 3.0 ? vec3(1.0, 0.95, 0.86) : vec3(0.78, 0.68, 0.94)));
	return mix(c, sc * (0.90 + 0.12 * smoothstep(0.05, -0.05, q.y)), on * smoothstep(0.012, -0.012, pill(q, 0.15, 0.055)));
}
vec3 space(vec2 s, float h) {
	vec3 c = mix(vec3(0.05, 0.05, 0.17), vec3(0.17, 0.08, 0.30), s.y / h); float n = noise(rot(s, 0.6) * 3.0 + TIME * 0.008) * 0.60 + noise(rot(s, 1.9) * 7.0) * 0.28 + noise(rot(s, 2.8) * 15.0) * 0.12;
	c += vec3(0.30, 0.09, 0.38) * smoothstep(0.4, 0.9, n) + vec3(0.0, 0.11, 0.22) * smoothstep(0.45, 0.1, n);
	c += vec3(1.0, 0.95, 0.9) * (stars(s, 11.0, 0.35, TIME) + 0.6 * stars(s + 3.7, 24.0, 0.28, TIME));
	vec4 b = planet(vec2(s.x - 0.06, h - 0.30 - s.y), 0.15, vec3(1.0, 0.66, 0.42), vec3(0.42, 0.12, 0.32), 9.0); c = mix(c, b.rgb, b.a);
	vec2 q = vec2(s.x - 0.5, 0.13 + top - s.y); float md = length(q); c += vec3(0.42, 0.38, 0.70) * smoothstep(0.38, 0.20, md) * 0.35;   // lua clara atrás do placar
	b = planet(q, 0.215, vec3(0.95, 0.93, 1.0), vec3(0.72, 0.68, 0.90), 0.0); vec2 g = q * 11.0, id = floor(g); float k = h2(id + 2.0), r = 0.14 + 0.2 * h1(k * 3.0); b.rgb *= 1.0 - 0.07 * smoothstep(r, r - 0.05, length(fract(g) - 0.5)) * step(0.5, k);
	return mix(c, b.rgb, b.a);
}
void fragment() {
	float h = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x; vec2 s = vec2(SCREEN_UV.x, SCREEN_UV.y * h); vec3 c;
	if (style == 5) {
		c = mix(mix(high.rgb, mid.rgb, smoothstep(0.0, 0.55, SCREEN_UV.y)), low.rgb, smoothstep(0.5, 1.0, SCREEN_UV.y));
		if (drawn) c = texture(art, cover(SCREEN_UV, h, vec2(textureSize(art, 0)))).rgb;
	} else if (style == 1) c = sakura(lp.xz); else if (style == 2) c = lofi(lp.xz, s); else if (style == 3) c = candy(lp.xz); else c = space(s, h);
	c = seen(c, OUTPUT_IS_SRGB);
	if (style == 4) { ALBEDO = vec3(0.0); EMISSION = c; } else ALBEDO = c;   // no espaço não há mesa para receber sombra
	ROUGHNESS = 1.0;
}
