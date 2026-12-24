// Peças foscas, com o símbolo da cor embutido em cada célula. UV.x = 1 marca a cor de dentro nos modelos de encaixe.
uniform vec4 body : source_color = vec4(1.0);
uniform vec4 studs : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float flash = 0.0;
uniform int mark = -1;          // cor do símbolo, na ordem de Pal.BLOCK; -1 = liso
uniform bool layered = false;   // tem outra cor por dentro: uma placa dessa cor em volta do símbolo
uniform vec2 size = vec2(1.0);  // caixa da peça, em células
varying vec3 lp;
varying vec3 up;
#ifdef CLIP
uniform vec3 clip_n = vec3(0.0, 0.0, 1.0);
uniform float clip_d = 1000.0;
varying vec3 wp;
#endif
void vertex() {
	lp = VERTEX; up = NORMAL;
#ifdef CLIP
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
}
float bar(vec2 p, vec2 h) { vec2 q = abs(p) - h; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0); }
vec2 turn(vec2 p) { return vec2(p.x + p.y, p.y - p.x) * 0.70711; }
// distância até o símbolo de cada cor
float sign_of(vec2 p) {
	if (mark == 0) return bar(p, vec2(0.17, 0.032));
	if (mark == 1) return min(bar(p, vec2(0.15, 0.03)), bar(p, vec2(0.03, 0.15)));
	if (mark == 2) return abs(length(p) - 0.135) - 0.030;
	if (mark == 3) return bar(vec2(p.x, abs(p.y) - 0.07), vec2(0.15, 0.028));
	if (mark == 4) return bar(turn(p), vec2(0.18, 0.032));
	if (mark == 5) { vec2 q = turn(p); return min(bar(q, vec2(0.17, 0.03)), bar(q, vec2(0.03, 0.17))); }
	if (mark == 6) return bar(turn(p), vec2(0.105));
	if (mark == 7) return length(p) - 0.115;
	if (mark == 8) return abs(bar(p, vec2(0.115))) - 0.027;
	return length(vec2(abs(p.x) - 0.09, p.y)) - 0.055;
}
void fragment() {
	vec3 c = mix(body.rgb, studs.rgb, step(0.9, UV.x)); float metal = 0.0, rough = 0.58;
	if (mark >= 0 && up.y > 0.9 && lp.y > 0.5) {
		vec2 p = fract(lp.xz + size * 0.5) - 0.5; float w = fwidth(lp.x) + fwidth(lp.z) * 0.5 + 0.003, d = sign_of(p), lift = sign_of(p + vec2(0.022, 0.022)) - d;
		if (layered) c = mix(mix(c * 0.55, studs.rgb, smoothstep(w, -w, length(p) - 0.31)), c, smoothstep(-w, w, length(p) - 0.345));
		float lum = dot(c, vec3(0.3, 0.6, 0.1)); vec3 inlay = lum > 0.30 ? vec3(0.055, 0.075, 0.085) : vec3(0.90, 0.72, 0.44);
		c = mix(c, c * (lift > 0.0 ? 0.62 : 1.12), 0.7 * smoothstep(0.030, 0.0, d));   // borda do encaixe
		float on = smoothstep(w, -w, d); c = mix(c, inlay, on); rough = mix(rough, 0.34, on);
	}
#ifdef CLIP
	if (dot(wp, clip_n) > clip_d) discard;
	if (!FRONT_FACING) { NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); c *= 0.85; }
#endif
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = rough; METALLIC = metal;
	SPECULAR = 0.35;
	EMISSION = c * (0.03 + rim * 0.06) + (c * 0.35 + 0.04) * glow + vec3(flash * 0.4);
}
