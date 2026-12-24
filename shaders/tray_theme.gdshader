shader_type spatial;
// Bandeja dos temas da lojinha: moldura de quadro por fora e piso pintado por dentro.
#include "res://shaders/theme.gdshaderinc"
uniform vec4 wall : source_color = vec4(0.5, 0.3, 0.2, 1.0);
uniform vec4 floor_a : source_color = vec4(0.2, 0.1, 0.1, 1.0);
uniform vec4 floor_b : source_color = vec4(0.25, 0.12, 0.12, 1.0);
uniform vec2 board;
uniform int style = 1;          // 1 ouro entalhado, 2 nogueira com filete de ouro, 3 madeira clara, 4 laca com ondas
varying vec3 lp;
varying vec3 up;
void vertex() { lp = VERTEX; up = NORMAL; }
float dabs(vec2 p) {   // pinceladas curtas, cada pedaço num sentido
	float a = noise(p * 0.55) * 6.0; vec2 q = rot(p, a); return noise(q * vec2(3.0, 15.0)) * 0.65 + noise(q * vec2(7.0, 34.0) + 9.0) * 0.35;
}
float waves(vec2 p) {   // seigaiha, as ondas em leque das estampas japonesas
	p *= 2.0; float best = 0.0;
	for (int r = 1; r >= -1; r--) { float row = floor(p.y * 2.0) + float(r); vec2 q = vec2(p.x + 0.5 * mod(row, 2.0), p.y - row * 0.5); q.x = fract(q.x) - 0.5; float d = length(q); if (d < 0.5) best = smoothstep(0.35, 0.65, abs(fract(d * 6.0) - 0.5) * 2.0); }
	return best;
}
void fragment() {
	vec2 g = lp.xz + board * 0.5, c = floor(g), s = fract(g) - 0.5, f = abs(s); float chk = mod(c.x + c.y, 2.0);
	float d = length(max(f - 0.33, 0.0)); float tile = smoothstep(0.135, 0.12, d); vec3 fl = mix(floor_a.rgb, floor_b.rgb, chk), w = wall.rgb;
	float along = abs(up.x) > abs(up.z) ? lp.z : lp.x, wr = 0.40, metal = 0.0;
	vec2 out2 = abs(lp.xz) - board * 0.5; float rim = max(out2.x, out2.y); if (up.y > 0.5) along = out2.x > out2.y ? lp.z : lp.x;
	if (style == 4) { fl *= 0.80 + 0.42 * waves(lp.xz); wr = 0.16; }
	else fl *= 0.70 + 0.62 * dabs(lp.xz);
	if (style == 1) { float leaf = abs(sin(along * 7.0 + sin(rim * 16.0) * 1.3)); w *= 0.66 + 0.50 * smoothstep(0.1, 0.9, leaf) + 0.18 * noise(lp.xz * 9.0); metal = 0.40; wr = 0.34; }
	else if (style == 2) { w *= 0.72 + 0.55 * noise(vec2(along * 1.6, (rim + lp.y) * 24.0)); }
	else if (style == 3) { w *= 0.82 + 0.30 * noise(vec2(along * 1.2, (rim + lp.y) * 18.0)); wr = 0.6; }
	if (style == 2 || style == 4) { float line = up.y > 0.5 ? smoothstep(0.035, 0.02, abs(rim - 0.13)) : 0.0; w = mix(w, vec3(0.80, 0.52, 0.16), line); metal = 0.5 * line; wr = mix(wr, 0.3, line); }
	bool is_floor = UV.x > 0.5;
	ALBEDO = is_floor ? mix(floor_a.rgb * 0.72, fl, tile) : w; ROUGHNESS = is_floor ? 0.75 : wr; METALLIC = is_floor ? 0.0 : metal; SPECULAR = 0.4;
}
