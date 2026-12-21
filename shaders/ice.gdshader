shader_type spatial;
render_mode blend_mix, depth_draw_opaque;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	float s = smoothstep(0.46, 0.5, abs(fract((lp.x + lp.z * 0.6) * 0.9) - 0.5)) + 0.5 * smoothstep(0.47, 0.5, abs(fract((lp.x * 0.7 - lp.z) * 1.3 + 0.2) - 0.5));
	ALBEDO = mix(vec3(0.45, 0.78, 0.98), vec3(1.0), clamp(rim + s * 0.7, 0.0, 1.0));
	ALPHA = clamp(0.40 + rim * 0.45 + s * 0.35, 0.0, 0.95);
	ROUGHNESS = 0.08; SPECULAR = 0.8;
	EMISSION = vec3(0.03, 0.09, 0.13);
}
