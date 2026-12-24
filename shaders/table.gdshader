shader_type spatial;
render_mode specular_disabled;
// Chão de gesso das fases, com um tom diferente a cada dez fases.
uniform vec4 a : source_color = vec4(0.73, 0.77, 0.76, 1.0);
uniform vec4 b : source_color = vec4(0.62, 0.68, 0.68, 1.0);
varying vec3 lp;
void vertex() { lp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { ALBEDO = mix(a.rgb, b.rgb, smoothstep(4.0, 16.0, length(lp.xz * vec2(1.2, 0.8)))); ROUGHNESS = 1.0; }
