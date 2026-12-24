shader_type spatial;
// Bandeja dos temas da lojinha: o mesmo quadriculado da clássica com outro material.
#include "res://shaders/theme.gdshaderinc"
uniform vec4 wall : source_color = vec4(0.5, 0.3, 0.2, 1.0);
uniform vec4 floor_a : source_color = vec4(0.2, 0.1, 0.1, 1.0);
uniform vec4 floor_b : source_color = vec4(0.25, 0.12, 0.12, 1.0);
uniform vec2 board;
uniform int style = 1;          // 1 madeira, 2 tecido, 3 chocolate, 4 metal
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 g = lp.xz + board * 0.5, c = floor(g), s = fract(g) - 0.5, f = abs(s); float chk = mod(c.x + c.y, 2.0);
	float d = length(max(f - 0.33, 0.0)); float tile = smoothstep(0.135, 0.12, d); vec3 fl = mix(floor_a.rgb, floor_b.rgb, chk), w = wall.rgb;
	float rough = 0.7, wr = 0.38, metal = 0.0;
	if (style == 1) { float n = noise(lp.xz * vec2(3.0, 22.0)); fl *= 0.88 + 0.24 * n; w *= 0.86 + 0.28 * noise((lp.xz + lp.y) * vec2(4.0, 18.0)); }
	else if (style == 2) { vec2 t = fract(lp.xz * 9.0) - 0.5; fl *= 0.93 + 0.14 * step(0.0, t.x * t.y); rough = 0.95; wr = 0.55; }
	else if (style == 3) { float e = smoothstep(0.30, 0.42, max(f.x, f.y)); vec2 n = s / 0.5; fl *= 1.0 + e * 0.38 * (step(f.x, f.y) * -sign(n.y) + step(f.y, f.x) * -sign(n.x)); rough = 0.45; wr = 0.25; }
	else { vec2 r = f - 0.36; fl *= 1.0 + 0.5 * smoothstep(0.045, 0.03, length(r)); w *= 0.92 + 0.16 * noise((lp.xz + lp.y) * vec2(2.0, 40.0)); rough = 0.5; wr = 0.30; metal = 0.45; }
	bool is_floor = UV.x > 0.5;
	ALBEDO = is_floor ? mix(floor_a.rgb * 0.72, fl, tile) : w; ROUGHNESS = is_floor ? rough : wr; METALLIC = is_floor ? 0.0 : metal; SPECULAR = 0.4;
}
