shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, fog_disabled;
// Rotor der Renndrohne: im Stand drei Blaetter, in Fahrt eine durchscheinende Scheibe.
#include "res://shader/licht.gdshaderinc"

uniform float drehzahl = 0.0; // 0 steht, 1 fliegt
uniform float winkel = 0.0;
uniform vec3 farbe = vec3(1.0, 0.42, 0.10);

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float e = max(fwidth(r), 0.004);
	float w = atan(p.y, p.x) + winkel;
	float feld = 2.0944; // ein Drittel Kreis
	float a = (fract(w / feld) - 0.5) * feld; // Winkel zur Blattmitte
	// Geschwungenes Blatt: am Ansatz schmal, in der Mitte am breitesten
	float breit = 0.155 * smoothstep(0.10, 0.45, r) * (1.0 - 0.55 * smoothstep(0.55, 1.0, r)) + 0.02;
	float quer = (a - 0.22 * (r - 0.3)) * r;
	float blatt = smoothstep(e, -e, abs(quer) - breit) * smoothstep(1.0, 1.0 - 2.0 * e, r);
	float schnell = smoothstep(0.15, 0.6, drehzahl);
	float streif = 0.75 + 0.25 * cos(3.0 * w);
	float scheibe = (0.26 + 0.34 * smoothstep(0.78, 0.97, r)) * streif * smoothstep(1.0, 1.0 - 3.0 * e, r) * smoothstep(0.08, 0.2, r);
	float hell = 0.62 + 0.38 * smoothstep(-breit, breit, quer);
	vec3 licht = sonnenlicht * 0.55 + scheinfarbe * 0.3;
	// Die Scheibe ist heller als das Blatt, sonst verschwindet sie vor der hellen Erde.
	ALBEDO = mix(farbe * (licht + 0.06) * hell, mix(farbe, vec3(1.0), 0.25) * (licht * 1.25 + 0.16), schnell);
	ALPHA = mix(blatt * 0.88, scheibe, schnell);
}
