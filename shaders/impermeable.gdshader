shader_type canvas_item;
// Impermeable amarillo sobre el guardián en el valle: pinta del hombro a la rodilla y la parte de arriba
// de la cabeza (la capucha), conservando las sombras y el contorno del dibujo.

uniform float centro = 0.0;
uniform float alto = 208.0;
// Dónde empiezan los hombros y hasta dónde llega la capucha (cada personaje tiene su proporción).
uniform float hombro = 0.5;
uniform float frente = 0.37;
varying float v;
varying vec4 tinte;

void vertex() {
	v = (VERTEX.y - centro) / alto + 0.5;
	tinte = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float luz = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	bool capa = v > hombro && v < 0.86;
	// La capucha solo cubre el cabello (lo oscuro), nunca la cara.
	bool capucha = v < frente && luz < 0.42 && c.r < 0.62;
	if (c.a > 0.1 && luz > 0.06 && (capa || capucha)) {
		float tono = capa ? 0.62 + luz * 0.75 : 0.62 + luz * 1.3;
		c.rgb = vec3(1.0, 0.83, 0.18) * min(tono, 1.0);
	}
	COLOR = c * tinte;
}
