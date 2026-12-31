shader_type canvas_item;

// Pipeline Post-Process 2.5D Web-Safe (GLSL Compatibility / OpenGL3 / WebGL2) para Entre Acequias (v5.0.0):
// 1. Emissive Bloom selectivo (extraccion de altas luces en 8 muestras radiales sobre screen_texture).
// 2. Volumetric Light (god-rays direccionales radiales desde sol_uv con polvo atmosferico).
// 3. Color Grading filmico (curva S suave, Lift-Gamma-Gain, temperatura, saturacion y vineta).

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

// Volumetric Light (God-Rays)
uniform vec2 sol_uv = vec2(0.14, 0.10);
uniform vec4 color_rayo : source_color = vec4(1.0, 0.94, 0.76, 1.0);
uniform float intensidad_rayo : hint_range(0.0, 0.45) = 0.09;
uniform float velocidad_anim : hint_range(0.0, 2.0) = 0.35;

// Emissive Bloom
uniform float bloom_umbral : hint_range(0.4, 1.2) = 0.76;
uniform float bloom_intensidad : hint_range(0.0, 1.2) = 0.26;
uniform float bloom_radio : hint_range(0.001, 0.016) = 0.0055;
uniform vec4 bloom_tinte : source_color = vec4(1.0, 0.95, 0.84, 1.0);

// Color Grading filmico
uniform float temperatura : hint_range(-0.35, 0.35) = 0.04;
uniform float saturacion : hint_range(0.5, 1.5) = 1.06;
uniform float contraste : hint_range(0.7, 1.35) = 1.04;
uniform vec4 color_sombras : source_color = vec4(0.96, 0.98, 1.04, 1.0);
uniform vec4 color_luces : source_color = vec4(1.03, 1.01, 0.96, 1.0);

// Vineta cinematografica
uniform float fuerza_vineta : hint_range(0.0, 0.6) = 0.18;
uniform vec4 color_vineta : source_color = vec4(0.06, 0.09, 0.14, 1.0);

vec3 extraer_brillo(vec3 c, float umb) {
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float peso = smoothstep(umb, umb + 0.24, lum);
	return c * peso;
}

void fragment() {
	vec2 suv = SCREEN_UV;
	vec3 base = texture(screen_texture, suv).rgb;

	// 1. Emissive Bloom selectivo (8 direcciones en anillo + nucleo)
	vec3 bloom = vec3(0.0);
	if (bloom_intensidad > 0.001) {
		float r1 = bloom_radio;
		float r2 = bloom_radio * 1.85;
		bloom += extraer_brillo(texture(screen_texture, suv + vec2(r1, 0.0)).rgb, bloom_umbral);
		bloom += extraer_brillo(texture(screen_texture, suv + vec2(-r1, 0.0)).rgb, bloom_umbral);
		bloom += extraer_brillo(texture(screen_texture, suv + vec2(0.0, r1 * 1.4)).rgb, bloom_umbral);
		bloom += extraer_brillo(texture(screen_texture, suv + vec2(0.0, -r1 * 1.4)).rgb, bloom_umbral);
		bloom += extraer_brillo(texture(screen_texture, suv + vec2(r2 * 0.7, r2 * 0.95)).rgb, bloom_umbral) * 0.75;
		bloom += extraer_brillo(texture(screen_texture, suv + vec2(-r2 * 0.7, r2 * 0.95)).rgb, bloom_umbral) * 0.75;
		bloom += extraer_brillo(texture(screen_texture, suv + vec2(r2 * 0.7, -r2 * 0.95)).rgb, bloom_umbral) * 0.75;
		bloom += extraer_brillo(texture(screen_texture, suv + vec2(-r2 * 0.7, -r2 * 0.95)).rgb, bloom_umbral) * 0.75;
		bloom = (bloom / 7.0) * bloom_tinte.rgb * bloom_intensidad;
	}

	// 2. Volumetric Light (haces radiales direccionales desde la posicion del sol/luna)
	vec2 d_sol = suv - sol_uv;
	float dist_sol = length(d_sol * vec2(1.0, 0.65));
	float ang = atan(d_sol.y, d_sol.x);
	float t = TIME * velocidad_anim;
	float rayo1 = 0.5 + 0.5 * sin(ang * 13.0 + t * 0.55);
	float rayo2 = 0.5 + 0.5 * sin(ang * 23.0 - t * 0.38 + 1.2);
	float haz_vol = pow(rayo1 * 0.62 + rayo2 * 0.38, 2.3);
	float caida_vol = clamp(1.18 - dist_sol * 1.08, 0.0, 1.0);
	vec3 vol_rgb = color_rayo.rgb * (haz_vol * caida_vol * intensidad_rayo);

	// 3. Color Grading filmico (Lift-Gamma-Gain + Temperatura + Saturacion + Contraste)
	vec3 col = base + bloom + vol_rgb;
	// Temperatura (calido +R/-B, frio -R/+B)
	col.r *= (1.0 + temperatura * 0.24);
	col.g *= (1.0 + temperatura * 0.05);
	col.b *= (1.0 - temperatura * 0.26);

	// Balance sombras / altas luces
	float lum_c = clamp(dot(col, vec3(0.299, 0.587, 0.114)), 0.0, 1.0);
	vec3 balance = mix(color_sombras.rgb, color_luces.rgb, smoothstep(0.18, 0.82, lum_c));
	col *= balance;

	// Saturacion y contraste suave
	float gris = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(gris), col, saturacion);
	col = (col - vec3(0.5)) * contraste + vec3(0.5);

	// Vineta cinematografica suave
	vec2 centrado = (suv - vec2(0.5)) * vec2(1.04, 1.22);
	float vin = smoothstep(0.52, 1.04, length(centrado)) * fuerza_vineta;
	col = mix(col, color_vineta.rgb, vin);

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
