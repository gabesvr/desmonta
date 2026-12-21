// Plástico das peças. UV.x = 1 marca os pinos (cor da camada de dentro).
uniform vec4 body : source_color = vec4(1.0);
uniform vec4 studs : source_color = vec4(1.0);
uniform float glow = 0.0;
uniform float flash = 0.0;
#ifdef CLIP
uniform vec3 clip_n = vec3(0.0, 0.0, 1.0);
uniform float clip_d = 1000.0;
varying vec3 wp;
#endif
void vertex() {
#ifdef CLIP
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#endif
}
void fragment() {
	vec3 c = mix(body.rgb, studs.rgb, step(0.9, UV.x));
#ifdef CLIP
	if (dot(wp, clip_n) > clip_d) discard;
	if (!FRONT_FACING) { NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); c *= 0.85; }
#endif
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = 0.32;
	SPECULAR = 0.55;
	EMISSION = c * (0.05 + rim * 0.22) + (c * 0.35 + 0.04) * glow + vec3(flash * 0.4);
}
