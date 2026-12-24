shader_type spatial;
render_mode unshaded, shadows_disabled;
// Parede de gesso atrás dos menus: luz de lado, com a sombra de uma janela.
uniform vec4 a : source_color = vec4(0.80, 0.84, 0.82, 1.0);
uniform vec4 b : source_color = vec4(0.62, 0.69, 0.69, 1.0);
void fragment() {
	vec2 p = vec2(SCREEN_UV.x, SCREEN_UV.y * VIEWPORT_SIZE.y / VIEWPORT_SIZE.x); vec3 c = mix(a.rgb, b.rgb, smoothstep(0.0, 2.6, p.x * 0.8 + p.y));
	vec2 q = vec2(p.x + p.y * 0.45 - 0.75, p.y - 0.35) / vec2(0.36, 0.52); vec2 f = abs(fract(q) - 0.5); float pane = smoothstep(0.47, 0.42, max(f.x, f.y)) * step(0.0, q.x) * step(q.x, 2.0) * step(0.0, q.y) * step(q.y, 2.0);
	ALBEDO = mix(c, vec3(0.88, 0.89, 0.85), pane * 0.35);
}
