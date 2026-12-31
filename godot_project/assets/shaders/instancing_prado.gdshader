shader_type canvas_item;

// Shader de Procedural Instancing GPU (MultiMeshInstance2D) para briznas de pasto y flores del Alto Valle (v5.0.0).
// WebGL2 / gl_compatibility safe: 420 instancias en 1 solo draw call con vaiven individual via INSTANCE_CUSTOM.

uniform float fuerza_viento : hint_range(0.0, 6.0) = 1.8;
uniform float velocidad_viento : hint_range(0.0, 4.0) = 1.9;
uniform vec4 tinte_estacion : source_color = vec4(1.0, 1.0, 1.0, 1.0);

varying float v_altura;

void vertex() {
	// UV.y == 0 es la punta superior de la brizna, UV.y == 1 es la raiz clavada en tierra
	v_altura = clamp(1.0 - UV.y, 0.0, 1.0);
	float fase = INSTANCE_CUSTOM.x * 6.28318;
	float amp = INSTANCE_CUSTOM.y;
	float brisa = sin(TIME * velocidad_viento + fase) * 0.72 + cos(TIME * velocidad_viento * 1.7 + fase * 1.3) * 0.28;
	VERTEX.x += brisa * fuerza_viento * amp * v_altura * v_altura;
}

void fragment() {
	// Gradiente organico: raiz levemente sombreada y punta soleada
	float luz_punta = mix(0.76, 1.12, v_altura);
	vec4 col = COLOR * tinte_estacion;
	COLOR = vec4(col.rgb * luz_punta, col.a);
}
