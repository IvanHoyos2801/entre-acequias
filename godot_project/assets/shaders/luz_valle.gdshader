shader_type canvas_item;

// Shader atmosferico liviano y Web-safe (GLSL Compatibility / OpenGL3) para Entre Acequias (Nivel 4/5).
// Aporta haces diagonales suaves de sol (god-rays), tinte sutil y vineta calida sin afectar clicks ni FPS.

uniform vec4 color_rayo : source_color = vec4(1.0, 0.94, 0.76, 1.0);
uniform float intensidad_rayo : hint_range(0.0, 0.35) = 0.08;
uniform float fuerza_vineta : hint_range(0.0, 0.6) = 0.22;
uniform vec4 color_vineta : source_color = vec4(0.07, 0.10, 0.14, 1.0);
uniform float velocidad_anim : hint_range(0.0, 2.0) = 0.35;

void fragment() {
	vec2 uv = UV;
	// Haces suaves diagonales desde arriba-izquierda hacia abajo-derecha
	float diag = uv.x * 1.15 - uv.y * 0.85;
	float t = TIME * velocidad_anim;
	float onda1 = 0.5 + 0.5 * sin(diag * 11.0 + t * 0.7);
	float onda2 = 0.5 + 0.5 * sin(diag * 21.0 - t * 0.45 + 1.4);
	float haz = pow(onda1 * 0.65 + onda2 * 0.35, 2.2);
	float mascara_sol = clamp(1.25 - length(uv - vec2(0.08, 0.05)) * 1.15, 0.0, 1.0);
	float alfa_rayo = haz * mascara_sol * intensidad_rayo;

	// Vineta cinematografica sutil en bordes lejanos
	vec2 centrado = (uv - vec2(0.5)) * vec2(1.05, 1.25);
	float dist = length(centrado);
	float vin = smoothstep(0.48, 0.96, dist) * fuerza_vineta;

	// Composicion aditiva suave del rayo + oscurecimiento tenue en esquinas
	vec3 rgb = mix(color_vineta.rgb, color_rayo.rgb, clamp(alfa_rayo / max(0.001, alfa_rayo + vin), 0.0, 1.0));
	float alfa_final = clamp(alfa_rayo + vin, 0.0, 0.45);
	COLOR = vec4(rgb, alfa_final);
}
