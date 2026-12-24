shader_type spatial;
render_mode unshaded, shadows_disabled;
// Fundo dos menus nos temas da lojinha. O título é claro: o alto escurece um pouco.
#include "res://shaders/theme.gdshaderinc"
uniform float top = 0.0;        // recorte da tela no alto, em larguras
void fragment() {
	float h = VIEWPORT_SIZE.y / VIEWPORT_SIZE.x; vec3 c = painting(SCREEN_UV, h, TIME, 0.0);
	if (alive) c *= 1.0 - 0.28 * smoothstep(0.42 + top, 0.0, SCREEN_UV.y * h) - 0.10 * smoothstep(0.35, 0.75, abs(SCREEN_UV.x - 0.5));
	ALBEDO = seen(c, OUTPUT_IS_SRGB);
}
