shader_type spatial;
// UV.x: 0 = cor da porta, .5 = metal, .75 = dentes, 1 = seta
uniform vec4 col : source_color = vec4(1.0);
uniform float pulse = 0.0;
void fragment() {
	vec3 c = col.rgb;
	ROUGHNESS = 0.35;
	if (UV.x > 0.9) c = mix(vec3(1.0), vec3(0.08, 0.12, 0.15), step(0.45, dot(col.rgb, vec3(0.33))));
	else if (UV.x > 0.7) { c = mix(col.rgb, vec3(0.95), 0.55); }
	else if (UV.x > 0.4) { c = vec3(0.05, 0.10, 0.13); ROUGHNESS = 0.5; }
	ALBEDO = c;
	EMISSION = c * (0.05 + pulse * 0.6);
}
