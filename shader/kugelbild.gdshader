shader_type canvas_item;
render_mode blend_mix;
// Ein Planet oder Mond als Kugel auf dem Bildschirm "Umlaufbahnen" (umlaufkarte.gd). Die Karte kommt aus grafik/kugeln.webp.
uniform sampler2D karten : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 feld; // Spalte und Zeile in der Tafel
uniform vec3 licht; // Richtung zur Sonne, x rechts, y hoch, z zum Betrachter
uniform mat3 lage; // vom Bild zur Kugel
uniform vec3 ton = vec3(1.0);
uniform vec3 dunst : source_color = vec3(0.0);
uniform float grund = 0.035; // So hell ist die Nachtseite.
uniform float stufe = 0.0; // Verkleinerung der Karte
uniform float gross = 50.0; // Radius in Bildpunkten, fuer den weichen Rand
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(1.0, -1.0) * (1.0 + 1.5 / gross);
	float r = length(p);
	vec3 n = vec3(p, sqrt(max(1.0 - r * r, 0.0)));
	vec3 k = lage * n;
	vec2 uv = vec2(atan(k.x, k.z) / TAU + 0.5, 0.5 - asin(clamp(k.y, -1.0, 1.0)) / PI);
	vec2 rand = vec2(0.5, 1.0) * exp2(stufe) / 128.0 * 0.5;
	vec3 f = textureLod(karten, (feld + clamp(uv, rand, 1.0 - rand)) / vec2(4.0, 8.0), stufe).rgb;
	float s = dot(n, licht);
	float saum = 1.0 - n.z;
	f = f * ton * (1.25 * smoothstep(-0.08, 0.85, s) + grund) + dunst * (0.05 + saum * saum * saum) * smoothstep(-0.2, 0.4, s);
	COLOR = vec4(f, clamp((1.0 - r) * gross + 0.5, 0.0, 1.0) * COLOR.a);
}
