shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Kometenschweif: ein Band, das sich um seine Laengsachse immer zur Kamera dreht. UV.x = quer (-1 bis 1), UV.y = laengs (0 am Kern).
// achse zeigt von der Sonne weg, biegung bleibt hinter dem Flug des Kometen zurueck (beide im Raum des Spiels).
#include "res://shader/licht.gdshaderinc"
uniform vec3 achse = vec3(0.0, 1.0, 0.0);
uniform vec3 biegung = vec3(0.0);
uniform float anfang = 0.0;
uniform float lang = 1.0;
uniform float vorn = 0.05;
uniform float hinten = 0.2;
uniform vec3 farbe = vec3(0.5);
uniform float streifen = 0.0;
uniform float weit = 0.0; // groesser 0: ferner Komet, alles liegt so weit weg von der Kamera
uniform float ferne = 1.0;
varying mediump vec3 f;
varying mediump vec2 p;
void vertex() {
	float t = UV.y * UV.y;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 w = MODEL_MATRIX[3].xyz + (achse * (t * lang + anfang) + biegung * t * t * lang) * s;
	vec3 zu = w - CAMERA_POSITION_WORLD;
	float d = length(zu);
	vec3 quer = cross(achse, zu / max(d, 1e-5)); // ohne Biegung, sonst verdreht sich das Band
	float schief = length(quer);
	w += quer / max(schief, 1e-4) * UV.x * mix(vorn, hinten, sqrt(t)) * sqrt(min(t * 14.0 + 0.02, 1.0)) * s; // vorn rund
	if (weit > 0.0) w = CAMERA_POSITION_WORLD + normalize(w - CAMERA_POSITION_WORLD) * weit;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(w, 1.0));
	float nah = weit > 0.0 ? 1.0 : smoothstep(0.4, 2.6, d / (mix(vorn, hinten, sqrt(t)) * s));
	f = farbe * ((1.0 - t) * (1.0 - t) * smoothstep(0.0, 0.05, t + 0.01) * smoothstep(0.02, 0.35, schief) * nah * ferne);
	p = UV;
}
void fragment() {
	mediump float q = 1.0 - p.x * p.x;
	mediump float strahl = 1.0 - streifen * (0.5 + 0.5 * sin(p.x * 11.0 + 1.5 * sin(p.y * 5.0 - spielzeit * 0.25)) * sin(p.x * 23.0 + p.y * 3.0));
	ALBEDO = f * (q * q * strahl);
}
