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
uniform vec4 swell = vec4(0.0); // onda que caminha: altura no céu, altura no chão, ondas por tela, velocidade
uniform vec4 still = vec4(0.0); // o que fica parado no meio da onda: centro (xy) e raio (zw)
uniform float surge = 0.0;      // o mar inteiro avança e recua
uniform float shine = 0.0;      // estrelas e luzes pulsando

// a pintura cobre a tela sem esticar; uv com y para baixo, h = altura da tela em larguras, soft = desfoque
vec3 painting(vec2 uv, float h, float t, float soft) {
	if (!drawn) return mix(mix(high.rgb, mid.rgb, smoothstep(0.0, 0.55, uv.y)), low.rgb, smoothstep(0.5, 1.0, uv.y));
	vec2 size = vec2(textureSize(art, 0)); float k = h * size.x / size.y; uv -= 0.5;
	if (k < 1.0) uv.y *= k; else { float room = 0.5 - 0.5 / k; uv.x = uv.x / k + clamp(center - 0.5 + pan * sin(t * 0.06), -room, room); }
	uv += 0.5; if (!alive) return texture(art, uv, soft).rgb;
	float ground = smoothstep(horizon - 0.02, horizon + 0.02, uv.y);
	uv += move.w * vec2(sin(t * 0.7 + uv.y * 5.0), sin(t * 0.9 + uv.x * 7.0));
	uv.x += move.z * ground * (sin(uv.y * 190.0 + t * 2.1) + 0.6 * sin(uv.y * 83.0 - t * 1.4));
	// cada ponto gira num círculo, como a água de verdade, e a crista anda para a direita; uma onda menor vai por cima
	float amp = mix(swell.x, swell.y, ground); if (still.z > 0.0) amp *= smoothstep(0.6, 1.7, length((uv - still.xy) / still.zw));
	float p1 = uv.x * swell.z + uv.y * swell.z * 0.45 - t * swell.w, p2 = uv.x * swell.z * 2.3 - uv.y * swell.z * 0.9 - t * swell.w * 1.7;
	uv = 0.5 + (uv - 0.5) * (1.0 - 3.0 * max(swell.x, swell.y));
	uv -= amp * (vec2(cos(p1), sin(p1)) + 0.35 * vec2(cos(p2), sin(p2)));
	uv.x -= surge * amp / max(max(swell.x, swell.y), 0.0001) * sin(t * swell.w * 0.5) * (1.0 - 0.6 * uv.y);
	vec3 f = texture(flow, uv).rgb; vec2 d = (f.rg * 2.0 - 1.0) * mix(move.x, move.y, ground);
	float a = fract(t * 0.11 + noise(uv * 5.0)), b = fract(a + 0.5);   // duas levas de tinta que se revezam
	vec3 c = mix(texture(art, uv - d * (a - 0.5), soft).rgb, texture(art, uv - d * (b - 0.5), soft).rgb, abs(1.0 - 2.0 * a));
	return c * (1.0 + shine * f.b * (0.35 + 0.65 * sin(t * 1.5 + noise(uv * 7.0) * 25.0)));
}
