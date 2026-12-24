shader_type spatial;
uniform vec4 wall : source_color = vec4(0.45, 0.53, 0.54, 1.0);
uniform vec4 floor_a : source_color = vec4(0.66, 0.72, 0.71, 1.0);
uniform vec4 floor_b : source_color = vec4(0.69, 0.75, 0.74, 1.0);
uniform vec2 board;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 g = lp.xz + board * 0.5;
	vec2 c = floor(g);
	vec2 f = abs(fract(g) - 0.5);
	float chk = mod(c.x + c.y, 2.0);
	vec2 q = max(f - 0.44, 0.0);
	float tile = smoothstep(0.042, 0.030, length(q));
	vec3 fl = mix(floor_a.rgb * 0.66, mix(floor_a.rgb, floor_b.rgb, chk), tile);
	bool is_floor = UV.x > 0.5;
	ALBEDO = is_floor ? fl : wall.rgb;
	ROUGHNESS = is_floor ? 0.8 : 0.6;
	SPECULAR = 0.4;
}
