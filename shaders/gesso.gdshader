shader_type spatial;
// Cenário da Maquete. UV.x escolhe o tom: 0 gesso, 1 óxido, 2 ocre, 3 cobalto, 4 verde, 5 osso, 6 grafite (em oitavos).
uniform vec4 base : source_color = vec4(0.79, 0.82, 0.81, 1.0);
uniform bool plain = false;   // chão: a malha dele usa UV de verdade
void fragment() {
	int k = plain ? 0 : int(UV.x * 8.0); vec3 c = base.rgb;
	if (k == 1) c = vec3(0.46, 0.035, 0.014); else if (k == 2) c = vec3(0.79, 0.45, 0.027); else if (k == 3) c = vec3(0.019, 0.117, 0.42); else if (k == 4) c = vec3(0.028, 0.205, 0.095); else if (k == 5) c = vec3(0.84, 0.77, 0.62); else if (k == 6) c = vec3(0.012, 0.024, 0.03);
	ALBEDO = c; ROUGHNESS = 0.8; SPECULAR = 0.25;
}
