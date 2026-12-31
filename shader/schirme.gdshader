shader_type spatial;
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, cull_disabled;
// Anzeigen im Cockpit: links Schild und Impuls, Mitte Kurs, rechts Tempo und Boost. Das Feste steht im Bild (werkzeuge/schirme_malen.py):
// R Linien, G Schrift, B Warnfarbe. Alles leuchtet und liegt darum einfach auf dem schwarzen Glas.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D bild : filter_linear_mipmap, repeat_disable;
uniform vec4 werte = vec4(1.0, 1.0, 1.0, 0.0); // Schild, Boost, Impuls, Tempo (0 bis 1)
uniform vec2 kurs = vec2(0.0);

float balken(vec2 p, vec2 von, vec2 gr, float w) {
	vec2 q = (p - von) / gr;
	// Raender so weich wie ein Bildpunkt breit ist, sonst werden sie zu Treppen.
	vec2 e = fwidth(q);
	vec2 rand_ = smoothstep(-e, e, q) * smoothstep(-e, e, 1.0 - q);
	float s = fract(q.x * 16.0) - 0.11;
	float b = e.x * 16.0;
	float stueck = mix(smoothstep(0.11 - b * 0.5, 0.11 + b * 0.5, s) * smoothstep(0.0, b, 1.0 - 0.11 - s + 0.11), 0.78, smoothstep(0.5, 1.2, b));
	return rand_.x * rand_.y * stueck * (smoothstep(e.x, -e.x, q.x - w) * 0.88 + 0.12);
}

void fragment() {
	float nr = floor(UV.x);
	vec2 uv = vec2(fract(UV.x), UV.y);
	mediump vec3 b = texture(bild, vec2(UV.x / 3.0, UV.y)).rgb;
	vec3 cyan = vec3(0.07, 0.48, 0.78);
	vec3 f = cyan * 0.75 * b.r + vec3(0.62, 0.80, 0.86) * b.g + vec3(0.95, 0.42, 0.06) * b.b;
	vec2 p = (uv - 0.5) * vec2(2.7, 1.0) * 2.0;
	if (nr < 0.5) {
		vec3 s = mix(vec3(1.0, 0.12, 0.04), vec3(0.10, 0.80, 0.38), smoothstep(0.2, 0.6, werte.x));
		f += s * balken(uv, vec2(0.40, 0.30), vec2(0.52, 0.13), werte.x) + cyan * balken(uv, vec2(0.40, 0.66), vec2(0.52, 0.13), werte.z);
		vec2 q = (uv - vec2(0.20, 0.54)) * vec2(2.7, 1.0);
		f += s * 0.55 * werte.x * smoothstep(0.035, 0.0, abs(length(q) - 0.36)) * (0.7 + 0.3 * sin(spielzeit * 2.0));
	} else if (nr < 1.5) {
		float r = length(p);
		f += cyan * 0.45 * step(r, 0.80) * pow(fract((atan(p.y, p.x) + spielzeit * 1.6) / 6.2832), 6.0);
		f += vec3(1.0, 0.55, 0.12) * 1.3 * smoothstep(0.11, 0.05, length(p - kurs * 0.72));
	} else {
		vec2 q = (uv - vec2(0.24, 0.60)) * vec2(2.7, 1.0);
		float r = length(q);
		float w = (atan(q.x, -q.y) + 3.14159) / 6.28318; // 0 unten, im Uhrzeigersinn
		w = (w - 0.125) / 0.75;
		float ring_ = smoothstep(0.045, 0.03, abs(r - 0.37)) * step(0.0, w) * step(w, 1.0);
		f += mix(cyan, vec3(1.0, 0.5, 0.1), smoothstep(0.6, 1.0, w)) * ring_ * (0.12 + 0.95 * step(w, werte.w));
		f += vec3(1.0, 0.5, 0.1) * balken(uv, vec2(0.55, 0.30), vec2(0.38, 0.13), werte.y);
	}
	ALBEDO = f * (0.93 + 0.07 * sin(UV.y * 420.0)) * 0.85;
}
