shader_type spatial;
uniform vec4 wall : source_color = vec4(0.09, 0.30, 0.36, 1.0);
uniform vec4 floor_a : source_color = vec4(0.07, 0.22, 0.27, 1.0);
uniform vec4 floor_b : source_color = vec4(0.085, 0.255, 0.31, 1.0);
uniform vec2 board;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 g = lp.xz + board * 0.5;
	vec2 c = floor(g);
	vec2 f = abs(fract(g) - 0.5);
	float chk = mod(c.x + c.y, 2.0);
	vec2 q = max(f - 0.33, 0.0);
	float tile = smoothstep(0.135, 0.12, length(q));
	vec3 fl = mix(floor_a.rgb * 0.82, mix(floor_a.rgb, floor_b.rgb, chk), tile);
	bool is_floor = UV.x > 0.5;
	ALBEDO = is_floor ? fl : wall.rgb;
	ROUGHNESS = is_floor ? 0.7 : 0.38;
	SPECULAR = 0.4;
}
