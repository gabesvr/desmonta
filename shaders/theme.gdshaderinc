// Peças comuns dos temas da lojinha: uma pintura que se mexe seguindo as próprias pinceladas.
// hash inteiro: com sin() o arredondamento muda de célula para célula e aparecem cortes retos
uint mixu(uint v) { v = (v ^ (v >> 16u)) * 0x45d9f3bu; v = (v ^ (v >> 16u)) * 0x45d9f3bu; return v ^ (v >> 16u); }
float h2(vec2 p) { ivec2 i = ivec2(round(p)); return float(mixu(uint(i.x) + mixu(uint(i.y) + 0x9e3779b9u)) >> 8u) / 16777216.0; }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
vec2 rot(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(c * p.x - s * p.y, s * p.x + c * p.y); }
// as cores dos temas estão escritas como se veem na tela; sem Vulkan a saída já é sRGB
vec3 seen(vec3 c, bool srgb) { c = clamp(c, 0.0, 1.0); return srgb ? c : pow(c, vec3(2.2)); }

uniform sampler2D art : filter_linear_mipmap, repeat_disable;
uniform sampler2D flow : filter_linear, repeat_disable;   // tools/pincel.c: RG sentido da pincelada, B brilho
uniform bool drawn = false;     // tem imagem; sem ela, valem as três cores
uniform bool alive = false;     // tem o sentido das pinceladas
uniform vec4 high = vec4(1.0);
uniform vec4 mid = vec4(1.0);
uniform vec4 low = vec4(1.0);
uniform float center = 0.5;     // parte da pintura no meio da tela
uniform float pan = 0.0;        // quanto a vista passeia para os lados
uniform float horizon = 1.0;    // altura que separa céu e chão na pintura
uniform vec4 move = vec4(0.0);  // corrente no céu, corrente no chão, reflexo na água, balanço
uniform vec4 still = vec4(0.0); // o que fica parado: centro (xy) e raio (zw)
uniform vec4 shore = vec4(0.0); // água do horizonte até a margem: altura, começo e fim do trecho reto, inclinação dos lados
uniform float lake = 0.0;       // força da água: ondinhas que chegam, reflexos que se partem, brilhos
uniform float wind = 0.0;       // rajadas que passam pelo chão
uniform float pace = 0.11;      // pressa da tinta que corre
uniform float shine = 0.0;      // estrelas e luzes, cada uma no seu ritmo
// quanto uma luz está acesa: respira devagar e às vezes tremula
float lamp(float id, float t) { return 0.6 * noise(vec2(id * 37.0, t * 0.8)) + 0.4 * noise(vec2(id * 91.0 + 5.0, t * 3.1)); }

// a pintura cobre a tela sem esticar; uv com y para baixo, h = altura da tela em larguras, soft = desfoque
vec3 painting(vec2 uv, float h, float t, float soft) {
	if (!drawn) return mix(mix(high.rgb, mid.rgb, smoothstep(0.0, 0.55, uv.y)), low.rgb, smoothstep(0.5, 1.0, uv.y));
	vec2 size = vec2(textureSize(art, 0)); float k = h * size.x / size.y; uv -= 0.5;
	if (k < 1.0) uv.y *= k; else { float room = 0.5 - 0.5 / k; uv.x = uv.x / k + clamp(center - 0.5 + pan * sin(t * 0.06), -room, room); }
	uv += 0.5; if (!alive) return texture(art, uv, soft).rgb;
	float ground = smoothstep(horizon - 0.02, horizon + 0.02, uv.y);
	uv += move.w * vec2(sin(t * 0.7 + uv.y * 5.0), sin(t * 0.9 + uv.x * 7.0));
	vec2 at = uv; float wet = 0.0, far = 0.0, row = 0.0;
	if (lake > 0.0) {   // perto do horizonte as ondinhas são finas e lentas; perto da margem, largas
		wet = ground * smoothstep(0.03, -0.03, uv.y - shore.x - shore.w * max(max(shore.y - uv.x, uv.x - shore.z), 0.0));
		far = clamp((uv.y - horizon) / (1.0 - horizon), 0.0, 1.0); row = log(far + 0.10) * 26.0;
		float n1 = noise(vec2(uv.x * 11.0 + t * 0.15, row - t * 0.9)) - 0.5, n2 = noise(vec2(uv.x * 31.0 - t * 0.2, row * 2.3 - t * 1.7)) - 0.5;
		uv += lake * wet * mix(0.35, 1.0, far) * vec2(n1 * 0.030 + n2 * 0.016, n2 * 0.007);
	}
	if (wind > 0.0) { float gust = smoothstep(0.35, 0.8, noise(vec2(uv.x * 2.2 - t * 0.45, uv.y * 2.0 + t * 0.08))); uv += wind * ground * gust * vec2(0.6 + 0.4 * sin(t * 2.6 + uv.x * 23.0 + uv.y * 11.0), 0.35 * sin(t * 3.1 + uv.x * 31.0)); }
	vec3 f = texture(flow, uv).rgb; vec2 d = (f.rg * 2.0 - 1.0) * mix(move.x, move.y, ground) * (1.0 - 0.8 * wet);
	if (still.z > 0.0) d *= smoothstep(0.6, 1.5, length((at - still.xy) / still.zw));
	float a = fract(t * pace + noise(uv * 5.0)), b = fract(a + 0.5);   // duas levas de tinta que se revezam
	vec3 c = mix(texture(art, uv - d * (a - 0.5), soft).rgb, texture(art, uv - d * (b - 0.5), soft).rgb, abs(1.0 - 2.0 * a));
	// na água a luz é a do lampião de cima: mesma coluna, mesmo ritmo
	if (shine * f.b > 0.004) {   // só onde há luz: é a parte cara
		float on; if (at.y > horizon - 0.06) on = lamp(at.x * 0.6, t); else { vec2 g = at * 7.0, q = floor(g), e = fract(g); e = e * e * (3.0 - 2.0 * e); on = mix(mix(lamp(h2(q), t), lamp(h2(q + vec2(1, 0)), t), e.x), mix(lamp(h2(q + vec2(0, 1)), t), lamp(h2(q + vec2(1, 1)), t), e.x), e.y); }
		c *= 1.0 + shine * f.b * (on * 2.6 - 0.75); c += shine * f.b * f.b * smoothstep(0.55, 0.9, on) * vec3(0.30, 0.24, 0.08);
	}
	if (lake > 0.0) {
		float crest = noise(vec2(at.x * 24.0, row * 1.8 - t * 1.6)), spark = smoothstep(0.66, 0.86, crest);
		c *= 1.0 + lake * wet * (crest - 0.5) * 0.5; c += lake * wet * spark * (f.b * vec3(0.55, 0.42, 0.12) + vec3(0.05, 0.07, 0.10));
	}
	return c;
}
