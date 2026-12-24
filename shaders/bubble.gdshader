shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Bolha de sabão desenhada num quadrado sempre virado para a câmera: miolo quase transparente, borda e brilho.
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float d = length(p); float aa = fwidth(d) * 1.2;
	float disc = 1.0 - smoothstep(1.0 - aa, 1.0, d);
	float rim = smoothstep(0.55, 0.95, d);
	float shine = 1.0 - smoothstep(0.13, 0.22, length((p - vec2(-0.38, -0.42)) * vec2(1.0, 1.35)));
	float low = (1.0 - smoothstep(0.05, 0.12, abs(d - 0.72))) * smoothstep(0.75, 0.95, dot(p / max(d, 0.01), normalize(vec2(0.7, 0.7))));
	float w = clamp(shine + low * 0.7, 0.0, 1.0);
	vec3 c = pow(COLOR.rgb, vec3(2.2));   // a cor da instância chega em sRGB
	ALBEDO = mix(c, vec3(1.0), w);
	ALPHA = disc * clamp(0.28 + rim * 0.62 + w, 0.0, 0.95);
}
