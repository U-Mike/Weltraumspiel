// Cockpit aus werkzeuge/cockpit_rechnen.py: ein Bild im weichen Licht, dazu je Stelle, wie hell die Sonne von links, rechts und
// oben dort waere (mit Schatten) und was von selbst leuchtet. Gemischt wird nach dem wirklichen Stand der Sonne.
#include "res://shader/licht.gdshaderinc"
uniform sampler2D farbe : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D licht : filter_linear_mipmap, repeat_disable;
varying flat mediump vec3 anteil;
varying flat mediump vec3 weich;

void vertex() {
	mat3 m = mat3(MODEL_MATRIX);
	vec3 d = transpose(m) * sonne;
	vec3 a = max(vec3(dot(d, vec3(-0.740, 0.500, -0.450)), dot(d, vec3(0.740, 0.500, -0.450)), dot(d, vec3(0.0, 0.872, -0.490))), 0.0);
	anteil = a * a * 34.0;
	// Hinter dem Piloten ist die Wand: Von dort kommt kaum Licht herein.
	weich = scheinfarbe * (0.35 + 0.65 * max(-(transpose(m) * erdschein).z, 0.0)) + 0.46;
}

vec3 cockpit(vec2 uv, vec3 f) {
	mediump vec4 l = texture(licht, uv);
	l *= l;
	return f * 0.667 * (weich + sonnenlicht * dot(l.rgb, anteil) + l.a * 5.5);
}
