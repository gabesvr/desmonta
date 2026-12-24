shader_type spatial;
render_mode specular_disabled;
// Mesa das fases: a mesma pintura, desfocada e clareada para as peças ficarem na frente.
// O placar é escrito em azul-escuro no alto: ali o véu é mais forte.
#include "res://shaders/theme.gdshaderinc"
uniform float top = 0.0;        // recorte da tela no alto, em larguras
uniform vec4 veil = vec4(1.0);
uniform float haze = 0.0;
void fragment() {
	float h = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x; vec3 c = painting(SCREEN_UV, h, TIME, drawn ? 1.2 : 0.0);
	float y = SCREEN_UV.y * h - top; float fog = haze + (0.90 - haze) * smoothstep(0.80, 0.26, y + 0.10 * (noise(SCREEN_UV * vec2(3.0, 2.0) + TIME * 0.03) - 0.5));   // névoa que desce do alto
	if (alive) c = mix(c, veil.rgb, fog);
	ALBEDO = seen(c, OUTPUT_IS_SRGB); ROUGHNESS = 1.0;
}
