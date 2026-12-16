shader_type canvas_item;

// Shader liviano de brisa organica para follaje y cultivos (ancla la base al suelo).
uniform float amplitud : hint_range(0.0, 0.08) = 0.018;
uniform float frecuencia : hint_range(0.0, 6.0) = 1.9;
uniform float fase : hint_range(0.0, 6.283) = 0.0;

void vertex() {
	float factor_altura = clamp(1.0 - UV.y, 0.0, 1.0);
	VERTEX.x += sin(TIME * frecuencia + fase) * amplitud * 64.0 * factor_altura * factor_altura;
}
