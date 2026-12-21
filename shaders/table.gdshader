shader_type spatial;
render_mode specular_disabled;
uniform vec4 a : source_color = vec4(0.55, 0.85, 0.79, 1.0);
uniform vec4 b : source_color = vec4(0.40, 0.75, 0.71, 1.0);
varying vec3 lp;
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// anéis tom sobre tom: o mesmo desenho dos pinos, em escala de mesa
	vec2 g = lp.xz / 3.2; g.x += 0.5 * mod(floor(g.y), 2.0);
	float d = length(fract(g) - 0.5);
	float ring = smoothstep(0.30, 0.292, d) * smoothstep(0.17, 0.178, d);
	ALBEDO = mix(mix(a.rgb, b.rgb, smoothstep(3.0, 13.0, length(lp.xz * vec2(1.3, 0.8)))), a.rgb * 1.12, ring * 0.28);
	ROUGHNESS = 1.0;
}
