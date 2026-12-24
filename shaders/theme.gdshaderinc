// Peças comuns dos temas da lojinha. Tudo por conta, sem textura, para caber no celular.
// hash inteiro: com sin() o arredondamento muda de célula para célula e aparecem cortes retos
uint mixu(uint v) { v = (v ^ (v >> 16u)) * 0x45d9f3bu; v = (v ^ (v >> 16u)) * 0x45d9f3bu; return v ^ (v >> 16u); }
float h1(float n) { return float(mixu(floatBitsToUint(n)) >> 8u) / 16777216.0; }
float h2(vec2 p) { ivec2 i = ivec2(round(p)); return float(mixu(uint(i.x) + mixu(uint(i.y) + 0x9e3779b9u)) >> 8u) / 16777216.0; }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
vec2 rot(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
// distância até uma cápsula deitada em x
float pill(vec2 p, float len, float r) { p.x -= clamp(p.x, -len, len); return length(p) - r; }
// pétala: elipse com um entalhe na ponta
float petal(vec2 p, float r) { return length(p * vec2(1.0, 1.55)) - r + 0.45 * r * smoothstep(0.35, 0.0, abs(p.y) / r) * step(0.0, p.x); }
// banco de nuvens (ou copas): 1 dentro; lit = luz de cima para sombrear
float bank(vec2 p, float base, float cell, float seed, out float lit) {
	float inside = 0.0; lit = 0.0; float i0 = floor(p.x / cell);
	for (int k = -2; k <= 2; k++) {
		float i = i0 + float(k); float r = cell * mix(0.55, 1.25, h1(i + seed));
		vec2 c = vec2((i + 0.5 + (h1(i * 3.1 + seed) - 0.5) * 0.5) * cell, base + cell * 0.45 * sin(i * 0.9 + seed));
		vec2 q = p - c; q.y = max(q.y, 0.0); float a = smoothstep(0.004, -0.004, length(q) - r);
		vec2 n = (p - c) / r; inside = max(inside, a); lit = max(lit, a * smoothstep(-0.15, 0.95, n.y * 0.9 - n.x * 0.35));
	}
	return inside;
}
// estrelas em grade; dens = quantas células têm estrela
float stars(vec2 p, float scale, float dens, float t) {
	vec2 g = p * scale, id = floor(g); float s = h2(id); vec2 q = fract(g) - 0.5 - (vec2(h1(s * 9.0), h1(s * 17.0)) - 0.5) * 0.6;
	return smoothstep(0.09 * (0.5 + s), 0.0, length(q)) * step(1.0 - dens, h1(s * 31.0)) * (0.65 + 0.35 * sin(t * (1.0 + s * 2.0) + s * 40.0));
}
// imagem cobrindo a tela inteira, sem esticar; uv com y para baixo, h = altura em larguras
vec2 cover(vec2 uv, float h, vec2 size) {
	float k = h * size.x / size.y; uv -= 0.5; if (k < 1.0) uv.y *= k; else uv.x /= k; return uv + 0.5;
}
// planeta com luz do alto à esquerda; devolve cor e cobertura
vec4 planet(vec2 p, float r, vec3 light, vec3 dark, float bands) {
	vec2 n = p / r; float d = length(n);
	float w = smoothstep(-0.2, 0.2, sin((n.y + n.x * 0.35) * bands + sin(n.x * 3.0) * 0.5));
	float l = smoothstep(-0.9, 0.7, dot(n, normalize(vec2(-0.6, 0.7))) );
	return vec4(mix(dark, light, l) * mix(0.88, 1.06, w), smoothstep(1.0, 1.0 - 0.006 / r, d));
}
// as cores dos temas estão escritas como se veem na tela; sem Vulkan a saída já é sRGB
vec3 seen(vec3 c, bool srgb) { c = clamp(c, 0.0, 1.0); return srgb ? c : pow(c, vec3(2.2)); }
