shader_type spatial;
render_mode unshaded, fog_disabled;
// Anzeigen im Cockpit: links Schild, Mitte Kurs, rechts Antrieb und Impuls.
#include "res://shader/licht.gdshaderinc"
uniform vec4 werte = vec4(1.0, 1.0, 1.0, 0.0); // Schild, Boost, Impuls, Tempo (0 bis 1)
uniform vec2 kurs = vec2(0.0);
varying vec2 uv;
varying float nr;
void vertex() { uv = UV; nr = COLOR.r * 2.0; }
float balken(vec2 p, float y, float w) {
	float drin = step(0.10, p.x) * step(p.x, 0.90) * step(abs(p.y - y), 0.075);
	float kasten = step(0.25, fract((p.x - 0.10) * 15.0));
	return drin * kasten * (step((p.x - 0.10) / 0.80, w) * 0.9 + 0.10);
}
void fragment() {
	vec3 cyan = vec3(0.10, 0.65, 0.95);
	vec3 f = vec3(0.004, 0.014, 0.024);
	vec2 k = abs(uv - 0.5) * 2.0;
	f += cyan * 0.35 * step(0.94, max(k.x, k.y));
	if (nr < 0.5) {
		vec3 s = mix(vec3(1.0, 0.15, 0.05), vec3(0.15, 0.95, 0.45), smoothstep(0.2, 0.6, werte.x));
		f += s * balken(uv, 0.36, werte.x) + cyan * 0.5 * balken(uv, 0.68, 0.5 + 0.4 * sin(spielzeit * 1.3));
	} else if (nr < 1.5) {
		vec2 p = (uv - 0.5) * vec2(1.93, 1.0) * 2.0;
		float r = length(p);
		f += cyan * 0.4 * (smoothstep(0.035, 0.01, abs(r - 0.75)) + smoothstep(0.03, 0.01, abs(r - 0.38)));
		f += cyan * 0.25 * smoothstep(0.02, 0.0, min(abs(p.x), abs(p.y))) * step(r, 0.75);
		f += cyan * 0.35 * step(r, 0.75) * pow(fract((atan(p.y, p.x) + spielzeit * 1.8) / 6.2832), 5.0);
		f += vec3(1.0, 0.6, 0.15) * 1.4 * smoothstep(0.12, 0.05, length(p - kurs * 0.7));
	} else {
		f += vec3(1.0, 0.55, 0.12) * balken(uv, 0.36, werte.y) + cyan * balken(uv, 0.68, werte.z);
	}
	ALBEDO = f;
}
