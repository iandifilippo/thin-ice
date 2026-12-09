shader_type spatial;
render_mode specular_schlick_ggx, shadows_disabled;   // SIN SOMBRAS EN EL AGUA: ES LO QUE MÁS PIXELES CUBRE

// AGUA DE LAGO DE NOCHE: OSCURA, CALMADA, CON UN ENTRAMADO SUAVE DE LUZ Y DESTELLOS PEQUEÑOS
// SIRVE EN EL RENDERIZADOR COMPATIBILITY (WEB). TODO SE AJUSTA DESDE EL INSPECTOR
uniform vec4 color_profundo : source_color = vec4(0.02, 0.07, 0.15, 1.0);
uniform vec4 color_claro : source_color = vec4(0.06, 0.21, 0.33, 1.0);
uniform vec4 color_luz : source_color = vec4(0.45, 0.72, 0.85, 1.0);
uniform vec3 color_cielo : source_color = vec3(0.07, 0.13, 0.26);   // LO PONE ambiente.gd SEGÚN LA HORA
uniform float mezcla_cielo = 0.7;        // CUÁNTO SE TIÑE DEL COLOR DEL CIELO (MÁS AL FONDO)
uniform float velocidad = 0.3;
uniform float altura_ola = 0.03;
uniform float tamano_ola = 0.8;
uniform float fuerza_entramado = 0.16;   // LÍNEAS DE LUZ QUE SE MUEVEN BAJO EL AGUA
uniform float fuerza_destellos = 0.5;    // CHISPITAS QUE APARECEN Y DESAPARECEN
uniform float distancia_detalle = 30.0;  // MÁS LEJOS DE ESTO EL DETALLE SE DESVANECE
uniform vec3 color_aurora : source_color = vec3(0.2, 1.0, 0.6);   // EL REFLEJO DE LA AURORA (LO PONE ambiente.gd)
uniform vec3 color_aurora_alto : source_color = vec3(0.5, 0.3, 1.0);
uniform float fuerza_aurora = 0.0;
uniform float brillo_propio = 0.0;       // LAVA: LA SUPERFICIE BRILLA SOLA (EN EL AGUA ES 0)

varying vec3 pos_mundo;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido_suave(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

float ola(vec2 p, float t) {
	return sin(p.x * 1.1 + t) * 0.5
		+ sin(p.y * 1.4 - t * 1.1) * 0.5
		+ sin((p.x + p.y) * 0.7 + t * 0.6) * 0.4;
}

// LUZ BAJO EL AGUA: MANCHAS GRANDES Y BLANDAS DE RUIDO QUE SE MUEVEN DESPACIO (NADA DE CELDAS NI CUADROS)
float entramado(vec2 p, float t) {
	float a = ruido_suave(p * 0.45 + vec2(t * 0.15, -t * 0.1));
	float b = ruido_suave(p * 0.9 - vec2(t * 0.08, t * 0.12) + 7.0);
	return smoothstep(0.35, 0.9, a * 0.6 + b * 0.4);
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += ola(pos_mundo.xz * tamano_ola, TIME * velocidad) * altura_ola;
}

void fragment() {
	vec2 p = pos_mundo.xz * tamano_ola;
	float t = TIME * velocidad;
	float e = 0.05;
	float dx = ola(p + vec2(e, 0.0), t) - ola(p - vec2(e, 0.0), t);
	float dz = ola(p + vec2(0.0, e), t) - ola(p - vec2(0.0, e), t);
	NORMAL_MAP = vec3(0.5 - dx * 0.7, 0.5 - dz * 0.7, 1.0);

	// MÁS CLARO HACIA LOS BORDES DE LA VISTA, MÁS OSCURO MIRANDO DE ARRIBA
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float h = ola(p, t) * 0.25 + 0.5;
	vec3 base = mix(color_profundo.rgb, color_claro.rgb, clamp(h * 0.5 + fresnel * 0.7, 0.0, 1.0));
	// AL FONDO EL AGUA TOMA EL COLOR DEL CIELO Y SE FUNDE CON EL HORIZONTE
	ALBEDO = mix(base, color_cielo * 0.6, clamp(mezcla_cielo * (0.15 + fresnel), 0.0, 1.0));

	// EL DETALLE SE DESVANECE CON LA DISTANCIA PARA NO PARPADEAR A LO LEJOS
	float cerca = 1.0 - smoothstep(distancia_detalle * 0.5, distancia_detalle, length(VERTEX));

	// DESTELLOS: PUNTOS SUELTOS DE RUIDO MUY FINO QUE PRENDEN Y SE APAGAN, SIN REJILLA
	float fino = ruido_suave(pos_mundo.xz * 7.0 + vec2(TIME * 0.2, -TIME * 0.15)) * ruido_suave(pos_mundo.xz * 9.0 - vec2(TIME * 0.1, TIME * 0.25) + 3.0);
	float destello = smoothstep(0.66, 0.82, fino) * (0.6 + 0.4 * sin(TIME * 1.7 + pos_mundo.x * 3.0 + pos_mundo.z * 2.0));

	EMISSION = color_luz.rgb * (entramado(p, t) * fuerza_entramado + destello * fuerza_destellos) * cerca;

	// REFLEJO DE LA AURORA: FRANJAS LARGAS Y BORROSAS QUE SE PRENDEN HACIA EL FONDO DEL AGUA
	float lejos = smoothstep(10.0, 40.0, length(VERTEX));
	float franja = ruido_suave(vec2(pos_mundo.x * 0.12 + TIME * 0.01, pos_mundo.z * 0.03)) * 0.7 + ruido_suave(vec2(pos_mundo.x * 0.3, pos_mundo.z * 0.05 + 3.0)) * 0.3;
	float onda = 0.75 + 0.25 * sin(pos_mundo.z * 0.6 + ola(p, t) * 1.5);
	vec3 tono = mix(color_aurora, color_aurora_alto, smoothstep(0.3, 0.9, franja));
	EMISSION += tono * lejos * smoothstep(0.3, 0.85, franja) * onda * fuerza_aurora;

	ROUGHNESS = 0.32;   // AGUA CALMADA PERO NO UN ESPEJO: ASÍ LA LUZ NO HACE MANCHAS BLANCAS
	METALLIC = 0.0;
	SPECULAR = 0.3;

	// LAVA: COSTRA OSCURA CON VENAS Y POZOS QUE BRILLAN Y LATEN, MOVIÉNDOSE DESPACIO
	if (brillo_propio > 0.0) {
		vec2 q = pos_mundo.xz * 0.32;
		float n = ruido_suave(q + vec2(TIME * 0.05, TIME * 0.03)) * 0.65
			+ ruido_suave(q * 2.3 - vec2(TIME * 0.07, -TIME * 0.04) + 5.0) * 0.35;
		float vena = 1.0 - smoothstep(0.0, 0.055, abs(n - 0.5));
		float pozo = smoothstep(0.6, 0.76, n);
		float calor = max(vena, pozo);
		float pulso = 0.8 + 0.2 * sin(TIME * 1.6 + n * 12.0);
		vec3 costra = vec3(0.03, 0.008, 0.006);
		vec3 caliente = vec3(1.0, 0.38, 0.05);
		vec3 blanco = vec3(1.0, 0.82, 0.4);
		ALBEDO = mix(costra, caliente, calor);
		EMISSION = (mix(caliente, blanco, vena * 0.55 + pozo * 0.25) * calor * 3.4 * pulso + caliente * 0.06) * brillo_propio * cerca
			+ caliente * 0.25 * brillo_propio * (1.0 - cerca);
		ROUGHNESS = 0.85;
		SPECULAR = 0.1;
	}
}
